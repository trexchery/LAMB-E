"""Pointwise allocation of the early-bin prime-count costs, T2-UNION.
A common multiplier is taken before choosing the first-input parameters.
"""
import numpy as np
import shift_average as group
from shift_average import sc,pw,sr,I,F,logu,E,ceilfrac,ladd
from time import perf_counter
from functools import lru_cache

if not __debug__:raise RuntimeError("enable assertions")
# weight log corrections, calculated for these multiplicities.
levels=tuple(range(18,27))


@lru_cache(None)
def factors():
    # The gain over the raw trace is never larger than 4^4.
    raw=sc.heights(26)[1]
    target=sc.heights(26)[0]
    a={}
    assert raw.shape==target.shape
    for m in levels:
        t=sc.heights(m)[0]
        a[m]=max(0,int((t-target).max()))
        print("omega",m,"extra x1e6",a[m],flush=True)
    # A ceil log on a larger input can be used because the actual early
    # bound is defined using the rounded target, not the exact minimum.
    return [F(4**4,4**(26-n)) if n not in a else
            E(F(a[n],I))/4**(26-n) for n in range(27)]


def mean():
    u=sr.census()
    z=pw.newterminals()
    A=factors()
    B=[A[0]]
    for x in A[1:]:B.append(max(B[-1],x))
    y=B[0]*(1+F(1,2**355))
    for i in range(1,27):
        h=B[i]-B[i-1]
        if not h:continue
        b=1+F(1,2**355) if i<15 else F(sr.cover(u,z,i,3261+i),sr.S)
        y+=h*b
    print("mean weight upper x1e10, log x1e6",ceilfrac(y*10**10),logu(y),flush=True)
    return y


def early(G,u,charge,pivot=32,c0=180,sig=32):
    H=sc.base(26,*G,pivot)[0]
    j,n,M,L=sc.rateset(u,sig,c0)
    p=H[j:j+2*n:2]
    # Extract the weight before summing the first-input Gaussian.
    a=ladd(p[0]-72*I,np.min(p+M[:,None],axis=0))
    return np.maximum.accumulate(a)+charge


def main():
    start=perf_counter()
    sc.check()
    sr.prerequisites()
    f=logu(mean())
    for g,u in [(555,54),(555,66),(460,72),(435,80),(675,46),(765,44)]:
        G=g,g+3
        L=sc.price(G,26,425,192,u)
        Y=early(G,u,f)
        print('G,u',g,u,'improvement before adding deletion x1e6',
              [(k,int(L[2][k]-Y[k])) for k in (100,220,260,300,320,340)],flush=True)
    print('PASS early-bin trace allocation. Elapsed',round(perf_counter()-start,2))


if __name__=='__main__':main()
