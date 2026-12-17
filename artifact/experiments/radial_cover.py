"""A common envelope for all 306 terms of one radial family.
Coefficients of the affine functions are free rational choices.
The tail proof uses these choices verbatim, independent of the optimiser.
"""
from fractions import Fraction as F
from collections import defaultdict
from functools import lru_cache
from bisect import bisect_left
from pathlib import Path
from math import isqrt
import radial_hinges as h
from radial_hinges import rt,B,loglo,loghi,ceilfrac,divup
import radial_score as rs
from radial_score import ls,d,joint
from shift_common import E
import sys

if not __debug__:raise RuntimeError("enable assertions")
S=10**7
C=577*B//1000
X=rt.X
P=rt.P
n=32
anchor=180
plan=(F(2),F('.14'),F('.25'),F('.68'),F('2.5'))


def transfer():
    a=[]
    for u,l,r in zip(rt.rates,rt.knots,rt.knots[1:]):
        z=ceilfrac(B*(F('.32')*F('239.36')-F(u*anchor,rt.N)-F(l*r,2)))
        for w,g in h.knots():a.append(z+g)
    return a


def path(i):
    return Path(__file__).with_name('radial_fit_'+str(i)+'.txt')


def design(M,W,rows):
    import numpy as np
    from scipy.special import logsumexp
    from scipy.optimize import minimize
    l,u=(np.array(rows).T[:2])/X
    x=(l+u)/2
    v=np.exp(-l)-np.exp(-u)
    v=v/v.sum()
    A=np.c_[np.ones(len(x)),x-1,np.log(x)+.577]
    def reg(Y):
        t=np.sqrt(v)
        return np.linalg.lstsq(A*t[:,None],(Y*t).T,rcond=None)[0].T
    def res(Y,P):return Y-np.einsum('ij,kj->ik',P,A)
    H=np.array(M).T/B
    V=reg(H)
    R=res(H,V)
    q=(H*v).sum(axis=1)*d+np.array(W)/B
    m=q.argmax()
    U=R-R[m]
    def obj(z):
        a=(d*U-z[:,None])/s
        p=logsumexp(a,axis=0)
        c=logsumexp(q+z)
        return c+s*(v*p).sum(),np.exp(q+z-c)-(v*np.exp(a-p)).sum(axis=1)
    z=1.5*np.sqrt((v*U**2).sum(axis=1)*d)
    for s in [1.,.12,.04]:
        z=minimize(obj,z,jac=True,method='L-BFGS-B',options={'maxiter':110,'ftol':1e-9}).x
    V[:,0]+=z/d
    outer=res(H,V).max(axis=0)
    p=x*np.array([v[2] for v in rows])/P
    from shift_coupled_screen import tilts
    L=tilts(x,p,*map(float,plan))[1]
    Y=outer+np.array([0*p,-np.log(p),L])
    V2=reg(Y)
    return [tuple(round(float(a)*S) for a in t) for t in np.vstack((V,V2))]


def choices(i,M,W,rows,emit):
    if emit:
        p=design(M,W,rows)
        path(i).write_text(''.join(' '.join(map(str,v))+'\n' for v in p),encoding='ascii',newline='\n')
    p=[tuple(map(int,y.split())) for y in path(i).read_text().splitlines()]
    assert len(p)==len(W)+3 and all(len(t)==3 for t in p)
    return p[:-3],p[-3:]


def upperlog(t):
    return loghi(t.numerator,t.denominator)


@lru_cache(None)
def mark(row):
    lo,hi,phi,*_=row
    p=F(hi*phi,X*P)
    A,D,r,s,z=plan
    H=A/D
    # Use the arithmetic-mean option (29) at a common probability
    # for a whole radial panel. Its validity is checked at the right end.
    x=F(lo+hi,2*X)
    a=(1-r)*s
    b=r*H*z
    q=min(F(1),(A/p-1)/(H-1),1/(1+a*E((z-s)*x)/b))
    q=F((q*10**7)//1,10**7)
    assert 0<=q<=1 and p*(1+q*(H-1))<=A
    L=upperlog(A*P/phi)
    if q:L+=ceilfrac(q*upperlog(q/b))
    if q!=1:L+=ceilfrac((1-q)*upperlog((1-q)/a))
    return L,(1-q)*(s-1)+q*(z-1)


def profiles(rows,M,V,U):
    # Endpoint upper bounds on each mesh chord. Retain both adjacent
    # panels at every common endpoint. Coordinates are x-1 and log x+.577.
    mesh=rs.mesh(n)
    idx={x:j for j,x in enumerate(mesh)}
    vals=[[None]*len(mesh) for _ in U]
    for j,(row,t) in enumerate(zip(rows,M,strict=True)):
        l,u,phi,*_=row
        y,v=mark(row)
        d0=loghi(P,phi)
        for k in range(idx[F(l,X)],idx[F(u,X)]+1):
            x=mesh[k]
            assert B%x.denominator==0 or x.denominator<=2**45
            xl=(x.numerator*B)//x.denominator-B
            z=loglo(x.numerator,x.denominator)
            assert loghi(x.numerator,x.denominator)-z<=2
            # Chord gap for log x at most 1/(8*n^2).
            r=z+C
            gap=divup(B,8*n*n)
            def price(a,b,c):
                return (a*B+b*xl+c*r+min(0,b)+min(0,c)*(gap+2))//S
            h=max(p-price(*v0) for p,v0 in zip(t,V,strict=True))
            for score,f,u0 in zip(vals,[0,d0-z,y+ceilfrac(x*v*B)-z],U,strict=True):
                value=h+f-price(*u0)
                if score[k] is None or score[k]<value:score[k]=value
    return vals


def tail(i=0,emit=False):
    h.check()
    rows,M=h.values(i)
    w=transfer()
    V,U=choices(i,M,w,rows,emit)
    H=profiles(rows,M,V,U)
    a,b=F('1.025'),F('.08')
    for j,(A,r) in enumerate(zip(H,[F(1),F(6),F(5)],strict=True)):
        lo=F(joint.outside())+F(1,10**14)
        v=tuple(F(y,B)/r for y in A)
        m,s,err=rs.moments(a,b,n,v)
        print('component',j,'linear',*U[j],'dual log2 diff numerators',
              *[e.numerator.bit_length()-e.denominator.bit_length() for e in err[::4]])
        print("ceilings x1e10, at sd, prices",r,flush=True)
        for k in range(4,15):
            t=F(k,2)
            e,d0=joint.upper(m,s,t)
            print(t*r,ceilfrac((lo+e)*10**10),d0,flush=True)
    print("Profile test only. No total cancellation estimate.")


if __name__=='__main__':
    rs.ls.constants()
    joint.check_partner()
    for i in map(int,[v for v in sys.argv[1:] if v!='--emit'] or ['0']):
        tail(i,'--emit' in sys.argv)
