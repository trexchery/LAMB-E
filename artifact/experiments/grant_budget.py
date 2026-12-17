"""LAMB-E, Appendix AB. Refinements with the same T2 tapes and counters.

Run with stopped_bounds, pad_profile, proposal_mass and site_pair. This
script verifies arithmetic implications of their proved bounds, not the
Fourier analysis or the security of any implementation of the ideal calls.
Exact comparisons only. Displays of base-two logarithms are diagnostic.
"""
from fractions import Fraction as F
from math import factorial, gcd, log2

from tent_bounds import check, sqrt_up, tiny, up

n, q, cap = 512, 12289, 16822
gmax, sessions = 16, 64
entries = sessions + gmax
rate = F(".08739")           # I, S, O only. The fifth predicate is never dropped.
es, er = tiny(148), tiny(157)
point_cap = 1 << 21
L = 31 << 3596
zeta = (1+tiny(60))*tiny(3819)
L0 = 2935*(q-1)
couple = entries*n*L0*tiny(175)


def report(what, amount):
    print(f"{what:42} {log2(amount):13.8f}")


def scalar_square():
    # v(x)=2*x^3/3-x^4 is increasing on [0,1/2].
    assert F(2,3)*tiny(3)-tiny(4) == F(1,48)
    assert 16*(F(1,48)+F(1,600)) == F(".36")
    # D=2 divides every possible H. Otherwise D >= 1^2+3^2.
    assert (1 << 75) % 2 == 0 and 3**2+1 == 10
    assert cap**256 < 1 << 3594 and 124*(1 << 3594) == L
    pi = F(31,32)
    assert pi/(1-pi) == 31
    return pi*(F(".36")+F(1,124)+F(31,124**2))


