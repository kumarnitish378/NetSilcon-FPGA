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
 * The model stream format is described in python/rv96.py.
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

#define LANES       96
#define W_DEPTH     512
#define MAX_L       16
#define PING        1024
#define PONG        1536
#define X_END       1024
#define VERSION     1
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
static uint8_t  E[1024];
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

static void cmd_load(void) {
    int b, hdr[5];
    valid = 0; words = 0; crc = 0xFFFFFFFFu;
    LEDS = 0;
    for (int i = 0; i < 5; i++) if ((hdr[i] = rd()) < 0) { crc = ~crc; load_reply(3); return; }
    uint32_t bad = hdr[0] != 'R' || hdr[1] != 'V' || hdr[2] != VERSION || hdr[3] > 1 ||
                   hdr[4] < 1 || hdr[4] > MAX_L;
    kind = (uint32_t)hdr[3]; nl = bad ? 0 : (uint32_t)hdr[4];
    for (uint32_t l = 0; l < nl; l++) {
        int v[6];
        for (int i = 0; i < 6; i++) if ((v[i] = rd()) < 0) { crc = ~crc; load_reply(3); return; }
        ni[l] = (uint32_t)(v[0] | v[1] << 8); no[l] = (uint32_t)(v[2] | v[3] << 8);
        ctrl[l] = (uint32_t)(v[4] | v[5] << 8);
        if (ni[l] < 1 || ni[l] > W_DEPTH - 2 || no[l] < 1 || no[l] > 512 || v[4] > 23 || v[5] > 1 ||
            (l && ni[l] != no[l - 1])) bad = 1;
    }
    /* tile plan: tile t of layer l starts at lbase[l] + t * (ni[l] + 2) */
    for (uint32_t l = 0; l < nl && !bad; l++) {
        lbase[l] = words;
        for (uint32_t r = no[l]; ; r -= LANES) { OPAQUE(r); words += ni[l] + 2; if (r <= LANES) break; }
    }
    if (words > W_DEPTH || (!kind && nl && ni[0] > X_END)) bad = 1;
    if (kind && !bad) {
        int v[3];
        for (int i = 0; i < 3; i++) if ((v[i] = rd()) < 0) { crc = ~crc; load_reply(3); return; }
        V = (uint32_t)v[0]; ctx = (uint32_t)v[1]; emb = (uint32_t)v[2];
        uint32_t w = 0, n = 0;
        for (uint32_t p = 0; p < ctx; p++) { OPAQUE(w); w += emb; }
        for (uint32_t c = 0; c < V && c < 64; c++) { OPAQUE(n); erow[c] = n; n += emb; }
        if (V < 1 || V > 64 || emb < 1 || n > sizeof E || w != ni[0] || w + emb > X_END) bad = 1;
        for (uint32_t i = 0; i < n && !bad; i++) {
            if ((b = rd()) < 0) { crc = ~crc; load_reply(3); return; }
            E[i] = (uint8_t)b;
        }
    }
    if (bad) { drain_idle(); words = 0; crc = ~crc; load_reply(2); return; }

    /* weight rows: row r of layer l -> address lbase[l] + r, lanes packed 4 per RAM word */
    for (uint32_t l = 0; l < nl; l++) {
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
    if (kind) lm_reset();
    LEDS = 1;
    load_reply(0);
}

static int need(uint32_t k) {
    if (!valid) { putb('e'); putb(1); return 0; }
    if (kind != k) { putb('e'); putb(2); return 0; }
    return 1;
}

static void cmd_infer(void) {
    if (!need(0)) return;
    for (uint32_t i = 0; i < ni[0]; i++) {
        int b = getb_t(TIMEOUT);
        if (b < 0) { putb('e'); putb(3); return; }
        ACT[i] = (uint32_t)b;
    }
    uint32_t t0 = CLOCKS;
    uint32_t y = run_net(0);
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
    if (!need(1)) return;
    if (bad || n > 64) { putb('e'); putb(4); return; }
    uint32_t total = 0, t0 = CLOCKS, chars = 0;
    for (int i = 0; i < n; i++) lm_push(ids[i]);
    total += CLOCKS - t0;
    reply('g');
    uint32_t nout = no[nl - 1];
    while (chars < 63) {
        t0 = CLOCKS;
        uint32_t best;
        if (nout <= LANES) {                                   /* one tile: the NPU kept the argmax */
            run_net(xs);
            best = NPU_AMAX & 0x7F;
        } else {                                               /* several tiles: scan the logits */
            uint32_t y = run_net(xs);
            int bv = -129; best = 0;
            for (uint32_t k = 0; k < nout; k++) {              /* argmax, first one on ties */
                int v = (int)(ACT[y + k] & 0xFF);
                if (v > 127) v -= 256;
                if (v > bv) { bv = v; best = k; }
            }
        }
        lm_push(best);
        total += CLOCKS - t0;
        putb(best); chars++;
        if (best == 0) break;                                  /* symbol 0 = newline */
    }
    putb(0xFF); putb(chars); put32(total); putb(chk);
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
            case 'R': if (need(1)) { lm_reset(); putb('r'); } break;
            default: break;                                    /* unknown byte: ignore, resync */
        }
        LEDS = valid;
    }
}
