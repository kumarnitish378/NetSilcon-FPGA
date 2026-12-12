/* =============================================================================
 * NetSilcon-RV96 firmware (PicoRV32, RV32I, no multiply instruction is used)
 *
 * The CPU is only the controller: it receives a model over the UART, places the
 * weights into the 96-lane weight RAM, and runs a network as a list of NPU tiles
 * (96 outputs each). The NPU does every multiply-add.
 *
 * UART commands (115200 8N1). chk = sum of the reply bytes after the reply code, & 0xFF.
 *   'Q'                         -> 'q' valid kind n_layers lanes words[2] crc[4] overruns[2] version chk
 *   'L' <model stream>          -> 'l' status crc[4] words[2] chk        (status 0 ok, 1 CRC mismatch,
 *                                                                         2 bad header, 3 stream stopped)
 *   'I' <n_in bytes>            -> 'i' <n_out bytes> clocks[4] chk       (MLP models)
 *   'R'                         -> 'r'                                   (language model: blank context)
 *   'G' n <n symbol ids>        -> 'g' <ids...> 0xFF chars clocks[4] chk (push prompt, generate to '\n')
 *   errors                      -> 'e' code   (1 no model, 2 wrong kind, 3 input stopped, 4 bad symbol)
 * The model stream format is described in python/rv96.py. Stream version 1 places the weights
 * in the lanes' own memory (512 rows). Version 2 (kinds 2 MLP, 3 LM) places them in the 8 MB
 * SDRAM; every tile is then copied into the lanes just before it runs, so layers may have up to
 * 1024 inputs and outputs and a model up to 8 MB of weights. For version 2 the 'words' fields
 * of the 'q' and 'l' replies give the SDRAM use in KB.
 *   'S' n[4]                    -> 's' crc[4] chk   CRC-32 of the first n bytes of the SDRAM
 * Stream version 3 (kind 4): a llama2.c transformer, see llama.c ('T' generates tokens).
 * ========================================================================== */
#include <stdint.h>

#define REG(a)      (*(volatile uint32_t *)(a))
#define NPU_WB      REG(0x10000000)
#define NPU_NI      REG(0x10000004)
#define NPU_XA      REG(0x10000008)
#define NPU_YA      REG(0x1000000C)
#define NPU_NO      REG(0x10000010)
#define NPU_CTRL    REG(0x10000014)
#define NPU_GO      REG(0x10000018)     /* write: start, read: busy */
#define CLOCKS      REG(0x1000001C)
#define NPU_AMAX    REG(0x10000020)     /* argmax of the last tile: index[6:0] */
#define ACT         ((volatile uint32_t *)0x11000000)
#define WRAM        ((volatile uint32_t *)0x12000000)
#define UART_RX     REG(0x20000000)
#define UART_TX     REG(0x20000004)
#define UART_ST     REG(0x20000008)
#define LEDS        REG(0x2000000C)
#define SD          ((volatile uint32_t *)0x13000000)   /* +0..7 burst buffer words */
#define SD_WR       REG(0x13000020)
#define SD_RD       REG(0x13000024)
#define SD_SRC      REG(0x13000028)
#define SD_COPY     REG(0x1300002C)
#define SD_ST       REG(0x13000030)     /* {ready, busy} */
#define SD_BURSTS   262144u             /* 8 MB / 32 bytes */

#define LANES       96
#define W_DEPTH     512
#define MAX_L       16
#define PING        1024
#define PONG        1536
#define X_END       1024
#define VERSION     3
#define A_BUF       0                   /* version 2: activations ping-pong 0 / 1024 */
#define B_BUF       1024
#define MAX_W2      1024
#define CHUNK       510                 /* inputs per tile chunk: 2 bias rows + 510 = 512 rows */
#define TIMEOUT     13500000u           /* 0.5 s at 27 MHz */

/* freestanding: the compiler may still call these */
void *memset(void *d, int c, unsigned n) { unsigned char *p = d; while (n--) *p++ = (unsigned char)c; return d; }
void *memcpy(void *d, const void *s, unsigned n) { unsigned char *p = d; const unsigned char *q = s; while (n--) *p++ = *q++; return d; }

