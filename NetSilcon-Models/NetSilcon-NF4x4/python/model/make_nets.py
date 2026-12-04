"""
Build the NF4x4 test networks, check them, and write models/<name>/<name>.json.

  motor_fault, irrigation, rover : the trained NetSilcon-6x4 models (4-6-6-6-6-2), mapped onto
                                   the fabric; checked against their own 576 golden vectors
  deep8   : 4 -> 4 x 7 -> 4, 8 waves (the deepest the fabric allows)
  wide32  : 16 -> 32 -> 12 -> 4, a 32-input block (8 sources)
  skip    : 16 -> A(12) -> B(8); C(4) from [in, B]; D(4) from [A, B]  (skip connections, 2 heads)
  rnn     : H(8) from [in, prev:H] -> O(4): recurrent, state kept between inferences
  rnn3    : A from in, B from [A, prev:C], C from B: feedback from the output layer (3 waves)
Synthetic networks have random int8 weights; their shifts are calibrated so values do not
saturate. Every network fits the SAME fabric: only the uploaded image differs.
"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import nf44

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE))
M6 = os.path.join(ROOT, "..", "NetSilcon-6x4", "models")


def calibrate(net, X, steps=1):
    """choose each layer's shift (in wave order) so that 99 % of |acc| fits in 127 after the shift"""
    for L in net["layers"]: L["shift"] = 23
    for L in net["layers"]:
        f, pl = nf44.compile_net(net)
        best = 0
        for s in range(0, 24):
            L["shift"] = s
            f, pl = nf44.compile_net(net)
            st = None
            for _ in range(steps): Y, st = f.run(X, st)
            k = pl["blocks"][L["name"]]
            v = st[:, k].reshape(len(X), -1)[:, :L["n"]]
            if np.quantile(np.abs(v), 0.99) < 120: best = s; break
        L["shift"] = best
    return net


def rand_layer(rng, name, n, src, width, relu=True, wmax=60, bmax=2000):
    return dict(name=name, n=n, src=src, W=rng.integers(-wmax, wmax + 1, (n, width)),
                b=rng.integers(-bmax, bmax + 1, n), shift=8, relu=relu)


def synth(rng):
    X = rng.integers(0, 128, (2000, 16))
    nets = []
    L = [rand_layer(rng, "L1", 4, ["in"], 4)]
    for i in range(2, 8): L.append(rand_layer(rng, f"L{i}", 4, [f"L{i-1}"], 4))
    L.append(rand_layer(rng, "L8", 4, ["L7"], 4, relu=False))
    nets.append(dict(name="deep8", title="8 waves deep: 4 -> 4 x 7 -> 4", inputs=4, layers=L, outputs=["L8"]))
    nets.append(dict(name="wide32", title="16 -> 32 -> 12 -> 4 (a 32-input block)", inputs=16, layers=[
        rand_layer(rng, "H1", 32, ["in"], 16), rand_layer(rng, "H2", 12, ["H1"], 32, wmax=30),
        rand_layer(rng, "O", 4, ["H2"], 12, relu=False)], outputs=["O"]))
    nets.append(dict(name="skip", title="skip connections and 2 output heads", inputs=16, layers=[
        rand_layer(rng, "A", 12, ["in"], 16), rand_layer(rng, "B", 8, ["A"], 12),
        rand_layer(rng, "C", 4, ["in", "B"], 24, relu=False), rand_layer(rng, "D", 4, ["A", "B"], 20, relu=False)],
        outputs=["C", "D"]))
    nets.append(dict(name="rnn", title="recurrent: H(8) from [in, prev:H] -> O(4)", inputs=4, layers=[
        rand_layer(rng, "H", 8, ["in", "prev:H"], 12, wmax=40), rand_layer(rng, "O", 4, ["H"], 8, relu=False)],
        outputs=["O"], steps=6))
    nets.append(dict(name="rnn3", title="feedback from a later layer: A from in, B from [A, prev:C], C from B", inputs=4, layers=[
        rand_layer(rng, "A", 4, ["in"], 4), rand_layer(rng, "B", 8, ["A", "prev:C"], 8, wmax=40),
        rand_layer(rng, "C", 4, ["B"], 8, relu=False)], outputs=["C"], steps=6))
    for n in nets: calibrate(n, X, n.get("steps", 1))
    return nets


def to_json(net, f, pl, extra):
    return dict(format="netsilcon-nf4x4 model v1", name=net["name"], title=net.get("title", net["name"]),
                inputs=net["inputs"], blocks_used=int(f.en.sum()), waves=int(f.n_waves),
                placement={k: v for k, v in pl["blocks"].items()},
                image_hex=f.image().hex(), crc32=f"{f.crc32():08X}", **extra)


if __name__ == "__main__":
    rng = np.random.default_rng(44)
    out = []
    for name in ("motor_fault", "irrigation", "rover"):
        m = json.load(open(os.path.join(M6, name, f"{name}.json")))
        net = nf44.from_6x4(m); net["title"] = m["title"] + " (NetSilcon-6x4 model on the fabric)"
        f, pl = nf44.compile_net(net)
        T = np.array(m["tests"]); X = np.zeros((len(T), 16), int); X[:, :4] = T[:, :4]
        Y, _ = f.run(X)
        ok = (Y[:, :2] == T[:, 4:6]).all(1).sum()
        assert (Y[:, 2:] == 0).all()
        print(f"{name:12s} blocks {int(f.en.sum()):2d} waves {f.n_waves}  vs NetSilcon-6x4 golden vectors: {ok}/{len(T)}  CRC-32 {f.crc32():08X}")
        assert ok == len(T)
        vec = [[list(map(int, X[i])), list(map(int, Y[i]))] for i in range(len(T))]
        out.append((net, f, pl, dict(source=f"NetSilcon-6x4/models/{name}/{name}.json (crc16 {m['crc16']})", tests=vec)))
    for net in synth(rng):
        f, pl = nf44.compile_net(net)
        steps = net.get("steps", 1)
        Xs = rng.integers(0, 128, (200, 16)); Xs[:, net["inputs"]:] = 0
        if steps == 1:
            Y, _ = f.run(Xs)
            for i in range(0, 200, 37): assert list(Y[i]) == f.run_slow(Xs[i])[0]
            vec = [[list(map(int, Xs[i])), list(map(int, Y[i]))] for i in range(200)]
            extra = dict(tests=vec)
        else:                                       # one long sequence, state carried, no reset
            st = None; seq = []; sl = None
            for i in range(200):
                Y, st = f.run(Xs[i:i + 1], st)
                ys, sl = f.run_slow(Xs[i], sl)
                assert list(Y[0]) == ys
                seq.append([list(map(int, Xs[i])), list(map(int, Y[0]))])
            extra = dict(tests=seq, sequence=True)
        nz = np.mean([v != 0 for t in extra["tests"] for v in t[1]])
        print(f"{net['name']:12s} blocks {int(f.en.sum()):2d} waves {f.n_waves}  shifts {[L['shift'] for L in net['layers']]}  "
              f"nonzero outputs {nz*100:.0f} %  CRC-32 {f.crc32():08X}")
        out.append((net, f, pl, extra))
    for net, f, pl, extra in out:
        d = os.path.join(ROOT, "models", net["name"]); os.makedirs(d, exist_ok=True)
        json.dump(to_json(net, f, pl, extra), open(os.path.join(d, f"{net['name']}.json"), "w"))
    print("wrote", len(out), "model files")
