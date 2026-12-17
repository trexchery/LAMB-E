"""Combine the individual score caps over rectangles, (58)-(63).
Print exact sufficient RMS bounds for selected rectangles. This alone
does not assert that rectangles cover all first inputs or that missing
pair mass is small.
"""
from functools import lru_cache
from time import perf_counter
import numpy as np
import width_prices as wp
import width_errors as er
import width_bands as wb
import shift_allocate as sa
from shift_combine import (F,I,d,B,logu,loglo,loghi,ladd,lsum,divup,
                           pw,price,check,uplan)
if not __debug__:raise RuntimeError('enable assertions')

# (60) with r=9/5, a=0,.2,.3. The bound for a=0 uses identity.
AA=wp.AA
assert AA==[0,20,30] and d==256 and wp.S==10*I
CA=np.array([0,20785,34694],dtype=np.int64)*(d*10)
LOSS=np.array([logu(F(100,100-a)) for a in AA],dtype=np.int64)
OPTIONS=tuple(range(len(wp.options)))
POLS=tuple(range(len(wp.policies)))
GUIDES=tuple(wb.tops)


@lru_cache(None)
def data():
    A=wp.inputs()
    assert tuple(A)==OPTIONS and wp.B==B
    W=np.array([divup(x*I,B) for x in wp.c.transfer()],dtype=np.int64)
    return A,W


@lru_cache(None)
def thresholds(plain,rest):
    ep=er.inputs()
    X=np.empty((len(OPTIONS),len(wp.names)),dtype=np.int64)
    e=0
    for i in OPTIONS:
        for j,(mu,s,rows) in enumerate(ep[i]['data']):
            z=plain if j==0 else rest
            idx=er.levels.index(z)
            t,p,k=rows[idx]
            X[i,j]=divup(t*I,B)
            e+=p
    assert abs(X).max()<10**9
    return X,e


def row(A,g,T):
    # T vector of integer energies. At a fixed G the part containing
    # log G is constant. Round this up before adding the linear part.
    lo=loglo(g,1000)+wp.c.C
    hi=loghi(g,1000)+wp.c.C
    y=np.array([divup(a*d*B+c*d*(hi if c>=0 else lo),B) for a,b,c in A],
               dtype=np.int64)
    slope=np.array([b for a,b,c in A],dtype=np.int64)
    assert abs(y).max()<10**12 and abs(slope).max()<10**10
    # S=10I. Compute ceil without overflowing in division.
    return (y+(T[:,None]-d)*slope+9)//10


def point(g,T,source=None):
    # (60), base and marked columns before adding -log(1-a),
    # followed by the three diagonal columns.
    assert 410<=g<=813 and T.dtype==np.int64 and T.min()>=192 and T.max()<=300
    A,W=data() if source is None else source
    C=[]
    for i in OPTIONS:
        q=A[i]
        v=lsum(W+row(q['main'],g,T))
        u=lsum(W+row(q['aux'],g,T))
        p=row(q['u'],g,T)
        x=np.array([v,v,*[(v*(100-a)+u*a+99)//100 for a in AA]]).T+p
        x[:,2:]+=CA
        assert abs(x).max()<10**11
        C.append(x)
    return np.stack(C,axis=1)


def rectangles(G,T):
    # Return one bound per column and rectangle by convexity in (log G,T).
    X=np.maximum(point(G[0],T),point(G[1],T))
    return np.maximum(X[:-1],X[1:])


@lru_cache(12)
def prices(G,pivot=32):
    out=[]
    for u in uplan:
        diag,delete,_,L=price(G,26,425,192,u,pivot)
        A=sa.early(G,u,-8118676,pivot)
        Q=L+logu(1390)
        assert abs(A).max()<10**11 and abs(Q).max()<10**11
        out.append((u,diag,delete,A,Q))
    return out


def margins(G,C,ells,pivot=32):
    # C=(intervals,option,5), ells=(cuts,intervals).
    assert ells.dtype==np.int64 and ells.min()>=192 and ells.max()<=300
    M,U=C[...,0],C[...,1]
    H=C[...,2:]
    ans=np.full((*ells.shape,len(OPTIONS)),10**12,dtype=np.int64)
    assert M.shape==ans.shape[1:] and abs(C).max()<10**11
    for u,diag,delete,A,Q in prices(G,pivot):
        # A is prefix max, Q is a suffix upper envelope. The intersection
        # only proposes a split, no monotonicity is needed for validity.
        p=np.searchsorted(A-Q,U-M)
        def both(t):
            k=t.clip(0,len(A)-1)
            return ladd(M+A[k],U+Q[k])
        w=np.minimum(both(p),both(p-1))
        y=ladd(w,M+delete)
        b=ladd(H+diag,y[...,None]+LOSS)
        v=b.min(axis=-1)+logu(24)  # includes final factor 3 of (63)
        ans=np.minimum(ans,v[None,:,:]-(80-u)*(I//100)*ells[...,None])
    out=np.stack([np.min(ans[..., [i for i,(p,q) in enumerate(wp.options) if p==a]],axis=-1)
                  for a in POLS],axis=-1)
    assert abs(out).max()<10**11
    return (-out)//2

@lru_cache(None)
def coeff():
    return {i:np.array(x['rows'],dtype=np.int64) for i,x in wb.read().items()}


def curve(Z):
    # For each returned guide and fixed family of rows (one class or a
    # union supplied by the caller) choose the policy separately by bin.
    ans=[]
    for i in GUIDES:
        y=coeff()[i]
        m=np.min(y-Z[...,None,:],axis=-1)
        u=lsum(np.stack([lsum(x) for x in np.array_split(m,4,axis=-1)],axis=-1))
        ans.append(-u)
    return np.stack(ans,axis=-1)


def main():
    start=perf_counter()
    check()
    sa.sr.prerequisites()
    l=[192,208,224,240]
    t=[(600,500),(650,550),(700,600),(450,400)]
    print("columns guides",*GUIDES,'ell',*l,flush=True)
    for i,j in t:print("tails per slot x1e12",i,j,thresholds(i,j)[1],flush=True)
    for g,f in [(555,250),(555,270),(500,245),(500,228),(475,225),(460,243),(435,212),
                (435,227),(410,215),(635,270),(675,270),(745,293),(785,295)]:
        G=g,g+3
        D=rectangles(G,np.array([f,f+2],dtype=np.int64))
        C=np.concatenate([D+thresholds(*v)[0] for v in t])
        h=margins(G,C,np.array([[y]*len(t) for y in l],dtype=np.int64))
        v=curve(h)
        print('G T',g,f,'central',*(h[1,0]*10//I),'seconds',round(perf_counter()-start,2),flush=True)
        for j,w in enumerate(t):
            print('margins x10',w[0],w[1],*(str(tuple(map(int,a))) for a in v[:,j]*10//I),flush=True)
    print("Separate rectangles only. Add label tail, constants, mask and exclusions separately.")


if __name__=='__main__':main()