/* RV32I has no multiply/divide instruction. OPAQUE() stops clang from replacing a counting
 * loop by a closed form that would need __mulsi3/__udivsi3 (none are linked, so the build
 * fails if one is needed: every product here is made by addition). */
#define OPAQUE(v)   __asm__ volatile("" : "+r"(v))

/* ------------------------------------------------------------------ model */
static uint32_t valid, kind, nl, words, mcrc;
static uint32_t ni[MAX_L], no[MAX_L], ctrl[MAX_L], lbase[MAX_L];
static uint32_t V, ctx, emb, xs;          /* language model */
static uint8_t  E[1024];                  /* LM embedding (LM-1: 42 x 16 = 672 bytes) */
static uint32_t big;                      /* model in the SDRAM (stream version 2) */
static uint32_t cid[64];                  /* version 2 LM: context symbol ids */
static uint32_t erow[64];                 /* erow[c] = c * emb, made by addition */

/* ------------------------------------------------------------------ UART + CRC */
static uint32_t crc_t[16], crc;
static void crc_init(void) {
    for (uint32_t n = 0; n < 16; n++) {
        uint32_t c = n;
        for (int k = 0; k < 4; k++) c = (c & 1) ? (c >> 1) ^ 0xEDB88320u : c >> 1;
        crc_t[n] = c;
    }
}
static void crc_byte(uint32_t b) {
    crc ^= b;
    crc = (crc >> 4) ^ crc_t[crc & 15];
    crc = (crc >> 4) ^ crc_t[crc & 15];
}
static int getb_t(uint32_t limit) {
    uint32_t t0 = CLOCKS;
    for (;;) {
        uint32_t v = UART_RX;
        if (v & 0x100) return (int)(v & 0xFF);
        if (CLOCKS - t0 > limit) return -1;
    }
}
static int rd(void) { int b = getb_t(TIMEOUT); if (b >= 0) crc_byte((uint32_t)b); return b; }
static uint32_t chk;
static void putb(uint32_t b) { while (UART_ST & 1) { } UART_TX = b & 0xFF; chk += b & 0xFF; }
static void put16(uint32_t v) { putb(v); putb(v >> 8); }
static void put32(uint32_t v) { put16(v); put16(v >> 16); }
static void reply(uint32_t code) { putb(code); chk = 0; }
static void drain_idle(void) { while (getb_t(2700000u) >= 0) ; }   /* until 0.1 s of silence */

/* ------------------------------------------------------------------ NPU */
static uint32_t run_net(uint32_t src) {
    for (uint32_t l = 0; l < nl; l++) {
        uint32_t dst = (l & 1) ? PONG : PING, base = lbase[l], rem = no[l], lane0 = 0;
        while (rem) {
            uint32_t n = rem > LANES ? LANES : rem;
            NPU_WB = base; NPU_NI = ni[l]; NPU_XA = src; NPU_YA = dst + lane0;
            NPU_NO = n; NPU_CTRL = ctrl[l];          /* written while the previous tile runs */
            while (NPU_GO & 1) ;
            NPU_GO = 1;
            base += ni[l] + 2; lane0 += LANES; rem -= n;
        }
        src = dst;
    }
    while (NPU_GO & 1) ;
    return src;
}

/* version 2: weights in the SDRAM. For each tile of 96 outputs and each chunk of up to 510
 * inputs: copy the chunk's rows (2 bias rows + inputs) into weight rows 0.., run it. Chunks
 * after the first add to the sums (keep), all but the last keep them (no_drain). */
