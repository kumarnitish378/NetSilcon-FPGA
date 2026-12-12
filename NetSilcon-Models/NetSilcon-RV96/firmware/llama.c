/* =============================================================================
 * NetSilcon-RV96 firmware, part 2: a llama2.c transformer (kind 4, stream version 3).
 * Included by main.c. The bit-exact reference is NetSilcon-Llama/python/l2c_int8.py.
 *
 * Matrices (q|k|v, wo, w1|w3, w2, classifier) run on the 96 lanes, their weight rows copied
 * from the SDRAM tile by tile. Attention also runs on the lanes (firmware v3, reference
 * NetSilcon-Llama/python/l2c_lane.py): per head, the scores are tiles with the positions on the
 * lanes (inputs: the 8 q values, weights: the transposed K cache), the weighted sum of values is
 * two tiles with the positions as inputs (weights: the V cache, one burst per position, copied
 * with the copy engine's one-burst-per-row mode), the probabilities split into hi and lo bytes.
 * The softmax between them is table look-ups and adds. The rest is here, in 32-bit integers:
 * RMSNorm (integer square root), RoPE (Q14 tables), SiLU gate (table), residual adds.
 *
 * Stream version 3, after 'R' 'V' 3 4 n_layers:
 *   dim u8, hidden u16, heads u8, kv_heads u8, vocab u16, seq u16, RX u8, XN u8,
 *   E[7] u8 (qkv att wo w13 gate w2 cls), shift[4 * n_layers + 1] u8, SS u8, SV u8,
 *   silu int16[256], exp16 u16[256], off u8[1152], n_pq u16, pq u16[n_pq],
 *   SDRAM image: embedding int16 [vocab][dim] (residual scale 2^RX), RoPE [seq] x 32 bytes
 *   (cos, sin int16 pairs), weight rows (96 bytes) per layer q|k|v, wo, w1|w3, w2, then the
 *   classifier; tiles of 96 outputs, 2 zero bias rows + one row per input,
 *   CRC-32.
 * SDRAM after the image: transposed K cache, per layer, kv head and tile of 96 positions a
 * weight tile of 10 rows (2 zero bias rows + head_size 8 rows, row i = dim i of 96 positions,
 * 3 bursts per row); then the V cache, per layer 2 zero bursts + one burst per position.
 * Weight RAM during attention: V tile rows 0..pos+2, K tiles at row 300 + (g * 3 + t) * 10.
 * Act RAM during attention: q 0..63, scores 512.., hi 768.., lo 1024.., value tiles 1536 / 1600.
 *
 * 'T' n u8, ids u16[n], gen u8 -> 't' count u8, ids u16[count], clocks u32, chk
 * 'U' (same request): streams instead -> 'u', then each new id u16 as soon as it is generated,
 *   then 0xFFFF, count u8, clocks u32, chk (chk over everything after 'u')
 *   from position 0: feed the n prompt ids, then generate up to gen ids greedily
 *   (stop at id 1 = BOS or at seq). Clocks: the whole command after the last byte arrived.
 * ===========================================================================*/
#define L_MAXD   128
#define L_MAXH   8
#define L_SEQ    256
#define L_NOFF   1152
#define L_MAXPQ  640
#define KT_ROWS  10
#define KT_WB    260
#define RP_WB    260                 /* RoPE tile, before the K tiles of the same layer */
#define RP_ROWS  98
#define DG_WB    380                 /* SiLU gate: diagonal tile, zero except row 2 + i lane i */

static uint32_t l_dim, l_hid, l_heads, l_kvh, l_vocab, l_seq, l_rx, l_xn, l_hs, l_kvd, l_kvmul;
static int32_t  l_E[7];                    /* qkv att wo w13 gate w2 cls */
static uint32_t l_sh[4 * MAX_L + 1], l_ss, l_sv, l_npq;
static int16_t  l_silu[256];
static uint16_t l_e16[256], l_pq[L_MAXPQ];
static uint8_t  l_off[L_NOFF], l_df[L_SEQ];
static uint32_t b_rope, b_w, b_kt, b_v, b_rp, b_mat;  /* burst bases; b_mat: running pointer during a pass */
static int32_t  l_x[L_MAXD], l_q[L_MAXD], l_k[32], l_v[32], l_att[L_MAXD];
static int32_t  dbg[16], dbg2[8]; static uint32_t dbg_on;
static uint32_t prof[8], pt, prof_out = 0;
#define PROF(k) do { uint32_t _c = CLOCKS; prof[k] += _c - pt; pt = _c; } while (0)

