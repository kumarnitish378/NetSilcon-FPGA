"""Training scans for the rover operator network: exactly the 64x6 rover's data recipe
(random collision-free poses in random worlds, seeds 0..99999; the standard test worlds and the
unseen-test seeds 900000+ are never used) and its teacher (NetSilcon-64x6 rover64.teacher)."""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
R64 = os.path.join(HERE, "..", "..", "NetSilcon-64x6", "python")
sys.path.insert(0, os.path.join(R64, "model"))
sys.path.insert(0, os.path.join(R64, "rover_sim"))
import rover64 as r6  # noqa: E402
import train_rover as tr64  # noqa: E402

DATA = os.path.join(HERE, "data")


def poses(n_worlds=600, per_world=250, seed=64):
    path = os.path.join(DATA, f"poses_{n_worlds}x{per_world}.npy")
    if os.path.exists(path):
        return np.load(path)
    os.makedirs(DATA, exist_ok=True)
    D = tr64.random_poses(n_worlds, per_world, 0, np.random.default_rng(seed))
    np.save(path, D)
    return D


if __name__ == "__main__":
    import time
    t = time.time()
    D = poses()
    print(len(D), "scans", f"{time.time() - t:.0f} s")