static void sd_wait(void) { while (SD_ST & 1) ; }
static uint32_t run_net2(void) {
    uint32_t src = A_BUF, burst = 0;
    for (uint32_t l = 0; l < nl; l++) {
        uint32_t dst = (l & 1) ? A_BUF : B_BUF, rem = no[l], lane0 = 0;
        while (rem) {
            uint32_t n = rem > LANES ? LANES : rem, done = 0;
            while (done < ni[l]) {
                uint32_t len = ni[l] - done;
                if (len > CHUNK) len = CHUNK;
                uint32_t rows = len + 2, last = done + len == ni[l];
                while (NPU_GO & 1) ;                       /* the lanes still read rows 0.. */
                SD_SRC = burst; SD_COPY = (rows << 16);
                burst += rows; burst += rows; burst += rows;   /* 3 bursts per row */
                NPU_WB = 0; NPU_NI = len; NPU_XA = src + done; NPU_YA = dst + lane0; NPU_NO = n;
                NPU_CTRL = ctrl[l] | (done ? 0x200u : 0) | (last ? 0 : 0x400u);
                sd_wait();
                NPU_GO = 1;
                done += len;
            }
            lane0 += LANES; rem -= n;
        }
        src = dst;
    }
    while (NPU_GO & 1) ;
    return src;
}
static void lm2_fill(void) {                       /* the context window into A_BUF */
    uint32_t at = 0;
    for (uint32_t p = 0; p < ctx; p++) {
        const uint8_t *e = E + erow[cid[p]];
        for (uint32_t d = 0; d < emb; d++) ACT[at++] = e[d];
    }
}
static void lm2_push(uint32_t c) {
    for (uint32_t p = 0; p + 1 < ctx; p++) cid[p] = cid[p + 1];
    cid[ctx - 1] = c;
}

/* ------------------------------------------------------------------ language model context */
static void lm_put(uint32_t at, uint32_t c) {
    const uint8_t *e = E + erow[c];
    for (uint32_t d = 0; d < emb; d++) ACT[at + d] = e[d];
}
static void lm_reset(void) {
    xs = 0;
    for (uint32_t p = 0, at = 0; p < ctx; p++, at += emb) { OPAQUE(at); lm_put(at, 0); }
}
static void lm_push(uint32_t c) {           /* window [xs, xs + ni0) slides right by emb */
    uint32_t w = ni[0];
    if (xs + w + emb > X_END) {
        for (uint32_t i = 0; i + emb < w; i++) ACT[i] = ACT[xs + emb + i];
        xs = 0;
    } else xs += emb;
    lm_put(xs + w - emb, c);
}

/* ------------------------------------------------------------------ commands */
static void cmd_info(void) {
    reply('q');
    putb(valid); putb(kind); putb(nl); putb(LANES); put16(words); put32(mcrc);
    put16(UART_ST >> 16); putb(VERSION); putb(chk);
}

static void load_reply(uint32_t st) {
    reply('l'); putb(st); put32(crc); put16(words); putb(chk);
}

static int need(uint32_t k);
#include "llama.c"

