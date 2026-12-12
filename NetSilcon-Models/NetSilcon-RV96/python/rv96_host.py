"""NetSilcon-RV96 host tool: talks to the board over the USB serial port.

    python rv96_host.py COM7 info
    python rv96_host.py COM7 all          # the full board test (about 10 minutes)
    python rv96_host.py COM7 stream       # weights in the SDRAM: a 2.36 M parameter model (about 5 minutes)
    python rv96_host.py COM7 lm1          # NetSilcon-LM-1 (1.6 M parameters) answers questions on the chip
    python rv96_host.py COM7 llama        # stories260K (llama2.c transformer) writes stories on the chip

'all' does: info -> damaged upload (must be refused) -> the five NetSilcon-64x6 models, each
uploaded and checked on all its golden vectors -> the trained maze model drives the simulated
rover through unseen mazes (hardware in the loop) -> wide96 (all 96 lanes, tiled layers) on
2,000 random vectors -> the NetSilcon-LM-0 language model answers 14 questions on the chip ->
info (receive overruns must be 0). Every chip answer is compared with the Python int8 model.
Log: results/logs/<date_time>_board_<cmd>.log
"""
import argparse, datetime, os, struct, sys, time
import numpy as np
import rv96, protocol as P

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))


class Link:
    def __init__(self, port, log):
        import serial
        self.s = serial.Serial(port, 115200, timeout=0.1, write_timeout=30.0)  # set once (BL616); a 29 KB upload takes 2.5 s
        self.log = log
        time.sleep(0.2); self.s.reset_input_buffer()

    def read(self, n, secs=5.0):
        out, t0 = bytearray(), time.time()
        while len(out) < n and time.time() - t0 < secs:
            out += self.s.read(n - len(out))
        return list(out)

    def cmd(self, send, n, secs=5.0):
        for k in range(0, len(send), 4096):          # pieces: a 2.4 MB upload takes minutes
            self.s.write(send[k:k + 4096])
        return self.read(n, secs)

    def info(self):
        g = self.cmd(P.cmd_info(), 15)
        if len(g) != 15 or g[0] != ord("q") or g[-1] != sum(g[1:-1]) & 0xFF:
            raise IOError(f"bad info reply {bytes(g).hex()}")
        valid, kind, nl, lanes = g[1:5]
        words = struct.unpack("<H", bytes(g[5:7]))[0]; crc = struct.unpack("<I", bytes(g[7:11]))[0]
        over = struct.unpack("<H", bytes(g[11:13]))[0]
        return dict(valid=valid, kind=kind, layers=nl, lanes=lanes, words=words, crc=crc, overruns=over, version=g[13])

    def load(self, stream):
        t0 = time.time()
        g = self.cmd(P.cmd_load(stream), 9, secs=10 + len(stream) / 8000)
        dt = time.time() - t0
        if len(g) != 9 or g[0] != ord("l") or g[-1] != sum(g[1:-1]) & 0xFF:
            raise IOError(f"bad load reply {bytes(g).hex()}")
        return g[1], struct.unpack("<I", bytes(g[2:6]))[0], struct.unpack("<H", bytes(g[6:8]))[0], dt

    def infer(self, x, n_out):
        g = self.cmd(P.cmd_infer(x), n_out + 6)
        if len(g) == 2 and g[0] == ord("e"):
            return None, g[1]
        if len(g) != n_out + 6 or g[0] != ord("i") or g[-1] != sum(g[1:-1]) & 0xFF:
            raise IOError(f"bad infer reply {bytes(g).hex()}")
        return [v - 256 if v > 127 else v for v in g[1:1 + n_out]], P.clocks_of(g)

    def generate(self, ids):
        self.s.write(P.cmd_generate(ids))
        out, t0 = [], time.time()
        head = self.read(1)
        if head != [ord("g")]:
            raise IOError(f"bad generate reply {bytes(head + self.read(8, 0.5)).hex()}")
        while time.time() - t0 < 10:
            b = self.read(1)
            if not b: continue
            if b[0] == 0xFF: break
            out.append(b[0])
        tail = self.read(6)
        chk = (sum(out) + 0xFF + sum(tail[:5])) & 0xFF
        if len(tail) != 6 or tail[0] != len(out) or tail[5] != chk:
            raise IOError(f"bad generate tail {bytes(tail).hex()}")
        return out, struct.unpack("<I", bytes(tail[1:5]))[0]


