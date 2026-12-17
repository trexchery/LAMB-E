"""Short vectors for a *uniform* ratio. Certify Appendix J using integers only.
The optional last check also redoes the looser volume/packing handoff estimate.
"""
from fractions import Fraction as F
from math import comb, factorial, isqrt, log2

n, q, C = 512, 12289, 16822
m = 2*n
zmax = 264


def bits(x):
    # diagnostics only
    return log2(x.numerator)-log2(x.denominator)


def window():
    # Outward dyadic rounding of the finite theta sum. All coordinates are <= 129.
    r = F(97,100)
    assert isqrt(C) == 129
    scale = 1 << 64
    def up(x):
        return F(-(-x*scale//1),scale)
    theta = 1+2*sum(up(r**(j*j)) for j in range(1,130))
    assert theta <= F("10.16")
    assert F("10.16")**m < 281**n*r**C
    print("theta upper",float(theta),"window factor < 281")


def count():
    assert (q-1) % m == 0 and all(q % j for j in range(2,isqrt(q)+1))
    assert q**(2*zmax) <= C**n < q**(2*(zmax+1))
    terms = []
    for z in range(zmax+1):
        d = n-z
        info = (1 if z == 0 else n)*281**d
        cap = F((m+1)*4*m*(2*C)**n,q**(2*z))
        terms.append(F(comb(n,z),m*q**d)*min(info,cap))
    xi = sum(terms)
    assert terms[0]*2**2800 < 1
    assert xi**5*2**6493 < 1
    assert 4112*64*xi < F(1,2**1280)
    print("worst z",terms.index(max(terms)),"log2 unit, all",bits(terms[0]),bits(xi))
    print("PASS uniform ratio bound < 2^-1298.6; 4112*64 times bound < 2^-1280")


def volume_check():
    # Independent verification of the original (unimproved) union bound.
    # pi < 355/113 follows e.g. from alternating Machin sums.
    def atan(u,k):
        return sum(F((-1)**i,(2*i+1)*u**(2*i+1)) for i in range(k+1))
    assert 16*atan(5,10)-4*atan(239,3) < F(355,113)
    s = 10**6
    g = F(1+isqrt(C*s*s),s)
    vol = (g+16)**m*F(355,113)**n/factorial(n)
    assert vol**50 < 2**216487
    def lower(z):
        lo,hi,t = 0,130*s,q**z*s**n
        while hi > lo+1:
            i = (lo+hi)//2
            if i**n <= t:
                lo = i
            else:
                hi = i
        assert lo**n <= t < hi**n
        return F(lo,s)
    terms = [F(comb(n,z),q**(n-z))*min(vol,(1+2*g/lower(z))**m) for z in range(zmax+1)]
    x = len(terms)*max(terms)
    assert x**25*2**5034 < 1
    print("volume alone log2",bits(vol),"max at",terms.index(max(terms)))
    print("PASS original volume/packing union bound < 2^-201.36",bits(x))


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    window()
    count()
    volume_check()
