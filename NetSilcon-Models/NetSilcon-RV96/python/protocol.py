"""NetSilcon-RV96 UART protocol: the bytes a command sends and the reply it expects.
Shared by the simulation script generator, the checker and the board host tool.
A reply template is a list of byte values; None marks a byte that is not known in
advance (clock counts). The last byte of most replies is chk = sum of the bytes after the
reply code, & 0xFF; check_reply() verifies it from the received bytes."""
import struct
import numpy as np
import rv96


def cmd_info():
    return b"Q"


def info_template(valid, kind, nl, words, crc, overruns=0):
    body = [valid, kind, nl, rv96.LANES] + list(struct.pack("<H", words)) + \
           list(struct.pack("<I", crc)) + list(struct.pack("<H", overruns)) + [3]      # firmware version 3
    return [ord("q")] + body + ["chk"]


def cmd_load(stream):
    return b"L" + stream


def load_template(status, crc, words):
    c = [None] * 4 if crc is None else list(struct.pack("<I", crc))
    return [ord("l"), status] + c + list(struct.pack("<H", words)) + ["chk"]


def cmd_infer(x):
    return b"I" + bytes(int(v) & 0xFF for v in x)


def infer_template(y):
    return [ord("i")] + [int(v) & 0xFF for v in y] + [None] * 4 + ["chk"]


def cmd_generate(ids):
    return b"G" + bytes([len(ids)] + list(ids))


def generate_template(out_ids):
    return [ord("g")] + list(out_ids) + [0xFF, len(out_ids)] + [None] * 4 + ["chk"]


def error_template(code):
    return [ord("e"), code]


def check_reply(got, tmpl):
    """True if got matches the template (None = any byte, 'chk' = checksum of the bytes between)."""
    if len(got) != len(tmpl):
        return False
    for i, t in enumerate(tmpl):
        if t is None:
            continue
        if t == "chk":
            if got[i] != sum(got[1:i]) & 0xFF:
                return False
        elif got[i] != t:
            return False
    return True


def clocks_of(got):
    """The 4 clock bytes of an 'i' or 'g' reply (just before chk)."""
    return struct.unpack("<I", bytes(got[-5:-1]))[0]


def tiny_model():
    """4 -> 3 model, used for the damaged-upload test (short stream)."""
    rng = np.random.default_rng(5)
    return rv96.Model([rng.integers(-128, 128, (3, 4))], [rng.integers(-500, 500, 3)], [6], name="tiny")


def sd_kb(m):
    """The 'words' field of the load/info replies for a version-2 model: SDRAM use in KB."""
    return (m.sd_rows() * 3 + 31) >> 5


def used_words(m):
    return sd_kb(m) if m.big else m.plan()[1]


def cmd_sdcrc(n):
    return b"S" + struct.pack("<I", n)


def sdcrc_template(crc):
    return [ord("s")] + list(struct.pack("<I", crc)) + ["chk"]


def sd_image_crc(m):
    import zlib
    return zlib.crc32(m.sd_image().tobytes()) & 0xFFFFFFFF


# ---- stream version 3, kind 4: llama2.c transformer (firmware/llama.c)
def cmd_tokens(ids, gen):
    import struct
    return b"T" + bytes([len(ids)]) + b"".join(struct.pack("<H", i) for i in ids) + bytes([gen])


def cmd_tokens_stream(ids, gen):
    """'U': like 'T', but the board sends each new id as soon as it is generated"""
    return b"U" + cmd_tokens(ids, gen)[1:]


def tokens_stream_template(new_ids):
    import struct
    return [ord("u")] + [b for i in new_ids for b in struct.pack("<H", i)] + [0xFF, 0xFF, len(new_ids)] + [None] * 4 + ["chk"]


def tokens_template(new_ids):
    import struct
    return [ord("t"), len(new_ids)] + [b for i in new_ids for b in struct.pack("<H", i)] + [None] * 4 + ["chk"]
