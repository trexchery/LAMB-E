"""Inverse representatives. Uses the frozen standard-library arithmetic
of Max's independent DIRECT check. Statements concern the representative
intersection only. No inference is made about the size of integer carries.
"""
from fractions import Fraction as F
from functools import lru_cache
from hashlib import sha256
from math import comb, factorial as fac, isqrt
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / "reviews" / "tent-submission" / "alternative-acceptance"
sys.path.insert(0, str(BASE))
import direct_check as dc

E, pi, v = dc.E, dc.pi, dc.v
up = dc.upper
q = 12289

def low(x, s=10**24):
    return F(int(x*s), s)


def high(x, s=10**24):
    return F(up(x*s), s)


def log_gate():
    # Truncate the positive Laplace integral at 2^76.
    assert E(43) < F(2**69, 100) and 256*E(-128) < 1
    assert 2*E(F(-7, 10)) < 1 and E(F(69, 100)) < 2
    assert 43*100**2 < 25*256*69
    assert 1+76*F(7, 10) < 55 and 1+2**76 < 8**32
    # E ell <= (1 + log(100) - log(1-1/e))/100 < .061
    assert 100*E(F('-4.61')) < 1 and E(-1)+E(F('-.48')) < 1
    k = 20
    coeff = [1, F('.061')] + [
        F(1,100)*(1+F(1,2**j)+F(1,(j-1)*2**(j-1))) for j in range(2,k+1)]
    for _ in range(8):
        coeff = [sum(coeff[i]*coeff[j-i] for i in range(j+1)) for j in range(k+1)]
    bound = (fac(k)*coeff[k]+F((256*440)**k,2**356))/42**k
    assert bound < F('.00000251')
    # The two losses from clamping and the scalar pivots taken together.
    z = E(-F(256,75))
    assert 1024*z/(1-z) < 64*F(11,20)
    assert E(F(11,20))**4 < F(5**5,4**4)
    assert F(11,20) < F(5,4)*F(69,100)
    assert E(F(43*5,4)-128+108)*F(3,4)**128 < 1
    return high(bound)


def divisors():
    # Square exclusion up to index 2^300. The full common ideal need
    # not be a prime. Only two q-roots are allowed on the retained set.
    assert (18*639)**512 < 13313**505
    assert 12289**25 > 2**330
    assert 2**(33*330) * 1000**32 < 2**(356*32)
    assert 115**2 < 13313 and 110**2 < q
    assert 13313**3*F('.029')**8 > 1 and q**3*F('.030')**8 > 1

    def two(y):
        return 1+512*y+comb(512,2)*y*y
    # A common prime of norm <=2^300 removes a local factor two.
    # Above it there is at most one additional factor up to index 2^330.
    d1 = (1+F(1,230))**505*two(F(1,220))
    d2 = 2*F(1,2**21)*(1+F('.0145'))**505*two(F('.015'))
    assert d1 < 55 and d2 < F('.053')
    # Larger index. One very large prime, or first prefix crossing 2^330.
    assert 13313**7*F('.037')**20 > 1 and q**7*F('.038')**20 > 1
    assert 3594 < 32*113 and 32*19 > 330+260
    assert 2*10**5 > two(1)
    huge = (F(1017,2**242) + F(two(1)*sum(comb(505,i) for i in range(26)),2**337)
            + F(1,2**214)*F('1.037')**505*two(F('.038')))
    assert huge < F(1,2**177)
    # Cost of at least three q-roots in the original second slot.
    assert comb(512,3)*(F(1,q**3)+F(1,2**350)) < F('.0000121')
    return high(d1), high(d2), high(huge, 2**224)


def interpolation():
    # Check the safety margin for the second frozen implementation with a
    # loose accumulated grid bound. Powers here are independent of cot.
    N = 640
    scale = 10**80
    err = F(1000*10**46,scale)+F(4**91,fac(91))+F(4**92,fac(92))+F(1,10**47)
    assert err < F(1,10**30)
    assert 2**54*err*(251+251**2+1)/(2*N) < F(1,10**7)
    assert 2*(N-1)*2*F('.501') < 4*N
    margins = []
    for j in range(1,N):
        y = pi*j/N
        yy = round(y*y*scale)
        a = b = 0
        for i in range(45,-1,-1):
            a = (-1)**i*scale//fac(2*i)+a*yy//scale
            b = (-1)**i*scale//fac(2*i+1)+b*yy//scale
        sn = y*b/scale
        assert sn > F(1,250)
        h = 2**54*((1-F(j,N))*F(a,scale)/sn+1/pi)/(2*N)
        margins.append(F(1,2)-abs(h-round(h)))
    assert min(margins) > F(1,10**7)
    print("minimum imaginary tie margin, lower units of 1e-7",int(10**7*min(margins)))


def setup():
    assert sha256((BASE/'direct_check.py').read_bytes().replace(b'\r\n',b'\n')).hexdigest() == '6794e4ada8a3bea727f988b162f94eb9c15ab8c8cceac91032fc44805beb02a7'
    interpolation()
    dc.arithmetic()
    orig, hist = dc.weights()
    dc.gates(hist)
    assert orig < F('.000885180') and F(16822,2*v) < F('512.1')
    assert (2*v*300)**256 < 2**3594 and 2*v*300*850000 < 93000**2
    assert F(31416,10000) < F(21,1000)*155
    # Angular estimate and energy check in gates. Restrict one slot
    # at a time, before the mask and the sum over the 2048 signed rows.
    score = log_gate()
    d1, d2, rare = divisors()
    print('log gate, common ideal factors and large index (upper)',
          *[float(x) for x in (score, d1, d2, rare)])
    charge = F('.0000121')+2*(F('.000120419')+F('.000015765')+score)
    assert charge < F('.00028949')
    B = dc.partitions(dc.vaaler())
    small = [0]+[high(2048*F('1.001')*(d1*dc.occ(j,F('3.602'))+
                                    d2*dc.occ(j,F('4.47')))) for j in range(1,19)]
    big = [0]+[high(2048*rare*dc.occ(j,F(17)),2**224) for j in range(1,19)]
    return hist,B,small,big


