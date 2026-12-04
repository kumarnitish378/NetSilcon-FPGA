"""
Compile a trained equation into a PROGRAM for the loadable equation engine (fpga/engine/), and run
that program in a bit-exact instruction-level emulator.

The engine is fixed hardware: one shift-and-add operand unit per side, one multiplier, a comparator,
an accumulator, a value RAM and a program RAM. A new equation is a new program uploaded over the UART,
not a new bitstream. Every scale constant must be a sum of at most 2 signed powers of two (the
short-constant models, *_opnet_k2.json); the compiler refuses anything else.

Instruction, 96 bits:
    [95:93] op      0 ADD  1 MUL  2 MIN  3 MAX  -> value[dst] = clamp(op(u, v))
                    4 ACCSET acc = u      5 ACCADD acc += u
                    6 EMIT   out[dst] = clamp((acc*127 + 512) >>> 10, +-127)
                    7 END
    [92:85] dst     value address (node id) or output number
    [84:44] operand A, [43:3] operand B, 41 bits each:
            src[40:33] kind[32] sg1[31:30] p1[29:25] sg2[24:23] p2[22:18] C[17:0]
            kind 0: u = ((sg1*(x << p1) + sg2*(x << p2) + 2^13) >>> 14) + C,  x = value[src]
            kind 1: u = C (a constant)
            sg: 00 = 0, 01 = +1, 11 = -1
Values: inputs are written to addresses 0..15 (signed 8 bit), nodes at their id; node results are
clamped to +-4096 (F = 10 fractional bits). Bit-exact with opnet.Equation.forward_int.

    python3 engine_compile.py ../models/drive/drive_opnet_k2.json   # compile + check on all vectors
"""
import json
import os
import sys
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import opnet as O  # noqa: E402

OPS = {"add": 0, "mul": 1, "min": 2, "max": 3}
ACCSET, ACCADD, EMIT, END = 4, 5, 6, 7
F, G = O.F, O.G
LIM = int(O.CLAMP * 2 ** F)
U_BITS = 24          # operand width in the engine (signed)
C_BITS = 18
MAX_INSTR = 256      # per program slot


class CompileError(Exception):
    pass


def two_terms(S):
    """S -> [(sign, shift), ...] with at most 2 entries (non-adjacent form), or CompileError"""
    out, v, p = [], int(S), 0
    while v:
        if v & 1:
            d = 2 - (v & 3)
            out.append((d, p))
            v -= d
        v >>= 1
        p += 1
    if len(out) > 2:
        raise CompileError(f"constant {S} needs {len(out)} powers of two (engine takes 2): use a short-constant model")
    if any(p > 31 for _, p in out):
        raise CompileError(f"constant {S} needs a shift above 31")
    return out


def operand(src, kind, S, C):
    if not -(1 << (C_BITS - 1)) <= C < (1 << (C_BITS - 1)):
        raise CompileError(f"offset {C} does not fit {C_BITS} bits")
    if kind == "const":
        return dict(src=0, kind=1, t=[], C=int(C))
    return dict(src=int(src), kind=0, t=two_terms(S), C=int(C))


def _bound_check(prog, n_in):
    """worst case over ALL inputs: every operand must fit U_BITS, the accumulator 40 bits"""
    maxabs = {k: 127 for k in range(256)}
    for k in range(256):
        if k >= n_in:
            maxabs[k] = LIM

    def ub(o):
        if o["kind"]:
            return abs(o["C"])
        s = sum(1 << p for _, p in o["t"]) * maxabs[o["src"]]
        return ((s + (1 << (G - 1))) >> G) + abs(o["C"]) + 1
    acc = 0
    for i in prog:
        if i["op"] <= 3:
            for o in (i["a"], i["b"]):
                if ub(o) >= 1 << (U_BITS - 1):
                    raise CompileError(f"operand of node {i['dst']} can reach {ub(o)}, more than {U_BITS} bits")
        elif i["op"] == ACCSET:
            acc = ub(i["a"])
        elif i["op"] == ACCADD:
            acc += ub(i["a"])
            if acc * 127 >= 1 << 46:
                raise CompileError("accumulator too large")


def compile_eq(eq):
    """-> list of instruction dicts"""
    prog = []
    for nd, (ka, kb) in zip(eq.nodes, eq.ic):
        if nd["id"] > 255:
            raise CompileError("node id above 255")
        prog.append(dict(op=OPS[nd["op"]], dst=nd["id"], a=operand(nd["a"], *ka), b=operand(nd["b"], *kb)))
    for k, (o, (tk, C)) in enumerate(zip(eq.outs, eq.oc)):
        prog.append(dict(op=ACCSET, dst=0, a=operand(0, "const", 0, C), b=operand(0, "const", 0, 0)))
        for t, kt in zip(o["terms"], tk):
            prog.append(dict(op=ACCADD, dst=0, a=operand(t["src"], *kt), b=operand(0, "const", 0, 0)))
        prog.append(dict(op=EMIT, dst=k, a=operand(0, "const", 0, 0), b=operand(0, "const", 0, 0)))
    prog.append(dict(op=END, dst=0, a=operand(0, "const", 0, 0), b=operand(0, "const", 0, 0)))
    if len(prog) > MAX_INSTR:
        raise CompileError(f"{len(prog)} instructions, a slot holds {MAX_INSTR}")
    if eq.n_in > 16 or len(eq.outs) > 4:
        raise CompileError("the engine takes at most 16 inputs and 4 outputs")
    _bound_check(prog, eq.n_in)
    return prog


