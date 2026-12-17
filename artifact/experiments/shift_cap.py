"""An exact cap calculation for products of radial mixtures.
The conditions for the nonlinear application are separate. There is
no fitted quadrature or hardware logarithm in the moving-cap proof.
"""
from fractions import Fraction as F
from functools import lru_cache
from shift_common import d,pi,E,up,expc,ln,constant_checks
from shift_flat import lattice

if not __debug__:
    raise RuntimeError('enable assertions')


def chord(a):
    if not a:return F(0)
    r=E(-2*pi*pi/a)
    # 2 log coth(pi^2/a) = 4 atanh r.
    return up(4*r*sum(r**(2*j)/(2*j+1) for j in range(8))+
              4*r**17/(17*(1-r*r)))


@lru_cache(None)
def cuts(step):
    assert step in [F(1,4),F(1,8),F(1,16)]
    a=[F(0),F(3,2)]
    while a[-1]<F(39,4):
        a.append(a[-1]+step)
    assert a[-1]<pi*pi
    f=[chord(x) for x in a]
    p=[(f[i+1]-f[i])/(a[i+1]-a[i]) for i in range(len(a)-1)]
    assert p[0]>0 and p[-1]*a[-1]>=1
    assert all(u<w for u,w in zip(p,p[1:]))
    e=[F(0)]*len(p)
    for i in range(1,len(p)):
        u,w=p[i-1:i+1]
        # At the breakpoint we can round b to either vertex with
        # an upper logarithmic price. The t=log b chord error uses
        # (log r)^2 <= (r-1)^2/r. The monotone bound uses only w.
        err=d*min(a[i]*(w-u),a[i]*(w-u)**2/(8*u),(w-u)**2/(8*u*u))
        for j in (i-1,i):
            e[j]=max(e[j],err)
    return [(b,up(expc(d*(f[i]-a[i]*b)+e[i]))) for i,b in enumerate(p)]


@lru_cache(None)
def mix(x,panels=1024):
    # S=c Gamma(2), x=b/c. Integrate e^t times Pr[S>=b/t] by
    # a lower sum. Use the survival lower value at the left.
    assert 0<x<2 and 64*panels<2**42
    area=0
    h=1/E(F(-1,panels))
    u=1
    for j in range(panels):
        if j and j>=x*panels/64:
            y=x*panels/j
            area+=((1+y)*(h-1)*u*2**72/E(y))//1
        u=F((u*h*2**72)//1,2**72)
    return up(E(1)*(E(-x)+x)-F(area,2**72))


def check(P,Q,r,step=F(1,4)):
    P,Q,r=map(F,(P,Q,r))
    assert 0<Q<=P and 0<=r<=1
    t=cuts(step)
    terms=[up(h*((1-r)*mix(b/P)+r*mix(b/Q))**d) for b,h in t]
    orig=lattice(P,Q,r)
    val=sum(terms)
    def ceiling(z):
        u=0
        while z*expc(F(-u,100))>=1:u+=1
        return u
    ans=ceiling(val),ceiling(orig)
    print(P,Q,r,'grid',str(step),'strict log upper x100 dynamic and fixed',*ans,
          'diagnostic log',round(ln(val),4),round(ln(orig),4),flush=True)
    return ans


if __name__=='__main__':
    constant_checks()
    for a in [('1.4','.12','.24'),('1.38','.12','.22'),('1.36','.12','.24'),
              ('1.5','.12','.24'),('1.4','.14','.24'),('1.4','.12','.20')]:
        check(*a)
    print("No bound on the simultaneous norm test or on acceptance.")