static void cmd_load(void) {
    int b, hdr[5];
    valid = 0; words = 0; crc = 0xFFFFFFFFu;
    LEDS = 0;
    for (int i = 0; i < 5; i++) if ((hdr[i] = rd()) < 0) { crc = ~crc; load_reply(3); return; }
    if (hdr[0] == 'R' && hdr[1] == 'V' && hdr[2] == 3 && hdr[3] == 4) { load_llama(hdr[4]); return; }
    uint32_t v2 = hdr[2] == 2;
    uint32_t bad = hdr[0] != 'R' || hdr[1] != 'V' || (hdr[2] != 1 && !v2) ||
                   (v2 ? (hdr[3] != 2 && hdr[3] != 3) : hdr[3] > 1) || hdr[4] < 1 || hdr[4] > MAX_L;
    kind = (uint32_t)hdr[3]; nl = bad ? 0 : (uint32_t)hdr[4]; big = v2;
    uint32_t maxw = v2 ? MAX_W2 : 512, maxi = v2 ? MAX_W2 : W_DEPTH - 2;
    for (uint32_t l = 0; l < nl; l++) {
        int v[6];
        for (int i = 0; i < 6; i++) if ((v[i] = rd()) < 0) { crc = ~crc; load_reply(3); return; }
        ni[l] = (uint32_t)(v[0] | v[1] << 8); no[l] = (uint32_t)(v[2] | v[3] << 8);
        ctrl[l] = (uint32_t)(v[4] | v[5] << 8);
        if (ni[l] < 1 || ni[l] > maxi || no[l] < 1 || no[l] > maxw || v[4] > 23 || v[5] > 1 ||
            (l && ni[l] != no[l - 1])) bad = 1;
    }
    /* tile plan: tile t of layer l starts at lbase[l] + t * (ni[l] + 2) */
    for (uint32_t l = 0; l < nl && !bad && !v2; l++) {
        lbase[l] = words;
        for (uint32_t r = no[l]; ; r -= LANES) { OPAQUE(r); words += ni[l] + 2; if (r <= LANES) break; }
    }
    if (words > W_DEPTH || (kind == 0 && nl && ni[0] > X_END)) bad = 1;
    /* version 2: SDRAM rows = per layer, tiles x (inputs + 2 bias rows per chunk) */
    uint32_t rows2 = 0;
    for (uint32_t l = 0; l < nl && !bad && v2; l++) {
        uint32_t per = ni[l] + 2;
        for (uint32_t d = CHUNK; d < ni[l]; d += CHUNK) per += 2;
        for (uint32_t r = no[l]; ; r -= LANES) { OPAQUE(r); rows2 += per; if (r <= LANES) break; }
    }
    if (v2 && rows2 > SD_BURSTS / 3) bad = 1;
    if ((kind & 1) && !bad) {
        int v[3];
        for (int i = 0; i < 3; i++) if ((v[i] = rd()) < 0) { crc = ~crc; load_reply(3); return; }
        V = (uint32_t)v[0]; ctx = (uint32_t)v[1]; emb = (uint32_t)v[2];
        uint32_t w = 0, n = 0;
        for (uint32_t p = 0; p < ctx; p++) { OPAQUE(w); w += emb; }
        for (uint32_t c = 0; c < V && c < 64; c++) { OPAQUE(n); erow[c] = n; n += emb; }
        if (V < 1 || V > 64 || emb < 1 || ctx > 64 || n > sizeof E || w != ni[0] || (!v2 && w + emb > X_END)) bad = 1;
        for (uint32_t i = 0; i < n && !bad; i++) {
            if ((b = rd()) < 0) { crc = ~crc; load_reply(3); return; }
            E[i] = (uint8_t)b;
        }
    }
    if (bad) { drain_idle(); words = 0; crc = ~crc; load_reply(2); return; }

    if (v2) {                                        /* the SDRAM image: rows of 96 bytes, in order */
        uint32_t burst = 0, word = 0, sh = 0, wi = 0;
        words = 0;
        for (uint32_t r = 0; r < rows2; r++) {
            for (uint32_t i = 0; i < LANES; i++) {
                if ((b = rd()) < 0) { crc = ~crc; load_reply(3); return; }
                word |= (uint32_t)b << sh;
                if (sh == 24) {
                    SD[wi] = word; word = 0; sh = 0;
                    if (++wi == 8) { sd_wait(); SD_WR = burst++; wi = 0; }
                } else sh += 8;
            }
        }
        sd_wait();
        words = (burst + 31) >> 5;                   /* KB */
    }
    /* weight rows: row r of layer l -> address lbase[l] + r, lanes packed 4 per RAM word */
    for (uint32_t l = 0; l < nl && !v2; l++) {
        uint32_t step = ni[l] + 2;
        for (uint32_t r = 0; r < step; r++) {
            uint32_t addr = lbase[l] + r;
            for (uint32_t rem = no[l]; rem; addr += step) {            /* one tile of 96 lanes */
                OPAQUE(rem);
                uint32_t n = rem > LANES ? LANES : rem, word = 0, sh = 0;
                volatile uint32_t *wp = WRAM + addr;                   /* bank 0; +512 per bank */
                rem -= n;
                while (n) {
                    if ((b = rd()) < 0) { crc = ~crc; load_reply(3); return; }
                    word |= (uint32_t)b << sh;
                    n--;
                    if (sh == 24 || !n) { *wp = word; wp += 512; word = 0; sh = 0; } else sh += 8;
                }
            }
        }
    }
    crc = ~crc;
    uint32_t got = 0;
    for (int i = 0; i < 4; i++) {
        if ((b = getb_t(TIMEOUT)) < 0) { load_reply(3); return; }
        got |= (uint32_t)b << (i << 3);
    }
    if (got != crc) { load_reply(1); return; }
    mcrc = crc; valid = 1;
    if (kind == 1) lm_reset();
    if (kind == 3) for (uint32_t p = 0; p < ctx; p++) cid[p] = 0;
    LEDS = 1;
    load_reply(0);
}

static int need(uint32_t k) {
    if (!valid) { putb('e'); putb(1); return 0; }
    if (kind != k) { putb('e'); putb(2); return 0; }
    return 1;
}

