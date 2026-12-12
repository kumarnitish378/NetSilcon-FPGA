/* =============================================================================
 * NetSilcon-RV96 firmware, part 2: a llama2.c transformer (kind 4, stream version 3).
 * Included by main.c. The bit-exact reference is NetSilcon-Llama/python/l2c_int8.py.
 *
 * Matrices (q|k|v, wo, w1|w3, w2, classifier) run on the 96 lanes, their weight rows copied
 * from the SDRAM tile by tile. Everything else is here, in 32-bit integers:
 * RMSNorm (integer square root), RoPE (Q14 tables), attention over the KV cache in the SDRAM,
 * softmax (exp table), SiLU gate (table), residual adds.
 *
 * Stream version 3, after 'R' 'V' 3 4 n_layers:
 *   dim u8, hidden u16, heads u8, kv_heads u8, vocab u16, seq u16, RX u8, XN u8,
 *   E[7] u8 (qkv att wo w13 gate w2 cls), shift[4 * n_layers + 1] u8, F u32, dlim u32,
 *   silu int16[256], exp int16[256],
 *   SDRAM image: embedding int16 [vocab][dim] (residual scale 2^RX), RoPE [seq] x 32 bytes
 *   (cos, sin int16 pairs), weight rows (96 bytes) per layer q|k|v, wo, w1|w3, w2, then the
 *   classifier; tiles of 96 outputs, 2 zero bias rows + one row per input,
 *   CRC-32.
 * SDRAM after the image: KV cache, 2 bursts (k, v: kv_dim = 32 bytes each) per layer and position.
 *
 * 'T' n u8, ids u16[n], gen u8 -> 't' count u8, ids u16[count], clocks u32, chk
 *   from position 0: feed the n prompt ids, then generate up to gen ids greedily
 *   (stop at id 1 = BOS or at seq). Clocks: the whole command after the last byte arrived.
 * ===========================================================================*/
#define L_MAXD   128
#define L_MAXH   8
#define L_SEQ    256

static uint32_t l_dim, l_hid, l_heads, l_kvh, l_vocab, l_seq, l_rx, l_xn, l_hs, l_kvd, l_kvmul;
static int32_t  l_E[7];                    /* qkv att wo w13 gate w2 cls */
static uint32_t l_sh[4 * MAX_L + 1], l_F, l_dlim;
static int16_t  l_silu[256], l_exp[256];
static uint32_t b_rope, b_w, b_kv, b_mat;  /* burst bases; b_mat: running pointer during a pass */
static int32_t  l_x[L_MAXD], l_q[L_MAXD], l_k[32], l_v[32], l_att[L_MAXD];
static int32_t  l_s[L_MAXH][L_SEQ];        /* attention scores, then weights */
static int8_t   l_kv[32];
static int32_t  dbg[16], dbg2[8]; static uint32_t dbg_on;

static int32_t rshr(int32_t a, uint32_t s) { return s ? (a + (1 << (s - 1))) >> s : a; }
static int32_t clamp8(int32_t v) { return v < -128 ? -128 : v > 127 ? 127 : v; }
static int32_t div_round(int32_t num, int32_t den) {          /* den > 0, halves away from 0 */
    return num >= 0 ? (num + (den >> 1)) / den : -((-num + (den >> 1)) / den);
}
static uint32_t isqrt(uint32_t n) {
    uint32_t r = 0, b = 1u << 30;
    while (b > n) b >>= 2;
    while (b) {
        if (n >= r + b) { n -= r + b; r = (r >> 1) + b; } else r >>= 1;
        b >>= 2;
    }
    return r;
}
static void sd_read(uint32_t burst) { sd_wait(); SD_RD = burst; sd_wait(); }
static int8_t sd_byte(uint32_t i) { return (int8_t)(SD[i >> 2] >> ((i & 3) << 3)); }

/* RMSNorm without gain (folded into the weights) -> int8 into ACT[0..dim) */
static void l_norm(void) {
    int32_t ms = 0;
    for (uint32_t i = 0; i < l_dim; i++) { int32_t s = l_x[i] >> 6; ms += s * s; }
    uint32_t r = isqrt((uint32_t)ms / l_dim);
    if (!r) r = 1;
    int32_t den = (int32_t)(r << 6);
    for (uint32_t i = 0; i < l_dim; i++) {
        int32_t v = div_round(l_x[i] << l_xn, den);
        ACT[i] = (uint32_t)(v < -127 ? -127 : v > 127 ? 127 : v);
    }
}

