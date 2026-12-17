"""Stopped T2 security and honest-key refinements. Python 3.10+, assertions on.

All inequalities are rational, integer or finite; log displays are diagnostic.
Run together with tent_prereqs, tent_bounds, recovery_bounds and the rate
lower certificate (early tests only). No empirical frequencies enter.
"""
from fractions import Fraction as F
from math import comb, factorial, log2

from tent_bounds import check, sqrt_up, tiny, up

n, q, cap = 512, 12289, 16822
starts, early, grants = 4176, 80, 16
er, es = tiny(157), tiny(148)


def report(label, value):
    print(f"{label:40} {log2(value):12.7f}")


def collision():
    W, r, sigma = 1 << 104, 6083256//2, 54221
    assert cap*2**21 <= 12*sigma**2
    x = 1+F(2*r, W)
    loss = up((4*n*r*sigma*x**(n-1)+4*comb(n, 2)*sigma**2*x**n)/W**2)
    check("single ring collision excess", loss, "157")
    # The maximum-norm radius follows from the deterministic row sum in section 4.
    assert (2*r-cap)**2 > 2*(255*cap)**2


def selection():
    weights = [6450,6257,5712,4905,3963,3014,2157,1452,919,
               549,307,162,81,37,17,7,3,1]
    assert 2*sum(weights)-weights[0] == 65536
    assert sum(weights[1::2]) == 16384
    for k in range(1, 9):
        m = 2*sum(p*j**(2*k) for j, p in enumerate(weights))
        assert m*factorial(k)*2**k <= 65536*17**k*factorial(2*k), k
    assert (2*8+1)*17 >= (len(weights)-1)**2
    t = F(19, 20*n*17)
    envelope = 256*4/(1-n*17*t)**2
    assert envelope == 409600
    M = 170000
    x = t*M
    assert 1 + F(starts, grants)*envelope < sum(x**j / factorial(j) for j in range(81))
    return M


def dr(M):
    eta = n*(tiny(308)+M*tiny(187))*(1+tiny(43))
    return 2*n*(eta+tiny(187))


def scalar():
    zeta = (1+tiny(60))*tiny(3819)
    x = tiny(1)
    for _ in range(12):
        x = up(x*x+tiny(3819), 3900)
    assert 0 < x < zeta
    assert 7262-7187 == 75 and 7262-7188 == 74
    # An arbitrary common divisor does not affect this displacement.
    scale = (1 << 74)*cap**256
    ds = zeta*((1 << 3600)+scale*(1+tiny(149))/3)+4*tiny(192)
    point = zeta*((1 << 3600)+scale)+tiny(192)
    assert point < 3*tiny(150)+tiny(192)
    report("scalar mean coupling per draw", ds)
    return up(ds), up(point)


def lifts():
    # Nonnegative representatives for the integer evaluations and inverse.
    z = pow(11, 12, q)
    roots = [pow(z, 2*j+1, q) for j in range(n)]
    assert len(set(roots)) == n and all(pow(x, n, q) == q-1 for x in roots)
    c2 = F(sum(pow(x, i, q)**2 for x in roots for i in range(n)), n*n*q*q)
    H = [pow(z, i, q) for i in range(2*n)]
    assert len(set(H)) == 2*n
    cosets = [{h*pow(11, i, q) % q for h in H} for i in range(12)]
    assert set().union(*cosets) == set(range(1, q))
    m2 = F(max(sum(x*x for x in row) for row in cosets), 2*n*q*q)
    assert (c2, m2) == (F(4216001,12583936), F(1070033,3145984))
    c, m = sqrt_up(c2), sqrt_up(m2)
    print("row average and coset second moment", c2, m2)
    assert c < F(58, 100) and m < F(60, 100)
    s = c*(F(grants, 2) + early*sqrt_up(F(1, 12*n))/2)
    a, b = early*q*c*tiny(176), q*q*m*s*tiny(188)
    cost = n*(sqrt_up(cap*(a*a+b*b))+early*tiny(176)+grants*tiny(188))
    # Couple U to the auxiliary law only to bound the expected final charge.
    L0 = 2935*(q-1)
    discrepancy = early*n*L0*tiny(175)
    absolute_cap = grants*n*q*L0*tiny(188)
    correction = discrepancy*absolute_cap
    report("auxiliary coupling times charge cap", correction)
    report("lift estimate including correction", cost+correction)
    return up(cost+correction)


def masks(R, M, ds):
    pi = F(2**26-4151, 2**26)**n
    assert F(31, 32) < pi < F(32, 33)
    assert F(31,32)**2*F(3,4)*F(985,1000)-2*er > F(2,3)
    assert 6/(F(31,32)-es) < 7
    a = 32*es
    lmax = 1+tiny(128)
    total = grants*(97+29)*a
    assert total < 1 and 1/(1-total) <= lmax
    chi = grants*(R*32*er**2+7*31*es**2)
    distance = lmax*sqrt_up(chi)/2
    coupling = grants*(R*dr(M)+7*ds)
    report(f"mask likelihood, R={R}", distance)
    report(f"rounding, R={R}", coupling)
    return up(distance+coupling)


