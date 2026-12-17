"""An explicit lower bound on the five-test probability, Appendix Y.

Exact ring identities use the repository's Kronecker arithmetic. The only
transcendental estimates use the integer intervals from Appendix N.
The four orbits and interpolation nodes are those of the independent
handoff. The products, intervals, Hermite polynomials and probability
bounds are constructed here without reading any external files.
"""
from fractions import Fraction as F
from math import comb, factorial, prod, isqrt
from jacobi_family import n, q, weights, field_logs
from exact_public import determinant_adjugate
import gaussian_pair as gp
import ring
from discrete_tail import v
from functools import lru_cache
from tent_bounds import tiny, up, sqrt_up

d = n//2
divisor = [1,0,0,0,0,0,1,0,-1,-1,-1,0,0,1,1,0]


def embedded(u, m=n):
    a = [0]*m
    a[::m//len(u)] = u
    return a


def substitute(x, a):
    y = [0]*n
    for i, u in enumerate(x):
        j = (a*i) % (2*n)
        y[j % n] = u if j < n else -u
    return y


def representatives(log, cofactor, m, b, u):
    a = embedded(divisor)
    jacobi = [0]*n
    for x in range(2,q):
        r = n//m*u*(log[x]+b*log[(1-x)%q]) % (2*n)
        jacobi[r % n] += 1 if r < n else -1
    assert ring.mul(jacobi,ring.adj(jacobi)) == ring.const(q,n)
    h = ring.mul(a,ring.adj(jacobi))
    g = [c//q for c in ring.mul(jacobi,embedded(cofactor))]
    assert ring.mul(a,g) == jacobi
    assert ring.mul(g,h) == ring.const(q,n)
    assert sum(g) % 2 and sum(x*x for x in g) == 6573
    assert max(map(abs,g)) <= 17

    def normalize(x):
        # Exactly one lexicographically largest signed shift. Its first
        # entry is the positive peak. Compute it in the full ring.
        y = x+ring.neg(x)+x
        k = max(y)
        return max(tuple(y[j:j+n]) for j in range(2*n) if y[j]==k)
    reps = {normalize(substitute(g,t)) for t in range(1,2*n,2)}
    assert len(reps)==m
    return reps,max(map(abs,h)),F(2*n*m*prod(weights[abs(x)] for x in g),2**8191)


def orbits():
    log = field_logs()
    assert log[11]==1
    det, cofactor = determinant_adjugate(divisor)
    assert det==q
    assert ring.mul(embedded(divisor),embedded(cofactor))==ring.const(q,n)
    used = set()
    for m,b,u,peak in ((256,16,1,48),(256,48,11,46),(256,111,9,49),(128,15,15,84)):
        reps,height,G = representatives(log,cofactor,m,b,u)
        assert height==peak and not used.intersection(reps)
        used.update(reps)
        k = 4 if peak<=49 else 2
        assert 17*k+height < 128
        print("orbit m,k,u,peak,count, floor(mass*10^9*2^1983)",
              m,b,u,height,2*n*len(reps),int(G*10**9*2**1983))
        yield G,k+1


def endpoints(x):
    return tuple(F(a,gp.S) for a in x)


def root_grid():
    # Spectrum from |a(z)|^2 using degree 16, with 32 copies of each value.
    gram = ring.mul(divisor, ring.adj(divisor))
    roots = []
    for j in range(1,16,2):
        y = gp.ZERO
        for k,c in enumerate(gram):
            arg = gp.mul(gp.PI, gp.interval(F(j*k%32,16)))
            real = gp.expc((gp.ZERO,arg))[0]
            y = gp.add(y,gp.mul(gp.interval(c),real))
        lo,hi = endpoints(y)
        assert 0 < lo <= hi
        z = F(q, n)/v
        den = 1 << 178
        lower = F((z*den)//hi,den)
        upper = F(-((-z*den)//lo),den)
        assert F("0.057") < lower <= upper < 2 and upper-lower <= F(2,den)
        roots.append((lower,upper))
    roots.sort()
    assert all(x[1]<y[0] for x,y in zip(roots,roots[1:]))
    return roots


def exp(x):
    return endpoints(gp.expc((gp.interval(x),gp.ZERO))[0])


@lru_cache(None)
def int_constant():
    # Gamma constant in Appendix N, retained as an interval.
    partial = sum(F((-96)**j,j*factorial(j)) for j in range(1,501))
    remainder = F(96**501,501*factorial(501))+F(3,8)**96/96
    return gp.add(gp.log_real(gp.interval(96)),
                  gp.interval(partial-remainder,partial+remainder))


def int_inverse(a,r,k=8):
    # I_j = int_0^inf exp(-r*x)/(a+x)^j dx
    z = a*r
    assert 0 < z <= 16
    x = gp.interval(z)
    term = gp.ZERO
    for i in range(159,0,-1):
        # term = 1/i + (-z)/(i+1) * next
        term = gp.sub(gp.div(gp.ONE,i),gp.div(gp.mul(x,term),i+1))
    assert 16**160*gp.S < 160*factorial(160)
    minus_part = gp.pad(gp.mul(x,term))
    first = gp.mul(gp.expc((x,gp.ZERO))[0],
                   gp.add(gp.sub(int_constant(),gp.log_real(x)), minus_part))
    I = [(F(1,r),)*2,endpoints(first)]
    for j in range(1, 2*k):
        lo,hi = I[j]
        I.append(((a**(-j)-r*hi)/j,(a**(-j)-r*lo)/j))
    assert all(0 < x <= y < x+tiny(60) for x,y in I)
    return I


def tilt(a,selected):
    base = int_inverse(a,1)
    if not selected:
        return base
    other = int_inverse(a,5)
    return [((x-v1)*5/4,(y-u)*5/4) for (x,y),(u,v1) in zip(base,other)]


def angular(a,I,j):
    # Integrate the j-th power of x/(x+a)^2, retaining the signs.
    c = [comb(j,i)*(-a)**i for i in range(j+1)]
    scale = (q/(d*n*v))**(2*j)/(a**j * factorial(j)**2)
    return tuple(scale*sum(t*I[j+i][int(t<0)^s] for i,t in enumerate(c))
                 for s in (0,1))


def series_product(factors,multiple):
    length = len(factors[0])
    result = [gp.ONE]+[gp.ZERO]*(length-1)
    # Multiply in linear order, with an interval at each product.
    for row in factors:
        assert all(0<x<=y for x,y in row)
        row = [gp.interval(x,y) for x,y in row]
        for _ in range(32):
            for j in range(length-1,-1,-1):
                y = gp.ZERO
                for k in range(j+1):
                    y = gp.add(y,gp.mul(result[j-k],row[k]))
                result[j] = y
    return [endpoints(gp.mul(gp.interval(factorial(j*multiple)),x))
            for j,x in enumerate(result)]


def moments(grid):
    # ODE after clearing linear factors of the log derivative.
    X = [F(1)]
    for j in range(6):
        t = (5*d+64+6*j)*X[-1]
        if j:
            t -= (d+64+j-1)*X[-2]
        X.append(t/(5*(j+1)))
    X = [(x*factorial(j),)*2 for j,x in enumerate(X)]
    assert X[1][0] == F(1344,5)
    Y,Z = [],[]
    for i,(l,h) in enumerate(grid):
        low, high = tilt(h,i<2), tilt(l,i<2)
        Y.append([(u[0]/factorial(j),w[1]/factorial(j))
                  for j,(u,w) in enumerate(zip(low,high))])
        Z.append([(angular(h,low,j)[0],angular(l,high,j)[1]) for j in range(9)])
    return X,series_product(Y,1),series_product(Z,2)

def majorant(cut,nodes):
    # Solve the rational contact system in the monomial basis.
    # Uniqueness follows by counting zeros with multiplicity.
    assert min(nodes)<cut and len(set(nodes+[cut])) == 1+len(nodes)
    m = 2*len(nodes)+1
    rows = []
    for x in [cut]+nodes:
        rows.append([x**j for j in range(m)]+[F(int(x>=cut))])
        if x!=cut:
            rows.append([F(0)]+[j*x**(j-1) for j in range(1,m)]+[F(0)])
    src = [r.copy() for r in rows]
    for i in range(m):
        k = next(k for k in range(i,m) if rows[k][i])
        rows[k],rows[i] = rows[i],rows[k]
        pivot = rows[i][i]
        rows[i] = [x/pivot for x in rows[i]]
        for j in range(m):
            if i!=j:
                rows[j] = [x-rows[j][i]*y for x,y in zip(rows[j],rows[i])]
    poly = [row[-1] for row in rows]
    assert all(sum(x*y for x,y in zip(row,poly))==row[-1] for row in src)
    return poly


def poly_bound(p,m,cost):
    assert len(p)==len(m)
    signed = sum(t*x[int(t>0)] for t,x in zip(p,m))
    poisson = tiny(240)*sum(abs(t)*cost**j for j,t in enumerate(p))
    assert poisson < tiny(80)
    return up(signed+poisson,160)


def charges(X,Y,Z):
    x = [F("268.8")+F(16*i,1000) for i in (-2060,-542,968)]
    y = [F("232.17")+F(15*i,1000) for i in
         (-2967,-2093,-1262,-415,1449,2532,3790,5373)]
    z = [F(i,10000) for i in (185,1688,4835,18259)]
    tx,ty = F("311.9"),F("239.35")
    assert (16822-6573)/(2*v)>tx
    assert n*d*v*72107278641426/(2**32*q*q)>ty
    p = majorant(F(1),z)
    p[7] += F(1,9**6)
    return (poly_bound(majorant(tx,x),X,256*16*3),
            poly_bound(majorant(ty,y),Y,256*28),
            poly_bound(p,Z,388**2))


def error_constants(grid):
    c = F(21,10)
    assert 2*v*F(gp.PI[0],gp.S)**2>324
    assert (2*q)**33 < (4*q)**32 and c**32 > 2**33
    assert F(11,10)**32 > 9
    assert 4*q*tiny(360)*(F(11,10)*2*F(5,4))**64 < tiny(240)
    assert 4*q*tiny(360)*(F(11,10)*4*F(25,16))**64 < tiny(150)
    assert F(1000,57)+F(1000,57)**2/32 < 28
    e = F(27,10)
    assert all(2*(2*j/e)**j <= 16**j for j in range(1,7))
    assert all(4*(b/e)**b <= 16**b for b in range(1,17))
    K = c*4*32*sum(2*q*sqrt_up(1/l)/(d*n*v*l) for l,h in grid)
    assert K < 388
    print("error factor rounded up to 388",float(K))


@lru_cache(None)
def amplitude(var):
    # Enclose the continuous normalising factor from both sides.
    lo,hi = endpoints(gp.PI)
    lo,hi = 1/(2*hi*var),1/(2*lo*var)
    def base(u):
        return isqrt(int(u*gp.S**2))
    return F(base(lo),gp.S),F(1+base(hi),gp.S)


def density(j,var):
    a,b = amplitude(var)
    x,y = exp(-j*j/(2*var))
    return a*x,b*y


def large_coefficient():
    # Signed mixture. Positive normal laws, signed coefficients.
    r = F(0)
    for k in range(65):
        var = v*(1-F(4*k,5*d))
        assert v/2<=var<=v
        c = F(5,4)**64*comb(64,k)*F(-1,5)**k
        r += c*sum(density(j,var)[int(c>0)] for j in range(18,37))
    assert exp(-81)[1]**2 < tiny(233)
    # The half translate uses eigenvalue >= v/5 in each dimension.
    assert exp(-16)[1] < tiny(22)
    assert (1+3*tiny(233))**511-1+(3*tiny(22))**511 < tiny(210)
    r += 19*F(3,2)**64*tiny(210)
    U = v*F(21,20)
    r += exp(-37**2/(2*U))[1]+tiny(240)
    return up(1024*r,160)


def transfer():
    # Bound the positive part under a product loss, restricted to one
    # odd slot. Parity gives a difference of even powers.
    b = F(83,100)
    m = F(0)
    for j in range(18):
        x,y = density(j,v)[1],F(weights[j],65536)
        m += (1 if j==0 else 2)*up(x*(x/y)**100,160)
    error = F(100**100,101**101)*b**100*m**n
    return b,up(error,160)


def main():
    if not __debug__:
        raise RuntimeError("enable assertions")
    grid = root_grid()
    error_constants(grid)
    x,y,z = charges(*moments(grid))
    cap = large_coefficient()
    unit = n*(F(1,q)+tiny(240))
    prices = (cap,unit,x,y,F(n,5)*z)
    print("upper costs in 10^-10",*[-((-c*10**10)//1) for c in prices])
    assert all(c<t for c,t in zip(prices,map(F,(
        ".0122197291",".0416632762",".0261814256",".4710384864",".1867521468"))))
    b,excess = transfer()
    total = 0
    for mass,k in orbits():
        survival = 1-tiny(240)-sum(prices[:4])-F(n,k)*z
        assert survival>0
        first = b*(survival**2/(F(10,9)**64+tiny(150))-excess)
        print("survival / 10^-10, first slot / 10^-12",
              int(survival*10**10),int(first*10**12))
        assert first>0
        total += mass*first
    print("joint lower * 2^2000 * 10^9",int(total*2**2000*10**9))
    assert total > F("49.901974480")*tiny(2000)>tiny(1995)
    assert 3800-1995==1805 and 1805-384==1421
    assert 16382-1995==14387 and 14387-10==14377
    print("PASS five predicates, four checked orbits, no typical rate implied")


if __name__=="__main__":
    main()