def columns_test():
    # Use exact integer offsets on a mix of boundary and nonboundary grids.
    # Recompute p2 by direct convolution, keeping centering and all endpoints.
    cases = 0
    for a in range(1,10,2):
        for b in range(1,10,2):
            if gcd(a,b) != 1:
                continue
            D, A = a*a+b*b, a+b
            phi = a * pow(b,-1,D) % D
            assert gcd(phi,D) == 1
            width = 3*A+5
            for i,j in ((0,0),(1,3),(3,3),(0,2)):
                offsets = []
                for u in range(-A,A+1):
                    for v in range(-A,A+1):
                        if 0 <= 4*(a*u-b*v)+D*i < 4*D and 0 <= 4*(b*u+a*v)+D*j < 4*D:
                            offsets.append((u,v))
                assert len(offsets) == D
                lo, hi = min(u for u,v in offsets), max(u for u,v in offsets)
                assert hi-lo < A
                cols = {}
                for c in range(width):
                    for u,v in offsets:
                        k = (c+u,(phi*c+v)%D)
                        assert k not in cols
                        cols[k] = c
                for k in range(hi,width+lo):
                    assert all((k,v) in cols for v in range(D))
                for H in (D,D+2,2*D-2,2*D+4,3*D-D//2+1):
                    counts = [0]*D
                    for x in range(H):
                        for y in range(H):
                            counts[(x+y-H)%D] += 1
                    z = [D*p-H*H for p in counts]
                    r = min(H%D,(-H)%D)
                    assert sum(z)==0 and max(map(abs,z))==r*(D-r)
                    assert 3*sum(v*v for v in z) == D*D*(2*r**3+r)-3*D*r**4
                    s = [sum(z[(phi*c+v)%D] for u,v in offsets) for c in range(width)]
                    bnd = max(map(abs,z))**2
                    assert abs(sum(s)) <= D*A*max(map(abs,z))
                    assert sum(x*x for x in s) <= width*D*sum(x*x for x in z)+D*D*A*bnd
                    cases += 1
    print("scalar columns and quadratic identities, exact cases",cases)


def moment_prices():
    w = (6450,6257,5712,4905,3963,3014,2157,1452,919,
         549,307,162,81,37,17,7,3,1)
    def m(j):
        return F(2*sum(v*i**j for i,v in enumerate(w)),65536)
    for j in range(1,9):
        assert m(2*j)*factorial(j)*2**j <= factorial(2*j)*17**j
    assert (2*8+1)*17 >= 17**2
    # Price the skew from restricting the symmetric pair to invertible f.
    v = 2*n*(m(4)-m(2)**2)
    assert sqrt_up(v)/2 < 372
    delta = 2*((1+F(".1")+F(".9")/8)/2)**256
    assert delta < tiny(183)
    skew = n*(F(372,q) + cap*delta)
    assert (cap+skew/rate)/2 < 8500
    assert 2*9 < n and 256 < n
    ninth = factorial(10)*(17*n)**9/rate
    assert (n//2)*ninth < 114000**9
    assert cap**7*ninth < 35000**16
    moment = 1
    for i in range(256):
        moment *= 17*(n+2*i)
    assert moment <= (17*767)**256
    print("lift skew and spectral moments checked")
    return 2*(17*767)**256/rate


def jitter():
    # q^2 times the inverse trace average is strictly below the cutoff.
    assert 72107278641426*8900 < 2**32*q**2
    assert 789**2 < 70*8900
    # Norm of a vector in the positive cube in any complex embedding.
    x = F("3.14159")/(2*n)
    assert (x-x**3/6)*n*F(".637") > 1
    eps = tiny(43)
    sigma2 = F(1,12*789**2)
    ms = sigma2+(1+eps)**2*(sqrt_up(sigma2)+2*eps+F(1,8900)+er)
    assert ms < F(".00048")
    # E||A||_1 per n^2. Coefficient of M and of ||D*1||_2/sqrt(n).
    alpha = sqrt_up(F(1,12*n))+F(".637")*sqrt_up(F(".00048"))
    beta = F(".637")/2
    assert alpha < F(".027")
    assert alpha*114000+beta*35000 < 14200
    print("jitter and rounding coefficients",float(ms),float(alpha),float(beta))
    return alpha, beta


def rounding(R, norms):
    # Linear costs evaluated under the auxiliary distribution. Couple only
    # a bounded expectation back, without changing the simulated service.
    def scalar(t):
        return zeta*((1 << 3600)+(1 << 74)*t*(1+tiny(149))/3)+4*tiny(192)
    def ring(t):
        return 2*n*((1+tiny(43))*tiny(308)+n*t*tiny(187)+tiny(187))
    a_s = scalar(norms)
    a_r = ring(14200)
    assert a_s < 5*tiny(192)
    worst = gmax*(R*ring(point_cap)+7*scalar(cap**256))
    discrepancy = couple*worst
    assert discrepancy < tiny(260)
    cost = gmax*(R*a_r+7*a_s)+discrepancy
    report("sum of rounding charges",cost)
    return up(cost)


def lifts(c):
    # The real variable x in [0,1] is the unknown conditional good mass.
    # (80-16*c*x) sqrt(x) is increasing, also for c=0 and c=1.
    assert 0 <= c <= 1 and entries-3*gmax > 0
    m = entries-gmax*c
    # Exact second moment of the rows from Appendix W, checked there.
    C = sqrt_up(F(4216001,12583936))
    assert gmax <= entries//2 and gmax*(entries-gmax)==32**2
    S = C*(gmax//2+32*sqrt_up(F(1,12*n)))
    a,b = m*q*C*tiny(176), q*q*S*tiny(189)
    # Split away the +1 for the non-symmetric good subset.
    f2,g2 = 8500, cap-8500
    assert a*a*g2 > b*b*f2
    first, last = n*(a*sqrt_up(F(f2))+m*tiny(176)), n*b*sqrt_up(F(g2))
    worst = n*L0*(entries*tiny(175)+gmax*q*tiny(188))
    discrepancy = couple*worst
    assert discrepancy < tiny(259)
    report("first vector",first)
    report("last vector",last)
    report("price of the auxiliary lift comparison",discrepancy)
    return up(first+last+discrepancy)


def masks(R):
    r = scalar_square()
    assert F(6,1)/(F(31,32)-es) < 7
    assert F(31,32)**2*F(3,4)*F(".985")-2*er > F(2,3)
    assert 1/(1-gmax*(97+29)*32*es) < 1+tiny(128)
    phi = gmax*(32*R*er**2+7*r*es**2)
    d = (1+tiny(128))*sqrt_up(phi)/2
    report("likelihood charge for both masks",d)
    return up(d)


def online(e, recovery):
    # Proposition 37 with Theorem 43 in place of Theorem 23.
    starts = entries/(rate*(1-tiny(218)))
    assert starts < 916
    print("starts",float(starts))
    nf = F(".0000154")*starts
    late = 2048+17960+1025+2877
    setup = entries*32768+gmax*(late+3*2561+7*627)
    extra = gmax*F("120.01") if recovery else 21*2561*nf
    middle = F(".959203")+929*F(".506845")
    intervals = setup+extra+starts*middle
    all_conv = intervals+starts*(512+F(2048,3)+512*F(".959203"))
    assert all_conv < 5174216 and intervals < 3630992
    wide = 1024*48+(gmax*F("120.01") if recovery else 21*1024*nf)
    weighted = wide+intervals/1024
    print("mean conversions, interval subset, weighted",*[float(x) for x in
          (all_conv,intervals,weighted)])
    assert wide < 51073 and 51073+F(3630992,1024) < 54619
    auth = 64*tiny(256)
    check("online, intervals plus authentication",e+auth+3630992*tiny(147),"125.20")
    check("online, three equal words",e+auth+sqrt_up(F(3*3630992))*tiny(155),"141.02")
    check("online, unequal words",e+auth+sqrt_up(F("2.492901")*54619)*tiny(157),
          "141.35" if recovery else "141.34")
    check("conditional, two charges plus residual",e+2*5174216*tiny(147)+tiny(123),
          "122.30")


def run():
    columns_test()
    norms = moment_prices()
    jitter()
    for typ,R,c in (("admissible",24,0), ("exact",3,F(".98290")), ("recover",3,1)):
        print(typ)
        e = rounding(R,norms)+masks(R)+lifts(c)
        check(typ+" arithmetic upper bound", e,{
            "admissible":"141.04","exact":"141.35","recover":"141.36"}[typ])
        if R==3:
            online(e,c==1)
    print("PASS stopped exposure, scalar columns and rounding estimates")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    run()
