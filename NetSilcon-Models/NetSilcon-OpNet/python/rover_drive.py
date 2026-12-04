"""
Waypoint driving for an Ackermann rover (a car-like UGV, about NRx-1 size): simulator, an
ArduPilot-Rover-style expert (L1 steering + speed PI with throttle feed-forward), mission runner.

The controller to learn maps 6 inputs to 2 outputs, every 50 ms (20 Hz):
    inputs  e      cross-track error to the current leg, m        (+ = rover is left of the line), /4
            psi    heading error to the leg direction, rad        (+ = rover points left of it),   /pi
            v      ground speed, m/s                                                               /8
            vdes   speed target, m/s                                                               /8
            verr_i integral of (vdes - v), m (clamped +-4)                                         /4
            slope  sin(road pitch), from the IMU                                                   /0.2
    outputs steer  -1..+1 (+ = turn left), front-wheel angle = steer x 30 deg
            thr    -1..+1 throttle (negative = brake)
Every input is clipped to -1..+1 and sent to the chip as an 8-bit code q = round(x * 127).

Vehicle (randomised per drive): wheelbase 0.8 m, max steer 30 deg, steering actuator 60 deg/s,
mass 100..300 kg (rover + payload), drive force 600 N at full throttle, braking 900 N,
rolling resistance 0.03, drag 0.5 * 1.2 * 0.8 * v^2, slopes up to +-8 %. Max speed ~8 m/s.
"""
import math

import numpy as np

DT = 0.05
WB = 0.8
MAX_STEER = math.radians(30)
STEER_RATE = math.radians(60)
F_DRIVE, F_BRAKE = 600.0, 900.0
CRR, CDA = 0.03, 0.5 * 1.2 * 0.8
G0 = 9.81
IN_NAMES = ["e", "psi", "v", "vdes", "verr_i", "slope"]
IN_SCALE = np.array([4.0, math.pi, 8.0, 8.0, 4.0, 0.2])
OUT_NAMES = ["steer", "thr"]


def wrap(a):
    return (a + math.pi) % (2 * math.pi) - math.pi


class Rover:
    def __init__(self, rng, mass=None, x=0.0, y=0.0, th=0.0):
        self.m = mass if mass is not None else rng.uniform(100, 300)
        self.x, self.y, self.th, self.v, self.delta = x, y, th, 0.0, 0.0

    def step(self, steer, thr, slope):
        d_cmd = float(np.clip(steer, -1, 1)) * MAX_STEER
        self.delta += float(np.clip(d_cmd - self.delta, -STEER_RATE * DT, STEER_RATE * DT))
        thr = float(np.clip(thr, -1, 1))
        f = thr * F_DRIVE if thr >= 0 else thr * F_BRAKE * (1 if self.v > 0.05 else 0)
        f -= self.m * G0 * slope
        f -= np.sign(self.v) * (CRR * self.m * G0 + CDA * self.v * self.v) if abs(self.v) > 0.01 else 0
        self.v = max(0.0, self.v + f / self.m * DT)        # no reversing in this task
        self.x += self.v * math.cos(self.th) * DT
        self.y += self.v * math.sin(self.th) * DT
        self.th = wrap(self.th + self.v / WB * math.tan(self.delta) * DT)


def leg_errors(x, y, th, a, b):
    """cross-track error (+ = left of a->b), heading error (+ = pointing left), progress 0..1"""
    dx, dy = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    rx, ry = x - a[0], y - a[1]
    e = ux * ry - uy * rx
    s = (ux * rx + uy * ry) / L
    psi = wrap(th - math.atan2(dy, dx))
    return e, psi, s


class Expert:
    """ArduPilot Rover style: L1 navigation -> lateral acceleration -> steering angle; speed PI
    with throttle feed-forward. The expert reads the same measured inputs as the network."""
    L1_PERIOD, L1_DAMP = 6.0, 0.75
    KP_V, KI_V, FF = 0.25, 0.08, 0.075

    def act(self, inp):
        e, psi, v, vdes, verr_i, slope = inp
        v_ = max(v, 0.5)
        L1 = max(1.0, (1 / math.pi) * self.L1_DAMP * self.L1_PERIOD * v_)
        # angle from the heading to the L1 point on the line
        eta = -psi - math.asin(float(np.clip(e / L1, -1, 1)))
        lat = 2 * v_ * v_ * math.sin(eta) / L1
        steer = math.atan(lat * WB / (v_ * v_)) / MAX_STEER
        thr = self.FF * vdes + self.KP_V * (vdes - v) + self.KI_V * verr_i + 3.0 * slope
        return np.clip([steer, thr], -1, 1)


