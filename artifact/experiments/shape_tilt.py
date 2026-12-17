"""Tilted one-polynomial log determinants for conditioning on partner energy.
This prices the original Gaussian, extending (28); no sampling or independence
assumption about the spectral coordinates of an integer vector.
"""
from fractions import Fraction as F
from functools import lru_cache
from math import factorial as fac
import log_shape as ls
import shape_joint as sj
from shift_common import d,E,ceilfrac
from time import perf_counter
import sys

if not __debug__:raise RuntimeError('enable assertions')
N=24
D=1<<88
scale=10**14
unit=10**8


def prerequisites():
    ls.constants()
    assert E(-F('.6931471806'))*2<1
    assert sum(F(1,i) for i in range(1,1025))-F(10)*F('.6931471806')-F(1,2048)>F('.57721')
    assert E(-F('.694'))*2<1 and 88*F('.694')<62
    assert F('6.73')**32>2**88
    assert 16*(F('1.58')+63+F('1.023')*(62+32*F('5.73')))<5100
    assert 16*F(2*513+256,2**88)+32*E(-100)<F(1,unit)
    assert E(F('16.01'))<10**7
    assert sum(d*ls.zeta(j)[1]/(j*4**j) for j in range(2,N+1))+d*F(2,3*4**N)<16
    assert E(F(2,5))<2


@lru_cache(None)
def moment(c):
    assert 0<=c<=1
    m=[(F(1),F(1)),(F(0),F(0))]
    r=[None,None]
    for j in range(2,N+1):
        e=c**j-F(j,j-1)*c**(j-1)
        r.append(tuple(d*(z+e)/(j*16**j) for z in ls.zeta(j)))
        assert 0<r[-1][0]<=r[-1][1] and e<=0
        def side(i):
            y=sum(k*r[k][i]*fac(j-1)*m[j-k][i]/fac(j-k) for k in range(2,j+1))
            return ls.hi(y) if i else ls.lo(y)
        m.append((side(0),side(1)))
    return m


@lru_cache(None)
def sequence(c,a,high):
    assert F('.85')<=a<=F('1.18') and 0<=c<=a
    delta=F(20,D)+F(2,2**66)
    assert d*delta<F('.01')
    m=moment(c/a)
    out=[]
    for j,(l,h) in enumerate(m):
        err=(d*delta*10**7*fac(j)/4**j if j else 0)+a**264*F(5100**j,2**356)
        if high and j%2:l,h=-h,-l
        out.append((ls.lo(l-err),ls.hi(h+err)))
    seed=tuple(ls.lo((-1 if high and j%2 else 1)*(l+h)/2) for j,(l,h) in enumerate(m))
    return tuple(out),seed


@lru_cache(None)
def charge(c,a,h,high,degree=11):
    # a is the new precision. h is a cutoff on W_c, not on W_(c/a).
    c,a,h=F(c),F(a),F(h)
    assert 1<1/(a*h)<=4 and 1<=degree<=N//2
    log=ls.loglo(1/(a*h))
    z=log+c-c/a
    # loglo error <= 1/scale. Lower bound on either tail threshold.
    val=16*((F('.57721')-z-F(1,scale)) if high else (z-ls.gamma))
    t=F((val*unit)//1-1,unit)
    if t<=-1:return scale+1
    mm,s=sequence(c,a,high)
    p=ls.discrete_upper(t,sj.choose(t,s,degree))
    v=ls.price(p,mm)
    assert v>=0
    return min(scale+1,ceilfrac(v*scale))


@lru_cache(None)
def ratio(c,a,h,high,degree=11):
    # Factor before the tilted predictors, normalized odd Gaussian.
    r=F(charge(c,a,h,high,degree),scale)
    return r*(1+F(1,1<<300))*E((a-1)*d)/a**d


def main():
    start=perf_counter()
    prerequisites()
    print("orders 10 11 12, W cutoff, tilted upper times 1e10 for each order",flush=True)
    for c,high,v in [(0,True,[680,700,720,740,760]),
                    (450,False,[445,460,480,490,505,520,530]),
                    (450,True,[610,625,635,645,655,670])]:
        for a in [F(1),F('.97'),F('1.03')]:
            print('c x1k',c,'rate',a,'upper',high,flush=True)
            for t in v:
                print(t,*[ceilfrac(F(charge(F(c,1000),a,F(t,1000),high,j),10**4))
                          for j in (10,11,12)],flush=True)
    print('PASS tilted probabilities. No coverage claim. Seconds',round(perf_counter()-start,2))


if __name__=='__main__':main()
