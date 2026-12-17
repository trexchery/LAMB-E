"""Appendix K, rational certificate for bounded private recovery.
Upper bounds on circuit shape, never a measured count of Boolean gates.
"""
from fractions import Fraction as F
from math import comb, factorial
from pathlib import Path
import sys

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"impl"))
import recovery as R
from tent_bounds import mask_bounds, lift_bounds, counts, tiny, check

n = 512


def binomial_upper(N,j):
    # Both ideal raw rejection probabilities are <= 1/32.
    return F(sum(comb(N,i)*31**(N-i) for i in range(j,N+1)),32**N)


def size():
    B, w = R.NBITS, R.WORD
    assert B == 3594 and w == 32768
    assert 16822**256 < 2**B and n*16822 < 2935**2 < 2**24
    assert 2935 < 2**12
    # F0,G0 and U times the Gram adjugate, coefficient one-norm exponents.
    raw = 14+B+(n-1)*12
    projected = raw+13+(n-1)*24
    assert (raw,projected) == (9740,22017)
    assert projected+14 < w-1 and 2*B < w-1
    assert F(72107278641426,1<<32) < 130**2 and 130+F(2935,2) < 2**11
    assert (3*2*9+2+3+2)*n*n < 2**24
    assert 2**24+32*(2*B+2)+512*n < 2**25
    assert (2**25)*64*w*w == R.SOLVE_AND == 2**61
    assert 2*B*32*B+2*B < R.BINARY_AND == 2**30
    assert R.SMALL == 65536
    assert 2**448 * factorial(448) > 2**3601
    assert 29*(1<<128)*R.SMALL < 2**149
    assert (2**149-1)**2 + 2**149-1 < 2**298
    assert 298 + 1 + 147 <= 455
    r = 2**128
    assert 29*r**2 + 30*r + r < 2**262
    assert (29*r**2+30*r+r)//r <= 30*r
    assert 4*447+116 <= 2048 < 1024+12288
    print("PASS private word and Boolean AND ceilings")


def certify():
    size()
    dr, ds, er, es = mask_bounds()
    lift, _, _ = lift_bounds()
    per, base = counts()
    assert (R.KR,R.RR,R.KS,R.RS) == (68,30,6,24)
    r, s = R.KR+R.RR-1,R.KS+R.RS-1
    assert (r,s) == (97,29)
    pi = F(2**26-4151,2**26)**n
    assert pi > F(31,32)
    assert pi*pi*F(3,4)*F(985,1000) > F(2,3) and F(6*32,31)<7
    # Compare every potential branch with the censored-uniform experiment.
    q0 = F(15,1000)
    ring = binomial_upper(r,R.RR) + sum(F(comb(R.KR,i),2**R.KR)*q0**min(i,R.KR//2)
                                         for i in range(R.KR+1)) + r*(dr+er)
    # The same conclusion for every proposal passing the early tests.
    # d <= min(norm f, norm g). M counts multiples of d in the keep interval.
    assert 8411**256 < 2**3338
    assert (31<<3596)//2**3338 > 2**262
    z = F(1,32)+tiny(262)
    # Upper tail by a first term and decreasing ratio bound.
    tail = comb(s,R.RS)*z**R.RS/(1-s*z/(R.RS+1))
    scalar = tail+F(64,5*65535**5)+s*(ds+es)
    check("private solution, any entry",ring,"66.40")
    check("binary gcd, any entry",scalar,"76.32")
    # A failing small divisor test implies divisibility of the six
    # quotients by that divisor. Compare their count in [0,447].
    odd = sum((F(1,p)+tiny(262))**6 for p in range(3,101))
    odd += F(64,5*100**5)+447*s*(ds+es)
    extra = scalar*R.BINARY_AND+ring*R.SOLVE_AND
    assert odd < F(172,100000) and extra < F(24,1000)
    paid = 4*(1+odd)+116+59*scalar+(1024+12288)*ring
    good = 4*odd+(116+59)*scalar+(1024+12288)*ring
    assert paid < F(12001,100) and good < F(69,10000)
    print("recovery-core ANDs excluding conversions, unconditional by entry",float(extra))
    print("extra calls apart from masks, any/coprime",float(paid),float(good))
    late = 3*(dr+er)+7*(ds+es)
    stat = lift+16*late
    # Count the 59 calls of the binary gcd even if a smaller path is taken.
    # 1024 six-bit decompositions and 1024 twelve-bit returns (one per bit).
    # S8 and the private solver exclude one another. Charge the public
    # divisor tests against the resulting deterministic slack.
    assert 4*447+116+max(2048,13312) <= 2048+13312
    cap = base+16*((r-24)*per["S5"]+(s-12)*per["S11 mask"]+59+1024+12288)
    assert cap == 19919664 and 2*cap == 39839328 < 40000000
    print("conversion ceiling",cap,"two charges",2*cap)
    check("bounded recovery interaction",stat,"135.79")
    check("full pads, ideal preprocessing",stat+64*tiny(256),"135.79")
    check("interval pads, ideal preprocessing",stat+64*tiny(256)+cap*tiny(147),"122.75")
    check("mixed pads, ideal preprocessing",stat+64*tiny(256)+base*tiny(147),"123.01")
    check("conditional network, two charges",stat+2*cap*tiny(147)+tiny(123),"121.24")
    print("PASS bounded recovery inequalities")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    certify()
