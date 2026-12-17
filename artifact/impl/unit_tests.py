"""Unit tests (T0 of test_lamb.py): the order of checks in abb.py (Rules E9 and E9-d), and ringops.py and limbs.py at
small sizes against plain integer arithmetic."""
from __future__ import annotations

import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "experiments"))

import ring                      # noqa: E402
import abb as ABB                # noqa: E402
import ringops as R              # noqa: E402
import limbs as LB               # noqa: E402


def check(name, ok, detail=""):
    if not ok:
        raise AssertionError("unit test failed: %s %s" % (name, detail))
    return "[PASS] %s %s" % (name, detail)


def e9d_units(seed=1):
    """the reference back end's schedule on a small command sequence, with E9-d and (negative control) with the
    former batching schedule; and abb.e9d_violations on hand-made schedules"""
    def seq(e9d):
        b = ABB.Abb(coins=random.Random(seed), e9d=e9d, log_schedule=True)
        x, y = b.rand_ints(20, 4), b.rand_ints(20, 4)
        z = b.mul(x, y)                                   # Beaver openings: exempt
        t = b.trunc(z, 8, 41)                             # a masked opening: E9-d check first
        s = b.ltz(b.add_const(t, [-1000] * 4), 34)        # masked again (the trunc's opening is unchecked)
        b.trunc_th(t, 4, 34)                              # a public coin (exempt), then a masked opening
        b.open([s[0]], "bit")                             # E9: check, open, check
        return b
    b1 = seq(True)
    kinds = [k for k, _, _ in b1.schedule]
    want = ["beaver", "check", "masked", "check", "masked", "coin", "check", "masked", "check", "open", "check"]
    assert kinds == want, kinds
    assert ABB.e9d_violations(b1.schedule) == []
    assert dict(b1.meter.checks) == {"E9-d": 3, "E9 before open": 1, "E9 release": 1}, dict(b1.meter.checks)
    assert b1.meter.rounds_d == 3, b1.meter.rounds_d      # layers: trunc; ltz and trunc_th together; open
    assert b1.meter.beaver_openings == 8 and b1.meter.coin_openings == 4
    b0 = seq(False)
    v0 = ABB.e9d_violations(b0.schedule)
    assert [v[1] for v in v0] == ["masked", "masked", "masked"], v0
    assert ABB.e9d_violations([("open", "x", 1), ("masked", "trunc", 1)])[0][1] == "open not followed by its check"
    assert ABB.e9d_violations([("beaver", "mul", 2), ("coin", "tau", 1), ("check", "E9-d", 3), ("masked", "t", 1)]) == []
    assert ABB.e9d_violations([("masked", "t", 1), ("masked", "t", 1)])[0][1] == "masked"
    return [check("Rules E9 and E9-d in the reference back end: check before every masked opening and every open, "
                  "check after every open; Beaver openings and coins exempt; negative control (the former batching "
                  "schedule) gives 3 violations", True, "(abb.e9d_violations)")]


def reciprocal_units():
    """Compare S2 to the unsplit integer recurrence (PORT-121-REVIEW N10)."""
    import fndsa_law
    import lamb

    class ExactOnly(ABB.Abb):
        def trunc_th(self, *args, **kwargs):
            raise AssertionError("S2 must use exact truncation throughout")

    p = lamb.P_FRAC
    denominators = [ring.const(71, 512)]  # near the analytic lower bound, outside the sampler
    for i in range(3):
        stream = fndsa_law.candidates(b"falcon-dkg-impl-%d" % i)
        f, g = next((f, g) for f, g, stage in stream if stage == "solve")
        d = ring.add(ring.mul(f, ring.adj(f)), ring.mul(g, ring.adj(g)))
        denominators.append(d)
    for i, d in enumerate(denominators):
        e = ring.const(1 << (p - 23), len(d))
        for _ in range(lamb.T_N):
            r = ring.sub(ring.const(1 << p, len(d)), ring.mul(d, e))
            e = ring.add(e, [v >> p for v in ring.mul(e, r)])
        a = ExactOnly(coins=random.Random(i))
        got = lamb.s4_reciprocal(a, a.const(d), R.Transforms(a))
        check("S2 exact Newton recurrence", a.debug_reveal(got) == e, str(i))
        b = ExactOnly(coins=random.Random(i))
        prior = lamb.s4_reciprocal(b, b.const(d), R.Transforms(b), compact=False)
        check("S2 equivalence", b.debug_reveal(prior) == e, str(i))
        check("S2 three layouts", a.meter.masked_openings == 64*512 and b.meter.masked_openings == 78*512)
    return "[PASS] compact and split Newton vs unsplit E_27 on three candidates and D=71"


