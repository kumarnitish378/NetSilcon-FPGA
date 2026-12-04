"""Applications for NetSilcon-6x4-8IO. Every app uses the SAME network shape
(8 inputs -> 6 -> 6 -> 6 -> 6 -> 8 outputs); only the numbers change.

Two kinds of output:
  classifier : the 8 outputs are scores of 8 classes, decision = the largest (the chip reports it)
  multilabel : the 8 outputs are 8 independent ON/OFF decisions, ON when the output > 0

Each app defines inputs (name, unit, range; the chip sees q = round(value / range * 127)),
outputs (8 labels), make(n, seed) -> (X real units, Y) and demo scenarios.
The data are synthetic rules, written down below. Replace make() with real logs later.
"""
import numpy as np


# --------------------------------------------------------------------------- 1. motor diagnosis (8 classes)
MOTOR_IN = [("current", "A", 25.0), ("voltage", "V", 32.0), ("speed", "rpm", 6000.0), ("winding_temp", "C", 130.0),
            ("vibration", "mm/s", 20.0), ("ambient", "C", 60.0), ("imbalance", "%", 30.0), ("ripple", "%", 20.0)]
MOTOR_OUT = ["HEALTHY", "BIND", "COOLING", "UNDERVOLT", "OVERVOLT", "BEARING", "PHASE_LOSS", "OVERLOAD"]
KV = 220.0          # rpm per volt at no load


def motor_make(n, seed=0, kinds=None):
    """BLDC motor on a 24 V bus. Healthy model, then one fault per sample:
      1 BIND       speed collapses to 25..60 %, current x1.15..1.4
      2 COOLING    winding 25..50 C hotter than its current and the ambient explain
      3 UNDERVOLT  supply 10..16 V, ripple 6..12 %, current at least 6 A
      4 OVERVOLT   supply 28.5..31.5 V (speed follows the voltage)
      5 BEARING    vibration 6..15 mm/s, winding +5..12 C
      6 PHASE_LOSS current imbalance 15..30 %, current x1.2, vibration 3..6 mm/s
      7 OVERLOAD   load 1.0..1.25 (current 16..20 A), speed reduced, winding follows the current
    30 % of samples are healthy, 10 % each fault."""
    rng = np.random.default_rng(seed)
    V = rng.uniform(18, 26, n)
    load = rng.uniform(0.05, 0.9, n)
    amb = rng.uniform(15, 45, n)
    k = rng.choice(8, n, p=[0.3] + [0.1] * 7) if kinds is None else np.asarray(kinds)
    load[k == 7] = rng.uniform(1.0, 1.25, (k == 7).sum())
    m = k == 3; V[m] = rng.uniform(10, 16, m.sum())
    m = k == 4; V[m] = rng.uniform(28.5, 31.5, m.sum())
    I = 1.0 + 15.0 * load + rng.normal(0, 0.4, n)
    rpm = KV * V * (1 - 0.5 * np.minimum(load, 1.0)) * np.where(k == 7, 1 - 0.6 * (load - 1.0), 1.0) + rng.normal(0, 60, n)
    vib = rng.uniform(0.5, 3.0, n)
    imb = rng.uniform(0, 6, n)
    rip = rng.uniform(1, 4, n)
    m = k == 1; rpm[m] *= rng.uniform(0.25, 0.6, m.sum()); I[m] *= rng.uniform(1.15, 1.4, m.sum())
    m = k == 3; rip[m] = rng.uniform(6, 12, m.sum()); I[m] = np.maximum(I[m], 6 + rng.uniform(0, 6, m.sum()))
    m = k == 5; vib[m] = rng.uniform(6, 15, m.sum())
    m = k == 6; imb[m] = rng.uniform(15, 30, m.sum()); I[m] *= 1.2; vib[m] = rng.uniform(3, 6, m.sum())
    T = amb + 0.40 * I ** 2 + rng.normal(0, 1.5, n)
    m = k == 2; T[m] += rng.uniform(25, 50, m.sum())
    m = k == 5; T[m] += rng.uniform(5, 12, m.sum())
    X = np.stack([I, V, rpm, T, vib, amb, imb, rip], 1)
    X = np.clip(X, 0, [r for _, _, r in MOTOR_IN])
    return X, k


