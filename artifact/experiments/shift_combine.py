"""Integer log comparison combining the common ideal, diagonal and
simultaneous score tests. Angles and coverage inputs are separate.
"""
from fractions import Fraction as F
from functools import lru_cache
from math import isqrt
import numpy as np
from radial_hinges import loglo,loghi,B,divup,check
import radial_cover as c
from shift_common import d,pi,v,E,expc,ceilfrac
import shift_cancel as cn
import shift_power as pw
from shift_energy import chirp
from shift_marker import logs
from time import perf_counter
import sys

if not __debug__:raise RuntimeError('enable assertions')
# Signed log grid I. Use I/H=1000 buckets per natural log for add.
I=1000000
H=1000
N=10**16
rates=tuple(range(38,101,2))
uplan=tuple(range(38,81,2))
assert B%I==0


def logu(x):
    x=F(x)
    return divup(loghi(x.numerator,x.denominator)*I,B)


@lru_cache(None)
def tables():
    # e^(-j/1000) times N rounded up; use 1 at -infinity as a
    # conservative replacement by the final table entry instead.
    scalar=ceilfrac(E(-F(H,I))*N)
    A=[N]
    for _ in range(28*I//H):
        A.append(divup(A[-1]*scalar,N))
    assert A[-1]<10000
    B0=[divup(loghi(a+N,N)*I,B) for a in A]
    assert min(B0)>=0 and max(B0)<I
    return np.array(A,dtype=np.int64),np.array(B0,dtype=np.int64)


def ladd(a,b):
    _,L=tables()
    return np.maximum(a,b)+L[np.minimum(np.abs(a-b)//H,len(L)-1)]


def lsum(X):
    # Up to 306 summands, last axis.
    E0,_=tables()
    assert 1<=X.shape[-1]<=306 and X.dtype==np.int64
    assert np.max(np.abs(X))<10**16
    M=X.max(axis=-1)
    Y=np.sum(E0[np.minimum((M[...,None]-X)//H,len(E0)-1)],axis=-1)
    assert N<=Y.min() and Y.max()<=X.shape[-1]*N
    return M+np.array([divup(loghi(int(y),N)*I,B) for y in Y.ravel()],
                      dtype=np.int64).reshape(Y.shape)


@lru_cache(None)
def heights(omega):
    # The lifted choice is used only on the ordinary term of (42).
    # For t<38 retain k=0. Monotonicity allows a coarser grid at large t.
    raw=[]
    ordinary=[]
    for r in range(32*210+1):
        if not r:raw.append(10**11);ordinary.append(10**11);continue
        if (r>=38*32 and r%4) or (r>=95*32 and r%16):
            raw.append(raw[-1]);ordinary.append(ordinary[-1]);continue
        y=F(r,32)
        val=pw.thermal(y)
        raw.append(logu(val))
        if y>=38:
            for k in range(1,omega+1):
                if k*(2261+9*(k-1))>420*omega:break
                val=min(val,pw.lifted(y,omega,2261,k))
        ordinary.append(logu(val))
    return np.array([ordinary,raw],dtype=np.int64)


@lru_cache(None)
def scales():
    # exp(-j/d) from below, d times the lower endpoint will be divided
    # by the upper endpoint of the index bin.
    return np.array([(10**12//E(F(j+1,d))) for j in range(695)],dtype=np.int64)


@lru_cache(None)
def scale(lo):
    # lo in units .001; resulting dY in units .00001, rounded down.
    return (d*lo*scales())//(10**10)


@lru_cache(None)
def counts(S,r0,lower):
    assert 0<=S<=500 and r0 in [0,1,2] and lower>=192
    f=logs(c.plan,lower)
    w=[]
    for j in range(696):
        g=f[j]-j
        A=cn.price(F(1),j,S,r0)[0]
        C=cn.price(F(1,4),j,S,r0)[0] if j<695 else A+10000
        w.append([ceilfrac((g+z)*I)+logu(2) for z in (A,C) if z<5000])
    assert len(w[-1])==1
    return np.array(w[:-1],dtype=np.int64).T,w[-1][0]


@lru_cache(None)
def base(omega,lo,hi,pivot):
    assert 410<=lo<hi<=813 and 1<=omega<=26
    y=scale(lo)
    t=np.array(rates,dtype=np.int64)[:,None]
    a=heights(omega)
    idx=t*y*32//10**7
    assert y.min()>0 and idx.min()>=1 and idx.max()<a.shape[1]
    ax=np.arange(695,dtype=np.int64)
    other=ladd(0,(ax+1+pivot)*I-((t-16)*y)//10)
    theta=np.minimum(a[:,idx],other)
    # 128*log(Y), with Y=G exp(-log index/d).
    z0=128*(logu(F(512,1)/(4*pi*pi*v))+logu(F(hi,1000)))+omega*logu(4)
    out=z0-ax*(I//2)+theta
    assert np.max(abs(out))<10**10
    return out


@lru_cache(None)
def rateset(U,sig,c0):
    assert U in uplan and sig>=20 and c0>=0
    i=rates.index(U)
    rate=[v for v in rates[i::2] if v<=U+48]
    H=[ceilfrac(I*(F((u-U)*c0,100)+F(((u-U)*sig)**2,20000))) for u in rate]
    M=np.array([h+logu(chirp(F(u,100),sig)) for h,u in zip(H,rate)],dtype=np.int64)
    L=np.array([h+1-d*(loglo(u,100)*I//B) for h,u in zip(H,rate)],dtype=np.int64)
    return i,len(H),M,L


def price(G,om,S,lower,U,pivot=32,r0=2,c0=180,sig=32):
    lo,hi=G
    A=base(om,lo,hi,pivot)
    j,n,M,L=rateset(U,sig,c0)
    R=A[:,j:j+2*n:2]
    unc=ladd(R[1,0]-72*I,np.min(R[1]+M[:,None],axis=0))
    first=ladd(np.minimum(R[0,0],L[0])-72*I,
               np.min(np.minimum(L[:,None],M[:,None]+R[0]),axis=0))
    B1=int(ladd(L[0]-72*I,min(L)))
    diag=B1+1-d*(loglo((2*pi).numerator,(2*pi).denominator)*I//B)
    delete=3-404*I+int(L[0])
    prefix=np.maximum.accumulate(first)+1
    C,last=counts(S,r0,lower)
    unc[420:]+=logu(4)
    raw=np.minimum(first+C[0],unc+C[1])
    A=np.r_[raw[1:],last+B1].astype(np.int64)
    assert np.max(abs(A))<10**10
    # Inclusive suffix sums by doubling. Under 11 successive log additions.
    h=1
    while h<len(A):
        A[:-h]=ladd(A[:-h],A[h:])
        h*=2
    return diag,delete,prefix,A

def profiles(i,G,T,err):
    W=[divup(x*I,B) for x in c.transfer()]
    v,u=c.choices(i,None,W,None,False)
    assert len(err)==len(u)
    def lp(a,b,c1):
        t=C1 if c1>=0 else C0
        return divup((a*d+b*(f-d))*I*B+c1*d*t*I,c.S*B)
    Q=[]
    for g in G:
        for f in T:
            assert type(f) is int and 192<=f<=300
            C1=loghi(g,1000)+c.C
            C0=loglo(g,1000)+c.C
            y=int(lsum(np.array([lp(*p)+w for p,w in zip(v,W,strict=True)],dtype=np.int64)))
            Q.append([y+lp(*p)+e*I for p,e in zip(u,err,strict=True)])
    return tuple(map(int,np.max(np.array(Q),axis=0)))


def combine(z,a,u,ell,kappa=120):
    assert u+kappa<=200 and 192<=ell<=300
    q,y,M,O=z
    m,h,w=a
    v=ladd(M+m,O+w)
    j=int(v.argmin())
    t=int(ladd(v[j],ladd(h+q,m+y)))
    return t+logu(8)-(200-u-kappa)*(I//100)*ell,j,q+h,m+int(M[j]),w+int(O[j])


def run(G,T,ell,err=(5,30,25),om=26,S=425):
    now=perf_counter()
    b=profiles(0,G,T,err)
    result=[]
    for u in uplan:
        z=price(G,om,S,192,u)
        a,j,q,m,w=combine(z,b,u,ell)
        result.append((a,u,j,q,m,w))
    a,u,j,q,m,w=min(result)
    print('G, T, ell',G,T,ell,'log scores x1e6',*b,'u, cut',u,j,
          'diag, early, late',q,m,w,'RMS suppression x10 floor',
          (-5*a)//I,'s',round(perf_counter()-now,2),flush=True)


def main():
    check()
    pw.prerequisites()
    print("first profile, energy c0=180, sigma=32, gamma<=1.375")
    for g,f,t in [(555,250,237),(530,237,240),(575,250,230),(520,235,225),
                  (605,265,224),(635,270,217),(675,270,210),(475,225,230)]:
        run((g,g+5),(f,f+5),t)
    print('Conditional comparisons only. Retain shape, arithmetic and score assumptions.')


if __name__=='__main__':main()