def interval_units():
    import lamb
    a = ABB.Abb(coins=random.Random(0), log_schedule=True)
    for lo, hi, bits in ((-127, 127, 13), (-63488, 63487, 19),
                         (4151-2**26, 2**26-4152, 27), (0, 0, 4)):
        xs = [lo-1, lo, lo+1, hi-1, hi, hi+1, 0, -(1 << (bits-1)), (1 << (bits-1))-1]
        want = [int(lo <= x <= hi) for x in xs]
        for test in (lamb._interval_product_bits, lamb._in_range_bits):
            check("interval endpoints", a.debug_reveal(test(a, a.const(xs), lo, hi, bits)) == want, str(lo))
    return check("single-product intervals vs two signs at all endpoints", not ABB.e9d_violations(a.schedule))


def half_boundary_units():
    """D=2, c=num/2. Both ties, zero and both neighbors, in one batch."""
    import lamb
    a = ABB.Abb(coins=random.Random(9), log_schedule=True)
    one = a.const(ring.const(1, 512))
    zero = a.const([0] * 512)
    d = a.const(ring.const(2, 512))
    num = a.const([i % 5 - 2 for i in range(512)])
    tr = R.Transforms(a)
    _, b9, bs = lamb.s4_trace_tower(a, d)
    # This artificial denominator is outside ORTHO. Supply its exact reciprocal.
    e = a.const(ring.const(1 << (lamb.P_FRAC - 1), 512))
    new = lamb.s8x_real(a, {}, one, one, zero, num, num, bs, e, tr)
    old = lamb.s8x_exact(a, {}, one, one, zero, num, num, bs, b9, tr)
    ref = [-((v + 1) // 2) for v in a.debug_reveal(num)]
    return check("S8x real and full denominators at both ties and adjacent values",
                 a.debug_reveal(new[0]) == ref and
                 all(a.debug_reveal(x) == a.debug_reveal(y) for x, y in zip(new, old))
                 and not ABB.e9d_violations(a.schedule))


def run_units(seed=1):
    rnd = random.Random(seed)
    out = e9d_units(seed) + [reciprocal_units(), interval_units(), half_boundary_units()]
    a = ABB.Abb(coins=random.Random(seed))
    rev = a.debug_reveal
    # roots of unity
    for m in (1, 2, 4, 8, 64, 512):
        ps = R.psi(m)
        assert pow(ps, m, ABB.P) == ABB.P - 1
    out.append(check("psi(m) has order exactly 2m for m = 1 .. 512 (P from abb.py)", True,
                     "(v_2(P - 1) = %d)" % (((ABB.P - 1) & -(ABB.P - 1)).bit_length() - 1)))
    # negacyclic products, adjoint, y-shift, minus, lift
    for m in (1, 2, 8, 32, 512):
        x = [rnd.randrange(-2 ** 100, 2 ** 100) for _ in range(m)]
        y = [rnd.randrange(-2 ** 100, 2 ** 100) for _ in range(m)]
        X, Y = a.const(x), a.const(y)
        prod = rev(R.mul(a, X, Y))
        exp = ring.mul(x, y) if m > 1 else [x[0] * y[0]]
        assert prod == exp, m
        if m > 1:
            assert rev(R.adj(a, X)) == ring.adj(x)
            yx = [0, 1] + [0] * (m - 2)
            assert rev(R.mul_y(a, X)) == ring.mul(yx, x)
            assert rev(R.minus(a, X)) == ring.galois_conjugate(x)
            assert rev(R.pub_mul(a, y, X)) == ring.mul(y, x)
        assert rev(R.lift(a, X)) == ring.lift(x)
    out.append(check("negacyclic product (NTT over F_P), adjoint, y-shift, minus, lift, public product",
                     True, "m = 1, 2, 8, 32, 512"))
    # interpolation matrices
    for K in (1, 2, 3, 7, 30):
        LB._check_interp(K)
    out.append(check("limb interpolation matrix is the inverse of the Vandermonde matrix", True, "K = 1, 2, 3, 7, 30"))
    # limb products of scalars and polynomials, normalisation, folding, splitting
    for L1, L2, m in ((1, 1, 1), (3, 2, 1), (5, 7, 1), (2, 3, 4), (4, 4, 8), (3, 1, 16)):
        xs = [rnd.randrange(-2 ** (128 * L1 - 2), 2 ** (128 * L1 - 2)) for _ in range(m)]
        ys = [rnd.randrange(-2 ** (128 * L2 - 2), 2 ** (128 * L2 - 2)) for _ in range(m)]
        A = [a.const([LB.int_limbs(v, L1)[t] for v in xs]) for t in range(L1)]
        B = [a.const([LB.int_limbs(v, L2)[t] for v in ys]) for t in range(L2)]
        pos = LB.mlp_products(a, [(A, B)])[0]
        exp = ring.mul(xs, ys) if m > 1 else [xs[0] * ys[0]]
        Lout = L1 + L2
        lim = LB.normalise(a, pos, Lout, 264)
        got = [LB.limbs_to_int([rev(lim[t])[i] for t in range(Lout)]) for i in range(m)]
        assert got == exp, (L1, L2, m)
        for t in range(Lout - 1):
            assert all(0 <= v < 2 ** 128 for v in rev(lim[t]))
        # fold into fewer limbs when the bound allows it
        maxbits = max(abs(v) for v in exp).bit_length()
        Lf = LB.nlimbs(maxbits)
        lim2 = LB.normalise(a, pos, Lf, 264)
        got2 = [LB.limbs_to_int([rev(lim2[t])[i] for t in range(Lf)]) for i in range(m)]
        assert got2 == exp
        # sign test
        sg = rev(LB.ltz_top(a, lim2, 128))
        assert sg == [1 if v < 0 else 0 for v in exp]
    out.append(check("limb products (evaluation at L1 + L2 - 1 points), carry normalisation, folding of the top, "
                     "sign of the top limb", True, "scalars and polynomials up to 7 limbs"))
    for bits in (20, 128, 200, 300):
        xs = [rnd.randrange(-2 ** (bits - 1), 2 ** (bits - 1)) for _ in range(5)]
        L = LB.nlimbs(bits)
        lim = LB.split(a, a.const(xs), L, bits)
        assert [LB.limbs_to_int([rev(lim[t])[i] for t in range(L)]) for i in range(5)] == xs
    out.append(check("split of single field elements into limbs", True))
    # reduction modulo a power of two
    for mb in (95, 128, 300, 7263):
        L = LB.nlimbs(mb + 200)
        x = rnd.randrange(-2 ** (mb + 150), 2 ** (mb + 150))
        X = [a.const([v]) for v in LB.int_limbs(x, L)]
        lim = LB.normalise_mod(a, X, mb, 264)
        assert LB.limbs_to_int([rev(p)[0] for p in lim]) == x % (1 << mb)
    out.append(check("reduction modulo 2^m on normalised limbs", True, "m = 95, 128, 300, 7263"))
    # Norm
    for K in (5, 128, 129, 300, 7189):
        for x in (1, 2, 3, (1 << (K - 1)), (1 << K) - 1, rnd.randrange(1, 1 << K)):
            L = LB.nlimbs(K)
            if LB.LIMB * (L - 1) >= K:
                L -= 1
            X = [a.const([v]) for v in LB.int_limbs(x, L)]
            res = LB.norm_pow2(a, X, K, shifts=(0, 43))
            s = K - x.bit_length()
            for e, lim in res.items():
                assert LB.limbs_to_int([rev(p)[0] for p in lim]) == 1 << (s + e)
    out.append(check("Norm returns 2^s (and 2^(s+43)) with 2^(K-1) <= 2^s X < 2^K", True,
                     "K = 5, 128, 129, 300, 7189"))
    # public times shared scalar
    x = rnd.randrange(1, 2 ** 500)
    X = [a.const([v]) for v in LB.int_limbs(x, 4)]
    c = rnd.randrange(-2 ** 300, 2 ** 300)
    pos = LB.pub_scalar_positions(a, c, X)
    lim = LB.normalise(a, pos, LB.nlimbs(800), 264)
    assert LB.limbs_to_int([rev(p)[0] for p in lim]) == c * x
    out.append(check("public integer times shared multi-limb scalar (local)", True))
    return out


if __name__ == "__main__":
    for line in run_units():
        print(line)
