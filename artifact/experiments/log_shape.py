"""One-sided log-shape probabilities. No random sampling.

All bounds are rational. The choice of polynomial contacts is a design
heuristic only. Any distinct rational contacts pass the same inequality.
See T2-SHAPE for the proof and for which Gaussian measure is priced.
"""
from fractions import Fraction as F
from functools import lru_cache
from math import comb, factorial as fact
from shift_common import E, ceilfrac, constant_checks

if not __debug__:
    raise RuntimeError("enable assertions")

d=256
bits=184
scale=1<<bits
gamma=F('.577217')
max_degree=36


def lo(x):
    return F((x*scale)//1,scale)


def hi(x):
    return F(ceilfrac(x*scale),scale)


def loglo(z):
    z=F(z)
    assert 1<=z<=4
    t=(z-1)/(z+1)
    return lo(2*sum(t**(2*j+1)/(2*j+1) for j in range(84)))


@lru_cache(None)
def zeta(j):
    # Geometric expansion of 1/(1+t) in (1-t)/2.
    assert j>=2
    n=216
    block=1<<360
    row=[block//(k+1)**j for k in range(n)]
    s=0
    for k in range(n):
        s=2*s+row[0]
        row=[a-b for a,b in zip(row,row[1:])]
    q=F(s,block*(1<<n))
    r=1-F(1,2**(j-1))
    return lo((q-F(n,block))/r),hi((q+F(n,block)+F(1,2**n))/r)


@lru_cache(None)
def moments(order):
    c=[(0,0)]*2
    m=[(F(1),F(1)),(F(0),F(0))]
    for j in range(2,order+1):
        c.append(tuple(d*(z-F(1,j-1))/j/16**j for z in zeta(j)))
        assert 0<c[j][0]<=c[j][1]
        def moment(i):
            return sum((k*c[k][i]*fact(j-1)/fact(j-k))*m[j-k][i]
                       for k in range(2,j+1))
        m.append((lo(moment(0)),hi(moment(1))))
    return m,c


def constants():
    constant_checks()
    assert sum(F(1,j) for j in range(1,1025))-10*loglo(2)-F(1,2050)<gamma
    assert loglo(2)>F('.69') and E(-F('.694'))*2<1
    assert F('1.023')**32>2 and F('4.76')**32>2**72
    assert 16*(F('1.58')+51+F('1.023')*(50+32*F('3.76')))<3700
    assert (F(17,16)**8*F(256,255)**132)**32*2**33 < 8**32
    assert E(9)<8200
    m,c=moments(max_degree)
    assert sum(x[1]*4**j for j,x in enumerate(c))+d*F(2*4,3*4**len(c))<8


@lru_cache(None)
def transferred(rate):
    # Comparison includes the mass at degree 0. Not renormalised.
    rate=F(rate)
    assert F(1,2)<=rate<=2
    m=moments(max_degree)[0]
    delta=F(20,2**72)+F(2,2**54)
    assert d*delta<1
    out=[]
    for j,(a,b) in enumerate(m):
        err=(d*delta*8200*fact(j)/4**j if j else 0)+rate**264*F(3700**j,2**356)
        out.append((lo(a-err),hi(b+err)))
    return out


def tiny(rate,cut=40):
    # min y_i < 2^-cut. This cost is separate from the log-moment comparison.
    assert 30<=cut<=50
    return 3*d*(F(1,1+2**cut)+rate**264*F(1,2**356))


@lru_cache(None)
def hankel(m):
    # Return one possible inverse for designing contacts.
    seq=[lo((a+b)/2) for a,b in moments(max_degree)[0]]
    n=m+1
    h=[[seq[i+j] for j in range(n)]+[int(i==j) for j in range(n)]
       for i in range(n)]
    for j in range(n):
        assert h[j][j]>0
        h[j]=[u/h[j][j] for u in h[j]]
        for i in range(n):
            if i==j:continue
            h[i]=[u-h[i][j]*v for u,v in zip(h[i],h[j])]
    return [row[n:] for row in h]


@lru_cache(None)
def contacts(t,m):
    h=hankel(m)
    c=[int(2**152*sum(u*t**j for j,u in enumerate(row))) for row in h]
    unit=65536
    def sign(a):
        val=0
        for j,b in enumerate(c[::-1]):
            val=a*val+(b<<(16*j))
        return val>=0
    z=[]
    for a in range(-20*unit,26*unit,unit//8):
        b=a+unit//8
        sa=sign(a)
        if sa==sign(b):continue
        while b-a>1:
            mid=(a+b)//2
            if sign(mid)==sa:a=mid
            else:b=mid
        r=F(b,unit)
        if r!=t:z.append(r)
    return tuple(sorted(set(z)))


def linear(p,a):
    return [v-a*u for v,u in zip([0]+p,p+[0])]


def evaluate(p,t):
    s=0
    for a in p[::-1]:s=t*s+a
    return s


def discrete_upper(t,nodes):
    assert t not in nodes and len(nodes)==len(set(nodes))
    if not any(x<t for x in nodes):return [F(1)]
    def W(skip=None):
        p=[F(1)]
        for x in nodes:
            if x!=skip:p=linear(linear(p,x),x)
        return p
    w=W()
    p=[v/evaluate(w,t) for v in w]
    for x in nodes:
        if x<t:continue
        w=linear(W(x),t)
        v=1/(x-t)+2*sum(1/(x-y) for y in nodes if y!=x)
        b=evaluate(w,x)
        p=[r+(u-v*q)/b for r,u,q in zip(p,w+[0],linear(w,x))]
    assert evaluate(p,t)==1
    deriv=[j*v for j,v in enumerate(p) if j]
    assert all(evaluate(p,x)==int(x>t) and not evaluate(deriv,x) for x in nodes)
    return p


@lru_cache(None)
def polys(t):
    return [discrete_upper(t,contacts(t,m)) for m in range(7,max_degree//2+1)]


def price(p,mm):
    assert len(p)<=len(mm)
    return sum(c*(h if c>=0 else l) for c,(l,h) in zip(p,mm))


def shape(x,rate=F(1)):
    # x is a lower-tail threshold for the ratio geometric / arithmetic mean.
    # Energy T<=513. For the rate-scaled Gaussian, y=rate*x_i.
    rate=F(rate)
    t=F((16*(loglo(1/F(x))-gamma)*10**8)//1-1,10**8)
    assert t>0
    mm=transferred(rate)
    value,degree=min((price(p,mm),len(p)-1) for p in polys(t))
    assert value>=0
    return hi(value+tiny(rate)),degree


def main():
    constants()
    print("Rate-normalised Gaussian odd mass, T<=513. Ceilings x 10^10 / degree")
    for x in [39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54]:
        cells=[]
        for a in [100,110,120,130]:
            v,k=shape(F(x,100),F(a,100))
            cells.append((ceilfrac(v*10**10),k))
        print("G/(T/d) <= %d/100:"%x,*cells,flush=True)
    print("Rates 1, 1.1, 1.2, 1.3. No inference on actual fifth-test losses.")


if __name__=="__main__":
    main()