@lru_cache(None)
def harmonic(level,t):
    return high(2**36*(128/v/pi**2)**128*(
        E(F(t-353,2))*dc.tail(2*level)+E(-108)),2**300)


def square(k,w,z):
    # Actual kernel at the rational endpoint. No rounding of the coefficients.
    a,b,c = [],[F(1)],[F(0)]*(k+1)
    for i in range(k+1):
        h = sum(b[j]*z**j for j in range(len(b)))
        if h <= 0:
            return None
        for j,x in enumerate(b):
            c[j] += x*h/(fac(i)*w**i)
        y = [0]+b
        for j,x in enumerate(a):
            y[j] -= w*i*x
        a,b = b,y
    value = sum(x*z**j for j,x in enumerate(c))
    assert all(sum(comb(i,j)*x*z**(i-j) for i,x in enumerate(c) if i>=j) > 0
               for j in range(k+1))
    return [sum(c[i]*c[j-i] for i in range(max(0,j-k),min(j,k)+1))/value**2
            for j in range(2*k+1)]


def row(k,r,a,b,B):
    z = r-F('.000781251')*min(1940,1+isqrt(int(512*b)))
    P = square(k,a*F('.0832539'),z)
    if P is None:
        return None
    A = dc.heat(P,a*F('.0832539'))
    D = dc.heat(P,b*F('.083254'))
    assert min(A) > 0
    price = (D[0]+sum(D[j]*B[j] for j in range(3,len(P)) if j!=4)
             -F('.0003449')*a*a*A[4]/512)
    assert price > 0
    return P,high(price)


@lru_cache(None)
def partner(h):
    # L2 projection onto affine polynomials in exp(-T_g/250).
    options = [(F(1),F(1))]
    s = F(250,251)**256
    y = low(1/E(h/250))
    if y > s:
        c = max(F(0),low((s*y - F(250,252)**256)/(y-s)))
        assert 0 <= c < y
        u = (F(250,252)**256-2*c*s+c*c+F(1,10**40))/(y-c)**2
        if u <= 1:
            options.append((high(u),high((1+c)**2/(y-c)**2)))
    return options

@lru_cache(None)
def mask(level):
    return high(4*(1-dc.tail(level,True)))


def choose(t,r,step,B,small,goal):
    a,b = 2*v*(t-step),2*v*t
    h = F('512.1')-t+step
    best = None
    for k in (6,7,8,9):
        block = row(k,r,a,b,B)
        if block is None:
            continue
        P,p = block
        largest = max(w*abs(z) for w,z in zip(small,P))
        for u,D in partner(h):
            lo,hi = 160,251
            while lo+1 < hi:
                mid = (lo+hi)//2
                if harmonic(mid,t)*largest*D <= goal:
                    hi = mid
                else:
                    lo = mid
            if hi == 251:
                continue
            candidate = (2048*p*u+mask(hi),k,hi,u,D,P,p)
            if best is None or candidate[0] < best[0]:
                best = candidate
    assert best is not None
    return best


def evaluate(data,r,step=1,goal=F('0.00005'),subtotals=None):
    hist,B,small,big = data
    Z=W=F(0)
    M=[0]*19
    J=[0]*19
    bins={}
    for n in range(int((300-192)/step)):
        t = 192+(n+1)*step
        mass = sum(hist[up(2*v*(t-step)):up(2*v*t)])
        _,k,L,u,D,P,p=choose(t,r,step,B,small,goal)
        assert u<=1 and D>=1 and 161<=L<=250
        Z+=high(2048*mass*u*p)
        W+=high(mass*mask(L))
        bins.setdefault((k,u<1),[]).append((int(t),L))
        cost = D*harmonic(L,t)
        for i,z in enumerate(P):
            M[i] = max(M[i],abs(z)*cost*small[i])
            J[i] = max(J[i],abs(z)*big[i])
    row=[up(y*10**10) for y in (Z,W,sum(M),sum(J))]
    if subtotals is not None: subtotals[r]=row
    print('r',r,'Z W harmonics large',*row)
    print('bins',[(tag,x[0],x[-1],len(x)) for tag,x in bins.items()])
    total = F('.000885180')+F(5,4)*(F('.00028949')+Z+W+sum(M)+sum(J))+F(1,10**12)
    print('r',r,'upper *1e9',up(10**9*total))
    return total


if __name__=='__main__':
    if not __debug__:
        raise RuntimeError('enable assertions')
    data=setup()
    subtotals={}
    for r,limit in ((128,16615),(126,22406),(124,30508)):
        assert evaluate(data,r,subtotals=subtotals) < F(limit,10**6)
    # Round every entry exactly as in the printed table, then verify
    # the tighter comparison even with the rounded inputs.
    from likelihood_grid import allowances
    for r,t,a,b,c,limit in [(128,117,115765513,5134201,2039932,15703),
                            (126,116,162014759,5254220,2000657,21113),
                            (124,115,226697711,5388955,1999163,28611)]:
        assert all(u<=v for u,v in zip(subtotals[r],(a,b,c,1),strict=True))
        total=F('.000383414')+F(allowances[t],10**9)+F(1,10**12)
        total+=F(t,100)*(F('.00028949')+F(a+b+c+1,10**10))
        print('r',r,'grid comparison upper x1e9',up(10**9*total))
        assert total<F(limit,10**6)
    print('PASS for inverse representatives. Actual crossing probability remains separate.')
