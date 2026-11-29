# NetSilcon-6x4-8IO UART protocol

115200 baud, 8 data bits, no parity, 1 stop bit, through the Tang Nano 20K's USB-C port
(BL616 bridge, FPGA pins 70 = RX, 69 = TX).

| Command | PC -> FPGA | FPGA -> PC |
|---|---|---|
| Inference | `A5 x0 x1 x2 x3 x4 x5 x6 x7` (9 bytes, each 0..127) | `5A y0 y1 y2 y3 y4 y5 y6 y7 class latency` (11 bytes) |
| Load model | `C3` + 273-byte image + `CRC_hi CRC_lo` (276 bytes) | `3C status crc_lo crc_hi loads` |
| Info | `C5` | `5C crc_lo crc_hi source loads` |

- `y0..y7`: signed int8 outputs. `class`: index 0..7 of the largest output, the first one wins a tie.
  `latency`: clocks from input to answer, counted in hardware (21 on this design).
- Input scaling: `q = round(value / range * 127)`, clipped to 0..127 (ranges are in each model file).
- Image: 204 weights (int8), 32 biases (int16, low byte first), 5 shifts (0..15).
  CRC-16/CCITT-FALSE (poly 0x1021, init 0xFFFF) over the 273 bytes, sent high byte first.
- `status`: 0 loaded, 1 CRC error (old model kept), 2 timeout (old model kept).
  `source`: 0 built-in model (crc reads 0000), 1 uploaded model. `loads`: successful uploads since power-up.
- More than ~10 ms of silence in the middle of a frame drops it; a stray byte outside a frame is
  ignored and shown on the heartbeat LED.
- An uploaded model lives in registers: power-off brings back the built-in model.

LEDs (active low): LED0 heartbeat (fast after a frame or CRC error), LED1 toggles per answer,
LED2..LED4 class of the last answer in binary (LED2 = bit 0), LED5 uploaded model running.
