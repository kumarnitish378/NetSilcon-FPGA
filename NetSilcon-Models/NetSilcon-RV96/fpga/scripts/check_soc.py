"""Compares soc_rx.txt (what the simulated system replied) with soc_expect.json."""
import json, os, sys, struct
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "python"))
import protocol as P
tb = os.path.join(HERE, "..", "tb")
exp = json.load(open(os.path.join(tb, "soc_expect.json")))
got, cur = [], []
for line in open(os.path.join(tb, "soc_rx.txt")):
    line = line.strip()
    if line == "#": got.append(cur); cur = []
    elif line: cur.append(int(line, 16))
bad, stats = 0, {}
for k, (name, tmpl) in enumerate(exp):
    g = got[k] if k < len(got) else []
    ok = P.check_reply(g, tmpl)
    if not ok:
        bad += 1
        if bad <= 8: print(f"MISMATCH {k} {name}: got {bytes(g).hex()} expected {tmpl}")
    elif g and g[0] in (ord("i"), ord("g")):
        key = name.split(":")[0]
        c = P.clocks_of(g)
        if g[0] == ord("g"): c = c / g[-6]          # per generated character
        stats.setdefault(key, []).append(c)
for key, v in stats.items():
    print(f"{key:14s} {len(v):3d} replies, clocks per {'character' if key == 'question' else 'inference'}:"
          f" min {min(v):.0f}, max {max(v):.0f}")
print(f"system: {len(exp)} commands, {len(exp) - bad} replies correct, {bad} wrong")
print("RESULT: PASS" if bad == 0 and len(got) >= len(exp) else "RESULT: FAIL")