static void cmd_infer(void) {
    if (!need(big ? 2 : 0)) return;
    for (uint32_t i = 0; i < ni[0]; i++) {
        int b = getb_t(TIMEOUT);
        if (b < 0) { putb('e'); putb(3); return; }
        ACT[i] = (uint32_t)b;
    }
    uint32_t t0 = CLOCKS;
    uint32_t y = big ? run_net2() : run_net(0);
    uint32_t dt = CLOCKS - t0;
    uint32_t n = no[nl - 1];
    reply('i');
    for (uint32_t k = 0; k < n; k++) putb(ACT[y + k]);
    put32(dt); putb(chk);
}

static void cmd_generate(void) {
    int n = getb_t(TIMEOUT), b;
    uint32_t ids[64], bad = 0;
    if (n < 0) { putb('e'); putb(3); return; }
    for (int i = 0; i < n; i++) {
        if ((b = getb_t(TIMEOUT)) < 0) { putb('e'); putb(3); return; }
        if (i < 64) ids[i] = (uint32_t)b;
        if ((uint32_t)b >= V) bad = 1;
    }
    if (!need(big ? 3 : 1)) return;
    if (bad || n > 64) { putb('e'); putb(4); return; }
    uint32_t total = 0, t0 = CLOCKS, chars = 0;
    for (int i = 0; i < n; i++) { if (big) lm2_push(ids[i]); else lm_push(ids[i]); }
    total += CLOCKS - t0;
    reply('g');
    uint32_t nout = no[nl - 1];
    while (chars < 63) {
        t0 = CLOCKS;
        uint32_t best;
        if (big) lm2_fill();
        if (nout <= LANES) {                                   /* one tile: the NPU kept the argmax */
            if (big) run_net2(); else run_net(xs);
            best = NPU_AMAX & 0x7F;
        } else {                                               /* several tiles: scan the logits */
            uint32_t y = big ? run_net2() : run_net(xs);
            int bv = -129; best = 0;
            for (uint32_t k = 0; k < nout; k++) {              /* argmax, first one on ties */
                int v = (int)(ACT[y + k] & 0xFF);
                if (v > 127) v -= 256;
                if (v > bv) { bv = v; best = k; }
            }
        }
        if (big) lm2_push(best); else lm_push(best);
        total += CLOCKS - t0;
        putb(best); chars++;
        if (best == 0) break;                                  /* symbol 0 = newline */
    }
    putb(0xFF); putb(chars); put32(total); putb(chk);
}

/* CRC-32 of the first n bytes of the SDRAM, read back burst by burst (upload check) */
static void cmd_sdcrc(void) {
    uint32_t n = 0;
    for (int i = 0; i < 4; i++) {
        int b = getb_t(TIMEOUT);
        if (b < 0) { putb('e'); putb(3); return; }
        n |= (uint32_t)b << (i << 3);
    }
    crc = 0xFFFFFFFFu;
    for (uint32_t burst = 0, done = 0; done < n; burst++) {
        sd_wait(); SD_RD = burst; sd_wait();
        for (uint32_t w = 0; w < 8 && done < n; w++) {
            uint32_t v = SD[w];
            for (int k = 0; k < 4 && done < n; k++, done++) { crc_byte(v & 0xFF); v >>= 8; }
        }
    }
    crc = ~crc;
    reply('s'); put32(crc); putb(chk);
}

int main(void) {
    crc_init();
    LEDS = 0;
    for (;;) {
        int c = getb_t(0xFFFFFFFFu);
        LEDS = valid | 2;
        chk = 0;
        switch (c) {
            case 'Q': cmd_info(); break;
            case 'L': cmd_load(); break;
            case 'I': cmd_infer(); break;
            case 'G': cmd_generate(); break;
            case 'R': if (need(big ? 3 : 1)) {
                          if (big) for (uint32_t p = 0; p < ctx; p++) cid[p] = 0; else lm_reset();
                          putb('r');
                      } break;
            case 'S': cmd_sdcrc(); break;
            case 'T': cmd_tokens(0); break;
            case 'U': cmd_tokens(1); break;
            case 'Z': cmd_debug(); break;
            default: break;                                    /* unknown byte: ignore, resync */
        }
        LEDS = valid;
    }
}
