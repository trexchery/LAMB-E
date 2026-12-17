"""T2 endpoint, regression, E9-d and controller checks. Test-only access to handles."""
from collections import Counter
from pathlib import Path
import random
import sys
from unittest.mock import patch

here = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(here), str(here.parent/"experiments")]
import abb
import lamb
import limbs
import ring
import ringops
import fndsa_law as law


def digits(a, x, length):
    return [[h] for h in a.const(limbs.int_limbs(x, length))]


def reveal(a, xs):
    return a.debug_reveal([p[0] for p in xs])


def split():
    base = 1 << 128
    for tent in (True, False):
        modulus = 1 << (7262 if tent else 7263)
        for s in (0, 1, 93, 94, 95, 127, 128, 129, 908, 7168, 7186, 7187):
            for left, right in ((0, 0), (modulus-1, modulus-1), (modulus-1, 1),
                                (modulus//2+3, modulus//4-9)):
                a = abb.Abb(coins=random.Random(s), log_schedule=True)
                names = {"S11 U": left, "S11 V": right} if tent else {"S11 u": left}
                calls = []

                def feed(k, n, purpose):
                    calls.append((k,n,purpose))
                    x = names[purpose]
                    if k != 128:
                        x >>= 7168
                    return a.const([(x >> (k*j)) % (1 << k) for j in range(n)])
                a.rand_ints = feed
                a1 = (1 << 3601)-1
                pw1, w = lamb.scaled_masks(a, digits(a,1 << s,57), digits(a,a1,29), tent)
                assert calls == [c for lab in names for c in ((128,56,lab),(94 if tent else 95,1,lab))]
                assert limbs.limbs_to_int(reveal(a, pw1)) == a1 << s
                z = reveal(a, w)
                assert len(z) == 57 and all(0 <= v < (2 if tent else 1)*base for v in z[:-1])
                assert -(1 << 94) <= z[-1] < 1 << 94
                length = modulus >> s
                want = sum((v % length) << s for v in names.values())-(1 << 7262)
                assert limbs.limbs_to_int(z) == want and abs(want) <= 1 << 7262
                if tent and left == right == modulus-1:
                    assert want == (1 << 7262)-(2 << s)
                    assert want != (((left+right) << s) % modulus)-(1 << 7262)
                    # Exercise the 87-product bound with maximal signed redundant input.
                    coeff = (1 << 3594)-1
                    low = digits(a, coeff, 29)
                    big = (1 << min(7262,3600+s))-1
                    q, r = limbs.mlp_products(a, [(low, digits(a,big,85)), (low,w)])
                    total = limbs.pos_add(a, q, r)
                    out = limbs.normalise(a,total,85,264,top_bits=106)
                    assert limbs.limbs_to_int(reveal(a,out)) == coeff*(big+want)
                assert not abb.e9d_violations(a.schedule)
                broken = [c for c in a.schedule if c[:2] != ("check","E9-d")]
                assert abb.e9d_violations(broken)
                # Meter check only for the two returned products and per-half reductions.
                if not (tent and left == right == modulus-1):
                    assert a.meter.triples == 85+113*len(names)
                    assert a.meter.masked_openings == 57*len(names)
    print("PASS 96 scaled draws including both endpoints, 12 shifts, double digits, E9-d deletion")


def s5():
    n = 512
    T = 1 << 104
    a = abb.Abb(coins=random.Random(259), log_schedule=True)
    orig = a.rand_ints
    a.rand_ints = lambda k,n,purpose: a.const([0,(1 << k)-1]*(n//2))
    assert a.debug_reveal(lamb.ring_kernel(a, True)) == [-T,T-2]*(n//2)
    assert a.debug_reveal(lamb.ring_kernel(a, False)) == [-T,T-1]*(n//2)
    a.rand_ints = orig
    # Reachable S4 input. Each conjugate has D >= (90-1)^2 + 89^2.
    f, g = [90,1]+[0]*(n-2), [89]+[0]*(n-1)
    assert 90**2+1+89**2 <= 16822
    assert 12289**2*2**32 <= 2*(89**2)*72107278641426
    fs, gs = ring.adj(f), ring.adj(g)
    D = ring.add(ring.mul(f,fs), ring.mul(g,gs))
    tr = ringops.Transforms(a)
    E = lamb.s4_reciprocal(a,a.const(D),tr)
    e = a.debug_reveal(E)
    draws = {}

    def record(k, n, purpose):
        x = orig(k,n,purpose)
        assert purpose not in draws
        draws[purpose] = (k, a.debug_reveal(x))
        return x
    a.rand_ints = record
    S = 1 << 187
    for i in range(4):
        draws.clear()
        r, l, gamma, keep = lamb.s5_mask(a,{"opened_bits":[]},*(a.const(p) for p in (f,g,fs,gs,D)),E,tr)
        assert [(k,x[0]) for k,x in draws.items()] == [("S5 w1",27),("S5 U",104),("S5 V",104)]
        w1 = [x-(1 << 26) for x in draws["S5 w1"][1]]
        w2 = [x+y-T for x,y in zip(draws["S5 U"][1],draws["S5 V"][1])]
        Y = [ring.sub(ring.mul(fs,w1),ring.mul(g,w2)), ring.add(ring.mul(gs,w1),ring.mul(f,w2))]
        tau = [v for k,name,v in a.transcript if k == "coins" and name == "S5 tau"][-1]
        for j, target in enumerate((r,l)):
            m = [x//S for x in ring.mul(e,Y[j])]
            residual = ring.mul(e, ring.sub(Y[j],ring.mul(D,m)))
            expected = [v+(x+t)//S for v,x,t in zip(m,residual,tau[j*n:(j+1)*n])]
            assert a.debug_reveal(target) == expected
        direct = ring.add(ring.mul(f,a.debug_reveal(r)),ring.mul(g,a.debug_reveal(l)))
        w = (1 << 26)-4151
        assert keep == all(-w <= t < w for t in direct)
        assert gamma == (direct if keep else None)
    assert not abb.e9d_violations(a.schedule)
    print("PASS S5 extrema, four full nonconstant Gram instances and both residual passes")


class Tape:
    def __init__(self, values, bits):
        self.values = iter(values)
        self.bits = bits
        self.seen = 0

    def getrandbits(self, k):
        assert k == self.bits
        self.seen += 1
        return next(self.values)


def samplers():
    mass = Counter(law.table_value(i) for i in range(65536))
    a = abb.Abb()
    for first in (65534, 59084):
        parity = 1-(law.table_value(first) % 2)
        got = Counter()
        for u in range(65536):
            tape = Tape([first, u, u],16)
            a._coins = tape
            x, y = a._sample_proposal(2, law.KGDIST_512)
            assert tape.seen == 3 and x == law.table_value(first) and y%2 == parity
            got[y] += 1
        assert got == Counter({v:2*c for v,c in mass.items() if v%2 == parity})
    for bad in (0,512,513,1024):
        tape = Tape([0]*bad+[12288]*512,14)
        a = abb.Abb(coins=tape,log_schedule=True)
        r = a.rand_nonzero_mod(12289,512,max_trials=1024)
        assert a.meter.masked_openings == tape.seen == min(1024,bad+512)
        assert not abb.e9d_violations(a.schedule)
        if bad > 512:
            assert r is None
        else:
            assert a.debug_reveal(r) == [12288]*512
    print("PASS both parity classes exhaustively, blinder successes and shortages at 1024")


def denied(fn):
    try:
        fn()
    except (RuntimeError,ValueError):
        return
    raise AssertionError("state transition unexpectedly accepted")


def counters():
    # Real cap failure includes neither a root opening nor a reservation.
    def block():
        raise AssertionError("grant requested after failed blinder draw")
    box = abb.Abb(coins=Tape([0]*1024,14),poly_source=lambda: [1]+[0]*511)
    out = lamb.attempt(box,0,reserve=block)
    assert out["att"]["failed"] == "BLINDERS" and not out["ok"]
    assert not [k for k,_,_ in box.transcript if k == "open"]
    # Controller stress tests with mocked attempt outcomes.
    def mock(box, i, reserve):
        if box == "early" or (box in ("limit", "last") and i < 63):
            return dict(ok=False,att=dict(grant=None,failed="INV"))
        grant = reserve()
        if grant is None:
            return dict(ok=False,att=dict(grant=None,failed="REFUSED"))
        if box == "interrupt":
            raise ArithmeticError
        if box in ("abort","deliver","last"):
            return dict(ok=True,h=[7],f=1,g=2,F=3,G=4,att=dict(grant=grant,failed=None))
        return dict(ok=False,att=dict(grant=grant,failed="S11"))
    with patch.object(lamb,"attempt",mock):
        c = lamb.Enrollment()
        # One grant is spent for each late failure. A refusal consumes the terminal start.
        class Limit(str):
            pass
        sessions = [c.begin(Limit("limit")) for _ in range(64)]
        denied(lambda: c.begin(object()))
        for _ in range(63):
            for state in sessions:
                state.step()
        for i in range(16):
            sessions[0].step()
            assert sessions[0].log[-1]["grant"] == i+1
        for state in sessions:
            state.step()
            assert state.state == "refused"
            denied(state.step)
        assert c.counts == (64,4112,16)
        c = lamb.Enrollment()
        x = c.begin("early")
        denied(lambda: c.begin(x.abb))
        for _ in range(64):
            x.step()
        assert x.state == "exhausted"
        denied(x.step)
        x = c.begin("abort")
        assert x.step() == [7]
        denied(x.step)
        x.abort()
        denied(x.deliver)
        y = c.begin("deliver")
        denied(y.deliver)
        y.step()
        assert y.deliver()["G"] == 4
        denied(y.deliver)
        denied(y.abort)
        z = c.begin("interrupt")
        try:
            z.step()
        except ArithmeticError:
            pass
        assert z.state == "aborted"
        denied(z.step)
        assert c.counts == (4,67,3)
        c = lamb.Enrollment(count_all=True)
        late, win = c.begin("limit"), c.begin("last")
        for _ in range(63):
            late.step()
            win.step()
        late.step()
        assert late.state == "exhausted" and late.early == 63
        denied(late.step)
        assert win.step() == [7] and win.state == "revealed"
        denied(win.step)
        win.deliver()
        denied(win.step)
        # Success ends just its session. A fresh session may still deliver.
        other = c.begin("deliver")
        other.step()
        other.deliver()
        assert c.counts == (3,129,3)
    print("PASS both 64-failure policies, refusal, 4112 starts, exhaustion, abort, interruption, multiple deliveries")


def actual():
    # One unmodified strict session, with a deterministic test source for proposal polynomials.
    import test_lamb
    c = lamb.Enrollment()
    seed = b"falcon-dkg-impl-0"
    a = test_lamb.make_abb(seed,"impl-0",log_schedule=True)
    s = c.begin(a)
    while s.state == "ready":
        h = s.step()
    assert s.state == "revealed" and h is not None
    assert len(h) == 512 and not abb.e9d_violations(a.schedule)
    key = s.deliver()
    f,g,F,G = (a.debug_reveal(key[t]) for t in "fgFG")
    assert ring.sub(ring.mul(f,G),ring.mul(g,F)) == ring.const(12289,512)
    assert all(v%12289 == 0 for v in ring.sub(ring.mul(f,h),g))
    assert c.counts[2] == sum(t["grant"] is not None for t in s.log)
    assert s.log[-1]["s8x"] and s.log[-1]["grant"] is not None
    assert all(k != "TIESAFE" for stage in s.log for k,v in stage["opened_bits"])
    denied(s.deliver)
    print("PASS one live strict reference session, counters", c.counts)


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    split()
    s5()
    samplers()
    counters()
    actual()
    print("ALL T2 ENDPOINT TESTS PASS")
