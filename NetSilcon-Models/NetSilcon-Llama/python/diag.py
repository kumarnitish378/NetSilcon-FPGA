"""teacher-forced next-token agreement of the int8 model with float, on float-generated stories"""
import sys, itertools, numpy as np, l2c, l2c_int8 as Q
c, W = l2c.load_model('../models/stories260K.bin')
seqs = []
for t in (0, 261, 310, 333, 360, 399, 444, 470):
    p = [1] if t == 0 else [1, t]
    s, _ = l2c.generate(l2c.FloatModel(c, W), p, 128); seqs.append(s)
fl = []
for s in seqs:
    fm = l2c.FloatModel(c, W); fl.append([int(np.argmax(fm.forward(s[i], i))) for i in range(len(s) - 1)])

def agree(E, n=8):
    m = Q.Int8Model(c, W, E, seq_len=128); ok = tot = 0
    for s, f in zip(seqs[:n], fl[:n]):
        m.reset()
        for i in range(len(s) - 1):
            try: y = m.forward(s[i], i)
            except AssertionError: return -1
            ok += int(np.argmax(y)) == f[i]; tot += 1
    return ok / tot

E0 = Q.calibrate(c, W, [[1]] + [[1, t] for t in (403, 300, 350, 420, 290, 380)], 128)
print('base', E0, agree(E0))
best = (agree(E0), E0)
for rnd in range(2):                     # coordinate search on exponents
    for k in list(E0):
        for d in (-1, 1, 2):
            E = dict(best[1]); E[k] += d
            a = agree(E, 4)
            if a > agree(best[1], 4): best = (a, E); print(' better', k, d, E, a)
print('best', best[1], 'agreement (8 stories)', agree(best[1]))
