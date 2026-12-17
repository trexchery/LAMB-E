"""Dual pricing with energy tails. No assumption that the predictors increase.
Use after guide_cdf.py. The estimate concerns only the constant coefficient.
"""
from guide_projection import (V,dc,fz,F,offset_moments,profiles,design,joint,
    terms,histogram,value,pair_factor,sum_bound,absolute_price)
from guide_cdf import data,grid
from bisect import bisect_left
from collections import defaultdict
from heapq import merge
import sys

if not __debug__:raise RuntimeError('enable assertions')
UNIT=10**11
B=F('1.25')


def buckets(stats,step,L,rot):
    bins=histogram(step)
    H=[]
    delta=F(29,100)*26*(dc.pi+dc.eps)/1024
    for a,b,w in bins:
        t,u,v,*z=[value(q,a,b) for q,*_ in stats[:7]]
        for j,g in enumerate(z,3):
            t+=g*pair_factor(j)*rot[(j+1)//2][0]
        H.append((a,dc.upper(UNIT*t/2),dc.upper(UNIT*L*(v+delta*u)),w))
    cut=[h*(2*dc.v) for h in grid[:-1]]
    idx={i:bisect_left(cut,i) for i in range(0,16823,step)}
    out=[defaultdict(int) for _ in grid]
    for i,(a,x,y,t) in enumerate(H):
        if a*2>16822:break
        for j in range(i,len(H)):
            b,u,v,w=H[j]
            if a+b>16822:break
            out[idx[a+b]][x+u+max(y,v)]+=(1 if i==j else 2)*t*w
    return [sorted(x.items(),reverse=True) for x in out]


def threshold(row,m):
    # Heuristic only. All that is needed is a nonnegative nondecreasing price.
    r=m*2**160/B
    n,q=r.numerator,r.denominator
    v=0
    for x,w in row:
        v+=w
        if v*q>=n:return x
    return 0


def dual(table,cdf):
    p=cdf[-1][1]
    caps=[p]+[p-a for a,b in cdf[:-1]]+[0]
    assert all(x>=y for x,y in zip(caps,caps[1:]))
    h=[]
    for i,d in enumerate(table):
        r=1
        v=caps[i]-caps[i+1]
        t=threshold(d,v)
        while h and h[-1][0]>t:
            _,a,y,g=h.pop()
            r+=a
            v+=y
            d=list(merge(d,g,reverse=True))
            t=threshold(d,v)
        h.append((t,r,v,d))
    T=[t for t,k,*_ in h for _ in range(k)]
    z=F(0)
    q=0
    for row,t,m in zip(table,T,caps[:-1],strict=True):
        assert t>=q
        z+=m*(t-q)+B*F(sum((x-t)*w for x,w in row if x>t),2**160)
        q=t
    return z/UNIT


def main():
    d=fz.proposal()
    m,rot=offset_moments()
    L=F(12289**2,1024*256*26**2)*260/V
    curves=list(data())
    for i in map(int,sys.argv[1:] or range(len(profiles))):
        N,R,K,k,s=profiles[i]
        print("profile",i,*profiles[i],flush=True)
        mu,mom,norm=joint(N,R,K,F(s),2*k)
        P=design(mu,mom,k)
        a=absolute_price(P,mu,norm,F(s),2*k)
        H=terms(P,mu,mom,d,2*k)
        table=buckets(H,12,L,rot)
        for n,c in curves:
            p=c[-1][1]
            z=dual(table,c)
            # Dummy zero table charges exactly the residual and high orders.
            rem=sum_bound(H,p,B,L,([],1),m,rot)
            print("CDF profile",i,n,"principal, residual and total x2560 in 1e-9",
                *[dc.upper(x*2560*10**9) for x in (z,rem,z+rem)],flush=True)
    print("PASS energy dual. No nonconstant or whole-event conclusion.")


if __name__=='__main__':main()
