"""Exact first-slot grid. No pruning depends on a floating logarithm."""
from functools import lru_cache
import numpy as np
import width_rect as r
from width_rect import (I,F,d,B,loglo,loghi,thresholds,GUIDES)
from time import perf_counter

if not __debug__:raise RuntimeError('enable assertions')


def cuts(a,b,w):
    assert a<b and w>=1
    return list(range(a,b,w))+[b]


def retained(g,h,t,u):
    # True if the closed box might contain a point in the region.
    mn=loglo(g,1000)
    mx=loghi(h,1000)
    if mn*d*100+38*B*d>=B*(u-d)*100:return False
    for m,n in [(46,1),(44,2)]:
        if (mx-loglo(m,100))*d*n<=B*(t-d):return False
    return True


def box(gstep,tstep):
    G=cuts(410,813,gstep)
    T=cuts(192,300,tstep)
    return G,T,np.array([[retained(g,h,t,u)
           for t,u in zip(T,T[1:])] for g,h in zip(G,G[1:])],dtype=bool)


def build(gstep=3,tstep=2):
    # Integer upper bounds per box before one-slot errors.
    G,T,A=box(gstep,tstep)
    r.check()
    r.sa.sr.prerequisites()
    out=[]
    Q=np.array(T,dtype=np.int64)
    a=r.point(G[0],Q)
    for g in G[1:]:
        b=r.point(g,Q)
        X=np.maximum(a,b)
        out.append(np.maximum(X[:-1],X[1:]))
        a=b
    return G,T,A,np.stack(out,axis=0)


def batch(data,plain,rest,ells,pivot=32):
    # ells=(cuts,ng,nt). Use 192 for any unused ell. Retention is separate.
    G,T,A,D=data
    t,e=thresholds(plain,rest)
    assert ells.shape[1:]==A.shape
    return np.stack([r.margins((l,u),D[j]+t,ells[:,j],pivot)
                     for j,(l,u) in enumerate(zip(G,G[1:]))],axis=1),e


def group(Y,ix):
    # (65) on a single assigned union.
    return r.curve(Y.min(axis=0))[GUIDES.index(ix)]


def check():
    start=perf_counter()
    grid=build()
    G,T,A,D=grid
    print('boxes, retained',A.shape,int(A.sum()),'seconds',round(perf_counter()-start,2),flush=True)
    Z=np.broadcast_to(np.array([200,204,210],dtype=np.int64)[:,None,None],(3,*A.shape))
    Y,e=batch(grid,650,550,Z)
    print('per orientation allowance x1e-12',e,'seconds',round(perf_counter()-start,2),flush=True)
    for l,u,i in [(410,460,4),(460,510,3),(510,550,0),(550,625,1),(625,710,5),(710,813,5)]:
        Q=A&(np.array(G[:-1])[:,None]>=l)&(np.array(G[:-1])[:,None]<u)
        print('g lower corners',l,u,'guide',i,'margins x10',
              *(int(10*group(y[Q],i)//I) for y in Y),flush=True)
    print("Test groups only. No proof of sufficient margins or combined costs.")


if __name__=='__main__':check()
