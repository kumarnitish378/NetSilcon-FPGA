"""Type a prompt, the chip writes the story: stories260K (llama2.c) on NetSilcon-RV96.
Every token is printed the moment the chip sends it (command 'U', firmware v3).

    python llama_chat.py COM7                 # 100 new tokens per prompt
    python llama_chat.py COM7 --tokens 200    # longer stories (slower: attention grows with length)
    python llama_chat.py COM7 --check         # also compare every token with the Python int8 model

The board must already run the RV96 llama bitstream (exit code 3 if it does not answer; chat.bat
then loads it). The model (418 KB) is uploaded only if the board does not hold it already. Empty line or Ctrl+C quits.
stories260K continues text in the style of simple children's stories; it does not follow
instructions, so a story opening ("Once upon a time, a lion...") works best.
"""
import argparse, os, sys, time
import rv96, protocol as P
from rv96_host import Link

sys.path.insert(0, os.path.join(rv96.MODELS, "NetSilcon-Llama", "python"))
import l2c_rv96 as LR


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("port")
    ap.add_argument("--tokens", type=int, default=100, help="new tokens per prompt")
    ap.add_argument("--check", action="store_true", help="compare with the Python int8 model")
    a = ap.parse_args()
    m, tok = LR.stories260k(os.path.join(rv96.MODELS, "NetSilcon-Llama", "models"))
    L = Link(a.port, print)
    try:
        i = L.info()
    except IOError:
        print("the board does not answer (chip design not loaded?)")
        sys.exit(3)
    if i["version"] != 3:
        print(f"the board runs firmware v{i['version']}, this needs v3")
        sys.exit(3)
    if not (i["valid"] and i["kind"] == 4 and i["crc"] == LR.crc32(m)):
        print("uploading stories260K to the board (about 40 s)...", flush=True)
        s_, crc, kb, dt = L.load(LR.stream(m))
        if s_ != 0 or crc != LR.crc32(m):
            sys.exit(f"upload failed: status {s_}, CRC {crc:08X}")
        print(f"model on the chip: CRC-32 {crc:08X}, {kb} KB in the SDRAM, {dt:.0f} s")
    else:
        print(f"model already on the chip (CRC-32 {i['crc']:08X})")
    while True:
        try:
            prompt = input("\nprompt> ").strip()
        except (EOFError, KeyboardInterrupt):
            break
        if not prompt:
            break
        ids = tok.encode(prompt)
        gen = min(a.tokens, 255 - len(ids))
        if gen < 1:
            print("prompt too long (the chip keeps 256 tokens)"); continue
        print("\n" + prompt, end="", flush=True)
        t0 = time.time()
        L.s.write(P.cmd_tokens_stream(ids, gen))
        head = L.read(1, secs=60 + len(ids) * 2.0)            # 'u' as soon as the board starts
        if head != [ord("u")]:
            print(f"\nno answer from the board ({bytes(head + L.read(8, 0.5)).hex()})"); continue
        got, prev, t_first = [], ids[-1], None
        while True:
            b = L.read(2, secs=30)                            # one id, as soon as the chip has it
            if len(b) < 2:
                print("\n[the board stopped answering]"); break
            t = b[0] | b[1] << 8
            if t == 0xFFFF:
                break
            if t_first is None: t_first = time.time() - t0
            print(tok.decode(prev, t).decode("utf-8", "replace"), end="", flush=True)
            got.append(t); prev = t
        tail = L.read(6, secs=5)                              # count, clocks, chk
        dt = time.time() - t0
        rate = (len(got) - 1) / (dt - t_first) if t_first is not None and len(got) > 1 and dt > t_first else 0
        print(f"\n\n[{len(got)} tokens in {dt:.1f} s, first after {t_first or 0:.1f} s, then {rate:.1f} tokens/s]")
        if a.check:
            exp = LR.chip_generate(m, ids, gen)
            print("[identical to Python]" if got == exp[:len(got)] and len(got) == len(exp) else "[DIFFERENT from Python]")


if __name__ == "__main__":
    main()