class ChipDriver:
    """Maze driver that asks the board; every answer is also checked against Python."""
    def __init__(self, link, model):
        self.link, self.m, self.steps, self.mismatch, self.clocks = link, model, 0, 0, []

    def run(self, q):
        y, clk = self.link.infer(q, 16)
        ref = self.m.forward(np.array(q))[0].tolist()
        self.steps += 1; self.clocks.append(clk)
        if y != ref: self.mismatch += 1
        return y


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("port"); ap.add_argument("cmd", choices=["info", "all", "stream", "lm1", "llama"])
    ap.add_argument("--vectors", type=int, default=100, help="random vectors for the big model (stream)")
    ap.add_argument("--mazes", type=int, default=3, help="mazes per maze set in the HIL test")
    ap.add_argument("--prompt", action="append", help="llama: your own prompt (repeatable); default the 4 test prompts")
    ap.add_argument("--nolog", action="store_true", help="no log file (fake_board.py self-test)")
    a = ap.parse_args()
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    os.makedirs(os.path.join(ROOT, "results", "logs"), exist_ok=True)
    logf = open(os.devnull if a.nolog else os.path.join(ROOT, "results", "logs", f"{stamp}_board_{a.cmd}.log"), "w")
    def log(s=""):
        print(s, flush=True); logf.write(s + "\n"); logf.flush()
    import platform
    log(f"NetSilcon-RV96 host  {datetime.datetime.now().isoformat(timespec='seconds')}  Python "
        f"{platform.python_version()}  {platform.platform()}")
    log(f"command: {a.port} {a.cmd}")
    L = Link(a.port, log)
    i = L.info()
    log(f"info: lanes {i['lanes']}, firmware v{i['version']}, model valid {i['valid']}, kind {i['kind']}, "
        f"layers {i['layers']}, weight words {i['words']}, CRC-32 {i['crc']:08X}, receive overruns {i['overruns']}")
    if a.cmd == "info":
        return
    if a.cmd == "stream":
        stream_test(L, log, a.vectors)
        return
    if a.cmd == "lm1":
        lm1_test(L, log, a.vectors)
        return
    if a.cmd == "llama":
        llama_test(L, log, a.vectors, a.prompt)
        return
    fails = 0

    # ---- damaged upload must be refused
    t = P.tiny_model(); s = bytearray(t.stream()); s[12] ^= 0x40
    st, crc, words, _ = L.load(bytes(s))
    y, code = L.infer([0] * 4, 3)
    ok = st == 1 and y is None and code == 1
    fails += not ok
    log(f"damaged upload: status {st} (1 = CRC mismatch), inference refused with error {code}: {'OK' if ok else 'FAIL'}")

    models = {m.name: (m, d) for m, d in rv96.std_models()}
    # ---- the five NetSilcon-64x6 models, all golden vectors
    for name in ["rover", "maze", "pump_health", "synthetic", "stress"]:
        m, d = models[name]
        st, crc, words, dt = L.load(m.stream())
        ok = st == 0 and crc == m.crc32() and words == m.plan()[1]
        bad, clocks = 0, []
        for v in d["test_vectors"]:
            y, clk = L.infer(v["x"], 16)
            bad += y != v["y"]; clocks.append(clk)
        fails += (not ok) or bad
        log(f"{name:12s} (64x6 model) upload {len(m.stream())} B in {dt:.2f} s, status {st}, CRC-32 {crc:08X}, "
            f"{words} words | {len(d['test_vectors'])} golden vectors, {bad} mismatches | "
            f"{min(clocks)} clocks per inference = {min(clocks) / 27:.1f} us at 27 MHz")

    # ---- hardware in the loop: the board drives the maze rover
    sys.path.insert(0, os.path.join(rv96.MODELS, "NetSilcon-64x6", "python", "maze_sim"))
    sys.path.insert(0, os.path.join(rv96.MODELS, "NetSilcon-64x6", "python", "rover_sim"))
    from maze_sim import make_maze, run as maze_run, MazeNet
    from eval_maze import SETS
    m, d = models["maze"]
    L.load(m.stream())
    chip, ref = ChipDriver(L, m), MazeNet()
    same = solved = crash = n = 0
    for si in (0, 1):
        nx, ny, cell, secs = SETS[si]
        for s in range(a.mazes):
            segs = make_maze(nx, ny, cell, 1000 + s)[0]
            hw = maze_run(chip, segs, nx, ny, cell, secs, s)
            py = maze_run(ref, segs, nx, ny, cell, secs, s)
            n += 1; solved += hw["ok"]; crash += hw["crash"]
            same += hw["result"] == py["result"] and abs(hw["t"] - py["t"]) < 1e-9
            log(f"  maze {nx}x{ny} seed {1000 + s}: board {hw['result']:7s} {hw['t']:6.1f} s, "
                f"Python {py['result']:7s} {py['t']:6.1f} s")
    fails += chip.mismatch or same != n
    log(f"maze HIL: {n} unseen mazes, solved {solved}, crashes {crash}, identical to Python {same}/{n}, "
        f"{chip.steps} board decisions, {chip.mismatch} mismatches")

    # ---- wide96: every lane, tiled layers
    m, _ = models["wide96"]
    st, crc, words, dt = L.load(m.stream())
    rng = np.random.default_rng(2026)
    X = rng.integers(-128, 128, (2000, m.shape[0])); ref = m.forward(X)
    bad, clocks = 0, []
    for x, r in zip(X, ref):
        y, clk = L.infer(x, m.shape[-1]); bad += y != r.tolist(); clocks.append(clk)
    fails += st != 0 or bad
    log(f"wide96 {m.shape}: upload status {st}, CRC-32 {crc:08X}, {words} words | 2000 random vectors, "
        f"{bad} mismatches | {min(clocks)} clocks = {min(clocks) / 27:.1f} us per inference")

    # ---- NetSilcon-LM-0 language model, answers generated on the chip
    lm, ld = models["pump"]
    st, crc, words, dt = L.load(lm.stream())
    log(f"LM-0 language model: upload {len(lm.stream())} B in {dt:.2f} s, status {st}, CRC-32 {crc:08X}, {words} words")
    fails += st != 0
    tests = ["hello.", "is the pump running?", "what is the pressure?", "flow rate?", "how full is the tank?",
             "motor temp?", "start the pump.", "stop the pump.", "any faults?", "next run?",
             "what can you do?", "who are you?", "run time today?", "is the pump working?"]
    ctx = [0] * lm.ctx; same, chars, clk_sum = 0, 0, 0
    for q in tests:
        ids = rv96.encode(lm, q + "\n")
        exp, ctx = lm.generate(ids, ctx)
        t0 = time.time(); got, clk = L.generate(ids); dt = time.time() - t0
        same += got == exp; chars += len(got); clk_sum += clk
        log(f"  q: {q}\n     board : {rv96.decode(lm, got).strip()}\n     python: {rv96.decode(lm, exp).strip()}"
            f"   {'MATCH' if got == exp else 'DIFFERENT'}   {dt * 1000:.0f} ms")
    fails += same != len(tests)
    log(f"LM-0 on the chip: {same}/{len(tests)} answers identical to Python, {chars} characters, "
        f"{clk_sum / chars:.0f} clocks per character = {clk_sum / chars / 27:.0f} us at 27 MHz")

    i = L.info()
    fails += i["overruns"] != 0
    log(f"info: model valid {i['valid']}, kind {i['kind']}, CRC-32 {i['crc']:08X}, receive overruns {i['overruns']}")
    log(f"RESULT: {'PASS' if fails == 0 else 'FAIL'}")