static int32_t rshr(int32_t a, uint32_t s) { return s ? (a + (1 << (s - 1))) >> s : a; }
static int32_t clamp8(int32_t v) { return v < -128 ? -128 : v > 127 ? 127 : v; }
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

/* RMSNorm without gain (folded into the weights) -> int8 into ACT[0..dim) */
static void l_norm(void) {
    int32_t ms = 0;
    for (uint32_t i = 0; i < l_dim; i++) { int32_t s = l_x[i] >> 6; ms += s * s; }
    uint32_t r = isqrt((uint32_t)ms / l_dim);
    if (!r) r = 1;
    uint32_t den = r << 6, d7 = den << 7, half = den >> 1;
    for (uint32_t i = 0; i < l_dim; i++) {                   /* div_round, clamped to +-127: 7 quotient bits */
        int32_t x = l_x[i];
        uint32_t n = ((uint32_t)(x < 0 ? -x : x) << l_xn) + half, q = 127;
        if (n < d7) {
            q = 0;
            for (uint32_t b = 6, d = den << 6; ; b--, d >>= 1) {
                if (n >= d) { n -= d; q |= 1u << b; }
                if (!b) break;
            }
        }
        ACT[i] = (uint32_t)(x < 0 ? -(int32_t)q : (int32_t)q);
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


static void l_residual(int32_t e) {                          /* x += ACT[1024..] scaled to 2^RX */
    for (uint32_t i = 0; i < l_dim; i++) {
        int32_t o = act8(B_BUF + i);
        l_x[i] += e <= (int32_t)l_rx ? o << (l_rx - e) : rshr(o, e - l_rx);
    }
}

/* attention of layer l at position pos on the lanes; q in ACT[0..dim), k / v in l_k / l_v (after RoPE).
   Result: l_att[0..dim) int8. */
static void l_attention(uint32_t l, uint32_t pos) {
    uint32_t np1 = pos + 1, t = 0, lane = pos;
    while (lane >= LANES) { lane -= LANES; t++; }
    uint32_t lg0 = 0, vb = b_v;                              /* (l * kv_heads) and the V base by addition */
    for (uint32_t i = 0; i < l; i++) { lg0 += l_kvh; vb += l_seq + 2; }
    /* the new k: one byte in each of the 8 rows of its K tile, for every kv head (read-modify-write) */
    uint32_t kb0 = b_kt;
    for (uint32_t i = 0; i < lg0; i++) kb0 += 3 * KT_ROWS * 3;
    for (uint32_t g = 0, kb = kb0; g < l_kvh; g++, kb += 3 * KT_ROWS * 3) {
        uint32_t tb = kb;
        for (uint32_t i = 0; i < t; i++) tb += KT_ROWS * 3;
        uint32_t w = (lane & 31) >> 2, bs = (lane & 3) << 3, m = ~(0xFFu << bs);
        for (uint32_t i = 0; i < 8; i++) {
            uint32_t burst = tb + 6 + i * 3 + (lane >> 5);
            sd_read(burst);
            for (uint32_t k = 0; k < 8; k++) SD[k] = SD[k];   /* read buffer -> write buffer */
            SD[w] = (SD[w] & m) | ((uint32_t)(l_k[g * 8 + i] & 0xFF) << bs);
            SD_WR = burst; sd_wait();
        }
    }
    for (uint32_t w = 0; w < 8; w++)                         /* the new v: one burst */
        SD[w] = (uint32_t)(l_v[4 * w] & 0xFF) | (uint32_t)(l_v[4 * w + 1] & 0xFF) << 8 |
                (uint32_t)(l_v[4 * w + 2] & 0xFF) << 16 | (uint32_t)(l_v[4 * w + 3] & 0xFF) << 24;
    sd_wait(); SD_WR = vb + 2 + pos; sd_wait();
    /* K tiles 0..t of every kv head -> weight rows 300.., then the V tile (pos + 3 rows, one burst each) */
    for (uint32_t g = 0, kb = kb0, wb = KT_WB; g < l_kvh; g++, kb += 3 * KT_ROWS * 3, wb += 3 * KT_ROWS) {
        for (uint32_t i = 0, tb = kb, r = wb; i <= t; i++, tb += KT_ROWS * 3, r += KT_ROWS) {
            sd_wait(); SD_SRC = tb; SD_COPY = KT_ROWS << 16 | r;
        }
    }
    sd_wait(); SD_SRC = vb; SD_COPY = 1u << 26 | (np1 + 2) << 16;     /* runs during the score tiles */
    for (uint32_t h = 0, g = 0, hm = 0, xa = 0; h < l_heads; h++, xa += 8) {
        /* scores: tiles of 96 positions */
        for (uint32_t p0 = 0, r = KT_WB; p0 < np1; p0 += LANES, r += KT_ROWS) {
            uint32_t n = np1 - p0 > LANES ? LANES : np1 - p0, wb = r;
            for (uint32_t k = 0; k < g; k++) wb += 3 * KT_ROWS;
            while (NPU_GO & 1) ;
            NPU_WB = wb; NPU_NI = 8; NPU_XA = xa; NPU_YA = 512 + p0; NPU_NO = n; NPU_CTRL = l_ss;
            NPU_GO = 1;
        }
        while (NPU_GO & 1) ;
        /* softmax: max, sum of exp16, offset from the log of the sum, normalised p16 */
        int32_t mx = -128;
        for (uint32_t p = 0; p < np1; p++) { int32_t v = act8(512 + p); if (v > mx) mx = v; }
        uint32_t tot = 0;
        for (uint32_t p = 0; p < np1; p++) { uint32_t d = (uint32_t)(mx - act8(512 + p)); l_df[p] = (uint8_t)d; tot += l_e16[d]; }
        uint32_t b = 22;
        while (!(tot >> b)) b--;
        uint32_t off = l_off[(b - 14) << 7 | ((tot >> (b - 7)) & 127)], last = l_npq - 1;
        for (uint32_t p = 0; p < np1; p++) {
            uint32_t j = ((uint32_t)l_df[p] << 4) + off;
            uint32_t v = l_pq[j > last ? last : j];
            ACT[768 + p] = v >> 7; ACT[1024 + p] = v & 127;
        }
        /* weighted values: hi and lo tiles over the V cache (outputs 0 .. g * 8 + 7 used) */
        sd_wait();
        uint32_t no = g * 8 + 8;
        NPU_WB = 0; NPU_NI = np1; NPU_XA = 768; NPU_YA = 1536; NPU_NO = no; NPU_CTRL = l_sv;
        NPU_GO = 1;
        while (NPU_GO & 1) ;
        NPU_WB = 0; NPU_NI = np1; NPU_XA = 1024; NPU_YA = 1600; NPU_NO = no; NPU_CTRL = l_sv + 7;
        NPU_GO = 1;
        while (NPU_GO & 1) ;
        for (uint32_t i = 0; i < 8; i++)
            l_att[xa + i] = clamp8(act8(1536 + g * 8 + i) + act8(1600 + g * 8 + i));
        if (++hm == l_kvmul) { hm = 0; g++; }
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
    uint32_t rp = b_rp;
    for (uint32_t i = 0; i < pos; i++) rp += RP_ROWS * 3;
    b_mat = b_w; pt = CLOCKS;
    for (uint32_t l = 0; l < nl; l++) {
        /* --- attention */
        l_norm(); PROF(0);
        l_mat(l_dim, l_dim + 2 * l_kvd, l_sh[4 * l]); PROF(1);
        /* RoPE on the lanes: q|k (96 values) times this position's rotation tile -> ACT[0..95] */
        sd_wait(); SD_SRC = rp; SD_COPY = RP_ROWS << 16 | RP_WB; sd_wait();
        NPU_WB = RP_WB; NPU_NI = l_dim + l_kvd; NPU_XA = B_BUF; NPU_YA = 0; NPU_NO = l_dim + l_kvd; NPU_CTRL = 7;
        NPU_GO = 1;
        while (NPU_GO & 1) ;
        for (uint32_t i = 0; i < l_kvd; i++) { l_k[i] = act8(l_dim + i); l_v[i] = act8(B_BUF + l_dim + l_kvd + i); }
        PROF(2);
        l_attention(l, pos);
        for (uint32_t i = 0; i < l_dim; i++) ACT[i] = (uint32_t)l_att[i];
        PROF(3);
        if (dbg_on && l == 0) for (int i = 0; i < 8; i++) dbg[i] = l_att[i];
        l_mat(l_dim, l_dim, l_sh[4 * l + 1]); PROF(1);
        l_residual(l_E[2]); PROF(4);
        if (dbg_on && l == 0) for (int i = 0; i < 4; i++) dbg[8 + i] = l_x[i];
        /* --- feed forward */
        l_norm(); PROF(0);
        l_mat(l_dim, 2 * l_hid, l_sh[4 * l + 2]); PROF(1);
        uint32_t gs = (uint32_t)(2 * l_E[3] - l_E[4]);
        if (dbg_on && l == 0) { dbg2[0] = act8(B_BUF); dbg2[1] = act8(B_BUF + 1); dbg2[2] = act8(B_BUF + l_hid); dbg2[3] = act8(B_BUF + l_hid + 1); dbg2[4] = (int32_t)gs; }
        /* gate on the lanes: diagonal tile (row 2 + i, lane i) = silu(h1[i]), inputs h3 */
        for (uint32_t c0 = 0; c0 < l_hid; c0 += LANES) {
            uint32_t n = l_hid - c0 > LANES ? LANES : l_hid - c0;
            for (uint32_t i = 0; i < n; i++)
                WRAM[(i >> 2) * W_DEPTH + DG_WB + 2 + i] = ((uint32_t)l_silu[act8(B_BUF + c0 + i) + 128] & 0xFF) << ((i & 3) << 3);
            NPU_WB = DG_WB; NPU_NI = n; NPU_XA = B_BUF + l_hid + c0; NPU_YA = c0; NPU_NO = n; NPU_CTRL = gs;
            NPU_GO = 1;
            while (NPU_GO & 1) ;
        }
        if (dbg_on && l == 0) { dbg2[5] = act8(0); dbg2[6] = act8(1); }
        PROF(5);
        l_mat(l_hid, l_dim, l_sh[4 * l + 3]); PROF(1);
        if (dbg_on && l == 0) dbg2[7] = act8(B_BUF);
        l_residual(l_E[5]); PROF(4);
        if (dbg_on && l == 0) for (int i = 0; i < 4; i++) dbg[12 + i] = l_x[i];
    }
    PROF(4);
    l_norm(); PROF(0);
    l_mat(l_dim, l_vocab, l_sh[4 * nl]); PROF(1);
    int32_t best = act8(B_BUF); uint32_t bi = 0;
    for (uint32_t i = 1; i < l_vocab; i++) { int32_t v = act8(B_BUF + i); if (v > best) { best = v; bi = i; } }
    PROF(6);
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
    RD(1, l_ss); RD(1, l_sv);
    for (int i = 0; i < 256; i++) { RD(2, v); l_silu[i] = (int16_t)v; }
    for (int i = 0; i < 256; i++) { RD(2, v); l_e16[i] = (uint16_t)v; }
    for (int i = 0; i < L_NOFF; i++) { RD(1, v); l_off[i] = (uint8_t)v; }
    RD(2, l_npq);
    if (l_npq < 1 || l_npq > L_MAXPQ) { drain_idle(); crc = ~crc; load_reply(2); return; }
    for (uint32_t i = 0; i < l_npq; i++) { RD(2, v); l_pq[i] = (uint16_t)v; }
    l_hs = l_heads ? l_dim / l_heads : 1; l_kvd = l_kvh * l_hs; l_kvmul = l_kvh ? l_heads / l_kvh : 1;
    if (l_dim > L_MAXD || l_heads > L_MAXH || l_kvd != 32 || l_hs != 8 || l_seq > L_SEQ || 2 * l_hid > 1024 ||
        l_ss > 23 || l_sv > 16 || l_kvh > 4 || l_dim + l_kvd > 96 ||
        l_hid > 510 || l_vocab > 1024 || l_dim + 2 * l_kvd > 1024 || (l_dim & 15) || l_E[1] < l_E[0]) bad = 1;
    /* SDRAM image size in bursts */
    uint32_t rows = 0;
    uint32_t mats[4][2] = {{l_dim, l_dim + 2 * l_kvd}, {l_dim, l_dim}, {l_dim, 2 * l_hid}, {l_hid, l_dim}};
    for (uint32_t l = 0; l < nl; l++)
        for (int m = 0; m < 4; m++) for (uint32_t o = 0; o < mats[m][1]; o += LANES) rows += mats[m][0] + 2;
    for (uint32_t o = 0; o < l_vocab; o += LANES) rows += l_dim + 2;
    b_rope = l_vocab * l_dim * 2 / 32; b_w = b_rope + l_seq; b_kt = b_w + rows * 3;
    b_v = b_kt + nl * l_kvh * 3 * KT_ROWS * 3;
    b_rp = b_v + nl * (l_seq + 2);
    if (b_rp + l_seq * RP_ROWS * 3 > SD_BURSTS) bad = 1;
    for (int i = 0; i < 256; i++) if (l_silu[i] < -128 || l_silu[i] > 127) bad = 1;
    if (bad) { drain_idle(); crc = ~crc; load_reply(2); return; }
    uint32_t burst = 0, word = 0, sh = 0, wi = 0;
    for (uint32_t n = b_kt * 32; n; n--) {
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
    for (uint32_t w = 0; w < 8; w++) SD[w] = 0;              /* zero bias rows of the K and V tiles */
    for (uint32_t kb = b_kt; kb < b_v; kb += KT_ROWS * 3)
        for (uint32_t i = 0; i < 6; i++) { sd_wait(); SD_WR = kb + i; }
    for (uint32_t l = 0, vb = b_v; l < nl; l++, vb += l_seq + 2) { sd_wait(); SD_WR = vb; sd_wait(); SD_WR = vb + 1; }
    sd_wait();
    /* RoPE tiles, one per position: input 2m (a) -> lane 2m c, lane 2m+1 s; input 2m+1 (b) -> lane 2m -s,
       lane 2m+1 c; c, s = round(Q14 * 127 / 2^14) */
    uint32_t qk = l_dim + l_kvd;
    for (uint32_t p = 0, rb = b_rp; p < l_seq; p++) {
        int32_t c7[4], s7[4];
        sd_read(b_rope + p);
        for (uint32_t j = 0; j < 4; j++) {
            int32_t c = (int16_t)SD[j], sn = (int16_t)(SD[j] >> 16);
            c7[j] = ((c << 7) - c + 8192) >> 14; s7[j] = ((sn << 7) - sn + 8192) >> 14;
        }
        for (uint32_t w = 0; w < 8; w++) SD[w] = 0;
        sd_wait(); SD_WR = rb++; sd_wait(); SD_WR = rb++; sd_wait(); SD_WR = rb++;      /* bias rows */
        sd_wait(); SD_WR = rb++; sd_wait(); SD_WR = rb++; sd_wait(); SD_WR = rb++;
        for (uint32_t r = 0; r < 96; r++) {
            uint32_t m = r >> 1, lane = m << 1, j = m & 3, wd = (lane & 31) >> 2, bs = (lane & 3) << 3;
            int32_t lo = 0, hi = 0;
            if (r < qk) { if (r & 1) { lo = -s7[j]; hi = c7[j]; } else { lo = c7[j]; hi = s7[j]; } }
            for (uint32_t part = 0; part < 3; part++) {
                sd_wait();
                if (part == (lane >> 5)) SD[wd] = ((uint32_t)lo & 0xFF) << bs | ((uint32_t)hi & 0xFF) << (bs + 8);
                SD_WR = rb++;
                if (part == (lane >> 5)) { sd_wait(); SD[wd] = 0; }
            }
        }
    }
    sd_wait();
    for (uint32_t b = 0; b < 24; b++) for (uint32_t r = 0; r < 98; r++) WRAM[b * W_DEPTH + DG_WB + r] = 0;
    mcrc = crc; valid = 1; LEDS = 1;
    load_reply(0);
#undef RD
}

static void cmd_tokens(uint32_t stream) {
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
    if (stream) reply('u');
    for (uint32_t pos = 0; ; pos++) {
        uint32_t nxt = l_forward(ids[pos], pos);
        if (pos + 1 < n) continue;
        if (gen == 0 || nxt == 1) break;
        ids[n + count++] = nxt;
        if (stream) put16(nxt);                              /* each new id as soon as it is known */
        if (count == gen || pos + 1 == l_seq) break;
    }
    uint32_t clk = CLOCKS - t0;
    if (stream) { put16(0xFFFF); putb(count); put32(clk); putb(chk); return; }
    reply('t'); putb(count);
    for (uint32_t i = 0; i < count; i++) put16(ids[n + i]);
    put32(clk);
    if (prof_out) for (int i = 0; i < 8; i++) { put32(prof[i]); prof[i] = 0; }
    putb(chk);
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
        sd_wait(); SD_WR = b_v + 4000 + b; sd_wait();
        sd_read(b_v + 4000 + b);
        for (uint32_t w = 0; w < 8; w++) if (SD[w] != ((b << 16) ^ (w * 0x01010101u) ^ 0xA5A50000u)) e1++;
    }
    for (uint32_t b = 0; b < 64; b++) {
        sd_read(b_v + 4000 + b);
        for (uint32_t w = 0; w < 8; w++) if (SD[w] != ((b << 16) ^ (w * 0x01010101u) ^ 0xA5A50000u)) e2++;
    }
    put32(e1); put32(e2);
    for (int i = 0; i < 7; i++) put32((uint32_t)l_E[i]);
    for (int i = 0; i < 5; i++) put32(l_sh[i]);
    put32(l_hid); put32(l_dim); put32(l_kvd);
    for (int i = 0; i < 8; i++) put32((uint32_t)dbg2[i]);
    putb(chk);
}


