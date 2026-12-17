"""Average the prime multiplicity for early bins only.
All costs are universal in the remaining first-input restrictions.
The numerator boundary conditions are derived in T2-UNION.
"""
from fractions import Fraction as F
from functools import lru_cache
from time import perf_counter
import numpy as np
import shift_combine as sc
from shift_combine import I,logu,ladd,pw,rates
import shape_region as sr
from shift_common import ceilfrac,E
if not __debug__:raise RuntimeError("enable assertions")

floors=(0,6,12,17,22)
assert all(k*(2261+9*(k-1))<=420*M for k,M in enumerate(floors))
def wt(n):
    h=max(i for i,v in enumerate(floors) if n>=v)
    return F(1,4**(26-n-(4-h)))


def average():
    u=sr.census()
    z=pw.newterminals()
    y=wt(0)*(1+F(1,2**355))
    tail=[]
    assert all(wt(i-1)<=wt(i) for i in range(1,27))
    for i in range(1,27):
        h=wt(i)-wt(i-1)
        if not h:continue
        if i<15:b=1+F(1,2**355)
        else:b=F(sr.cover(u,z,i,3261+i),sr.S)
        y+=h*b
        if i>=15:tail.append([i,ceilfrac(b*10**10)])
    print("levels and upper x1e10",tail,flush=True)
    print("first slot mean weight upper x1e10, log upper x1e6",
          ceilfrac(y*10**10),logu(y),flush=True)
    return y


@lru_cache(None)
def thermal(t):
    # Single artificial list of length floors[h] for each portfolio.
    v=pw.thermal(t)
    if t<38:return v
    A=[v]
    for h in range(1,5):
        b=pw.lifted(t,floors[h],2261,h)
        A.append(b)
    # For h<k, apply h factors and allow 4^(k-h).
    return min(max(z/F(4**(k-i)) for i,z in enumerate(A[:k+1])) for k in range(5))


@lru_cache(None)
def trace():
    # Lower mesh from the T2-COMBINE trace.
    vals=[10**11]
    for r in range(1,32*210+1):
        if (r>=38*32 and r%4) or (r>=95*32 and r%16):
            vals.append(vals[-1])
        else:vals.append(logu(thermal(F(r,32))))
    return np.array(vals,dtype=np.int64)


@lru_cache(None)
def early_base(lo,hi,pivot):
    y=sc.scale(lo)
    assert 410<=lo<hi<=813
    t=np.array(rates,dtype=np.int64)[:,None]
    idx=t*y*32//10**7
    assert idx.min()>=1 and idx.max()<len(trace())
    ax=np.arange(695)
    other=ladd(0,(ax+1+pivot)*I-((t-16)*y)//10)
    theta=np.minimum(trace()[idx],other)
    z0=128*(logu(F(512,1)/(4*sc.pi*sc.pi*sc.v))+logu(F(hi,1000)))+26*logu(4)
    # The extraction of wt(n) only uses the uncapped quantities.
    ans=z0-ax*(I//2)+theta
    assert np.max(np.abs(ans))<10**10
    return ans

# Set only after checking the mean, initial conservative target.
charge=3000000


def early(G,u,pivot=32,c0=180,sig=32):
    lo,hi=G
    H=early_base(lo,hi,pivot)
    j,n,M,L=sc.rateset(u,sig,c0)
    p=H[j:j+2*n:2]
    a=ladd(p[0]-72*I,np.min(p+M[:,None],axis=0))
    return np.maximum.accumulate(a)+logu(F(charge,10**10))


def price(G,u,cut=(26,425,192),pivot=32,c0=180,sig=32):
    D,Y,A,L=sc.price(G,*cut,u,pivot=pivot,c0=c0,sig=sig)
    return D,Y,early(G,u,pivot,c0,sig),L


def main():
    start=perf_counter()
    sc.check()
    sr.prerequisites()
    assert average()<=F(charge,10**10)
    a=trace()
    o=sc.heights(26)[0]
    print('change x1e6 before mean, min and max',int((a-o).min()),int((a-o).max()))
    for g,u in [(555,54),(555,66),(460,72),(435,80),(675,46),(765,44)]:
        G=g,g+3
        L=sc.price(G,26,425,192,u)
        Y=early(G,u)
        print('G,u',g,u,'improvement before adding deletion x1e6',
              [(k,int(L[2][k]-Y[k])) for k in (100,220,260,300,320,340)],flush=True)
    print('PASS early-bin multiplier only. Elapsed',round(perf_counter()-start,2))


if __name__=='__main__':main()
