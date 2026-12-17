"""A second monotone dual price for energy difference, used with (53).
All final bounds are rational, including the trigonometric enclosure.
"""
from fractions import Fraction as F
from bisect import bisect_left
from collections import defaultdict
from functools import lru_cache
from time import perf_counter
import json,sys
from pathlib import Path
import guide_imbalance as gi
import guide_symmetric as sy
from guide_symmetric import (fz,V,dc,grid,profiles,joint,design,absolute_price,
    terms,dual,DUALUNIT,B,offset_moments)
from gaussian_pair import interval,expc,ZERO,S

if not __debug__:raise RuntimeError('enable assertions')
target=Path(__file__).with_name('guide_split_values.txt')
step=12
UNIT=10**16
STEP=10**10
norm=F(12289**2,1024*256*26**2)*260/V


@lru_cache(None)
def weight():
    n,*row=map(int,gi.target.read_text().split())
    assert n==57 and len(row)==2*len(grid)
    q=[(F(u,STEP),F(v,STEP)) for u,v in zip(row[::2],row[1::2],strict=True)]
    mass=q[-1][1]
    caps=[mass]+[mass-x[0] for x in q[:-1]]
    assert all(u>=v>=0 for u,v in zip(caps,caps[1:]))
    return dict(sy.data())[n],caps


@lru_cache(None)
def coslo(i):
    # All possible differences for a fixed bin. Take endpoint minima.
    lo=gi.eta*max(0,i-step+1)/(2*dc.v)
    hi=gi.eta*(i+step-1)/(2*dc.v)
    if hi>=6:return 0
    # No interior minimum for 1-cos on [0,6].
    return max(0,min((S-expc((ZERO,interval(x)))[0][1])*STEP//S for x in [lo,hi]))


def measured(H,r,i,j):
    a,x,y,_,m=H[i]
    b,u,v,_,p=H[j]
    if r==0:return (x+u+1)//2
    if r==2:return (abs(y-v)**2+UNIT-1)//UNIT
    return (m[r-3]**2+p[r-3]**2+2*UNIT-1)//(2*UNIT)


def choose(H,r,dist):
    s=max(1,round(dc.v*dist/step))
    den=coslo(2*s*step)
    assert den>0, 'choose a smaller imbalance distance'
    c=[]
    for h in grid:
        i=round(h*dc.v/step)
        d=measured(H,r,i-s,i+s)-measured(H,r,i,i)
        c.append(max(0,c[-1] if c else 0,d*STEP//den))
    return c


def evaluate(H,r,C):
    cuts=[h*2*dc.v for h in grid[:-1]]
    idx={a:bisect_left(cuts,a) for a,*_ in H}
    out=[defaultdict(int) for _ in grid]
    assert len(C)==len(grid) and C[0]>=0 and all(u<=v for u,v in zip(C,C[1:]))
    for i,(a,_,_,t,_) in enumerate(H):
        assert a==i*step
        if a*2>16822:break
        for j in range(i,len(H)):
            b,_,_,w,_=H[j]
            if a+b>16822:break
            k=idx[a+b]
            key=max(0,measured(H,r,i,j)-C[k]*coslo(b-a)//STEP)
            out[k][key]+=(1 if i==j else 2)*t*w
    cdf,P=weight()
    correction=sum((v-u)*e for u,v,e in zip([0]+C[:-1],C,P,strict=True))
    val=dual([sorted(x.items(),reverse=True) for x in out],cdf)
    return (val*DUALUNIT+correction)/UNIT


def profile(ix,d,rot):
    N,R,L,k,s=profiles[ix]
    mu,mom,f=joint(N,R,L,F(s),2*k)
    P=design(mu,mom,k)
    absolute_price(P,mu,f,F(s),2*k)
    X=terms(P,mu,mom,d,2*k)
    return X,P,mu,mom


def read():
    if not target.exists():return {}
    return {u['id']:u for u in map(json.loads,target.read_text().splitlines())}


def main():
    st=perf_counter()
    err=sy.imbalance()
    d=fz.proposal()
    m,rot=offset_moments()
    z=read()
    sy.UNIT=UNIT
    p=weight()[0][-1][1]
    for i in map(int,[u for u in sys.argv[1:] if u!='--emit'] or [1,0,3,5,4]):
        X,P,mu,mom=profile(i,d,rot)
        H=sy.coefficients(X,step,norm,rot)
        best={}
        shifts={}
        for r in (0,2,3,4,5,6):
            options=(50,70) if r==0 else (60,)
            best[r],shifts[r]=min((evaluate(H,r,choose(H,r,q)),q) for q in options)
        vals=sy.total(X,p,norm,m,rot,best,err)
        print("split",i,"main small rotation high total 2560 x1e9",
              *[dc.upper(x*2560*10**9) for x in vals],"seconds",round(perf_counter()-st,2),flush=True)
        def dump(a):
            if type(a) in [tuple,list]:return list(map(dump,a))
            return str(a)
        v=dict(id=i,stats=dump(X),best=[[r,str(x),shifts[r]] for r,x in best.items()],
               total=dump(vals))
        if '--emit' in sys.argv:
            z[i]=v
            target.write_text(''.join(json.dumps(z[j],separators=(',',':'))+'\n' for j in sorted(z)),
                              encoding='ascii',newline='\n')
        else:assert z[i]==v
    print("PASS upper estimates on zero terms for individual guides.")


if __name__=='__main__':main()