def _motor_demo():
    rows = []
    for kk in range(8):
        X, _ = motor_make(1, seed=100 + kk, kinds=[kk])
        rows.append([round(float(v), 1) for v in X[0]])
    return rows


MOTOR = dict(
    name="motor_diag", title="BLDC motor diagnosis, 8 classes", kind="classifier",
    inputs=[dict(name=a, unit=u, range=r) for a, u, r in MOTOR_IN], outputs=MOTOR_OUT, make=motor_make,
    demo=[dict(title="One example of every class (healthy, then the 7 faults in order)", rows=_motor_demo()),
          dict(title="Cooling failing: 10 A, 24 V, 3500 rpm, winding temperature rising",
               rows=[[10, 24, 3500, t, 1.5, 30, 3, 2] for t in (60, 70, 80, 90, 100, 110)]),
          dict(title="Bearing wearing out: vibration rising at 8 A",
               rows=[[8, 24, 3900, 58, v, 30, 3, 2] for v in (1, 3, 5, 7, 9, 12)])],
)


# --------------------------------------------------------------------------- 2. greenhouse (8 ON/OFF outputs)
GH_IN = [("soil", "%", 100.0), ("air_temp", "C", 50.0), ("humidity", "%", 100.0), ("light", "%", 100.0),
         ("co2", "ppm", 2000.0), ("hour", "h", 24.0), ("tank", "%", 100.0), ("wind", "m/s", 25.0)]
GH_OUT = ["PUMP", "FAN", "HEATER", "MISTER", "GROW_LIGHT", "CO2_VALVE", "VENT", "ALARM"]


def greenhouse_rules(X):
    soil, temp, hum, light, co2, hour, tank, wind = X.T
    day = (hour >= 6) & (hour <= 20)
    return np.stack([
        (soil < 35) & (tank > 10),                       # PUMP       dry soil and water in the tank
        (temp > 30) | (hum > 85),                        # FAN        hot or too humid
        temp < 12,                                       # HEATER     cold
        (hum < 40) & (temp > 25) & (tank > 10),          # MISTER     hot and dry air, water available
        (light < 30) & day,                              # GROW_LIGHT dark during the day
        (co2 < 600) & (light > 40),                      # CO2_VALVE  plants are using CO2 in good light
        (temp > 26) & (wind < 12),                       # VENT       warm, and not too windy to open
        (tank < 10) | (temp > 42) | (temp < 4) | (wind > 20),   # ALARM
    ], 1).astype(int)


def greenhouse_make(n, seed=0):
    rng = np.random.default_rng(seed)
    X = np.stack([rng.uniform(0, 100, n), rng.uniform(0, 50, n), rng.uniform(10, 100, n), rng.uniform(0, 100, n),
                  rng.uniform(300, 1500, n), rng.uniform(0, 24, n), rng.uniform(0, 100, n), rng.uniform(0, 25, n)], 1)
    return X, greenhouse_rules(X)


GREENHOUSE = dict(
    name="greenhouse", title="Greenhouse controller, 8 ON/OFF outputs", kind="multilabel",
    inputs=[dict(name=a, unit=u, range=r) for a, u, r in GH_IN], outputs=GH_OUT, make=greenhouse_make,
    demo=[dict(title="A summer day: hour by hour (soil 50 %, tank 80 %, wind 5 m/s)",
               rows=[[50, t, h, l, 450, hr, 80, 5] for hr, t, h, l in
                     ((5, 14, 80, 0), (8, 20, 70, 35), (11, 29, 50, 80), (14, 36, 35, 95), (17, 31, 45, 60),
                      (20, 22, 65, 10), (23, 15, 75, 0))]),
          dict(title="Soil drying out, then the tank runs empty (25 C, noon)",
               rows=[[s, 25, 60, 70, 700, 12, tk, 4] for s, tk in ((60, 70), (45, 60), (30, 50), (20, 30), (15, 8))]),
          dict(title="Storm: wind rising on a warm afternoon",
               rows=[[50, 30, 60, 50, 700, 15, 80, w] for w in (2, 8, 14, 18, 22)])],
)

APPS = {a["name"]: a for a in (MOTOR, GREENHOUSE)}
BUILTIN = "motor_diag"           # the model inside the bitstream
