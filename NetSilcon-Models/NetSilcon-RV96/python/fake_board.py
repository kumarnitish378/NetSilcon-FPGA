"""A software stand-in for the board (same protocol, NPU emulated with rv96.Npu), used to test
rv96_host.py without hardware:   python fake_board.py   (runs 'all' against the fake port)"""
import struct, sys, zlib
import numpy as np
import rv96


class FakeSerial:
    def __init__(self, *a, **k):
        self.rx, self.buf, self.npu, self.m, self.valid = bytearray(), bytearray(), rv96.Npu(), None, 0
        self.crc, self.words, self.ctx = 0, 0, None

    def reset_input_buffer(self): self.rx.clear()

    def read(self, n):
        out = bytes(self.rx[:n]); del self.rx[:n]; return out

    def reply(self, code, body):
        self.rx += bytes([code]) + bytes(body) + bytes([sum(body) & 0xFF])

    def write(self, data):
        self.buf += data
        while self.buf and self.step():
            pass

    def step(self):
        b = self.buf
        c = chr(b[0])
        if c == "Q":
            body = [self.valid, self.m.kind if self.m else 0, len(self.m.W) if self.m else 0, 96] + \
                   list(struct.pack("<HIH", self.words, self.crc, 0)) + [2]
            del b[:1]; self.reply(ord("q"), body); return True
        if c == "L":
            # parse the stream with the Python model's own layout: find its length from the header
            nl = b[5]; ln = 5 + 6 * nl
            if len(b) < 1 + ln: return False
            hdr = b[1:1 + ln]; shapes = [struct.unpack("<HHBB", hdr[5 + 6 * l:11 + 6 * l]) for l in range(nl)]
            extra, v2 = 0, hdr[2] == 2
            if hdr[3] & 1:
                if len(b) < 1 + ln + 3: return False
                V, ctx, emb = b[1 + ln:4 + ln]; extra = 3 + V * emb
            if v2:
                skel = rv96.Model([np.zeros((no, ni), dtype=np.int64) for ni, no, _, _ in shapes],
                                  [np.zeros(no, dtype=np.int64) for ni, no, _, _ in shapes],
                                  [0] * nl, big=True)
                total = ln + extra + skel.sd_rows() * 96 + 4
            else:
                total = ln + extra + sum((ni + 2) * no for ni, no, _, _ in shapes) + 4
            if len(b) < 1 + total: return False
            s = bytes(b[1:1 + total]); del b[:1 + total]
            body, crc = s[:-4], struct.unpack("<I", s[-4:])[0]
            calc = zlib.crc32(body) & 0xFFFFFFFF
            words = (skel.sd_rows() * 3 + 31) >> 5 if v2 else sum((ni + 2) * ((no + 95) // 96) for ni, no, _, _ in shapes)
            self.valid = int(calc == crc); self.crc, self.words = calc, words
            if self.valid:
                self.m = self.decode2(body, shapes, hdr[3], skel) if v2 else self.decode(body, shapes, hdr[3])
                if self.m.kind & 1: self.ctx = [0] * self.m.ctx
            self.reply(ord("l"), [0 if self.valid else 1] + list(struct.pack("<IH", calc, words)))
            return True
        if c == "I":
            if not self.valid: del b[:1]; self.rx += b"e\x01"; return True
            n = self.m.shape[0]
            if len(b) < 1 + n: return False
            x = [v - 256 if v > 127 else v for v in b[1:1 + n]]; del b[:1 + n]
            if self.m.big:                       # the tile-by-tile emulator on the received SDRAM image
                y = rv96.Npu().run2(self.m, x, self.img)
                clk = 47 * self.m.sd_rows()
            else:
                y = self.m.forward(np.array(x))[0]; clk = 1622
            self.reply(ord("i"), [int(v) & 0xFF for v in y] + list(struct.pack("<I", clk)))
            return True
        if c == "G":
            if len(b) < 2 or len(b) < 2 + b[1]: return False
            ids = list(b[2:2 + b[1]]); del b[:2 + b[1]]
            out, self.ctx = self.m.generate(ids, self.ctx)
            body = out + [0xFF, len(out)] + list(struct.pack("<I", 2300 * len(out)))
            self.rx += b"g" + bytes(body) + bytes([sum(body) & 0xFF])
            return True
        if c == "R":
            del b[:1]
            if self.m is not None and self.m.kind & 1: self.ctx = [0] * self.m.ctx
            self.rx += b"r"; return True
        if c == "S":
            if len(b) < 5: return False
            n = struct.unpack("<I", bytes(b[1:5]))[0]; del b[:5]
            self.reply(ord("s"), list(struct.pack("<I", zlib.crc32(self.img.tobytes()[:n]) & 0xFFFFFFFF)))
            return True
        del b[:1]; return True

    def decode2(self, s, shapes, kind, skel):
        p = 5 + 6 * len(shapes); E = ctx = alpha = None
        if kind & 1:
            V, ctx, emb = s[p:p + 3]; p += 3
            E = np.frombuffer(s[p:p + V * emb], dtype=np.uint8).reshape(V, emb); p += V * emb
            alpha = rv96.std_models()[5][0].alphabet
        self.img = np.frombuffer(s[p:], dtype=np.uint8).reshape(-1, 96)
        W = [np.zeros_like(w) for w in skel.W]; B = [np.zeros_like(b) for b in skel.B]
        for (l, t, c, r0, ln, d, lane0, no, keep, nd) in skel.plan2()[0]:
            if c == 0:
                B[l][lane0:lane0 + no] = self.img[r0 + 1, :no].astype(np.int8).astype(np.int64) * 256 + self.img[r0, :no]
            W[l][lane0:lane0 + no, d:d + ln] = self.img[r0 + 2:r0 + 2 + ln, :no].astype(np.int8).astype(np.int64).T
        return rv96.Model(W, B, [sh for _, _, sh, _ in shapes], [rl for _, _, _, rl in shapes],
                          E=E, alphabet=alpha, ctx=ctx, big=True)

    def decode(self, s, shapes, kind):
        p = 5 + 6 * len(shapes); E = ctx = alpha = None
        if kind:
            V, ctx, emb = s[p:p + 3]; p += 3
            E = np.frombuffer(s[p:p + V * emb], dtype=np.uint8).reshape(V, emb); p += V * emb
            alpha = rv96.std_models()[5][0].alphabet
        W, B, S, R = [], [], [], []
        for ni, no, sh, rl in shapes:
            lo = np.frombuffer(s[p:p + no], dtype=np.uint8).astype(np.int64); p += no
            hi = np.frombuffer(s[p:p + no], dtype=np.int8).astype(np.int64); p += no
            w = np.frombuffer(s[p:p + ni * no], dtype=np.int8).astype(np.int64).reshape(ni, no).T; p += ni * no
            W.append(w); B.append(hi * 256 + lo); S.append(sh); R.append(rl)
        return rv96.Model(W, B, S, R, E=E, alphabet=alpha, ctx=ctx)


if __name__ == "__main__":
    import serial
    serial.Serial = FakeSerial
    import rv96_host
    sys.argv = ["rv96_host.py", "FAKE", sys.argv[1] if len(sys.argv) > 1 else "all", "--mazes", "1", "--nolog",
                "--vectors", "5"]
    rv96_host.main()
