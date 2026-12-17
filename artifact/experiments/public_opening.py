"""Rational certificates for the public first-opening separation, Appendix Z.

The only external numerical inputs are the four-orbit parent mass from
shifted_family.py and the parameter inequalities in Sections 2 and 3.
No test of an estimated success probability is involved.
"""
from fractions import Fraction as F
from math import comb, isqrt

N, Q, CAP, T = 512, 12289, 16822, 2**175
LEVEL = 2048
ALPHA = F(6450, 65536)


def exp_lo(x, n=28):
    """Positive Taylor truncation. x is rational."""
    assert x >= 0
    y = F(1)
    for i in range(n, 0, -1):
        y = 1 + y*x/i
    return y


def exp_hi(x):
    # x in [0,1]. All terms starting at order 29 cost less than twice that term.
    assert 0 <= x <= 1
    a, b = exp_lo(x), exp_lo(x, 29)
    return 2*b-a


def pow_check(x, num, den=1, *, lower=False):
    assert x > 0 and num > 0 and den > 0
    a, b = x.numerator**den << num, x.denominator**den
    assert a > b if lower else a < b


def fixed_slot():
    # Coefficientwise table majorant. Enlarge to the entire integer lattice.
    v, a, tau = F(167,10), F(5,4), F(385,1000)
    table = [6450,6257,5712,4905,3963,3014,2157,1452,919,
             549,307,162,81,37,17,7,3,1]
    assert table[0]+2*sum(table[1:]) == 65536
    assert F(9705,10000)*exp_hi(1/(2*v)) < 1
    assert all(w*10000**(j*j) <= 6450*9705**(j*j) for j,w in enumerate(table))
    assert 72107278641426 < 16789*2**32
    assert 16789*256*N*v < 244*Q**2
    assert exp_lo(F(6932,10000)) > 2 and F(6932,10000)**2 < a*tau
    assert 2*F(3141,1000)**2*v > 329 and 2*F(22,7)*v < 105
    # Exact origin plus the two nonzero parts of the dual theta sum.
    h, t = 1/(1+a), F(329,256)
    b = 1/exp_lo(t)+h/exp_lo(h*t)
    assert b < F(53,100)
    assert 329*h > 146 and exp_lo(F(146,256))**256 > 2**210
    # For 0<x<=r, the tail divided by x^2 is increasing.
    r = F(1,2**210)
    assert (1+2*r/(1-r))**N-1-2*N*r < 2**21*r*r
    origin = (1-h)**256
    sum_tail = (1+h)**256*2**21*r*r
    assert sum_tail < F(1,2**263)
    assert 2*N*F(53,100)**256 + sum_tail < origin/100
    bound = 4*ALPHA**1024*105**256*exp_hi(tau)**244*F(101,100)*origin
    pow_check(bound,17858,10)
    power = LEVEL*bound
    pow_check(power,17748,10)
    print("fixed-slot mass < 2^-1785.8, one public list < 2^-1774.8")
    M = F(575,1000*2**1774)
    assert power < M
    return M


def outside():
    m = fixed_slot()
    # The four orbits in Theorem 40 have fewer than 2^20 second polynomials.
    D = F(499,10*2**2000)
    full = F(49901974480,10**9*2**2000)
    assert 3*2**18+2**17 < 2**20
    assert full - 4*2**20*LEVEL*ALPHA**1024 > D
    return m,D


def separation():
    m,D = outside()
    assert 4*CAP < 260**2 and 260**5 < Q**3
    # c <= 2/5 or c in [2/5,3/5], respectively. Use both endpoints
    # of the concave quadratic 2c(3/4-c).
    rho = F(9,50)
    assert 1-2*F(2,5) >= rho
    assert all(2*c*(F(3,4)-c) >= rho for c in (F(2,5),F(3,5)))
    primes = [r for r in range(Q//2+1,Q) if all(r%i for i in range(2,isqrt(r)+1))]
    L = 2935*(Q-1)
    assert N*CAP < 2935**2 and 4*L < Q**2 and 2*L*(Q-1) < Q*T
    n = len(primes)
    assert n == 668
    rate = rho*F(n*n-4*n-LEVEL,(Q-1)**2)
    B = L*(Q-1)
    assert 2*B+Q < Q*T
    eps = F((N-2)*(4*B+3*Q),Q*T)
    assert eps < F(1,2**138)
    c = rate*comb(N,2)*(1-F(1,2**138))/F(2*T*T)
    pow_check(c,3449,10,lower=True)
    pow_check(c*D/(D+m),5645,10,lower=True)
    print("large primes",n,"mismatching raw-pair probability >=",rate)
    print("conditional separation > 2^-564.5, factor before outside probability > 2^-344.9")
    # With honest fresh counters the first sixteen starts are possible
    # until the first success. A shortage occurs before the first release.
    k = F(sum(comb(1024,i)*3**i for i in range(512)),4**1024)
    assert k < F(1,2**200)
    # Use increasing 1-(1-u)^16 and decreasing (1-(1-u)^16)/u.
    z = (1-k)*(D+m)
    assert 0 < z < F(1,2**100)
    assert 16*(1-k)*(1-8*z) > F(15999,1000)
    pow_check(c*D*F(15999,1000),23353,10,lower=True)
    print("unconditional separation with a visible reveal or failure > 2^-2335.3")


def difference_test():
    # A toy exhaustive check for signed raw inputs and both mask edges.
    # Test all individual points. Linearity then gives every subset.
    q,t,lim = 5,4,4
    assert 2*lim+q < q*t
    for u in range(-lim,lim+1):
        for v in range(-lim,lim+1):
            count = {}
            for i in range(t):
                for j in range(t):
                    for a,b,sgn in ((0,0,1),(1,0,-1),(0,1,-1),(1,1,1)):
                        x,y = u+q*(i+a),v+q*(j+b)
                        # Expand both lower and upper edges as functions of
                        # disjoint indicator basis elements in the raw square.
                        for h in (0,1):
                            for k in (0,1):
                                p,r = x-h*q*t, y-k*q*t
                                if max(abs(p),abs(r)) <= lim:
                                    count[p,r] = count.get((p,r),0)+sgn*(-1)**(h+k)
            assert {k:w for k,w in count.items() if w} == {(u,v):4}
    print("PASS signed two-coordinate, two-edge difference identity, toy exhaustive check")


if __name__=="__main__":
    if not __debug__:
        raise RuntimeError("assertions required")
    separation()
    difference_test()