def honest(point):
    def odds(v):
        assert 0 < v < 1
        return v/(1-v)
    ur = up(odds(er+2*dr(1 << 21)))
    us = up(odds(es+4*(point+tiny(192))))
    ring = F(20, 1000000)*odds(303*ur)
    tail = sum(F(comb(12, j)*31**(12-j), 32**12) for j in range(7, 13))
    wait = tail*odds(372*us)
    gcd = F(18, 1000)*((1-us)**-12-1)
    h = up(ring+wait+gcd)
    report("ring failures", ring)
    report("wait failures", wait)
    report("gcd failures", gcd)
    denominator = F(982, 1000)-h
    check("discard two-way relative", 2*h/denominator, "148.57")
    check("discard TV", h/(2*denominator), "150.57")


def conversions(e):
    mean_starts = early/(F(67739, 10**6)*(1-tiny(218)))
    assert mean_starts < 1182
    # Include interruptions and both session limits. Cost at each start
    # is padded even if a prior command would already have stopped it.
    per_start = 512+F(2048,3)+513*F("0.959203")+929*F("0.506845")
    base = mean_starts*per_start+early*32768
    nongenerators = mean_starts*F("0.0000154")
    print("starts / nongenerators", float(mean_starts), float(nongenerators))
    late = 2048+17960+1025+2877
    assert F(31,32)**2*F(3,4)*F(985,1000)-2*(er+dr(1 << 21)) > F(2,3)
    assert 6/(F(31,32)-tiny(262)-es-2*(3*tiny(150)+2*tiny(192))) < 7
    for label, suffix, cap_calls in (
        ("discard", nongenerators*21*2561, 16543936),
        ("recovery", grants*F("120.01"), 19919664),
    ):
        mean = base+grants*(late+3*2561+7*627)+suffix
        print(label, "mean conversion bound", float(mean))
        assert mean < 5747202 < cap_calls
        report(label+" online intervals", e+mean*tiny(147)+64*tiny(256))
        check(label+" residual test", e+2*mean*tiny(147)+tiny(123), "122.24")
        intervals = mean - mean_starts*(512+F(2048,3)+512*F("0.959203"))
        print(label, "statistical calls", float(intervals))
        assert intervals < 3756292
        check(label+" priced intervals", e+intervals*tiny(147)+64*tiny(256), "125.15")
        for size in (cap_calls, intervals):
            pad = up(sqrt_up(3*size)*tiny(155))
            extra = pad+64*tiny(256)
            if size == intervals:
                check(label+" 3-word contribution", extra, "143.28")
            check(label+" 3-word total", e+extra,
                  "140.28" if size == intervals else "140.06")


def pad_experiment():
    # A toy exhaustive conditional support/mixture check and small exact shifts.
    for b in range(1, 5):
        L = 2**(b+1)
        for x in range(-L//2+1, L//2):
            seen = set()
            for r in range(L):
                carry, y = divmod(x+L//2+r, L)
                seen.add(y)
                assert (y-r) % L-L//2 == x
                assert carry == int(y < x+L//2)
            assert len(seen) == L
    for H in (2,4,8,16,32):
        count = [0]*(3*H-1)
        for i in range(H):
            for j in range(H):
                for k in range(H):
                    count[i+j+k] += 1
        # Guard zero at the end also supplies N[-1].
        for j, a in enumerate(count):
            b = count[j-1]
            assert (a-b)**2 <= a+b
            if j < H:
                assert 2*a == (j+1)*(j+2)
            elif j <= 2*H-2:
                assert a-b == 3*H-2*(j+1)
            else:
                assert a == count[3*H-3-j]
    P = (2**228-31)*2**228+1
    assert 3*2**454 < P and 299+155 == 454
    # Tight magnitudes for E Y and the 27 boundary carries.
    assert ((1+tiny(154))*2**187*n*2**104)**2*2 < F(351,10)*2**596
    assert 2*768*2**153*2**128+2**128+2**173 < 2**292
    assert 2*149 == 298
    print("toy pad shifts and signed wraps checked; field fits 3 high words")


def lift_lower():
    # Standard boxes give a uniform near-minimizer, but never a minimizer.
    assert n*2935*(q-1)*(tiny(175)+q*tiny(188)) < tiny(139)
    assert 110**2 < q < 111**2
    assert 2048*((1+F(220,q-1))/2)**248 < 1
    assert 16822**256 < q**265
    x = F(22,7)/(2*n)
    assert 1-x*x/2 > 325*x
    # The lower estimate uses sqrt(70), so square the inequality.
    c = (1-tiny(140))*tiny(176)*F(325*q,2)*q*tiny(14)
    assert 70*c*c > tiny(305)
    print("optimal lift loss with hidden key > 2^-152.50")


def main():
    if not __debug__:
        raise RuntimeError("enable assertions")
    collision()
    M = selection()
    ds, point = scalar()
    lift = lifts()
    for R in (24, 3):
        e = lift+masks(R, M, ds)
        check(f"arithmetic total, R={R}", e, "140.10" if R == 24 else "140.47")
    honest(point)
    lift_lower()
    pad_experiment()
    conversions(e)
    print("STOPPED T2 RATIONAL BOUNDS PASS")


if __name__ == "__main__":
    main()
