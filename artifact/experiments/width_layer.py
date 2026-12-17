"""Apply the plain diagonal layer mean within each angular policy.
No change to the first-slot retained set or to the error charge.
"""
from functools import lru_cache
import numpy as np
import width_rect as r
import width_mesh as w
import width_diagonal as dx
from shift_combine import logu,I
from time import perf_counter

if not __debug__: raise RuntimeError('enable assertions')


@lru_cache(None)
def cuts(plain,rest):
    X,e=r.thresholds(plain,rest)
    W=dx.read()
    assert set(W)==set(r.OPTIONS)
    V=X.copy()
    for i in r.OPTIONS:
        p=r.wp.options[i][0]
        count=sum(1 for j,k in r.wp.options if j==p)*len(r.AA)
        for j,v in enumerate(W[i]):
            z=v[dx.levels.index(rest)]
            V[i,j+2]+=z+logu(count)
    return V,e


def batch(data,plain,rest,ells,pivot=32,compute=r.margins):
    G,T,A,D=data
    t,e=cuts(plain,rest)
    assert ells.shape[1:]==A.shape
    return np.stack([compute((l,u),D[j]+t,ells[:,j],pivot)
                     for j,(l,u) in enumerate(zip(G,G[1:]))],axis=1),e


def main():
    st=perf_counter()
    r.check()
    r.sa.sr.prerequisites()
    for a,b in [(650,550),(700,600),(700,650)]:
        t,e=cuts(a,b)
        print('plain, rest, error per slot x1e-12',a,b,e,'adjustments to diagonal x1e6',flush=True)
        print(t[:,2:]-r.thresholds(a,b)[0][:,2:])
    for g,f in [(555,250),(500,239),(470,239),(435,218),(620,265),(745,284)]:
        G=g,g+2
        C=r.rectangles(G,np.array([f,f+1],dtype=np.int64))
        y=np.array([[202],[220],[230]],dtype=np.int64)
        h=r.margins(G,C+cuts(650,550)[0],y)
        u=r.margins(G,C+r.thresholds(650,550)[0],y)
        v=r.curve(h)
        print('G T',g,f,'columns',*r.GUIDES,'ell, margins x1e6, gain x1e6, before mask',flush=True)
        for e,a,b in zip(y[:,0],v[:,0],r.curve(u)[:,0],strict=True):
            print(int(e),*map(int,a),*map(int,a-b),flush=True)
    print('PASS layered prices for isolated boxes. No coverage inference. Seconds',round(perf_counter()-st,2))


if __name__=='__main__':main()