def stream_test(L, log, n_vec):
    """Version 2: weights in the 8 MB SDRAM, copied into the lanes tile by tile."""
    fails = 0
    big = rv96.big_random([1024, 1024, 1024, 256], 4)
    stream = big.stream()
    log(f"big model {big.shape}: {big.n_params:,} parameters, {big.sd_rows()} SDRAM rows of 96 bytes "
        f"= {big.sd_rows() * 96 / 1048576:.2f} MB, stream {len(stream):,} B, shifts {big.S}")
    st, crc, kb, dt = L.load(stream)
    ok = st == 0 and crc == big.crc32() and kb == P.sd_kb(big)
    fails += not ok
    log(f"upload: status {st}, CRC-32 {crc:08X} (expected {big.crc32():08X}), SDRAM {kb} KB, "
        f"{dt:.1f} s = {len(stream) / dt / 1024:.1f} KB/s over the 115200 baud link: {'OK' if ok else 'FAIL'}")
    t0 = time.time()
    g = L.cmd(P.cmd_sdcrc(big.sd_rows() * 96), 6, secs=120)
    want = P.sd_image_crc(big)
    ok = len(g) == 6 and P.check_reply(g, P.sdcrc_template(want))
    fails += not ok
    log(f"SDRAM read-back by the CPU: CRC-32 {bytes(g[1:5][::-1]).hex().upper() if len(g) == 6 else '?'} "
        f"(expected {want:08X}) in {time.time() - t0:.1f} s: {'OK' if ok else 'FAIL'}")
    rng = np.random.default_rng(2027)
    X = rng.integers(-128, 128, (n_vec, 1024)); ref = big.forward(X)
    bad, clocks, t0 = 0, [], time.time()
    for x, r in zip(X, ref):
        y, clk = L.infer(x, 256)
        bad += y != r.tolist(); clocks.append(clk)
    fails += bad != 0
    sat = float(np.mean(np.abs(ref) >= 127))
    log(f"{n_vec} random vectors: {bad} mismatches against Python (outputs at the clamp: {sat:.1%}) | "
        f"{min(clocks):,} to {max(clocks):,} clocks = {min(clocks) / 27000:.1f} ms per inference at 27 MHz, "
        f"{big.n_params / (min(clocks) / 27e6) / 1e6:.1f} M weights/s, "
        f"{min(clocks) / big.sd_rows():.1f} clocks per weight row")
    i = L.info()
    log(f"info: firmware v{i['version']}, kind {i['kind']}, layers {i['layers']}, SDRAM {i['words']} KB, "
        f"CRC-32 {i['crc']:08X}, overruns {i['overruns']}")
    fails += i["overruns"] != 0 or i["kind"] != 2

    models = {m.name: (m, d) for m, d in rv96.std_models()}
    lm = rv96.as_big(models["pump"][0])
    st, crc, kb, dt = L.load(lm.stream())
    fails += st != 0
    log(f"LM-0 from the SDRAM: upload status {st}, CRC-32 {crc:08X}, {kb} KB")
    tests = ["hello.", "is the pump running?", "what is the pressure?", "flow rate?", "how full is the tank?",
             "motor temp?", "start the pump.", "stop the pump.", "any faults?", "next run?",
             "what can you do?", "who are you?", "run time today?", "is the pump working?"]
    ctx = [0] * lm.ctx; same, chars, clk_sum = 0, 0, 0
    for q in tests:
        ids = rv96.encode(lm, q + "\n")
        exp, ctx = lm.generate(ids, ctx)
        got, clk = L.generate(ids)
        same += got == exp; chars += len(got); clk_sum += clk
        log(f"  q: {q:24s} board: {rv96.decode(lm, got).strip():40s} {'MATCH' if got == exp else 'DIFFERENT'}")
    fails += same != len(tests)
    log(f"LM-0 from the SDRAM: {same}/{len(tests)} answers identical to Python, "
        f"{clk_sum / chars:,.0f} clocks per character = {clk_sum / chars / 27:.0f} us")
    log(f"RESULT: {'PASS' if fails == 0 else 'FAIL'}")


