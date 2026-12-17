"""Frequency split of the scalar weight at fixed guide and mask.
The envelopes are common to all mask terms on a retained input.
"""
from fractions import Fraction as F
from functools import lru_cache
from time import perf_counter
from math import isqrt
import numpy as np
import width_total as wt
import width_shared as s
import width_rect as r
from guide_weight import data,PI,S
from shift_common import E,ceilfrac
from shift_combine import logu,I
if not __debug__:raise RuntimeError("enable assertions")


def norms():
    Z=[0]*3
    q=dict(data())[57]
    assert len(q)==57
    for k,(a,b) in enumerate(q):
        j=0 if k<=19 else 1 if k<=39 else 2
        assert 2*k*1000*PI[1]<=256*S*s.angles[j]
        Z[j]+=(1 if k==0 else 2)*(isqrt(max(map(abs,a))**2+max(map(abs,b))**2)+1)
    assert sum(Z)<F(1103,1000)*S
    return [F(z,S) for z in Z]


@lru_cache(None)
def plans():
    H=s.read()
    assert tuple(H)==r.OPTIONS
    return H


def prices(plain,rest):
    e=0
    X=[]
    for i,h in plans().items():
        x=[]
        p=r.wp.options[i][0]
        m=sum(v==p for v,q in r.wp.options)*len(r.AA)
        for j,(_,_,row) in enumerate(h['threshold']['data']):
            z=plain if j==0 else rest
            t,c,k=row[s.er.levels.index(z)]
            e+=c
            q=r.divup(t*I,r.B)
            if j>=2:q+=h['diag'][j-2][s.dx.levels.index(z)]+logu(m)
            x.append(q)
        X.append(x)
    return np.array(X,dtype=np.int64),e


def mesh(step=1):
    r.check()
    r.sa.sr.prerequisites()
    G,T,A=wt.w.box(step,1)
    t=np.array(T,dtype=np.int64)
    X=[]
    for j in range(len(s.angles)):
        W={i:v['plans'][j] for i,v in plans().items()},r.data()[1]
        last=r.point(G[0],t,W)
        Y=[]
        for g in G[1:]:
            now=r.point(g,t,W)
            h=np.maximum(now,last)
            Y.append(np.maximum(h[:-1],h[1:]))
            last=now
        X.append(np.stack(Y))
    return G,T,A,np.stack(X,axis=1)


def score(mesh,C,plain,rest):
    G,T,A,X=mesh
    P,e=prices(plain,rest)
    n=len(s.angles)
    k=len(T)-1
    Z=np.broadcast_to(np.array(C[:-1],dtype=np.int64)[:,None],(len(C)-1,n*k))
    Y=[]
    for x,g,h in zip(X,G[:-1],G[1:],strict=True):
        z=r.margins((g,h),(x+P).reshape(n*k,*P.shape),Z)
        Y.append(z.reshape(len(C)-1,n,k,len(r.POLS)))
    return np.stack(Y,axis=2).transpose(1,0,2,3,4),e


@lru_cache(None)
def separate(i,h):
    b=np.asarray(wt.labels()[i]['rows'],dtype=np.int64)
    v=(b-np.array(h,dtype=np.int64)).min(axis=1)
    return 2048*6*F('1.155')*sum(E(F(int(x),I)) for x in v)


@lru_cache(None)
def tail(i):
    return 2048*E(F(wt.labels()[i]['tail'][-1],I))


def charge(X,Y,C,R,parts,norm):
    H=[wt.groups(X,y,C,R,parts) for y in Y]
    assert all(set(h)==set(H[0]) for h in H)
    return {k:tail(k[0])+sum(v*separate(k[0],h[k]) for v,h in zip(norm,H,strict=True)) for k in H[0]}


def main():
    t=perf_counter()
    now=lambda:round(perf_counter()-t,1)
    wt.gs.st.prerequisites()
    norm=norms()
    print('weight upper x1e9',*wt.show(*norm),flush=True)
    X=mesh()
    C=wt.cuts
    print('mesh',X[2].shape,'retained',X[2].sum(),'seconds',now(),flush=True)
    for p,k in [(650,550),(700,600),(700,550)]:
        Y,e=score(X,C,p,k)
        print('thresholds',p,k,'one-slot error x1e12',e,'seconds',now(),flush=True)
        for a,b,c in [(5,5,10),(0,0,15),(0,0,25),(5,0,25),(0,-5,25),(-5,-5,25)]:
            R=tuple((l+a,r+b,h+c,d) for l,r,h,d in wt.stages)
            prices=wt.constant(C,R)
            non=charge(X,Y,C,R,{5:[666],0:[650]},norm)
            out=wt.combine(non,prices,e,True)
            print('increments',a,b,c,'zero rem non D T G x1e9',*out,'s',now(),flush=True)
            if (p,k,a,b,c)==(700,550,0,-5,25):
                assert C==(198,205,212,220,230,240,248,256,321)
                assert R==((500,530,606,688),(490,520,630,708),(480,510,650,726),(475,500,675,750),
                           (470,495,701,782),(470,495,725,814),(470,495,745,814),(470,495,745,814))
                assert e==182688930 and int(X[2].sum())==22770
                switches,omit=prices
                assert wt.show(*omit)==[94280,56739]
                assert [h for v,h in switches]==[495,470,0]
                assert wt.show(*(v for v,h in switches))==[865556,451279,201581]
                order=((4,0),(3,0),(0,0),(0,1),(5,0),(5,1))
                assert set(non)==set(order)
                z=wt.show(*(non[g] for g in order))
                assert z==[47066,178908,320622,5769,9982,7686]
                assert out==(18481408,1209491,570031,20260928,24301269,64012188)
                print('AN cells, thresholds, switches, exclusions and six ceilings verified',*z,flush=True)
    print('PASS three-band calculation subject to stated estimates.')


if __name__=='__main__':main()
