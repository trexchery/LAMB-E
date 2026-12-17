"""Upper constants for the auxiliary periodisation on the diagonal.
Only integer and rational comparisons. See reviews/T2-DENSITY.md.
"""
from functools import lru_cache
from fractions import Fraction as F
from shift_common import pi,E,constant_checks,ceilfrac
from radial_hinges import loglo,loghi,B,divup

if not __debug__:raise RuntimeError("enable assertions")

N=1<<204
A=1<<48
Q=1<<34
R=F(9,5)
GRID=256


@lru_cache(None)
def powers():
    # Enclose e^(-1/A), then powers 1, 2, 4, ... for the grid integer.
    lo=N-(N>>145)
    hi=lo+1
    for _ in range(145-48):lo,hi=lo*lo//N,divup(hi*hi,N)
    rows=[]
    for _ in range(7):
        T=[(N,N)]
        for _ in range(256):
            a,b=T[-1]
            T.append((a*lo//N,divup(b*hi,N)))
        rows.append(T[:-1])
        lo,hi=T[-1]
    return rows


def pair(x):
    # x>=0 in units 1/A
    assert x>=0
    if x>=116*A:return 0,1<<38
    a=b=N
    for row in powers():
        u,v=row[x%256]
        x>>=8
        a=a*u//N
        b=divup(b*v,N)
    assert x==0
    return a,b


def coshes():
    # 2 cosh(j/16) times A, at j=0 through 320.
    out=[]
    for j in range(321):
        u,v=pair(j*A//16)
        out.append((u*A//N+A*N//v,divup(v*A,N)+divup(A*N,u)))
    return out


def values(x,C):
    # K0 at x/Q. h=1/16 log trapezoid, strip and tails jointly <10^-38.
    assert Q//65536<=x<=50*Q
    a=b=0
    for j,(l,h) in enumerate(C):
        k=1 if j==0 else 2
        a+=k*pair(divup(h*x,2*Q))[0]
        b+=k*pair(l*x//(2*Q))[1]
    eps=divup(N,10**38)
    a,b=a//32-eps,divup(b,32)+eps
    assert 0<a<b and b-a<a//10**9
    return loglo(a,N),loghi(b,N)


def mesh():
    r=[Q//65536]
    while r[-1]<24*Q:r.append(r[-1]+r[-1]//GRID)
    r.append(2*r[-1]-r[-2])
    return r


def logarithms():
    C=coshes()
    pts=mesh()
    s=[]
    for x in pts:
        a,b=values(x,C)
        u=values(ceilfrac(x*R),C)[0]
        v=values(int(x*R),C)[1]
        s.append((x,b,u,v))
    for (a,la,_,_),(b,lb,mb,_),(c,_,_,mc) in zip(s,s[1:],s[2:]):
        ma=mb+(mb-mc)*(b-a)//(c-b)
        yield a,b,la,lb,ma,mb

def prices():
    assert pair(116*A)[1]==1<<38
    assert E(-116)*N<1<<38
    assert E(-100)*64<F(1,10**39)
    assert E(-116)*2<1
    out=list(logarithms())
    # ln(pi/r^2), rounded up.
    w=(pi+F('1e-24'))/R**2
    l=loghi(w.numerator,w.denominator)
    e=F(1,65536)
    left=e**2*(13**2+13+F(1,2))/2
    # K0(x)<=log(2/x)+1.  K0(rx)>=1 on this interval.
    assert loghi(2*65536,1)+B<=13*B and R*e*E(2)<F(1,2)
    # Tail integral <= integral_{24}^infty 10 t exp(-t) dt.
    right=250*E(-24)
    rows=[]
    for h in range(1,11):
        # Integrate t times the chord of the exponentiated affine bound.
        total=0
        for a,b,la,lb,ma,mb in out:
            v=[]
            for m,y in [(ma,la),(mb,lb)]:
                z=divup((2*20*y+h*(l-m))*A,20*B)
                e=pair(-z)[1] if z<=0 else divup(N*N,pair(z)[0])
                v.append(e)
            total+=(b-a)*((2*a+b)*v[0]+(a+2*b)*v[1])
        assert l<0
        u=2*(F(total,6*Q**2*N)+left+right)
        rows.append(loghi(u.numerator,u.denominator))
    return [divup(u,B//100000) for u in rows]


if __name__=='__main__':
    constant_checks()
    print("r",R,"s=(1 to 10)/20  upper log constants x1e5",*prices(),flush=True)
    print("Numerator only. The auxiliary period price is separate.")
