"""Combining the homogeneous parts at integer panel parameters.
Polynomial and scale operations after quadrature use exact integers.
"""
from math import isqrt
from fractions import Fraction as F
import numpy as np
import radial_parts as parts
from radial_parts import rt
from time import perf_counter
from shift_common import E

if not __debug__:raise RuntimeError("enable assertions")
Q=1<<24
deg=[0,0,2,2,4,0,0,0,1,1,2,2,3,4]


def scale(row,S):
    assert len(row)==6 and len(S)==3
    _,_,p,*_=row
    phi,tau,unit=S
    assert 0<phi<=p and tau>=40000 and unit==parts.tau0
    r=F(phi,p)
    y=F(unit,tau)
    a=[Q,(Q*r)//1,(Q*r*r)//1]
    b=[1+isqrt((Q*Q*y**j)//1) for j in deg]
    return a,b


def product(x,s):
    # Exact upper rounding of x*s/Q with signed x.
    assert max(abs(int(x.min())),abs(int(x.max())))<2**54
    a,b=divmod(x,Q)
    assert 0<=s.min() and s.max()<=626*Q
    assert int(s.max())*max(abs(int(a.min())),abs(int(a.max())))<2**61
    return a*s+(b*s+Q-1)//Q


def values(rows,coeff,proposal):
    assert coeff.dtype==np.int64 and coeff.shape==(len(rows),3,len(rt.rates),3,len(deg))
    f,b=zip(*(scale(row,s) for row,s in zip(rows,proposal,strict=True)))
    ratios=np.array(f,dtype=np.int64)[:,:,None,None,None]
    p=product(coeff,ratios+(coeff>=0)).sum(axis=1)
    assert p.min()>-2**58 and p.max()<2**58
    H=product(np.maximum(p,0),np.array(b,dtype=np.int64)[:,None,None,:])+1
    assert H.min()>0 and H.max()<2**58
    return rt.damp(H.tolist())

def test():
    rt.common()
    then=perf_counter()
    rows,coeff=parts.load(120,1375)
    ref,v,A=rt.load(rt.table(0))
    assert ref[:2]==(120,1375)
    assert all((a[:2],a[3:5])==(b[:2],b[3:5]) for a,b in zip(rows,v,strict=True))
    y=values(rows,coeff,[(p,t,parts.tau0) for _,_,p,L,R,t in v])
    print('old profile, minimum delta, rel. ratios (diagnostic), elapsed',
          int((y-A).min()),np.round(np.max(y/A,axis=(0,1,2)),4),round(perf_counter()-then,2))
    assert np.all(y>=A)
    # Cross-check the three powers against a scalar evaluation,
    # on a second set of damping and width inputs.
    for h in [40000,700123,2112567,6700002]:
        rule=[(max(1,p//7),h,parts.tau0) for l,u,p,L,R,t in rows]
        z=values(rows,coeff,rule)
        for i in range(0,len(rows),41):
            r=F(rule[i][0],rows[i][2])
            for j in (0,4,8):
                for m in range(3):
                    p=coeff[i,:,j,m,:].tolist()
                    V=[]
                    for f,l in zip(zip(*p),deg,strict=True):
                        a=max(F(0),sum(x*r**n for n,x in enumerate(f)))
                        G=a*a*F(parts.tau0,h)**l
                        V.append(1+isqrt(G//1))
                    # Both calculations round upward, so compare with
                    # the lower floored integer polynomial (bypass roundoff).
                    assert all(u>=t for u,t in zip(z[i,j,m],rt.damped([w-1 for w in V]),strict=True))
        print("scaled width 1/7, rate",h,"max J,K",int(z[...,0].max()),int(z[...,1].max()),flush=True)
    print("PASS grid assembly and sample checks for the width parts.")


if __name__=='__main__':test()
