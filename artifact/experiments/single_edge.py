"""One coordinate at a time. Finite certificates for Theorem 42.

The oracle here is mathematical. There is no materialization of fibres,
search over keys, or computational distinguishing claim. The two-root
factor comes from public_opening.py and the four families from Appendix Y.
"""
from fractions import Fraction as F
from math import comb, isqrt
from public_opening import ALPHA, N, Q, T, CAP, pow_check
from shifted_family import orbits


def primes(q):
    return [x for x in range(1+q//2,q) if all(x%d for d in range(2,isqrt(x)+1))]


def small_test():
    # Keep signed evaluations, prime-square multiples and both edges.
    # Indicator of each residue class, scaled by q-1. This checks the
    # centering even for sets different from the two-coset lists.
    q, t, limit = 11, 128, 29
    b = (q-1)*limit
    assert limit*4 < q*q and q*t > 2*b+q
    ps = primes(q)
    assert ps == [7]
    def value(x,c):
        if abs(x)>b or x%q==0:
            return 0
        cost = v = 0
        for p in ps:
            u = x
            while u%p == 0:
                cost += 1
                u //= p
                v += (q-1)*(x//p % q == c)-1
        return v if cost <= 2 else 0
    for c in range(1,q):
        def diff(y):
            return value(y,c)-value(y-q*t,c)-value(y+q,c)+value(y+q-q*t,c)
        for s in range(-limit,limit+1):
            if s%q:
                raw = [r*s for r in range(1,q)]
                signal = len(ps)*((q-1)*(s%q == c)-1)
                assert sum(value(x,c) for x in raw)==signal
                assert sum(diff(x+q*i) for x in raw for i in range(t))==2*signal
    print("PASS signed toy, all nonzero residues, both edges and repeated prime")


def tangent(l):
    # Probability of hits on 25 fixed roots by Theorem 29, summed
    # against the upward table domination. Use C(l,24) for slope.
    assert (2*Q**25)**33 < 2**(352*32)
    assert 2*F(3141,1000)**2*F(167,10) > 324
    assert 2*F(22,7)*F(167,10) < 105
    assert 2048*6 == Q-1
    envelope = (105*ALPHA**2)**256
    fact = comb(N,25)*envelope*(1+F(1,256))*F(2048,Q)**25
    slope = comb(l,24)
    assert slope>0
    a = 1-F(l,N)+F(comb(l,25),N*slope)
    charge = fact/(N*slope)
    for j in range(N+1):
        assert 1-F(j,N) >= a-F(comb(j,25),N*slope)
    return a,charge


def main():
    if not __debug__:
        raise RuntimeError("enable assertions")
    small_test()
    m = len(primes(Q))
    assert m==668
    assert N*CAP < 2935**2
    L = 2935*(Q-1)
    B = (Q-1)*L
    assert 4*L < Q**2 and 2*B+Q < Q*T
    assert F((N-1)*(4*B+3*Q),Q*T)<F(1,2**138)
    c = F(N*m,4*T*(Q-1))*(1-F(1,2**138))
    # All four orbits and their exact table probabilities. The good
    # submass is lower bounded by the calculation in shifted_family.py.
    G = sum(x for x,k in orbits())
    assert G*2**1983 < F(64,10)
    a,b = tangent(158)
    mass = a*F("49.901974480")-b*F(64,10)*2**17
    print("slope test 158, weighted good mass * 2^2000 * 10^6 >",int(mass*10**6))
    assert mass > F("34.4")
    D = F("34.4")/2**2000
    A = c*D
    # Optimize max(A/p, C0(1-M/p)) exactly at p=M+A/C0.
    M = F("0.575")/2**1774
    C0 = F(9,50)*F(m*m-4*m-2048,(Q-1)**2)*comb(N,2)*(1-F(1,2**138))/(2*T*T)
    assert 0 < M+A/C0 < 1
    pow_check(A/(M+A/C0),3923,10,lower=True)
    # As in Theorem 41 the delivery probability divided by p is
    # at least 15.999 for p<=2^-100. Above, use the pair estimate.
    eps = F(1,2**100)
    assert 16*(1-F(1,2**200))*(1-8*eps) > F("15.999")
    assert 15*C0*(eps-M) > 16*A
    pow_check(A*F("15.999"),21631,10,lower=True)
    print("lower bounds > 2^-392.3 conditional, > 2^-2163.1 visible")
    for bits,l,num in ((40,312,17357),(20,184,17285),(10,142,17268)):
        a,b = tangent(l)
        x = a-b*2**bits
        print("if p >= 2^-"+str(bits), "outside fraction *10^6 >",int(x*10**6))
        pow_check(c*x,num,100,lower=True)
    print("PASS 25-root factorial moment and one-coordinate comparison")


if __name__=="__main__":
    main()