def mission(rng, kind="random"):
    """Waypoints and the speed per leg."""
    if kind == "square":
        pts = [(0, 0), (30, 0), (30, 30), (0, 30), (0, 0)]
        speeds = [4.0] * 4
    elif kind == "zigzag":
        pts = [(0, 0), (20, 8), (40, -8), (60, 8), (80, -8), (100, 0)]
        speeds = [5.0] * 5
    else:
        pts = [(0.0, 0.0)]
        ang = 0.0
        for _ in range(rng.integers(4, 8)):
            ang += rng.uniform(-math.radians(110), math.radians(110))
            d = rng.uniform(12, 40)
            pts.append((pts[-1][0] + d * math.cos(ang), pts[-1][1] + d * math.sin(ang)))
        speeds = list(rng.uniform(1.5, 7.0, len(pts) - 1))
    return pts, speeds


def run(policy, rng, kind="random", mass=None, noise=0.0, slope_amp=None, collect=None, max_t=None, record=False):
    """policy(inputs 6) -> (steer, thr). Returns metrics. collect: list to append measured inputs."""
    pts, speeds = mission(rng, kind)
    r = Rover(rng, mass, *pts[0], th=math.atan2(pts[1][1] - pts[0][1], pts[1][0] - pts[0][0]) + rng.normal(0, 0.15))
    sa = rng.uniform(-0.08, 0.08) if slope_amp is None else slope_amp
    sph, sper = rng.uniform(0, 6.3), rng.uniform(20, 60)
    leg, t, verr_i = 0, 0.0, 0.0
    max_t = max_t or sum(math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) / speeds[i]
                         for i in range(len(speeds))) * 2.5 + 20
    ct, sp, path = [], [], []
    while t < max_t and leg < len(speeds):
        a, b = pts[leg], pts[leg + 1]
        e, psi, s = leg_errors(r.x, r.y, r.th, a, b)
        if s >= 1.0 or math.hypot(b[0] - r.x, b[1] - r.y) < 1.5:
            leg += 1
            continue
        slope = sa * math.sin(sph + 2 * math.pi * r.x / sper)
        vdes = speeds[leg]
        # slow down before a sharp turn (as the ArduPilot Rover speed scheduler does)
        if leg + 1 < len(speeds):
            c = pts[leg + 2]
            turn = abs(wrap(math.atan2(c[1] - b[1], c[0] - b[0]) - math.atan2(b[1] - a[1], b[0] - a[0])))
            dist = math.hypot(b[0] - r.x, b[1] - r.y)
            vdes = min(vdes, max(1.5, speeds[leg] * (1 - 0.6 * turn / math.pi) + 0.25 * dist))
        meas = np.array([e, psi, r.v, vdes, verr_i, slope]) + (rng.normal(0, noise, 6) * IN_SCALE * [0.02, 0.01, 0.02, 0, 0, 0.05]
                                                               if noise else 0)
        if collect is not None:
            collect.append(meas.copy())
        steer, thr = policy(meas)
        verr_i = float(np.clip(verr_i + (vdes - r.v) * DT, -4, 4))
        r.step(steer, thr, slope)
        ct.append(abs(e))
        sp.append(abs(vdes - r.v))
        if record:
            path.append((r.x, r.y, r.v, steer, thr))
        t += DT
        if abs(e) > 15:
            break
    done = leg >= len(speeds)
    out = dict(done=done, time=t, ct_mean=float(np.mean(ct)), ct_max=float(np.max(ct)),
               speed_err=float(np.mean(sp)), lost=bool(ct and ct[-1] > 15))
    if record:
        out["path"], out["pts"] = np.array(path), pts
    return out


def to_q(meas):
    x = np.clip(np.asarray(meas) / IN_SCALE, -1, 1)
    return np.round(x * 127).astype(np.int64)
