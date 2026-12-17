"""Rational checks for the finite, reserved LAMB-E profile. No experiment-derived rates."""
from fractions import Fraction as F
from math import comb, isqrt, log2


def prime(p):
    return p >= 2 and all(p % d for d in range(2, isqrt(p)+1))


def tail(trials, threshold, prob):
    return sum(comb(trials,i)*prob**i*(1-prob)**(trials-i) for i in range(threshold,trials+1))


def odd_factor():
    m = 2**26-4151
    B = 2*m
    assert (512*m*m)**256 < B**579
    # After fixing each parity, one coefficient can be restricted to a stride-two interval.
    kmax = B//1024
    assert kmax < 128*2**10
    split = sum((F(512,1024*k+1)+F(1024,B))**2 for k in range(1,129) if prime(1024*k+1))
    split += F(1,4*128)+10*F(1024,B)+kmax*F(1024,B)**2
    assert not any(prime(p) and pow(p,2,1024)==1 for p in range(3,1535,2))
    quad = F(256**2*3**4,3*1534**3)
    # For larger residue degrees multiply unconditional probabilities by at most four.
    rem = 0
    for r in range(2,9):
        f, a = 2**r, 2**(10-r)-1
        rem += 4*(512//f)**2*F(2,a)**(2*f)*(1+F(a,2*f-1))
    large = F(578*1024,B)
    small_gram = F(256*16,B**2)
    bad = split+quad+rem+large+small_gram
    print("odd pair contributions",*(float(v) for v in (split,quad,rem,large,small_gram,bad)))
    assert bad < F(15,1000)
    return F(15,1000)


def acceptance():
    bad = odd_factor()
    keep = F(2**26-4151,2**26)**512
    matching = sum(comb(16,j)*bad**min(j,8) for j in range(17))/2**16
    ring = (1-tail(24,9,1-keep))*(1-matching)
    assert ring > F(999980,10**6)
    # Each scalar is uniform on a consecutive interval of even length L.
    L = 31*2**3596
    odd = sum((F(1,j)+F(1,L))**6 for j in range(3,101,2) if prime(j))
    odd += F(64,5*100**5)
    scalar = (1-tail(12,7,F(1,32)))*(1-F(1,64)-odd)
    print("ideal ring, scalar, joint lower",float(ring),float(scalar),float(ring*scalar))
    assert scalar > F(982,1000) and ring*scalar*(1-F(1,2**60)) > F(982,1000)
    # Disjoint *raw* pairs, not conditioned on previously selected values.
    assert keep**2*F(3,4)*(1-bad) > F(2,3) and F(6*32,31)<7


def decision():
    # Centred fundamental tiles, conjugate-pair Gram bound.
    d = 6083256
    assert 360625**2 > 2*255**2*10**6 and 361625*16822 < 1000*d
    x = F(512*(4151+d//2),2**104)
    u = x/(1-x)
    v = F(3,2**74)
    rho = 1+F(1,2**58)
    # Only good proposals under the uniform comparison process pay a density cost.
    for R,S in ((24,12),(3,7)):
        second = rho**2*16*(R*32*u*u+S*31*v*v)
        print("mask counts, log2 half RMS",R,S,log2(second)/2-1)
        assert second < 4*(F(1,2**(66 if R==24 else 67))-F(1,2**134))**2


def strict():
    cap = 15107584+4176*(1024-F(2048,3))
    assert cap == 4176*(1024+1024+930)+80*32768+16*(24*2561+2048+17960+1025+2877+12*570)
    assert 2*cap <= 40000000
    eps = 2*cap/2**147+F(1,2**134)+F(1,2**123)
    assert eps < F(1,2**121)
    authentication = F(64, 2**256)
    prime = (2**228-31)*2**228+1
    assert 2**256 < prime and 2**308+2**454 < prime
    online = F(1,2**134) + cap/2**147 + authentication
    assert online < F(1,2**121)
    print("ideal resources: authentication, interval transfer log2", log2(authentication), log2(online))
    shortage = tail(1024,513,F(1,4))
    print("strict calls, masks, log2 total, log2 shortage",cap,2*cap,log2(eps),log2(shortage))
    assert shortage < F(1,2**218)


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    acceptance()
    decision()
    strict()
    print("PUBLIC AND STRICT CERTIFICATES PASS")