def lm1_test(L, log, n_per_kind):
    """NetSilcon-LM-1 from the SDRAM: the 14 demo questions, then graded questions (blank context per
    question, as LM-0's grader) answered by the chip; every answer is compared with the Python int8 model."""
    import re
    lm, d = rv96.lm1()
    sys.path.insert(0, os.path.join(rv96.MODELS, "NetSilcon-LM-0", "python", "data"))
    import json as _json, make_corpus as C
    fails = 0
    st, crc, kb, dt = L.load(lm.stream())
    ok = st == 0 and crc == lm.crc32()
    fails += not ok
    log(f"LM-1 {lm.shape}: {lm.n_params:,} weights+biases (+ {lm.E.size} embedding bytes), SDRAM {kb} KB, "
        f"upload {len(lm.stream()):,} B in {dt:.0f} s, status {st}, CRC-32 {crc:08X}: {'OK' if ok else 'FAIL'}")
    g = L.cmd(P.cmd_sdcrc(lm.sd_rows() * 96), 6, secs=120)
    ok = len(g) == 6 and P.check_reply(g, P.sdcrc_template(P.sd_image_crc(lm)))
    fails += not ok
    log(f"SDRAM read-back CRC: {'OK' if ok else 'FAIL'}")
    blank = [0] * lm.ctx

    def ask(q):
        L.cmd(b"R", 1)                                    # blank context, as the grader
        ids = rv96.encode(lm, "q: " + q + "\n")
        exp, _ = lm.generate(ids, blank)
        t0 = time.time(); got, clk = L.generate(ids); dt = time.time() - t0
        return got, exp, clk, dt

    demo = ["hello.", "is the pump running?", "what is the pressure?", "flow rate?", "how full is the tank?",
            "motor temp?", "start the pump.", "stop the pump.", "any faults?", "next run?",
            "what can you do?", "who are you?", "run time today?", "is the pump working?"]
    same = chars = clk_sum = 0
    for q in demo:
        got, exp, clk, dt = ask(q)
        same += got == exp; chars += len(got); clk_sum += clk
        log(f"  q: {q:24s} board: {rv96.decode(lm, got).strip():42s} {'MATCH' if got == exp else 'DIFFERENT'}  {dt:.2f} s")
    fails += same != len(demo)
    log(f"demo: {same}/{len(demo)} answers identical to Python, {clk_sum / chars:,.0f} clocks per character "
        f"= {clk_sum / chars / 27000:.1f} ms at 27 MHz")
    w = _json.load(open(os.path.join(rv96.MODELS, "NetSilcon-LM-0", "python", "data", "wordings.json")))
    for kind, cores in (("seen", w["seen"]), ("unseen", w["held_out"])):
        qs = C.graded_questions(cores, n_per_kind, 50)
        right = same = 0
        for topic, q in qs:
            got, exp, clk, dt = ask(q)
            same += got == exp
            right += re.match(C.ANSWER_PATTERNS[topic], rv96.decode(lm, got).rstrip("\n")) is not None
        fails += same != len(qs)
        log(f"graded {kind:6s} wordings: {len(qs)} questions, board answers identical to Python {same}/{len(qs)}, "
            f"correct for the topic {right}/{len(qs)}")
    log(f"RESULT: {'PASS' if fails == 0 else 'FAIL'}  (PASS = the chip computes exactly the Python model; "
        f"'correct' measures the model, not the chip)")


