# greenhouse: greenhouse controller, 8 ON/OFF outputs (loadable)

8 readings -> 8 independent decisions. Each output is ON when its value is > 0 (the `class` byte is
not used by this app). Data: the rules in `python/model/apps.py` (`greenhouse_rules`):

| Output | ON when |
|---|---|
| PUMP | soil < 35 % and tank > 10 % |
| FAN | air > 30 C or humidity > 85 % |
| HEATER | air < 12 C |
| MISTER | humidity < 40 %, air > 25 C, tank > 10 % |
| GROW_LIGHT | light < 30 % between 06:00 and 20:00 |
| CO2_VALVE | CO2 < 600 ppm and light > 40 % |
| VENT | air > 26 C and wind < 12 m/s |
| ALARM | tank < 10 %, air > 42 C or < 4 C, or wind > 20 m/s |

## Inputs

| | Name | Unit | Range (q = value / range x 127) |
|---|---|---|---|
| x0 | soil | % | 0 .. 100 |
| x1 | air_temp | C | 0 .. 50 |
| x2 | humidity | % | 0 .. 100 |
| x3 | light | % | 0 .. 100 |
| x4 | co2 | ppm | 0 .. 2000 |
| x5 | hour | h | 0 .. 24 |
| x6 | tank | % | 0 .. 100 |
| x7 | wind | m/s | 0 .. 25 |

## Results

Trained with `python make_model.py greenhouse` (numpy, Adam, 30,000 synthetic samples, best of 3 seeds
on 4,000 validation samples), quantized to int8 weights, int16 biases and shifts [8, 7, 6, 7, 5].
Test: 4,000 samples never used in training. Float 93.49 %, int8 90.96 %.

Per-output accuracy on the test set (int8 chip maths):

| | Output | Int8 result |
|---|---|---|
| y0 | PUMP | 98.00 % (3920 / 4000) |
| y1 | FAN | 97.15 % (3886 / 4000) |
| y2 | HEATER | 99.20 % (3968 / 4000) |
| y3 | MISTER | 98.58 % (3943 / 4000) |
| y4 | GROW_LIGHT | 82.80 % (3312 / 4000) |
| y5 | CO2_VALVE | 85.12 % (3405 / 4000) |
| y6 | VENT | 95.07 % (3803 / 4000) |
| y7 | ALARM | 71.75 % (2870 / 4000) |

This app shows the limit of the shape: 8 independent decisions must pass through 6 hidden neurons. PUMP, FAN, HEATER, MISTER and VENT reach 95..99 %; CO2_VALVE reaches 85.1 %, GROW_LIGHT (a window of hours) 82.8 % and ALARM (4 conditions) 71.8 %. All 8 outputs are right together on 43.7 % of samples. Wider hidden layers (another shape) would be needed for a production controller.

Model file: `greenhouse.json`, CRC-16 **57A7**, 576 golden vectors (512 test samples, all-0,
all-127, 62 random). Verilog: 0 mismatches in simulation (`results/logs/sim_*.log`).
On the Tang Nano 20K (30 Nov 2026): 576 / 576 vectors bit-exact
(`results/logs/hw_20261130/`). Full training log: `results/logs/train_greenhouse.log`.