/* one matrix on the lanes: n_in inputs at ACT[0], n_out outputs to ACT[1024..], weights from b_mat */
static void l_mat(uint32_t n_in, uint32_t n_out, uint32_t shift) {
    uint32_t rows = n_in + 2;
    for (uint32_t lane0 = 0; lane0 < n_out; lane0 += LANES) {
        uint32_t n = n_out - lane0 > LANES ? LANES : n_out - lane0;
        while (NPU_GO & 1) ;
        SD_SRC = b_mat; SD_COPY = rows << 16;
        b_mat += rows * 3;
        NPU_WB = 0; NPU_NI = n_in; NPU_XA = 0; NPU_YA = B_BUF + lane0; NPU_NO = n; NPU_CTRL = shift;
        sd_wait();
        NPU_GO = 1;
    }
    while (NPU_GO & 1) ;
}
static int32_t act8(uint32_t i) { return (int32_t)(int8_t)ACT[i]; }

static void l_rope(int32_t *v, uint32_t n) {                 /* cos / sin of this position in SD[] */
    for (uint32_t i = 0; i < n; i += 2) {
        uint32_t j = (i % l_hs) >> 1;
        uint32_t w = SD[j];
        int32_t c = (int16_t)w, s = (int16_t)(w >> 16), a = v[i], b = v[i + 1];
        v[i] = clamp8((a * c - b * s + 8192) >> 14);
        v[i + 1] = clamp8((a * s + b * c + 8192) >> 14);
    }
}

static void l_residual(int32_t e) {                          /* x += ACT[1024..] scaled to 2^RX */
    for (uint32_t i = 0; i < l_dim; i++) {
        int32_t o = act8(B_BUF + i);
        l_x[i] += e <= (int32_t)l_rx ? o << (l_rx - e) : rshr(o, e - l_rx);
    }
}

