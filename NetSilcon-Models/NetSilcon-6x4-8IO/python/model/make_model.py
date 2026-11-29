"""Build a loadable model file for NetSilcon-6x4-8IO:  models/<name>/<name>.json

    python make_model.py motor_diag --builtin   train + quantize, write the model file AND the
                                                 built-in model of the bitstream (fpga/gen/)
    python make_model.py greenhouse             train + quantize, write the model file only

The .json holds weights (204 int8), biases (32 int16), shifts (5), the CRC-16 of the 273-byte
image the chip receives, input names/units/ranges, output labels, demo scenarios and 576 golden
test vectors computed with the bit-exact integer model (nn8.int_forward).
Every run also writes results/logs/train_<name>.log and .csv.
"""
import csv
import json
import os
import sys
import time

import numpy as np

import nn8
from apps import APPS, BUILTIN

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
GEN = os.path.join(ROOT, "fpga", "gen")
LOGS = os.path.join(ROOT, "results", "logs")
SEEDS = (42, 7, 123)


def hx(v, bits):
    return format(int(v) & ((1 << bits) - 1), f"0{bits // 4}x")


def pack(vals):
    """8 bytes -> one 64-bit hex word, value 0 in bits [7:0] (the order the RTL uses)."""
    return "".join(hx(v, 8) for v in reversed(list(vals)))


def build(name, builtin=False):
    app = APPS[name]
    kind = app["kind"]
    os.makedirs(LOGS, exist_ok=True)
    lines = []

    def log(s=""):
        print(s); lines.append(s)

    log(f"NetSilcon-6x4-8IO  {app['title']}  ({time.strftime('%Y-%m-%d %H:%M')})")
    ranges = [i["range"] for i in app["inputs"]]
    Xtr, Ytr = app["make"](30000, seed=1)
    Xva, Yva = app["make"](4000, seed=3)
    Xte, Yte = app["make"](4000, seed=2)
    xtr, xva, xte = (nn8.to_q(X, ranges) for X in (Xtr, Xva, Xte))

    # a 6-wide network depends on its random start: train 3, keep the best on validation data
    best = None
    for sd in SEEDS:
        log(f"--- training run, seed {sd}")
        Ws, bs = nn8.train(xtr / 127.0, Ytr, kind, epochs=300, seed=sd, log=log)
        v = nn8.score(nn8.forward(Ws, bs, xva / 127.0)[0][-1], Yva, kind)
        log(f"    validation score {v * 100:.2f}%")
        if best is None or v > best[0]:
            best = (v, sd, Ws, bs)
    _, seed, Ws, bs = best
    f_te = nn8.score(nn8.forward(Ws, bs, xte / 127.0)[0][-1], Yte, kind)

    Wq, bq, shifts = nn8.quantize(Ws, bs, xtr)
    out, peaks = nn8.int_forward(Wq, bq, shifts, xte, trace=True)
    i_te = nn8.score(out, Yte, kind)
    w_all = [int(v) for W in Wq for v in W.reshape(-1)]
    b_all = [int(v) for b in bq for v in b]
    img = nn8.image(w_all, b_all, shifts)
    crc = nn8.crc16(img)

    rows = []                         # per-output results for the csv
    if kind == "classifier":
        pred = nn8.chip_class(out)
        for c, lab in enumerate(app["outputs"]):
            m = Yte == c
            rows.append(dict(output=lab, samples=int(m.sum()), correct=int((pred[m] == c).sum()),
                             score=round(float((pred[m] == c).mean()), 4)))
        extra = ""
    else:
        on = (out > 0).astype(int)
        for c, lab in enumerate(app["outputs"]):
            rows.append(dict(output=lab, samples=len(Yte), correct=int((on[:, c] == Yte[:, c]).sum()),
                             score=round(float((on[:, c] == Yte[:, c]).mean()), 4)))
        all8 = float((on == Yte).all(1).mean())
        extra = f", all 8 outputs right on {all8 * 100:.2f}% of samples"

    log(f"Best seed {seed}.  Test set (4000 samples, never used in training):")
    log(f"  float model : {f_te * 100:.2f}%")
    log(f"  int8 chip   : {i_te * 100:.2f}%{extra}")
    for r in rows:
        log(f"    {r['output']:11s} {r['correct']:5d} / {r['samples']:5d}  {r['score'] * 100:6.2f}%")
    log(f"  shifts {shifts}   peak |acc| per layer {peaks} (limit {nn8.ACC_MAX})   CRC-16 {crc:04X}")

    rng = np.random.default_rng(7)
    vin = np.concatenate([xte[:512], [[0] * 8, [127] * 8], rng.integers(0, 128, (62, 8))])
    vout = nn8.int_forward(Wq, bq, shifts, vin)
    model = dict(
        format="netsilcon-6x4-8io model v1", name=name, title=app["title"], kind=kind,
        inputs=app["inputs"], outputs=app["outputs"],
        accuracy_int8=round(i_te, 4), accuracy_float=round(f_te, 4), train_seed=seed,
        weights=w_all, biases=b_all, shifts=[int(s) for s in shifts], crc16=f"{crc:04X}",
        demo=app["demo"], tests=[[int(v) for v in x] + [int(v) for v in y] for x, y in zip(vin, vout)],
    )
    os.makedirs(os.path.join(ROOT, "models", name), exist_ok=True)
    path = os.path.join(ROOT, "models", name, f"{name}.json")
    json.dump(model, open(path, "w"), indent=1)
    log(f"Saved models/{name}/{name}.json  ({len(img)}-byte image, {len(vin)} golden vectors)")

    if builtin:
        os.makedirs(GEN, exist_ok=True)
        open(os.path.join(GEN, "weights.mem"), "w").write("\n".join(hx(v, 8) for v in w_all) + "\n")
        open(os.path.join(GEN, "biases.mem"), "w").write("\n".join(hx(v, 16) for v in b_all) + "\n")
        with open(os.path.join(GEN, "netsilcon_params.vh"), "w") as fh:
            fh.write(f"// Generated by python/model/make_model.py ({name}) - requantization shifts\n")
            for l, s in enumerate(shifts):
                fh.write(f"localparam SHIFT{l + 1} = {s};\n")
            fh.write(f"localparam BUILTIN_CRC = 16'h{crc:04X};\n")
        open(os.path.join(GEN, "test_in.mem"), "w").write("\n".join(pack(x) for x in vin) + "\n")
        open(os.path.join(GEN, "test_out.mem"), "w").write("\n".join(pack(y) for y in vout) + "\n")
        open(os.path.join(GEN, "test_cls.mem"), "w").write("\n".join(f"{c:x}" for c in nn8.chip_class(vout)) + "\n")
        open(os.path.join(GEN, "num_vectors.vh"), "w").write(f"localparam NUM_VECTORS = {len(vin)};\n")
        open(os.path.join(GEN, "model_report.txt"), "w").write("\n".join(lines) + "\n")
        log(f"Built-in model written to fpga/gen/ (CRC {crc:04X})")

    open(os.path.join(LOGS, f"train_{name}.log"), "w").write("\n".join(lines) + "\n")
    with open(os.path.join(LOGS, f"train_{name}.csv"), "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=["output", "samples", "correct", "score"])
        w.writeheader(); w.writerows(rows)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if len(args) != 1 or args[0] not in APPS:
        sys.exit(f"usage: python make_model.py <{'|'.join(APPS)}> [--builtin]")
    build(args[0], builtin="--builtin" in sys.argv or args[0] == BUILTIN)
