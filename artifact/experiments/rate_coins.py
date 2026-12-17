"""Single research sample for T2-RATE-PLAN.md. Default action is read only."""
import argparse
from base64 import b64encode, b64decode
import hashlib
import os
from pathlib import Path
import textwrap

P, ROWS, COLS, K = 65537, 32768, 1025, 160
SAMPLE = Path(__file__).with_name("rate-coins.txt")


def draw():
    # Each word consumes three fresh bytes. Keep 17 bits and reject >= P.
    # Public evidence only. Never use the sample to generate actual keys.
    if SAMPLE.exists():
        raise FileExistsError("the prespecified draw already exists")
    output = bytearray()
    while len(output) < 3*K*COLS:
        batch = os.urandom(3*4096)
        for i in range(0,len(batch),3):
            v = int.from_bytes(batch[i:i+3], "little") & 131071
            if v < P:
                output.extend(v.to_bytes(3,"little"))
                if len(output) == 3*K*COLS:
                    break
    with SAMPLE.open("x", encoding="ascii", newline="\n") as f:
        f.write("\n".join(textwrap.wrap(b64encode(output).decode("ascii"), 80))+"\n")


def read():
    raw = b64decode("".join(SAMPLE.read_text("ascii").split()),validate=True)
    assert len(raw) == 3*K*COLS
    values = [int.from_bytes(raw[i:i+3],"little") for i in range(0,len(raw),3)]
    assert min(values) >= 0 and max(values) < P
    print("public coefficients, column first",len(values),"SHA256",hashlib.sha256(raw).hexdigest())
    return values


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--draw",action="store_true",help="create the first sample only")
    if parser.parse_args().draw:
        draw()
    read()
