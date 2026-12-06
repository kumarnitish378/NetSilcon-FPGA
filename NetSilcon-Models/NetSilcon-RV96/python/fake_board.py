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
                   list(struct.pack("<HIH", self.words, self.crc, 0)) + [1]
            del b[:1]; self.reply(ord("q"), body); return True
        if c == "L":
            # parse the stream with the Python model's own layout: find its length from the header
            nl = b[5]; ln = 5 + 6 * nl
            if len(b) < 1 + ln: return False
            hdr = b[1:1 + ln]; shapes = [struct.unpack("<HHBB", hdr[5 + 6 * l:11 + 6 * l]) for l in range(nl)]
            extra = 0
            if hdr[3] == 1:
                if len(b) < 1 + ln + 3: return False
                V, ctx, emb = b[1 + ln:4 + ln]; extra = 3 + V * emb
            total = ln + extra + sum((ni + 2) * no for ni, no, _, _ in shapes) + 4
            if len(b) < 1 + total: return False
            s = bytes(b[1:1 + total]); del b[:1 + total]
            body, crc = s[:-4], struct.unpack("<I", s[-4:])[0]
            calc = zlib.crc32(body) & 0xFFFFFFFF
            words = sum((ni + 2) * ((no + 95) // 96) for ni, no, _, _ in shapes)
            self.valid = int(calc == crc); self.crc, self.words = calc, words
            if self.valid:
                self.m = self.decode(body, shapes, hdr[3])
                if self.m.kind: self.ctx = [0] * self.m.ctx
            self.reply(ord("l"), [0 if self.valid else 1] + list(struct.pack("<IH", calc, words)))
            return True
        if c == "I":
            if not self.valid: del b[:1]; self.rx += b"e\x01"; return True
            n = self.m.shape[0]
            if len(b) < 1 + n: return False
            x = [v - 256 if v > 127 else v for v in b[1:1 + n]]; del b[:1 + n]
            y = self.m.forward(np.array(x))[0]
            self.reply(ord("i"), [int(v) & 0xFF for v in y] + list(struct.pack("<I", 1622)))
            return True
        if c == "G":
            if len(b) < 2 or len(b) < 2 + b[1]: return False
            ids = list(b[2:2 + b[1]]); del b[:2 + b[1]]
            out, self.ctx = self.m.generate(ids, self.ctx)
            body = out + [0xFF, len(out)] + list(struct.pack("<I", 2300 * len(out)))
            self.rx += b"g" + bytes(body) + bytes([sum(body) & 0xFF])
            return True
        del b[:1]; return True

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
    sys.argv = ["rv96_host.py", "FAKE", "all", "--mazes", "1", "--nolog"]
    rv96_host.main()