/* one token at position pos: returns the argmax of the logits */
static uint32_t l_forward(uint32_t tok, uint32_t pos) {
    uint32_t eb = tok * l_dim * 2;                           /* embedding byte offset */
    for (uint32_t i = 0; i < l_dim; i += 16) {
        sd_read((eb + i * 2) >> 5);
        for (uint32_t k = 0; k < 16; k += 2) {
            uint32_t w = SD[k >> 1];
            l_x[i + k] = (int16_t)w; l_x[i + k + 1] = (int16_t)(w >> 16);
        }
    }
    b_mat = b_w;
    int32_t eq = l_E[0];
    for (uint32_t l = 0; l < nl; l++) {
        /* --- attention */
        l_norm();
        l_mat(l_dim, l_dim + 2 * l_kvd, l_sh[4 * l]);
        for (uint32_t i = 0; i < l_dim; i++) l_q[i] = act8(B_BUF + i);
        for (uint32_t i = 0; i < l_kvd; i++) { l_k[i] = act8(B_BUF + l_dim + i); l_v[i] = act8(B_BUF + l_dim + l_kvd + i); }
        sd_read(b_rope + pos);
        l_rope(l_q, l_dim); l_rope(l_k, l_kvd);
        uint32_t kvb = b_kv + (l * l_seq + pos) * 2;
        for (uint32_t w = 0; w < 8; w++)
            SD[w] = (uint32_t)(l_k[4 * w] & 0xFF) | (uint32_t)(l_k[4 * w + 1] & 0xFF) << 8 |
                    (uint32_t)(l_k[4 * w + 2] & 0xFF) << 16 | (uint32_t)(l_k[4 * w + 3] & 0xFF) << 24;
        sd_wait(); SD_WR = kvb; sd_wait();
        for (uint32_t w = 0; w < 8; w++)
            SD[w] = (uint32_t)(l_v[4 * w] & 0xFF) | (uint32_t)(l_v[4 * w + 1] & 0xFF) << 8 |
                    (uint32_t)(l_v[4 * w + 2] & 0xFF) << 16 | (uint32_t)(l_v[4 * w + 3] & 0xFF) << 24;
        sd_wait(); SD_WR = kvb + 1; sd_wait();
        /* scores: one K burst per position serves all heads */
        for (uint32_t p = 0; p <= pos; p++) {
            sd_read(b_kv + (l * l_seq + p) * 2);
            for (uint32_t i = 0; i < l_kvd; i++) l_kv[i] = sd_byte(i);
            for (uint32_t h = 0; h < l_heads; h++) {
                const int32_t *q = l_q + h * l_hs; const int8_t *k = l_kv + (h / l_kvmul) * l_hs;
                int32_t s = 0;
                for (uint32_t i = 0; i < l_hs; i++) s += q[i] * k[i];
                l_s[h][p] = s;
            }
        }
        int32_t tot[L_MAXH];
        for (uint32_t h = 0; h < l_heads; h++) {
            int32_t mx = l_s[h][0];
            for (uint32_t p = 1; p <= pos; p++) if (l_s[h][p] > mx) mx = l_s[h][p];
            tot[h] = 0;
            for (uint32_t p = 0; p <= pos; p++) {
                int32_t diff = mx - l_s[h][p];
                int32_t d = diff >= (int32_t)l_dlim ? 255 : (int32_t)(((uint32_t)diff * l_F) >> 16);
                if (d > 255) d = 255;
                l_s[h][p] = l_exp[d]; tot[h] += l_exp[d];
            }
            for (uint32_t i = 0; i < l_hs; i++) l_att[h * l_hs + i] = 0;
        }
        for (uint32_t p = 0; p <= pos; p++) {                 /* weighted values: one V burst per position */
            sd_read(b_kv + (l * l_seq + p) * 2 + 1);
            for (uint32_t i = 0; i < l_kvd; i++) l_kv[i] = sd_byte(i);
            for (uint32_t h = 0; h < l_heads; h++) {
                const int8_t *v = l_kv + (h / l_kvmul) * l_hs; int32_t w = l_s[h][p];
                for (uint32_t i = 0; i < l_hs; i++) l_att[h * l_hs + i] += w * v[i];
            }
        }
        uint32_t ea = (uint32_t)(l_E[1] - eq);
        for (uint32_t h = 0; h < l_heads; h++) {
            int32_t den = tot[h] >> ea;
            for (uint32_t i = 0; i < l_hs; i++) ACT[h * l_hs + i] = (uint32_t)clamp8(div_round(l_att[h * l_hs + i], den));
        }
        if (dbg_on && l == 0) for (int i = 0; i < 4; i++) { dbg[i] = act8(i); dbg[4 + i] = l_kv[i]; }
        l_mat(l_dim, l_dim, l_sh[4 * l + 1]);
        l_residual(l_E[2]);
        if (dbg_on && l == 0) for (int i = 0; i < 4; i++) dbg[8 + i] = l_x[i];
        /* --- feed forward */
        l_norm();
        l_mat(l_dim, 2 * l_hid, l_sh[4 * l + 2]);
        uint32_t gs = (uint32_t)(2 * l_E[3] - l_E[4]);
        if (dbg_on && l == 0) { dbg2[0] = act8(B_BUF); dbg2[1] = act8(B_BUF + 1); dbg2[2] = act8(B_BUF + l_hid); dbg2[3] = act8(B_BUF + l_hid + 1); dbg2[4] = (int32_t)gs; }
        for (uint32_t i = 0; i < l_hid; i++) {
            int32_t g = l_silu[act8(B_BUF + i) + 128] * act8(B_BUF + l_hid + i);
            ACT[i] = (uint32_t)clamp8(rshr(g, gs));
        }
        if (dbg_on && l == 0) { dbg2[5] = act8(0); dbg2[6] = act8(1); }
        l_mat(l_hid, l_dim, l_sh[4 * l + 3]);
        if (dbg_on && l == 0) dbg2[7] = act8(B_BUF);
        l_residual(l_E[5]);
        if (dbg_on && l == 0) for (int i = 0; i < 4; i++) dbg[12 + i] = l_x[i];
    }
    l_norm();
    l_mat(l_dim, l_vocab, l_sh[4 * nl]);
    int32_t best = act8(B_BUF); uint32_t bi = 0;
    for (uint32_t i = 1; i < l_vocab; i++) { int32_t v = act8(B_BUF + i); if (v > best) { best = v; bi = i; } }
    return bi;
}

