/* Software multiply and divide for RV32I (the core has no M extension: the RV32IM build gave
   wrong results on the board). These are the routines clang calls; kept free of the operations
   they implement. Multiply loops over the bits of the smaller magnitude (8 for int8 values);
   divide starts at the highest set bit of the dividend. */
typedef unsigned int u32;
typedef int s32;
u32 __mulsi3(u32 a, u32 b) {
    u32 neg = 0;
    if ((s32)a < 0) { a = 0u - a; neg ^= 1; }
    if ((s32)b < 0) { b = 0u - b; neg ^= 1; }
    if (a < b) { u32 t = a; a = b; b = t; }
    u32 r = 0;
    while (b) { if (b & 1) r += a; a <<= 1; b >>= 1; }
    return neg ? 0u - r : r;      /* same low 32 bits as the unsigned product */
}
static u32 udivmod(u32 n, u32 d, u32 *rem) {
    u32 q = 0, r = 0;
    if (!d) { *rem = n; return 0xFFFFFFFFu; }
    if (n < d) { *rem = n; return 0; }
    int i = 31;
    while (!((n >> i) & 1)) i--;
    for (; i >= 0; i--) {
        r = (r << 1) | ((n >> i) & 1);
        if (r >= d) { r -= d; q |= 1u << i; }
    }
    *rem = r; return q;
}
u32 __udivsi3(u32 n, u32 d) { u32 r; return udivmod(n, d, &r); }
u32 __umodsi3(u32 n, u32 d) { u32 r; udivmod(n, d, &r); return r; }
s32 __divsi3(s32 n, s32 d) {
    u32 r, q = udivmod(n < 0 ? 0u - (u32)n : (u32)n, d < 0 ? 0u - (u32)d : (u32)d, &r);
    return (n < 0) != (d < 0) ? (s32)(0u - q) : (s32)q;
}
s32 __modsi3(s32 n, s32 d) {
    u32 r;
    udivmod(n < 0 ? 0u - (u32)n : (u32)n, d < 0 ? 0u - (u32)d : (u32)d, &r);
    return n < 0 ? (s32)(0u - r) : (s32)r;
}
