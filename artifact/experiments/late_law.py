"""Late acceptance, pointwise discard bias and fallback frequencies (Appendix AC).

Only integer and rational decision tests. Requires the written arguments
and the bounds of Appendices A, W and AB, including the independent
parity law, the single-pair charge and both fixed-threshold identities.
No sampler, floating-point comparison or empirical acceptance frequency.
"""
from fractions import Fraction as F
from math import comb, gcd, isqrt, log2

import public_acceptance as pa
from tent_bounds import check, tiny, up


n, q, cap = 512, 12289, 16822
B = 2*((1 << 26)-4151)
L = 31 << 3596
er, es, grid = tiny(157), tiny(148), tiny(192)
word = 1 << 104


def down(x, bits=320):
    return -up(-x,bits)


def odds(x):
    assert 0 <= x < 1
    return x/(1-x)


def tail(m, k, p):
    return sum(comb(m,i)*p**i*(1-p)**(m-i) for i in range(k,m+1))


def shift(m,k,p,u):
    # Interval derivative for binomial failure as keep varies by ±p*u.
    hi,lo = up(p*(1+u)),down(p*(1-u))
    assert 0 < lo < hi < 1
    return up(p*u*k*comb(m,k)*(1-lo)**(k-1)*hi**(m-k))


def primes(bound):
    sieve = bytearray([1])*(bound+1)
    for j in range(2,isqrt(bound)+1):
        if sieve[j]:
            sieve[j*j::j] = bytes(1+(bound-j*j)//j)
    return [j for j in range(2,bound+1) if sieve[j]]


def common_point():
    # A neighbour of an odd centre, conditional on either parity.
    pa.odd_factor()
    assert (n*(B//2)**2)**256 < 1 << 15616
    assert 651*24 > 15616
    large = 650*(F(512,1<<24)+F(1024,B))
    small_gram = F(4*256,B)
    assert [k for k in range(1024) if k*k%1024==1] == [1,511,513,1023]
    quad = 3*256*9*(F(1,1535**2)+F(1,1024*1535))
    high = 0
    for j in range(2,9):
        a,r = 2**(10-j)-1,2**j
        high += 2*(n//r)*F(2,a)**r*(1+F(a,r-1))
    b = large+small_gram+quad+high
    print("fixed centre charge",float(b))
    assert b < F(".04")
    assert not any(pa.prime(k*1024+1) for k in range(1,12))
    assert F(n,12289)+F(2*n,B) < F(".042")
    # Nonzero difference of two points in [0,9]^512 in each simultaneous kernel.
    assert 2*(1 << (24*67)) < 10**512
    assert (1+F(n*9,B))**n < F("1.02")
    # Derivatives of exp(.04 t + .015/.042 * (exp(.042 t)-1)).
    v = F(".042")
    P = [F(1)]
    for i in range(67):
        P.append(F(".04")*P[i]+F(".015")*sum(
            comb(i,k)*v**k*P[i-k] for k in range(i+1)))
    for i,target in ((15,43),(67,99)):
        check(f"all comparisons with odd centre, r={i}",F("1.02")*P[i],str(target))
    return [F(1),F(1)]+[up(tiny(k)+(1-tiny(k))*min(F(".015"),F("1.02")*P[k-1]))
                         for k in range(2,69)]


def failure(m,r,p0,p1,profile):
    # Imagine continuing to draw after finding an acceptable pair. K is
    # the number of keeps reached at the first of m keeps and r rejections.
    # Actual ring failure occurs iff all pairs in this prefix fail.
    partial_lo = partial_hi = 0
    for k in range(m):
        c = comb(r+k-1,k)
        low = F(1) if k<2 else tiny(k)
        partial_lo += down(c*(1-p1)**r*p0**k*low)
        partial_hi += up(c*(1-p0)**r*p1**k*profile[k])
    assert partial_lo <= partial_hi
    full_lo = 1-tail(m+r-1,r,1-p0)
    full_hi = 1-tail(m+r-1,r,1-p1)
    lo = down(partial_lo+full_lo*tiny(m))
    hi = up(partial_hi+full_hi*profile[m])
    print("ring",m,"partial-list failures, total interval",
          float(partial_hi),float(lo),float(hi))
    return lo,hi,partial_hi


def stopping_examples():
    # Check early success against a separate census of all short tapes.
    # Symbols are a rejection and two kept parities. A pair is usable iff
    # either entry is odd. The toy rule has P_0=P_1=1, then P_k=2^-k.
    from itertools import product
    for m,r in ((2,1),(3,3),(4,2),(5,3)):
        count = 0
        for seq in product(range(3),repeat=m+r-1):
            seen,rej,odd = 0,0,False
            for s in seq:
                if s==0:
                    rej += 1
                else:
                    seen += 1
                    odd |= s==1
                if seen>=2 and odd:
                    break
                if seen==m or rej==r:
                    count += 1
                    break
        profile=[F(1),F(1)]+[tiny(k) for k in range(2,m+1)]
        p=F(2,3)
        lo,hi,_ = failure(m,r,p,p,profile)
        assert lo <= F(count,3**(m+r-1)) <= hi
    print("all short tapes, failures and early successes checked")


def ring(profile):
    # Compare the finite execution with the translation-equivariant cell.
    assert 72107278641426*8900 < q*q*(1 << 32)
    assert 2*n*cap < 4151**2
    norm = n*(tiny(308)+tiny(166))
    assert 4150*(1+2*norm)<4151
    mean_marks = 2*n*(2*tiny(43)+F(1,17800))
    scalar_norm = tiny(308)+cap*tiny(187)
    assert scalar_norm*2*n*(2*tiny(43)+F(1,8900)) < norm*mean_marks
    worst = 2*n*(norm+2*tiny(187))
    mean = norm*mean_marks+4*n*tiny(187)
    drop = (1+er)*mean/(1-worst)
    assert 0 < worst < 1 and drop < F(".058")*er
    r,sig = 6083256//2,54221
    a = 1+F(2*r,word)
    coll = (4*n*r*sig*a**(n-1)+4*comb(n,2)*sig**2*a**n) / word**2
    assert coll < F(".834")*er
    diff = F(".90")*er
    assert drop+coll < diff
    half = up(a**n-1)
    parity = (F(2075,word)*half + F(2935,B)*coll + drop)/(1-diff)
    assert parity < F(".061")*er
    print("ring likelihood, drop, parity in units of 2^-157",
          *[float(x/er) for x in (coll,drop,parity)])
    pi = F(B,2**27)**n
    p0,p1 = down(pi,150),up(pi,150)
    low,high,short = failure(16,9,p0,p1,profile)
    assert profile[16] < tiny(16)+tiny(43)
    assert short < F("1.035e-11")
    wait = shift(24,9,pi,diff)*(tiny(16)+tiny(43))+short*odds(333*diff)
    even = tiny(16)*odds(16*F(".061")*er)
    rest = tiny(43)*odds(32*diff)
    assert F(31,32) < pi < F(32,33)
    return up(wait+even+rest),p0,p1,low,high


def scalar_cell():
    # For each solution of the first-row equation, compare its two offset
    # sets with common tent weights. No replacement of public thresholds.
    zeta = (1+tiny(60))*tiny(3819)
    assert zeta < grid**2
    assert cap**256 < 2**3594
    assert zeta*(2**3600 + 2**75*cap**256 + 2) < tiny(148)
    assert cap**256*(1+tiny(147)) < 2**3595
    assert 2**3595 < 2**3600
    # H/D >= 2^73, and A <= D. If a nonzero atom contributes, |v|<=2H.
    assert 1+tiny(73) < 2*(1-zeta)
    assert 1+tiny(148) < 2
    extra = (1+2*(zeta+grid))**2-1
    assert extra < 5*grid
    inner = (1-2*(tiny(148)+grid))**2
    symmetric = extra+2*(1-inner)
    assert symmetric < tiny(144)
    cost = extra*(1+es)+10*tiny(73)*tiny(144)
    assert cost < tiny(189)
    assert F(cap**256,L)*es+tiny(189) < F(".00676")*es
    print("finite scalar per-point correction in grid units",float(cost/grid))


def examples():
    # One-dimensional two-row matrices. Compare all kept frequencies for
    # finite inverse scaling and for a two-pass correction. All thresholds
    # use a common denominator. No observation is conditioned on a keep.
    cases, ties, changed = 0, 0, 0
    T, P = 4, 256
    for a,b in ((1,1),(1,3),(3,1),(3,5),(5,3),(1,7)):
        A,D = a+b,a*a+b*b
        W,H = 4*A, D+2
        span = range(-2*A,2*A)
        phi = a*pow(b,-1,D)%D
        # e=1/P. Coarse overflow is possible only within 1/4 of an integer.
        assert H+A <= 2*H and W+H < P//2
        assert 2*(W+H) < P*A
        prob = lambda v: max(0,H-abs(v+1))
        mass = [sum(prob(v) for v in range(-H,H-1) if v%D==j) for j in range(D)]
        assert sum(mass)==H*H
        for t in range(T):
            for s in range(T):
                def direct(z,th):
                    return ((P-1)*z*T+th*P*D)//(P*D*T)
                def coarse(z,th):
                    return ((P-1)*z*T+(z*(P-1)//(P*D))*D*T+th*P*D)//(P*D*T)
                def bounds(z,th):
                    # z between 0 and D-1 represents the fractional part.
                    mark = int(4*z<=D or 4*z>=3*D)
                    m = -mark if 4*z<=D else mark
                    x = (2*(P-1)*z+D*m)*T+2*th*D*P
                    den = 2*D*P*T
                    return [(j, D*T*mark<=x-j*den<den-D*T*mark)
                            for j in range(-1,3)
                            if -D*T*mark<=x-j*den<den+D*T*mark]
                f = {c:0 for c in span}
                g = f.copy()
                for u in range(-W,W):
                    for v in range(-H,H-1):
                        r,l = a*u-b*v,b*u+a*v
                        ties += int((r*T+t*D)% (T*D)==0 or (l*T+s*D)%(T*D)==0)
                        c = a*direct(r,t)+b*direct(l,s)
                        if c in f:
                            f[c] += prob(v)
                        c = a*coarse(r,t)+b*coarse(l,s)
                        if c in g:
                            g[c] += prob(v)
                changed += int(f!=g)
                offsets = []
                for j in range(D):
                    z,w = (-b*j)%D,(a*j)%D
                    for r,h in bounds(z,t):
                        for l,k in bounds(w,s):
                            v = -b*(z-r*D)+a*(w-l*D)
                            assert v%D==0
                            offsets.append((v//D,h and k))
                for c in span:
                    # Uniform first word inside the margin. An affine lattice
                    # indexed by its second image, not just the rounded solution.
                    total = 0
                    for y in range(-2*H,2*H+1):
                        if (y-phi*c)%D:
                            continue
                        for u in range(-2*A,2*A+1):
                            for v in range(-2*A,2*A+1):
                                r,l = a*(u+c)-b*(v+y),b*(u+c)+a*(v+y)
                                if (D*direct(r,t)==a*c-b*y and D*direct(l,s)==b*c+a*y):
                                    assert -W<=u+c<W or prob(v+y)==0
                                    total += prob(v+y)
                    assert total==f[c]
                    hi = sum(mass[(v+phi*c)%D] for v,k in offsets)
                    lo = sum(mass[(v+phi*c)%D] for v,k in offsets if k)
                    assert lo <= g[c] <= hi
                    cases += 1
    assert changed and ties
    print("scaled and two-pass kept-point tests",cases,
          "threshold vectors with different laws",changed,"input ties",ties)


def inversion_examples():
    # Enumerate triples, including zeros, on three short biased intervals.
    for N in (4,7,12):
        w = {j:(j*j+3) for j in range(-N//2,N//2)}
        mu = [0,1]
        for k in range(2,N):
            mu.append(-sum(mu[d] for d in range(1,k) if k%d==0))
        lhs = sum(w[x]*w[y]*w[z] for x in w for y in w for z in w if gcd(x,y,z)==1)
        rhs = sum(mu[d]*(sum(w[x] for x in w if x%d==0)**3-w[0]**3)
                  for d in range(1,N))
        assert lhs==rhs
    print("gcd including zero tuples, exact small examples pass")


def scalar_classes():
    # Prime divisor minima for a nontrivial odd norm. Applies to both rows.
    min_small = None
    for p in primes(12288)[1:]:
        f = 1
        while pow(p,f,1024) != 1:
            f *= 2
        assert f <= 256 and p**f >= 12289
        if p <= 128:
            min_small = min(min_small or p**f,p**f)
    assert min_small == 127**8 > 2**55
    # Small b. Multiples, after full periods, plus the cost of both endpoints.
    terms = L//128
    s = 4*F(128,12289**2)**2+4*F(2**121,terms)
    assert s < tiny(37)
    # Large b and a shift by a coprime to d. Charge even the unmatched tail.
    a = (cap//2)**256
    assert a < 1 << 3338
    trans = 128*4*tiny(60) + F(4*128*a+4,terms)
    assert trans < tiny(37)
    # Otherwise, a exceeds every frequency times the step, and b/2 does too.
    assert 128*(1 << 42) < 1 << 55
    freq = 2*(4*F(a,terms)+2*tiny(42))
    assert freq < tiny(37)
    keep = F(".00676")*es
    fine = (tiny(37)*es+2*tiny(189))/(1-keep)
    all_d = (es+tiny(189)+keep)/(1-keep)
    assert fine < tiny(36)*es and all_d < F("1.01")*es
    # Degenerate all-zero tuple, small moduli, large moduli.
    # For d<=128 a stronger upper bound on the sum is 1+1/5+o(1).
    assert (1+F(128,L))**6*F(6,5)<2
    short = 2*odds(6*tiny(36)*es)
    assert (1 << 200) <= L
    big = (1+tiny(100))**6*F(1,5*128**5)+F(64,5*2**500)+F(1,L**5)
    rem = big*odds(6*F("1.01")*es)
    print("conditional scalar gcd comparison in units of 2^-148",float((short+rem)/es))
    return up(short+rem),shift(12,7,F(31,32),keep)


def uniform(low,high):
    # 1/zeta(6). Inversion can be proved by absolute convergence and
    # inclusion-exclusion, with no need to evaluate any transcendental.
    z = sum(down(F(1,j**6)) for j in range(1,4097))
    hi = z+4096*tiny(320)+F(1,5*4096**5)
    assert F(192*5,4*L)+F(1,L**5)+F(1,5*(L-1)**5)<tiny(3500)
    gz0,gz1 = 1/hi-tiny(3500),1/z+tiny(3500)
    a,b = 1-high,1-low
    s = 1-tail(12,7,F(1,32))
    l,h = down(a*s*gz0), up(b*s*gz1)
    print("uniform late lower, upper x 10^16",l*10**16//1,-(-h*10**16//1))
    return l,h


def discard(low,high,dr,dg,ds):
    for name,charge in (("ring",dr),("scalar gcd",dg),("scalar wait",ds)):
        print(f"late charge {name:20}",log2(charge))
    h = dr+dg+ds
    lo,hi = uniform(low,high)
    print("finite late lower, upper x 10^16",(lo-h)*10**16//1,-(-(hi+h)*10**16//1))
    assert F(".9829375738617") < lo-h < hi+h < F(".9829375738620")
    check("pointwise, both directions",2*h/(lo-h),"171")
    check("honest TV",h/(2*(lo-h)),"173")


def fallback(p0,p1,profile):
    # Ring after passing the scalar stage. All pairs here generate.
    low,high,_ = failure(68,30,p0,p1,profile)
    cr = 97*(er+2*n*(n*(tiny(308)+tiny(166))*(1+tiny(43))+tiny(187)))
    low,high = down(low-cr),up(high+cr)
    print("ring fallback times 2^68 minus 1",float(low*2**68-1),float(high*2**68-1))
    assert 1 < low*2**68 < high*2**68 < 1+tiny(31)
    # Scalar. Any coprime pair has no true private divisor test and
    # every common large prime forces the full binary path.
    # The upper bound is valid even when the resultants are not coprime.
    S = 0
    for p in primes(1 << 21):
        if p >= 65536:
            S += (1 << 200)//p**6
    S = F(S,1 << 200)
    assert F(1,32)+tiny(262) < 1
    late = tail(29,24,F(1,32)+tiny(262))
    cs = 29*(es+2*(3*tiny(150)+2*tiny(192)))
    rest = (1+tiny(142))**6*F(1,5*2**105)+F(64,5*2**600)
    top = (S+tiny(179))*(1+tiny(241))**6
    upper = up(top+rest+late+cs)
    bottom = S*(1-tiny(241))**6
    pair = (S+tiny(179))**2*(1+tiny(220))**6/2
    lower = down((bottom-pair)*(1-late)-cs)
    print("binary fallback times 2^86",float(lower*2**86),float(upper*2**86))
    assert F("1.13575") < lower*2**86 < upper*2**86 < F("1.13577")
    assert high*2**61+upper*2**30 < F(".007813")
    print("range for the sum of invocation probabilities times fixed ceilings", float(low*2**61+lower*2**30),
          float(high*2**61+upper*2**30))


def main():
    examples()
    inversion_examples()
    stopping_examples()
    profile = common_point()
    r,p0,p1,low,high = ring(profile)
    scalar_cell()
    g,s = scalar_classes()
    discard(low,high,r,g,s)
    fallback(p0,p1,profile)
    print("LATE-TEST COMPARISON PASS")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    main()