static int rd_n(uint32_t n, uint32_t *v) {                  /* little-endian n bytes */
    uint32_t r = 0;
    for (uint32_t i = 0; i < n; i++) { int b = rd(); if (b < 0) return -1; r |= (uint32_t)b << (i << 3); }
    *v = r; return 0;
}

static void load_llama(int layers) {
    uint32_t v, bad = layers < 1 || layers > MAX_L;
    kind = 4; nl = (uint32_t)layers; big = 1;
#define RD(n, dst) do { if (rd_n(n, &v)) { crc = ~crc; load_reply(3); return; } dst = v; } while (0)
    RD(1, l_dim); RD(2, l_hid); RD(1, l_heads); RD(1, l_kvh); RD(2, l_vocab); RD(2, l_seq);
    RD(1, l_rx); RD(1, l_xn);
    for (int i = 0; i < 7; i++) { RD(1, v); l_E[i] = (int32_t)(int8_t)v; }
    for (uint32_t i = 0; i < 4 * nl + 1 && i < 4 * MAX_L + 1; i++) RD(1, l_sh[i]);
    RD(4, l_F); RD(4, l_dlim);
    for (int i = 0; i < 256; i++) { RD(2, v); l_silu[i] = (int16_t)v; }
    for (int i = 0; i < 256; i++) { RD(2, v); l_exp[i] = (int16_t)v; }
    l_hs = l_heads ? l_dim / l_heads : 1; l_kvd = l_kvh * l_hs; l_kvmul = l_kvh ? l_heads / l_kvh : 1;
    if (l_dim > L_MAXD || l_heads > L_MAXH || l_kvd != 32 || l_seq > L_SEQ || 2 * l_hid > 1024 ||
        l_hid > 510 || l_vocab > 1024 || l_dim + 2 * l_kvd > 1024 || (l_dim & 15) || l_E[1] < l_E[0]) bad = 1;
    /* SDRAM image size in bursts */
    uint32_t rows = 0;
    uint32_t mats[4][2] = {{l_dim, l_dim + 2 * l_kvd}, {l_dim, l_dim}, {l_dim, 2 * l_hid}, {l_hid, l_dim}};
    for (uint32_t l = 0; l < nl; l++)
        for (int m = 0; m < 4; m++) for (uint32_t o = 0; o < mats[m][1]; o += LANES) rows += mats[m][0] + 2;
    for (uint32_t o = 0; o < l_vocab; o += LANES) rows += l_dim + 2;
    b_rope = l_vocab * l_dim * 2 / 32; b_w = b_rope + l_seq; b_kv = b_w + rows * 3;
    if (b_kv + nl * l_seq * 2 > SD_BURSTS) bad = 1;
    if (bad) { drain_idle(); crc = ~crc; load_reply(2); return; }
    uint32_t burst = 0, word = 0, sh = 0, wi = 0;
    for (uint32_t n = b_kv * 32; n; n--) {
        int b = rd();
        if (b < 0) { crc = ~crc; load_reply(3); return; }
        word |= (uint32_t)b << sh;
        if (sh == 24) {
            SD[wi] = word; word = 0; sh = 0;
            if (++wi == 8) { sd_wait(); SD_WR = burst++; wi = 0; }
        } else sh += 8;
    }
    sd_wait();
    words = (burst + 31) >> 5;                               /* KB */
    crc = ~crc;
    uint32_t got = 0;
    for (int i = 0; i < 4; i++) { int b = getb_t(TIMEOUT); if (b < 0) { load_reply(3); return; } got |= (uint32_t)b << (i << 3); }
    if (got != crc) { load_reply(1); return; }
    mcrc = crc; valid = 1; LEDS = 1;
    load_reply(0);
#undef RD
}