def llama_test(L, log, gen, prompts=None):
    """stories260K on the chip: every generated token must equal the Python int8 reference."""
    sys.path.insert(0, os.path.join(rv96.MODELS, "NetSilcon-Llama", "python"))
    import l2c_rv96 as LR
    m, tok = LR.stories260k(os.path.join(rv96.MODELS, "NetSilcon-Llama", "models"))
    fails = 0
    i0 = L.info()
    if i0["valid"] and i0["kind"] == 4 and i0["crc"] == LR.crc32(m):
        log(f"stories260K already on the board (CRC-32 {i0['crc']:08X}), upload skipped")
    else:
        st = LR.stream(m)
        s_, crc, kb, dt = L.load(st)
        ok = s_ == 0 and crc == LR.crc32(m)
        fails += not ok
        log(f"stories260K (llama2.c, dim {m.c.dim}, {m.c.n_layers} layers, {m.c.n_heads} heads, vocab {m.c.vocab_size}): "
            f"stream {len(st):,} B uploaded in {dt:.0f} s, status {s_}, CRC-32 {crc:08X}, SDRAM {kb} KB: {'OK' if ok else 'FAIL'}")
    same_all = 0; tot_tok = 0; tot_clk = 0
    prompts = prompts or ["Once upon a time", "Tom had a dog", "The sun was", "Lily and Ben"]
    for prompt in prompts:
        ids = tok.encode(prompt)
        gen = min(gen, 255 - len(ids))
        exp = LR.chip_generate(m, ids, gen)
        t0 = time.time()
        g = L.cmd(P.cmd_tokens(ids, gen), 2 + 2 * len(exp) + 5, secs=60 + gen * 4.0)
        dt = time.time() - t0
        ok = P.check_reply(g, P.tokens_template(exp))
        got = [g[2 + 2 * i] | g[3 + 2 * i] << 8 for i in range(g[1])] if len(g) > 2 and g[0] == ord("t") else []
        clk = int.from_bytes(bytes(g[2 + 2 * len(got):6 + 2 * len(got)]), "little") if got else 0
        clk += max(0, int((dt * 27e6 - clk) // 2**32)) * 2**32   # the 32-bit counter wraps after 159 s
        same = next((i for i, (x, y) in enumerate(zip(got, exp)) if x != y), min(len(got), len(exp)))
        fails += not ok; same_all += ok; tot_tok += len(ids) + len(got); tot_clk += clk
        text = b"".join(tok.decode(([ids[-1]] + got)[i], t) for i, t in enumerate(got)).decode("utf-8", "replace")
        log(f"prompt {prompt!r}: {len(got)} tokens, identical to Python for {same}/{len(exp)} "
            f"{'MATCH' if ok else 'DIFFERENT'} | {clk:,} clocks = {clk / 27e6:.2f} s, "
            f"{(len(ids) + len(got)) / max(clk / 27e6, 1e-9):.1f} tokens/s ({dt:.1f} s with the serial link)")
        log("   " + (prompt + text).replace("\n", " / "))
    log(f"{same_all}/{len(prompts)} stories identical to Python, average {tot_tok / max(tot_clk / 27e6, 1e-9):.1f} tokens/s "
        f"(prompt + generated, {tot_clk / max(tot_tok, 1):,.0f} clocks per token)")
    i = L.info()
    fails += i["overruns"] != 0
    log(f"info: firmware v{i['version']}, kind {i['kind']}, layers {i['layers']}, overruns {i['overruns']}")
    log(f"RESULT: {'PASS' if fails == 0 else 'FAIL'}")


if __name__ == "__main__":
    main()
