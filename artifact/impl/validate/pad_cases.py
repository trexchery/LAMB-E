"""Exercise Corollary 38b on the strict T2 reference traces.

Clear test instrumentation only. Each checked arithmetic operand is recovered
from a nonwrapping opening using an independent deterministic test stream.
There are no authenticated shares, parties, residual checks or network here.
Do not use these inputs or the interpreter for real keys.
"""
from collections import Counter
from itertools import product
import random

import recovery_cases as rc

abb, lamb = rc.abb, rc.lamb


def reconstruct(x, b, low, z):
    """Integer opening and low-word subtraction, as performed on Boolean bits."""
    L = 1 << (b+1)
    M = 1 << (455-b)
    k = 455-b
    # The three words are independent, with no extra bit on the real side.
    u, v = z & (M//4-1), (z >> (k-2)) & (M//4-1)
    w = z >> (2*k-4)
    assert abs(x) < L//2 and 0 <= low < L and 0 <= z < (1 << (3*k-5))
    assert 0 <= u < M//4 and 0 <= v < M//4 and 0 <= w < M//2
    opened = x+L//2+low+L*(u+v+w)
    assert 0 <= opened < abb.P
    high, y = divmod(opened, L)
    assert high == u+v+w+int(y < x+L//2)
    return ((y-low) % L)-L//2


class PadBox(abb.Abb):
    def __init__(self, *args, interrupt=False, pad_seed=57, **kwargs):
        super().__init__(*args, **kwargs)
        self.pad_coins = random.Random(pad_seed)
        self.profile = Counter()
        self.interrupt = interrupt

    def _checked(self, h, bits, what):
        x = super()._checked(h, bits, what)
        # Public declarations in the historical interpreter were intentionally
        # conservative. No choice below depends on the size of the secret x.
        if bits in (lamb.EY_BITS, 298):
            assert what == "trunc"
            b = 298
        elif bits == lamb.REAL_CARRY_BITS:
            assert what == "trunc"
            b = 293
        elif bits <= 293:
            b = 293
        else:
            raise abb.BoundViolation("unrecognised operand width")
        if abs(x) >= 1 << b:
            raise abb.BoundViolation("narrowed public bound")
        k = 455-b
        low = self.pad_coins.getrandbits(b+1)
        z = self.pad_coins.getrandbits(3*k-5)
        self.profile[(bits, b)] += 1
        value = reconstruct(x, b, low, z)
        assert x == value
        if self.interrupt and bits == lamb.EY_BITS and self.profile[(bits, b)] == 3:
            raise abb.Aborted("test interruption in a reserved S5 draw")
        return value

    def audit(self, mask_count, *, divisor=False):
        # The remaining conversions start with bits and need no such opening.
        returns = sum(n for kind, label, n in self.schedule if kind == "masked" and
                      (label in ("S1 conversion", "rand_nonzero_mod conversion")
                       or label.endswith(" bit conversions")))
        assert sum(self.profile.values())+returns == self.meter.masked_openings
        assert not abb.e9d_violations(self.schedule)
        assert self.profile[(307, 298)] == mask_count*1024
        assert self.profile[(301, 293)] == (27*512 if mask_count else 0)
        if divisor:
            assert self.profile[(298, 298)] >= 4
        wide = sum(n for (_, b), n in self.profile.items() if b == 298)
        narrow = sum(self.profile.values())-wide
        assert wide and narrow
        print("profile counts wide / ordinary / other", wide, narrow, returns,
              "high arithmetic bits", 466*wide+481*narrow)


def edge_cases():
    for b in (293, 298):
        B = 1 << b
        max_word = (1 << (3*(455-b)-5))-1
        for x, r, z in product((-B+1, -1, 0, 1, B-1),
                                (0, 1, B-1, B, B+1, 2*B-1),
                                (0, 1, max_word-1, max_word)):
            assert reconstruct(x, b, r, z) == x
        for x in (-1, 0, 1):
            # Low-word wrap changes the high word by exactly one.
            assert reconstruct(x, b, B-x, max_word) == x
            assert reconstruct(x, b, B-x-1, max_word) == x
    for bits, x in ((301, 2**293), (307, -2**298), (304, 1)):
        box = PadBox()
        try:
            box.trunc(box.const([x]), 128, bits)
        except abb.BoundViolation:
            continue
        raise AssertionError("invalid width or boundary accepted")


def interruption(f, g, want):
    def start(ctrl, seed, fail):
        stream = iter((f, g))
        box = PadBox(coins=random.Random(8192), poly_source=lambda: next(stream),
                     log_schedule=True, pad_seed=seed, interrupt=fail)
        return ctrl.begin(box)

    ctrl = lamb.Enrollment()
    halted, other = start(ctrl, 0, True), start(ctrl, 1, False)
    try:
        halted.step()
    except abb.Aborted:
        assert halted.state == "aborted" and ctrl.counts == (2, 1, 1)
        assert halted.abb.profile[(307, 298)] == 3
    else:
        raise AssertionError("missed interruption")
    for call in (halted.step, halted.deliver):
        try:
            call()
        except RuntimeError:
            continue
        raise AssertionError("continued after interruption")
    assert other.step() and ctrl.counts == (2, 2, 2)
    key = other.deliver()
    assert tuple(other.abb.debug_reveal(key[t]) for t in ("F", "G")) == want
    other.abb.audit(other.log[0]["masks"])
    print("PASS interrupted discard, consumed grant, distinct session and delivery")


def main():
    if not __debug__:
        raise RuntimeError("enable assertions")
    edge_cases()
    f, g = [[row[i//32] if i%32 == 0 else 0 for i in range(512)] for row in rc.parent.sparse()]
    want = rc.parent.complete_and_check(f, g)
    interruption(f, g, want)
    rc.full(f, g, "natural", want, box_type=PadBox).audit(2)
    rc.full(f, g, "kept", want, box_type=PadBox).audit(68)
    f, g = rc.parent.dense(b"f"), rc.parent.dense(b"g")
    want = rc.parent.complete_and_check(f, g)
    rc.full(f, g, "rejected", want, box_type=PadBox).audit(30)
    rc.full(*rc.bad_proposal(), "bad", box_type=PadBox).audit(0, divisor=True)
    print("T2 CLEAR UNEQUAL-WORD CHECKS PASS")


if __name__ == "__main__":
    main()