static void cmd_tokens(void) {
    int b; uint32_t n, gen;
    static uint32_t ids[L_SEQ + 1];
    if ((b = getb_t(TIMEOUT)) < 0) { putb('e'); putb(3); return; }
    n = (uint32_t)b;
    for (uint32_t i = 0; i < n; i++) {
        int lo = getb_t(TIMEOUT), hi = getb_t(TIMEOUT);
        if (lo < 0 || hi < 0) { putb('e'); putb(3); return; }
        ids[i] = (uint32_t)(lo | hi << 8);
    }
    if ((b = getb_t(TIMEOUT)) < 0) { putb('e'); putb(3); return; }
    gen = (uint32_t)b;
    if (!need(4)) return;
    if (n < 1 || n > l_seq) { putb('e'); putb(4); return; }
    for (uint32_t i = 0; i < n; i++) if (ids[i] >= l_vocab) { putb('e'); putb(4); return; }
    /* positions 0, 1, ...: feed ids[pos]; once the prompt is in, append the argmax unless it is
       BOS (1); stop after gen new ids or when the last position (seq - 1) has been computed */
    uint32_t t0 = CLOCKS, count = 0;
    for (uint32_t pos = 0; ; pos++) {
        uint32_t nxt = l_forward(ids[pos], pos);
        if (pos + 1 < n) continue;
        if (gen == 0 || nxt == 1) break;
        ids[n + count++] = nxt;
        if (count == gen || pos + 1 == l_seq) break;
    }
    uint32_t clk = CLOCKS - t0;
    reply('t'); putb(count);
    for (uint32_t i = 0; i < count; i++) put16(ids[n + i]);
    put32(clk); putb(chk);
}

/* 'Z' tok u16 -> 'z' + int32 values, chk: debug of one token at position 0 (board vs Python)
   mul/div self-test (3 values), x[0..3] after the embedding, ACT[0..3] after the norm,
   ACT[1024..1031] after q|k|v, the argmax */
static volatile int32_t z_a = 12345, z_b = -678, z_c = 1000003, z_d = 7;
static void cmd_debug(void) {
    int lo = getb_t(TIMEOUT), hi = getb_t(TIMEOUT);
    if (lo < 0 || hi < 0) { putb('e'); putb(3); return; }
    if (!need(4)) return;
    uint32_t tok = (uint32_t)(lo | hi << 8);
    reply('z');
    put32((uint32_t)(z_a * z_b)); put32((uint32_t)(z_c / z_d)); put32(isqrt(1000000u));
    uint32_t eb = tok * l_dim * 2;
    sd_read(eb >> 5);
    for (int k = 0; k < 2; k++) { uint32_t w = SD[k]; put32((uint32_t)(int32_t)(int16_t)w); put32((uint32_t)(int32_t)(int16_t)(w >> 16)); }
    for (uint32_t i = 0; i < l_dim; i += 16) {
        sd_read((eb + i * 2) >> 5);
        for (uint32_t k = 0; k < 16; k += 2) { uint32_t w = SD[k >> 1]; l_x[i + k] = (int16_t)w; l_x[i + k + 1] = (int16_t)(w >> 16); }
    }
    l_norm();
    for (int i = 0; i < 4; i++) put32((uint32_t)act8(i));
    b_mat = b_w;
    l_mat(l_dim, l_dim + 2 * l_kvd, l_sh[0]);
    for (int i = 0; i < 8; i++) put32((uint32_t)act8(B_BUF + i));
    dbg_on = 1; put32(l_forward(tok, 0)); dbg_on = 0;
    for (int i = 0; i < 16; i++) put32((uint32_t)dbg[i]);
    /* SDRAM write-then-read test in the KV region: 64 bursts, read right after each write,
       then all 64 again */
    uint32_t e1 = 0, e2 = 0;
    for (uint32_t b = 0; b < 64; b++) {
        for (uint32_t w = 0; w < 8; w++) SD[w] = (b << 16) ^ (w * 0x01010101u) ^ 0xA5A50000u;
        sd_wait(); SD_WR = b_kv + 1000 + b; sd_wait();
        sd_read(b_kv + 1000 + b);
        for (uint32_t w = 0; w < 8; w++) if (SD[w] != ((b << 16) ^ (w * 0x01010101u) ^ 0xA5A50000u)) e1++;
    }
    for (uint32_t b = 0; b < 64; b++) {
        sd_read(b_kv + 1000 + b);
        for (uint32_t w = 0; w < 8; w++) if (SD[w] != ((b << 16) ^ (w * 0x01010101u) ^ 0xA5A50000u)) e2++;
    }
    put32(e1); put32(e2);
    for (int i = 0; i < 7; i++) put32((uint32_t)l_E[i]);
    for (int i = 0; i < 5; i++) put32(l_sh[i]);
    put32(l_hid); put32(l_dim); put32(l_kvd);
    for (int i = 0; i < 8; i++) put32((uint32_t)dbg2[i]);
    putb(chk);
}


