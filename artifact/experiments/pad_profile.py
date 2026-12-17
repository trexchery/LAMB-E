"""Appendix W. Three finite recipes for a bounded nonwrapping opening.

Research checks only. No network, private preprocessing, or production inputs.
All security comparisons are integer or rational. A separate Decimal calculation
is a regression test of selected prefixes, not an assumption in the proof.
"""
from decimal import Decimal as Dec, localcontext
from fractions import Fraction as F
from functools import lru_cache
from itertools import product
from math import factorial

from stopped_bounds import lifts, masks, scalar, selection
from tent_bounds import check, sqrt_up, tiny

P = 2**456 - 31*2**228 + 1


def phase_bound(k):
    """Analytic checks including the cost of rounding in amplitude norm."""
    M = 1 << k
    B = 4*k + 16
    t = B + k + 48
    assert 5 <= k <= 162
    assert 7**(2*t+1) * 2**t < factorial(2*t+1)
    assert 1200*(t+1) < 2**32
    assert 20*(t+1) * tiny(t) < F(1, 100)
    # If each sine has error e, 2D sin(pi/D) >= 4 and |delta denom| <= 2De.
    e = tiny(B+k+16)
    den = 4-2*M*e
    assert (2*e+M*e)/den < tiny(B+2)
    assert 2*F(1, M**3) > 4*tiny(B)
    assert F(M**4, 2)*(4*tiny(B))**2 < F(1, 1000*M*M)**2
    u = F(1, M)
    assert (F(M, M-1)+u/500)**2 < (1+4*u)*(1-u*u)**2


@lru_cache(None)
def machin(t):
    W = 1 << t

    def atan(v):
        power, s = v, 0
        for i in range(t):
            term = W // (power*(2*i+1))
            s += (-1 if i % 2 else 1)*term
            power *= v*v
        return s

    return 16*atan(5)-4*atan(239)


@lru_cache(None)
def scaled_sin(ell, D, t):
    # t terms. No early exit on a zero term.
    assert 0 <= ell <= 2*D
    W = 1 << t
    X = ell*machin(t) // D
    assert 0 <= X <= 7*W
    xx = X*X
    y, s = X, 0
    for i in range(t):
        s += (-1 if i % 2 else 1)*y
        y = y*xx // ((2*i+2)*(2*i+3)*W*W)
    return s


def prefix(k, half, j):
    """Number of B-bit coins mapping to outcomes < j. half=True for simulator."""
    B, D = 4*k+16, (1 << k)-1
    t = B+k+48
    h = 0 if half else 1
    if j <= 0:
        return 0
    if j >= D-h:
        return 1 << B
    s = scaled_sin(1, D, t)
    num = 2*j*s-scaled_sin(2*j+h, D, t)+scaled_sin(h, D, t)
    ans = (num << B) // (2*D*s)
    assert 0 < ans < (1 << B)
    return ans


def sample(k, half, coins):
    """Inverse transform on a padded alphabet of size 2^k."""
    assert 0 <= coins < (1 << (4*k+16))
    j = 0
    for i in reversed(range(k)):
        j += int(prefix(k, half, j+(1 << i)) <= coins) << i
    return j


def decimal_test(k, half, indices):
    # Independent floating regression with pi by Gauss--Legendre.
    # The prefix proof uses neither this evaluation nor a real-valued sampler.
    B, D = 4*k+16, (1 << k)-1
    h = 0 if half else 1

    def sine(x):
        y = s = x
        for i in range(1, 260):
            y *= -x*x/(2*i*(2*i+1))
            s += y
        return s

    with localcontext() as ctxt:
        ctxt.prec = 260
        a, b, u, power = Dec(1), Dec("0.5").sqrt(), Dec("0.25"), 1
        for _ in range(10):
            c = (a+b)/2
            b, u, a = (a*b).sqrt(), u-power*(a-c)**2, c
            power *= 2
        theta = (a+b)**2/(4*u*D)
        for j in indices:
            exact_form = (j-(sine((2*j+h)*theta)-sine(h*theta))/(2*sine(theta)))/D
            assert abs(exact_form*(1 << B)-prefix(k, half, j)) < Dec("1.001")


