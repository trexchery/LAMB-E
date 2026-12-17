"""One-sided truncated exponential weights with selected negative nodes removed.
The proof uses a Laplace representation and Hermite interpolation.
"""
from fractions import Fraction as F
from functools import lru_cache
from math import factorial as fac
from gaussian_pair import (S,PI,ZERO,ONE,add,sub,mul,div,interval,inv,plus,
                           times,scale,recip,expc)
from site_transform import neg,diff,by,major

def polynomial(nodes):
    # product (X-x), coefficients of increasing powers
    p=[1]
    for x in nodes:
        p=[a-x*b for a,b in zip([0]+p,p+[0])]
    return p

def jet(lam,m):
    # Derivatives at 0 of (lambda-y)/(exp(lambda-y)-1).
    q=expc((interval(lam),ZERO))[0]
    z=inv(sub(q,ONE))
    v=[]
    for k in range(m+1):
        h=interval(lam if k==0 else -int(k==1))
        for j in range(1,k+1):
            p=div(v[k-j],fac(j))
            h=add(h,mul(q,p if j%2 else neg(p)))
        v.append(mul(h,z))
    return [mul(interval(fac(k)),x) for k,x in enumerate(v)]

def samples(lam,supp):
    assert lam>0 and len(supp)==len(set(supp)) and all(i<0 for i in supp)
    derivatives=jet(lam,2*len(supp))
    def pair(p):
        value=ZERO
        for f,g in zip(p,derivatives,strict=True):
            value=add(value,mul(interval(f),g))
        return value
    def other(r):
        return [j for j in supp if j!=r]
    for r in (0,*supp):
        rem=other(r)
        p=polynomial(([] if r==0 else [0])+rem*2)
        den=sum(x*r**i for i,x in enumerate(p))
        at=[F(x,den) for x in p]
        jump=sum((F(1,r-j) for j in rem),F(0))
        if r==0:
            u,w=pair(at),ZERO
            value=F(1)
            slope=-2*jump
        else:
            slope=-2*(F(1,r)+jump)
            value=F(r*polynomial(rem)[0]**2,den)
            deriv=F(1,r)+2*jump
            det=[x-r*y for x,y in zip([0]+at,at+[0])]
            base=[x-deriv*y for x,y in zip(at+[0],det)]
            u,w=pair(base),pair(det)
        assert value>0
        yield r,u,w,interval(value*slope),interval(value)

def compute(i,n,L,target,tilt,records,cache):
    beta=F(i,n)
    assert 0<=beta<1
    b=interval(1-beta)
    lam=interval(tilt*L/n)
    if i==0:
        coeff=inv(sub(expc((lam,ZERO))[0],ONE)),ZERO
        majorant=ONE
        for r,u,w,x,y in records:
            coeff=add(coeff[0],w),ZERO
            if r:
                majorant=add(majorant,y)
        maj=majorant,ZERO
    else:
        # Cardinal double samples. The transforms of the value and
        # derivative atoms are 1-beta and -i/(2*pi) on 0<beta<1.
        h=div(inv(PI),2)
        p=recip(diff(expc((lam,mul(PI,interval(2*beta)))),(ONE,ZERO)))
        coeff=times(p,(b,mul(h,lam)))
        maj=(ZERO,ZERO)
        for r,u,w,x,y in records:
            ph=cache((-i*r)%n)
            coeff=plus(coeff,times(ph,(mul(b,w),neg(mul(h,u)))))
            maj=plus(maj,times(ph,(mul(b,y),neg(mul(h,x)))))
    phase=expc((ZERO,mul(PI,interval((2*i*target/L)%2))))
    return by(times(phase,coeff),n),by(times(phase,maj),n)

def row(n,L,T,tilt,nodes,limit=None):
    @lru_cache(None)
    def phase(k):
        return expc((ZERO,mul(PI,interval(F(2*k,n)))))
    samples0=tuple(samples(tilt*L/n,nodes))
    return [compute(i,n,L,T,tilt,samples0,phase) for i in range(n if limit is None else limit)]
