"""Builds the full-system simulation: a command script for tb_soc.v (bytes to send, number of
reply bytes per command) and the expected replies (fpga/tb/soc_expect.json, checked by
check_soc.py). The firmware in the simulated RAM is the real one (firmware/build.sh).

Sequence: info (empty) -> bad header -> damaged upload (refused) -> run without model ->
rover (64x6 model) upload + golden vectors -> wide96 (all 96 lanes, tiling) upload + vectors ->
the example network of python/example_run_model.py ->
LM-0 language model upload + 3 questions answered on chip -> info (overruns must be 0).

"full" (second argument) adds the other four 64x6 models (maze, pump_health, synthetic, stress),
each uploaded and checked on N golden vectors, and asks LM-0 the 14 questions of the board test.
usage: make_soc_tb.py [N vectors per model] [full]"""
import json, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "python"))
import rv96, protocol as P

N_VEC = int(sys.argv[1]) if len(sys.argv) > 1 else 30
FULL = len(sys.argv) > 2 and sys.argv[2] == "full"
models = {m.name: (m, d) for m, d in rv96.std_models()}
segs = []          # (name, send bytes, template)


def add(name, send, tmpl):
    segs.append((name, bytes(send), tmpl))


LLAMA = len(sys.argv) > 2 and sys.argv[2] == "llama"
if LLAMA:      # only the llama2.c transformer (NetSilcon-Llama, needs models/stories260K.bin and tok512.bin)
    sys.path.insert(0, os.path.join(rv96.MODELS, "NetSilcon-Llama", "python"))
    import l2c_rv96 as LR
    lm_, tok_ = LR.stories260k(os.path.join(rv96.MODELS, "NetSilcon-Llama", "models"))
    st_ = LR.stream(lm_)
    add("info, empty", P.cmd_info(), P.info_template(0, 0, 0, 0, 0))
    add("upload stories260K", P.cmd_load(st_), P.load_template(0, LR.crc32(lm_), LR.sd_kb(lm_)))
    for prompt, gen in (("Once upon a time", 3), ("", N_VEC)):
        ids = tok_.encode(prompt) if prompt else [1]
        add(f"tokens: {prompt!r} + {gen}", P.cmd_tokens(ids, gen), P.tokens_template(LR.chip_generate(lm_, ids, gen)))
    ids = tok_.encode("Once upon a time")
    add("tokens streamed: 'Once upon a time' + 4", P.cmd_tokens_stream(ids, 4), P.tokens_stream_template(LR.chip_generate(lm_, ids, 4)))
    add("infer on a transformer", P.cmd_infer([0] * 4), P.error_template(2))
    if os.environ.get("LLAMA_DEBUG"):   # raw dump of the 'Z' debug command (template forces a printout)
        add("debug Z", b"Z\x01\x00", [0] * (1 + 4 * 61 + 1))
    segs_done = True
else:
    segs_done = False
