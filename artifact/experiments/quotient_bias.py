"""One exact prime and the bias bounds on its table partners. Appendix U.
Integer/rational checks. Displayed log2 values are only diagnostics.
"""
from fractions import Fraction as F
from hashlib import shake_256
from math import gcd, isqrt, log2
from gaussian_pair import S, PI, ZERO, interval, add, mul, expc
from discrete_tail import v
from exact_public import determinant_adjugate
from parent_denominator import complete_and_check
from proposal_mass import counts, trig, weights
from norm_gap import theta

q = 12289
d = 256
pi = F(PI[1], S)
coefficients = [-11, 10, 17, -17, -11, -16, 17, -3, 3, -17, -14, -9, 7, 4, 8, -17, 16, 4, -13, 17, 16, -16, 3, 11, 5, 17, 17, 17, 17, -17, -1, -17]
p = 927244860812305260572354033046024184267383217002024631080641
order_certificate = {
    5: (2, [2]),
    3: (2, [2]),
    13: (2, [2, 3]),
    7: (3, [2, 3]),
    43: (3, [2, 3, 7]),
    79: (3, [2, 3, 13]),
    317: (2, [2, 79]),
    19: (2, [2, 3]),
    313: (10, [2, 3, 13]),
    463867: (12, [2, 3, 13, 19, 313]),
    11: (2, [2, 5]),
    661: (2, [2, 3, 5, 11]),
    4861: (11, [2, 3, 5]),
    48611: (2, [2, 5, 4861]),
    64263743: (5, [2, 661, 48611]),
    61: (2, [2, 3, 5]),
    21961: (17, [2, 3, 5, 61]),
    37: (2, [2, 3]),
    41: (6, [2, 5]),
    83: (2, [2, 41]),
    167: (5, [2, 83]),
    2372737: (7, [2, 3, 37, 167]),
    94909481: (3, [2, 5, 2372737]),
    449: (3, [2, 7]),
    17: (3, [2]),
    14897: (3, [2, 7, 19]),
    1012997: (2, [2, 17, 14897]),
    6077983: (5, [2, 3, 1012997]),
    131: (2, [2, 5, 13]),
    263: (5, [2, 131]),
    189361: (11, [2, 3, 5, 263]),
    895357: (6, [2, 3, 7, 11, 17, 19]),
    1017274181263: (3, [2, 3, 189361, 895357]),
    10172741812631: (13, [2, 5, 1017274181263]),
    61036450875787: (2, [2, 3, 10172741812631]),
    333138702701424910863659: (2, [2, 449, 6077983, 61036450875787]),
    6943633674033199815981339195609498191: (7, [2, 5, 21961, 94909481, 333138702701424910863659]),
    927244860812305260572354033046024184267383217002024631080641: (3, [2, 5, 13, 43, 79, 317, 463867, 64263743, 6943633674033199815981339195609498191])
}


def prove_prime(n):
    if n == 2:
        return
    a, primes = order_certificate[n]
    assert n > 2 and 1 < a < n and pow(a,n-1,n)==1
    k = n-1
    for l in primes:
        assert 1 < l < n and k%l == 0
        prove_prime(l)
        assert gcd(pow(a,(n-1)//l,n)-1,n)==1
        while k%l == 0:
            k //= l
    assert k == 1


def ex(x):
    return F(expc((interval(x),ZERO))[0][1],S)


def survey():
    prove_prime(p)
    assert p%128==65 and pow(p,16,1024)==1 and pow(p,8,1024)!=1
    assert len(coefficients)==32 and sum(c*c for c in coefficients)==5599
    assert p==determinant_adjugate(coefficients)[0] and 2**3187<p**16<2**3188
    # Embed into the full ring. One verified example for nonemptiness.
    f = [0]*512
    f[::16] = coefficients
    z = shake_256(b"lambe-bias-2/0").digest(512)
    g = [(1-2*(a&1))*(4 if j<221 else 5) for j,a in enumerate(z)]
    F0,G0 = complete_and_check(f,g)
    assert max(map(abs,F0+G0))==109
    u = []
    for j in range(1,32,2):
        a = b = ZERO
        for i,c in enumerate(coefficients):
            x,y = expc((ZERO,mul(PI,interval(F(i*j%64,32)))))
            a,b = add(a,mul(interval(c),x)),add(b,mul(interval(c),y))
        u.append(F(add(mul(a,a),mul(b,b))[0],S))
    print("diagnostic min power", float(min(u)))
    assert min(u) > 5000 and 16*16==d
    assert sum((q/t)**2 for t in u) < 16*F("2.20")**2
    print("PASS Lucas certificate, embedding, norm, moment and eligible partner")
    return [t/(512*v) for t in u]


def bias():
    trig()
    assert all(x*10000**(i*i) <= 6450*9705**(i*i) for i,x in enumerate(weights))
    assert 24**256 < p**16
    rho = theta(F("0.0295")*5000)**512
    assert rho < F(1001,1000)
    # All 32 conjugates. C failure includes nonunits in the quotient.
    loss = 2*32*F(6450,65536)**512*rho
    assert loss < F(1,2**1700)
    # Theorem 33 with gcd factor one, including the normalised parity factor.
    T0 = F(6450,65536)+F(2,10**4)
    k = 22
    root = F(1+isqrt(k*S*S),S)
    bound = 4*p**8*T0**512*rho*ex(2*pi*F("2.20")*root)
    print("diagnostic bias",k,log2(bound))
    assert 3*bound < F(1,2**20)
    return loss,bound


def short():
    # Exact sum of squares through 16822-5599 with odd parity.
    V = [counts[0]**512]
    for k in range(1,16822-5599+1):
        u = sum((513*j*j-k)*counts[j]*V[k-j*j]
                for j in range(1,min(17,isqrt(k))+1))
        a,r = divmod(u,k*counts[0])
        assert r==0 and a>=0
        V.append(a)
    loss = 1-F(sum(V[1::2]),2**8191)
    print("diagnostic short failure",log2(loss))
    return loss


def laplace(a,t):
    # Convex trapezoid majorant on [0,16] plus the exponential tail.
    def sample(j):
        x=F(j,32)
        return ex(t/(a+x)-x)
    return (sum(sample(j) for j in range(1,512))+
            (sample(0)+sample(512))/2)/32+sample(512)


def ortho(A,t):
    beta = F(72107278641426,2**32)*512*v/q**2
    # One input polynomial, at Appendix O variance. The 16 conjugate
    # pairs repeat 16 times. Apply Theorem 29 at geometrically averaged scales.
    assert 2*F(PI[0],S)**2*v > 324
    origin, dual = F(1),F(1)
    for a in A:
        assert (1+t/(a*a)) <= 5
        origin *= laplace(a,t)*ex(-t*beta)
        dual *= ex(t/a-t*beta)
    err = 5**8*dual**16/2**360
    loss = 4*(origin**16+err)+F(1,2**30)
    print("diagnostic orthogonal failure",t,log2(loss),log2(origin**16),log2(err))
    return loss


def run():
    a = survey()
    b,y = bias()
    x = short()
    z = ortho(a,F(1))
    s = F(1,2**20)
    assert x < 3*s/5 and z < F(1,2**29)
    e = F(1,2**1700)+3*s/5+F(1,2**29)
    assert e < s and (s/3+e)/(1-e) < s
    assert b+x+z < e and (y+b+x+z)/(1-b-x-z) < s
    print("PASS loss and tilted conditional bias < 2^-20 through squared norm 22")


if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    run()