def _enc_operand(o):
    sg = lambda s: 1 if s > 0 else 3
    t = o["t"] + [(0, 0)] * (2 - len(o["t"]))
    s1 = sg(t[0][0]) if t[0][0] else 0
    s2 = sg(t[1][0]) if t[1][0] else 0
    return (o["src"] << 33) | (o["kind"] << 32) | (s1 << 30) | (t[0][1] << 25) | (s2 << 23) | (t[1][1] << 18) | (o["C"] & ((1 << C_BITS) - 1))


def encode(prog):
    """-> list of 96-bit integers"""
    return [(i["op"] << 93) | (i["dst"] << 85) | (_enc_operand(i["a"]) << 44) | (_enc_operand(i["b"]) << 3) for i in prog]


def to_bytes(words):
    """12 bytes per instruction, little-endian"""
    return b"".join(w.to_bytes(12, "little") for w in words)


def crc32(b):
    return zlib.crc32(b) & 0xFFFFFFFF


# ---------------------------------------------------------------- bit-exact emulator of the engine
def _sx(v, bits):
    v &= (1 << bits) - 1
    return v - (1 << bits) if v >> (bits - 1) else v


def decode(w):
    def opd(x):
        s1, s2 = (x >> 30) & 3, (x >> 23) & 3
        sg = {0: 0, 1: 1, 3: -1}
        return dict(src=(x >> 33) & 0xFF, kind=(x >> 32) & 1, t=[(sg[s1], (x >> 25) & 31), (sg[s2], (x >> 18) & 31)],
                    C=_sx(x, C_BITS))
    return dict(op=w >> 93, dst=(w >> 85) & 0xFF, a=opd((w >> 44) & ((1 << 41) - 1)), b=opd((w >> 3) & ((1 << 41) - 1)))


def emulate(words, q, stats=None):
    """run a program on one input vector (list of up to 16 ints). Returns the output list."""
    val = [0] * 256
    for i, x in enumerate(q):
        val[i] = int(x)
    out = [0] * 4
    acc = 0
    n = 0

    def u_of(o):
        if o["kind"]:
            return o["C"]
        x = val[o["src"]]
        s = sum(sg * (x << p) for sg, p in o["t"])
        u = ((s + (1 << (G - 1))) >> G) + o["C"]
        assert -(1 << (U_BITS - 1)) <= u < (1 << (U_BITS - 1)), "operand overflow"
        return u
    for w in words:
        i = decode(w)
        n += 1
        if i["op"] == END:
            break
        if i["op"] <= 3:
            u, v = u_of(i["a"]), u_of(i["b"])
            r = [u + v, (u * v + (1 << (F - 1))) >> F, min(u, v), max(u, v)][i["op"]]
            val[i["dst"]] = max(-LIM, min(LIM, r))
        elif i["op"] == ACCSET:
            acc = u_of(i["a"])
        elif i["op"] == ACCADD:
            acc += u_of(i["a"])
        elif i["op"] == EMIT:
            out[i["dst"]] = max(-127, min(127, (acc * 127 + (1 << (F - 1))) >> F))
    if stats is not None:
        stats["instructions"] = n
    return out


def check(path, n_random=20000):
    d = json.load(open(path))
    eq = O.Equation.from_json(d)
    words = encode(compile_eq(eq))
    X = np.array([t["x"] for t in d["test_vectors"]])
    lo = -127 if X.min() < 0 else 0
    X = np.vstack([X, np.random.default_rng(3).integers(lo, 128, (n_random, eq.n_in))])
    ref = eq.forward_int(X)
    st = {}
    bad = sum(emulate(words, x, st)[:len(eq.outs)] != list(r) for x, r in zip(X, ref))
    return words, bad, len(X), st["instructions"]


if __name__ == "__main__":
    for p in sys.argv[1:]:
        try:
            words, bad, n, ni = check(p)
            b = to_bytes(words)
            print(f"{os.path.basename(p)}: {len(words)} instructions ({len(b)} bytes, CRC-32 {crc32(b):08X}), "
                  f"emulator vs forward_int on {n} vectors: {bad} mismatches")
        except CompileError as e:
            print(f"{os.path.basename(p)}: refused: {e}")
