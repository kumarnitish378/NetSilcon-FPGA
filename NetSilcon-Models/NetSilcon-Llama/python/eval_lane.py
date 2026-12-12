import sys, numpy as np, l2c, l2c_int8 as Q, l2c_lane as LL, os
sys.path.insert(0,'.')
c, W = l2c.load_model('../models/stories260K.bin'); t = l2c.Tokenizer('../models/tok512.bin', c.vocab_size)
E = {'qkv': 3, 'att': 6, 'wo': 5, 'w13': 4, 'gate': 4, 'w2': 4, 'cls': 2}
fm = l2c.FloatModel(c, W)
prompts = ["Once upon a time", "Tom had a dog", "The sun was", "Lily and Ben", "One day, a big lion"]
seqs = []
for p in prompts:
    ids, _ = l2c.generate(fm, t.encode(p), 240)
    seqs.append(ids[:250])
def tf(model, isfloat=False):
    agree = tot = 0; mx = 0
    for s in seqs:
        model.reset()
        for pos in range(len(s) - 1):
            z = model.forward(s[pos], pos)
            if pos >= 4:
                agree += int(np.argmax(z)) == s[pos + 1]; tot += 1
    return agree / tot
import os
if not os.environ.get("NOOLD"): print("old int8", tf(Q.Int8Model(c, W, E, 256)))
print("lane+rope7", tf(LL.LaneRopeModel(c, W, E, 256, 6)))
for SS in [int(a) for a in sys.argv[1:]]:
    print("lane SS", SS, tf(LL.LaneModel(c, W, E, 256, SS)))
