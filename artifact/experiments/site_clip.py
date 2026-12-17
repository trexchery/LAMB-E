"""A comparison for the complement of an event on the four-test set.
Reuses the single-site transform in Appendix AA. The event itself need
not be a cylinder, and its mass in the sampled Gaussian is an input.
"""
from fractions import Fraction as F
from math import ceil
import site_pair as sp
from site_pair import S,interval,mul,PI,expc,ZERO,add,div,sub,ONE,log_real
from likelihood_grid import unit,D,square
from shift_common import E,ceilfrac
from time import perf_counter
import sys
if not __debug__:raise RuntimeError("enable assertions")


def mark():
    # Count |x| = 16 modulo 52, not the missing-site mask.
    # Reuse the real cosine columns with the second observable changed.
    M=sp.M
    series=[]
    for k in range(1+M//2):
        f=expc((ZERO,mul(PI,interval(F(2*((16*k)%M),M)))))[0]
        series.append((ZERO,div(mul(f,interval(2048)),M)))
    norm=sum((1 if j in (0,M//2) else 2)*max(map(abs,u)) for j,(_,u) in enumerate(series))
    assert norm<=2048*S+1000 and norm<4000*S
    sp.dp.basic()
    sp.env.certificate()
    p=sp.projected_main(series)
    # The last pair returned by the original routine now concerns the
    # new mark, not N. Its angular rem and dual price are unchanged.
    v=p[4][1]+sp.ANGLE*4000*sp.env.ONE_GAP+F(1,10**25)
    print("upper integral of 16 mark times 1e10",ceilfrac(v*10**10),flush=True)
    return v


def residual(logs,top,s):
    # Exact barycentric split; denominator of h is 10^10.
    assert len(logs)==18 and top>0 and s>=0
    b=div(log_real(mul(PI,interval(2*sp.v))),2)
    idx=[D*min(x,top) for x in logs]
    lo=min(x//1 for x in idx)
    hi=max(ceilfrac(x) for x in idx)
    a=[[0]*(hi-lo+1) for _ in range(2)]
    for j,x in enumerate(idx):
        z=expc((sub(interval(-(1+s)*F(j*j,2*sp.v)),b),ZERO))[0]
        y=F((1 if j==0 else 2)*z[1]*unit,S)
        i=x//1
        a[j%2][i-lo]+=ceilfrac((1+i-x)*y)
        if i<x:a[j%2][i+1-lo]+=ceilfrac((x-i)*y)
    even,odd=a
    # Track an upper integer total on each parity alongside downward
    # rounded arrays. Retain no more than 2D+1 integer outcomes.
    h,k=sum(even),sum(odd)
    for _ in range(9):
        assert h+k<2*unit
        h,k=ceilfrac(F(h*h+k*k,unit)),ceilfrac(F(2*h*k,unit))
        m=square([x+y for x,y in zip(even,odd,strict=True)])
        u=square(even)
        v=square(odd)
        l=max(-D,2*lo)
        r=range(l-2*lo,min(D+1,2*lo+len(m))-2*lo)
        even=[(u[i]+v[i])//unit for i in r]
        odd=[(m[i]-u[i]-v[i])//unit for i in r]
        lo=l
        assert 0<=min(odd) and sum(odd)<=k
    z=[4*x//unit for x in square(odd)]
    unused=4*ceilfrac(F(k*k,unit))-sum(z)
    assert unused>=0 and 1024*max(idx)<=125*D
    r=E(F('512.1')*s)/unit
    return [r*(125*unused+sum(p*max(0,F(i+2*lo,D)-F(t,1000))
                for i,p in enumerate(z))) for t in levels]


levels=range(45,121,5)


def test(v):
    now=perf_counter()
    logs=sp.likelihood()
    assert v>0 and sum(x>F('.028') for x in logs)==1 and logs[16]>F('.118')
    rows={}
    for cap in (28,35,42,50,60,70):
        for rate in (0,10,20):
            h,s=F(cap,1000),F(rate,1000)
            raw=residual(logs,h,s)
            # Retain all original h except at j=16.
            price=(logs[16]-h)*v
            for k,u in zip(levels,raw,strict=True):
                rows.setdefault(k,[]).append((price+u,cap,rate,u))
    print("x1e9, scalar cap and rate x1e3, remainder and total excess x1e9, allowable D mass x1e9",flush=True)
    for k in levels:
        x,cap,rate,u=min(rows[k])
        y=(F('.08675')-F(1,16)-x)/(1+F(k,1000))
        print(k,cap,rate,ceilfrac(u*10**9),ceilfrac(x*10**9),int(y*10**9))
    print('PASS positive-part comparison only. Seconds',round(perf_counter()-now,1))


if __name__=='__main__':
    if sys.argv[1:]==['--test']:test(F('.008'))
    else:test(mark())