def dyadic():
    for k in (5, 6, 7, 157, 162):
        phase_bound(k)
        for half in (False, True):
            N = (1 << k) - (1 if half else 2)
            top = 1 << (4*k+16)
            indices = (list(range(N+1)) if k <= 7 else
                       [0, 1, 2, N//3, N//2, N-2, N-1, N])
            cuts = [prefix(k, half, j) for j in indices]
            assert cuts[0] == 0 and cuts[-1] == top
            assert all(a < b for a, b in zip(cuts, cuts[1:]))
            decimal_test(k, half, indices)
            if k <= 7:
                for j in range(N):
                    assert sample(k, half, cuts[j]) == j
                    assert sample(k, half, cuts[j+1]-1) == j
            else:
                for u in (0, top//3, top//2-1, top-1):
                    j = sample(k, half, u)
                    assert 0 <= j < N
                    assert prefix(k, half, j) <= u < prefix(k, half, j+1)
        print("dyadic prefix and inversion tests", k)


def median_network(k, vals):
    """Explicit Boolean circuit for the real high word, excluding bit returns."""
    inp = list(vals)
    gates = 0

    def AND(x, y):
        nonlocal gates
        gates += 1
        return x & y

    for i, j in ((0, 1), (2, 3), (0, 2), (1, 3), (1, 2), (2, 4), (1, 2)):
        x, y = inp[i], inp[j]
        borrow = 0
        # Borrow in y-x. A final 1 selects a swap.
        for bit in range(k):
            a = 1 ^ ((y >> bit) & 1)
            b = (x >> bit) & 1
            borrow = a ^ AND(a ^ b, a ^ borrow)
        swap = sum(AND(borrow, ((x ^ y) >> t) & 1) << t for t in range(k))
        inp[i], inp[j] = x ^ swap, y ^ swap
    v = inp[2]
    flag = (v >> 1) & 1
    for i in range(2, k):
        flag = AND(flag, (v >> i) & 1)
    # Change the low pair to 01 when the upper k-1 bits are all one.
    v ^= (flag << 1) | AND(flag, 1 ^ (v & 1))
    assert gates == 15*k-1
    return v


def median():
    for k in (2, 3):
        M = 1 << k
        counts = [0]*M
        for vals in product(range(M), repeat=5):
            med = sorted(vals)[2]
            assert median_network(k, vals) == min(med, M-3)
            counts[med] += 1
        # The same five-word law one bit wider supplies the simulator.
        for j in range(M+1):
            assert sum(counts[:j]) == 10*j**3*M*M-15*j**4*M+6*j**5
    for k in (157, 162):
        M = 1 << k
        for x in (0, 1, M//3, M//2, M-3, M-2, M-1):
            for w in ((x,)*5, (M-1, 0, M-3, x, 1), (x, x, M-1, 0, x)):
                assert median_network(k, w) == min(sorted(w)[2], M-3)
        # Clipping probabilities in either law, and lower endpoint comparison.
        assert 10*2**3 == 80 and 10*F(3, 2)**3 <= 80
        assert (sqrt_up(F(5, 2))+2*sqrt_up(F(160, M)))**2 < F("2.500001")
        lb = F("3.141")**2/4*(1-F(1, M*M))**2
        assert F("2.500001") < F("1.014")*lb
        print("median profile k, input bits, ANDs, matching bits, extra checked bits",
              k, 5*k, 15*k-1, k, 31*k-2)


def dimensions():
    for b in (293, 298):
        k = 455-b
        M = 1 << k
        L = 1 << (b+1)
        N, d = P-L+2, L-2
        assert (M-2)*d < N < (M-1)*d
        assert L*M-P == 31*2**228-1
        assert (M-1)*L-1 < P
        # Both extremal shifts are legitimate with the real and simulated words.
        for a, r in product((1, L//2, L-1), (0, 1, L-2, L-1)):
            c = a+r+L*(M-3)
            v, y = divmod(c, L)
            assert 0 <= c < P and v == M-3+int(y < a) and (y-r) % L == a
    # Exhaust every endpoint-chain partition and conditional carry in toy fields.
    for b, k in ((6, 3), (7, 4), (8, 5)):
        M, L = 1 << k, 1 << (b+1)
        p = L*M-3*M
        N, d = p-L+2, L-2
        lengths = [len(range(j, N, d)) for j in range(d)]
        assert set(lengths) == {M-2, M-1} and sum(lengths) == N
        for a in range(1, L):
            for r in range(L):
                carry, y = divmod(a+r, L)
                assert (y-r) % L == a and carry == int(y < a)
                assert a+r+L*(M-3) < p and y+L*(M-2) < p
    print("endpoint-chain lengths and no-wrap bounds checked")


def unequal_words():
    """Direct count enumeration. The arithmetic ceiling is proved by a series."""
    for H in (2, 4, 8, 16, 32, 64):
        counts = [0]*(4*H-1)
        for a, b, c in product(range(H), range(H), range(2*H)):
            counts[a+b+c] += 1
        assert sum(counts) == 2*H**3 and not counts[-1]
        assert counts[:-1] == counts[-2::-1]
        upper, lower = F(0), F(0)
        for j, a in enumerate(counts):
            b = counts[j-1]
            s = min(j, 4*H-2-j)
            if s < H:
                i = s+1
                assert abs(a-b) == i and a+b == i*i
            else:
                i = 2*H-1-s
                assert abs(a-b) == i and a+b == 2*H*H-i*i
            u = F((a-b)**2, (a+b)**2)
            lower += (a+b)*u/8
            upper += (a+b)*(u/8+u*u/4)
        # Include the M^2 scaling and both tails of the actual distribution.
        lo, hi = F(8, H)*lower, F(8, H)*upper
        assert F("2.4929009")-F(2, H) < lo <= hi < F("2.492901")+F(12, H)
    # Sum through r=36, omitting no more than 2^-36 before doubling.
    total = 2*sum(tiny(r)/(2*r+1) for r in range(37))
    for k in (157, 162):
        M = 1 << k
        H = M//4
        assert M == 4*H
        assert F("2.4929009") < total-2*F(1,H)
        assert total+2*tiny(36)+F(12,H) < F("2.492901")
        lb = F("3.14159")**2/4*(1-tiny(2*k))**2
        assert F("2.492901") < F("1.01034")*lb
        assert 2*(k-2)+(k-1) == 3*k-5
        print("unequal words k, arithmetic bits, extra checked bits", k, 3*k-5, 0)
    print("translation cost times M^2 between 2.4929009 and 2.492901")


def totals():
    e = lifts()+masks(3, selection(), scalar()[0])
    # Proposition 37. In discard only, nongenerators may use 24 ring draws.
    # Charge all extra expected recovery operations as wide when recovery is used.
    discard = 1024*(16*3+21*1182*F("0.0000154"))
    recovery = 1024*16*3+16*F("120.01")
    assert max(discard, recovery) < 51073
    weighted = 51073+F(3756292, 1024)
    assert weighted < 54742
    assert (1+4*tiny(157))*F(22, 7)**2/4 < F("2.500001")
    online = sqrt_up(F("2.500001")*weighted)*tiny(157)+64*tiny(256)
    check("nonwrapping pad and authentication", online, "148.4")
    check("exact solver plus conversion", e+online, "140.46")
    smaller = sqrt_up(F("2.492901")*weighted)*tiny(157)+64*tiny(256)
    check("unequal words and authentication", smaller, "148.47")
    check("exact solver plus unequal words", e+smaller, "140.46")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    dimensions()
    dyadic()
    median()
    unequal_words()
    totals()
    print("BOUNDED PAD PROFILE PASS")