if not LLAMA:
    add("info, empty", P.cmd_info(), P.info_template(0, 0, 0, 0, 0))
    add("bad header", P.cmd_load(b"RX\x01\x00\x01"), P.load_template(2, None, 0))
    tiny = P.tiny_model(); s = bytearray(tiny.stream()); s[12] ^= 0x40
    add("damaged upload", P.cmd_load(bytes(s)), P.load_template(1, None, tiny.plan()[1]))
    add("run without model", P.cmd_infer([0] * 4), P.error_template(1))

    rover, d = models["rover"]
    _, used = rover.plan()
    add("upload rover", P.cmd_load(rover.stream()), P.load_template(0, rover.crc32(), used))
    for v in d["test_vectors"][:N_VEC]:
        add("rover vector", P.cmd_infer(v["x"]), P.infer_template(v["y"]))
    add("generate on an MLP", P.cmd_generate([1]), P.error_template(2))
    if FULL:
        for name in ["maze", "pump_health", "synthetic", "stress"]:
            m, dm = models[name]
            add("upload " + name, P.cmd_load(m.stream()), P.load_template(0, m.crc32(), m.plan()[1]))
            for v in dm["test_vectors"][:N_VEC]:
                add(name + " vector", P.cmd_infer(v["x"]), P.infer_template(v["y"]))

    w96, _ = models["wide96"]
    _, used = w96.plan()
    add("upload wide96", P.cmd_load(w96.stream()), P.load_template(0, w96.crc32(), used))
    rng = np.random.default_rng(11)
    for x in rng.integers(-128, 128, (N_VEC, 24)):
        add("wide96 vector", P.cmd_infer(x), P.infer_template(w96.forward(x)[0]))

    # the network from python/example_run_model.py (8 -> 32 -> 4)
    rng_e = np.random.default_rng(0)
    W1, b1 = rng_e.integers(-60, 60, (32, 8)), rng_e.integers(-500, 500, 32)
    W2, b2 = rng_e.integers(-60, 60, (4, 32)), rng_e.integers(-500, 500, 4)
    ex = rv96.Model(W=[W1, W2], B=[b1, b2], S=[8, 8], name="example")
    add("upload example", P.cmd_load(ex.stream()), P.load_template(0, ex.crc32(), ex.plan()[1]))
    for x in [[10, -20, 30, 40, -50, 60, 70, -80]] + rng.integers(-128, 128, (N_VEC - 1, 8)).tolist():
        add("example vector", P.cmd_infer(x), P.infer_template(ex.forward(x)[0]))

    lm, ld = models["pump"]
    _, used = lm.plan()
    add("upload LM-0", P.cmd_load(lm.stream()), P.load_template(0, lm.crc32(), used))
    ctx = [0] * lm.ctx
    BOARD_QS = ["hello.", "is the pump running?", "what is the pressure?", "flow rate?", "how full is the tank?",
                "motor temp?", "start the pump.", "stop the pump.", "any faults?", "next run?",
                "what can you do?", "who are you?", "run time today?", "is the pump working?"]
    qs = [q + "\n" for q in BOARD_QS] if FULL else ["q: " + q + "\n" for q, _a in ld["qa"][:3]]
    for q in qs:
        ids = rv96.encode(lm, q)
        out, ctx = lm.generate(ids, ctx)
        add("question: " + q.strip(), P.cmd_generate(ids), P.generate_template(out))
    add("infer on an LM", P.cmd_infer([0] * 256), P.error_template(2))
    add("info, LM loaded", P.cmd_info(), P.info_template(1, 1, 4, used, lm.crc32(), 0))

    # ---- version 2: weights in the SDRAM, copied into the lanes tile by tile
    big = rv96.big_random([700, 200, 130, 10], 3)          # 168 k parameters, 248 KB, 1,000-input chunks
    add("upload big (SDRAM)", P.cmd_load(big.stream()), P.load_template(0, big.crc32(), P.sd_kb(big)))
    add("SDRAM read-back CRC", P.cmd_sdcrc(big.sd_rows() * 96), P.sdcrc_template(P.sd_image_crc(big)))
    rng_b = np.random.default_rng(12)
    for x in rng_b.integers(-128, 128, (max(3, N_VEC // 5), 700)):
        add("big vector", P.cmd_infer(x), P.infer_template(big.forward(x)[0]))
    add("info, big loaded", P.cmd_info(), P.info_template(1, 2, 3, P.sd_kb(big), big.crc32(), 0))
    lmb = rv96.as_big(lm)                                   # LM-0 from the SDRAM: same answers
    add("upload LM-0 (SDRAM)", P.cmd_load(lmb.stream()), P.load_template(0, lmb.crc32(), P.sd_kb(lmb)))
    ctx = [0] * lm.ctx
    for q in qs[:2]:
        ids = rv96.encode(lm, q)
        out, ctx = lm.generate(ids, ctx)
        add("question (SDRAM): " + q.strip(), P.cmd_generate(ids), P.generate_template(out))
    add("infer on an SDRAM LM", P.cmd_infer([0] * 256), P.error_template(2))



tb = os.path.join(HERE, "..", "tb")
tx = b"".join(s for _, s, _ in segs)
with open(os.path.join(tb, "soc_tx.mem"), "w") as f:
    f.writelines(f"{b:02x}\n" for b in tx)
with open(os.path.join(tb, "soc_seg.mem"), "w") as f:
    f.writelines(f"{len(s):06x}{len(t):06x}\n" for _, s, t in segs)
with open(os.path.join(tb, "soc_n.vh"), "w") as f:
    f.write(f"localparam N_SEG = {len(segs)};\nlocalparam N_TX = {len(tx)};\n"
            f"localparam N_RX = {sum(len(t) for _, _, t in segs)};\n")
json.dump([[n, t] for n, _, t in segs], open(os.path.join(tb, "soc_expect.json"), "w"))
print(f"{len(segs)} commands, {len(tx)} bytes to send, {sum(len(t) for _, _, t in segs)} reply bytes")
