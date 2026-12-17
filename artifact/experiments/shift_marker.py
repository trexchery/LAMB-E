"""Coupled first-polynomial and shift-rate comparison. T2-MARK.
Floating operations choose candidate rates or initial display precisions.
All upper bounds are verified by rational arithmetic.
"""
from math import isqrt,comb,log,expm1,exp,ceil
from functools import lru_cache
from fractions import Fraction as F
from shift_common import d,pi,tau,v,trace,E,expc,up,constant_checks,squarecheck
from shift_cap import cuts,mix
from shift_energy import chirp,cost,rates,mass,floor_term,check_entropy

if not __debug__:raise RuntimeError("enable assertions")


def log_ceil(x):
    n=int(ceil(10*(log(x.numerator)-log(x.denominator))))
    while x*expc(-F(n,10))>=1:n+=1
    return n


def root(v):
    # 256th root, outward. All arguments positive.
    n=((v.numerator<<(256*80))-1)//v.denominator+1
    for k in range(8):
        n=isqrt(n)
    return F(n+1,1<<80)


@lru_cache(None)
def period(P,Q,r):
    tab=cuts(F(1,4))
    tot=[F(0)]*257
    for b,w in tab:
        v0=up((1-r)*mix(b/P))
        v1=up(r*mix(b/Q))
        t=up(w*v0**256)
        u=up(v1/v0)
        for k in range(257):
            tot[k]+=t
            t=up(t*u)
    return tuple(up(u*comb(256,k)) for k,u in enumerate(tot))


def choice(j,k,s,z,L):
    # Approximate bisection used only for the design.
    a=1-k/d
    x,y=float(s),float(z)
    lo=0.
    hi=.96*min(x,y)
    for step in range(13):
        t=(lo+hi)/2
        g=(x-t)**a*(y-t)**(1-a)
        h=19*exp(-j/d)/g
        extra=0 if h>=60 else 2*h/expm1(h)
        deriv=(1-extra)*(a/(x-t)+(1-a)/(y-t))
        if deriv<L/d:lo=t
        else:hi=t
    return F(round(lo*10000),10000)


@lru_cache(None)
def correction(j,P,Q,r,s,z,L):
    assert 0<=j<=695 and L>=0 and s>0 and z>0 and P>Q>0 and 0<r<1
    phi=period(P,Q,r)
    w=2*pi*pi*v/E(F(j,d))
    terms=[]
    for k,B in enumerate(phi):
        t=choice(j,k,s,z,L)
        assert 0<=t<min(s,z)
        h=(s-t)**(d-k)*(z-t)**k
        inc=up(s**(d-k)*z**k/h*expc(-t*L))
        C=up(B*inc*trace(w/root(h)))
        terms.append(C)
    return log_ceil(sum(terms))


# Coarser grid at small indices. Use infima for the interpolation lemma.
knots=[0,100,160,200]+list(range(220,695,25))+[695]


@lru_cache(None)
def corrections(plan,L):
    return [correction(j,*plan,L) for j in knots]


@lru_cache(None)
def logs(plan,L):
    vals=corrections(plan,L)
    p=[F(vals[0],10)]
    for i,(l,h) in enumerate(zip(knots,knots[1:])):
        p.extend(F((h-j)*vals[i]+(j-l)*vals[i+1],10*(h-l)) for j in range(l+1,h+1))
    assert len(p)==696
    return p


def scheme(P,Q,r,s,z):
    return tuple(map(F,(P,Q,r,s,z)))


a=scheme("2",".14",".25",".68","3.9")
b=scheme("2.4",".16",".29",".65","3.8")
c=scheme("3",".17",".32",".63","3.6")


def baseline(plan):
    return (*plan[:3],F(1),F(1))


def bill(row,which,tilted=True):
    ell,L,lo,hi,om,S,u,rate,center,sig,D,U,H=map(F,row)
    assert om.denominator==1 and F(".38")<=u<=1 and 0<rate<=2-u
    assert 0<lo<hi and 0<om<=35 and S>=0 and ell>=0
    T=list(rates(u,center,sig))
    B=up(floor_term*T[0][1]+min(q[1] for q in T))
    delt=up((1+floor_term)*u**(-d)*mass*E(-404))
    price=logs(which,L)
    orig=logs(baseline(which),L)
    large=[]
    small=[]
    for j in range(696):
        if j==695:R=B
        else:
            a0=floor_term*min(T[0][1],cost(u,lo,hi,j,int(om)))
            R=up(a0+min(min(payment,m*cost(v0,lo,hi,j,int(om)))
                         for v0,payment,m in T))
        a1=U+orig[j]
        if tilted:a1=min(a1,H+price[j])
        fac=2*expc(a1-j+F(j+1,32)+F(67,1000)*S+(32 if j==695 else 22))
        large.append(up(fac*R))
        small.append(up(R*mass))
    y=0
    z=sum(large)
    vals=[]
    for j in range(695):
        y=max(y,small[j])
        z-=large[j]
        vals.append((y+z,j))
    q,j=min(vals)
    diag=up(B*mass*E(D)/(2*pi)**d)
    mult=8*expc(-(2-rate-u)*ell)
    return log_ceil(mult*(q+diag+delt)),log_ceil(mult*q),log_ceil(mult*diag),j


rows=[
(a,(240,220,'.520','.565',20,225,'.55','1.14',180,28,275,312,245)),
(a,(240,220,'.518','.544',21,240,'.61','1.14',180,28,288,326,266)),
(a,(241,220,'.485','.512',22,245,'.66','1.14',180,28,306,339,266)),
(b,(241,220,'.485','.512',22,245,'.66','1.14',180,28,305,350,275)),
(b,(235,220,'.457','.501',25,280,'.68','1.15',180,25,324,360,280)),
(c,(245,220,'.537','.573',19,215,'.61','1.14',180,28,292,355,284)),
]


def main():
    constant_checks()
    squarecheck()
    check_entropy()
    print("Index knots",knots)
    for x in (a,b,c):
        print("Plan",*(str(y) for y in x),"L=220, baseline and marked log ceilings x10",flush=True)
        for w in (baseline(x),x):print(*corrections(w,220),flush=True)
    for plan,row in rows:
        print("Inputs",*row,"plan","abc"[(a,b,c).index(plan)])
        print("total/off/diag log ceilings x10, cut; marked vs baseline",
              *bill(row,plan),"/",*bill(row,plan,False),flush=True)
    print("Conditional norm-one prices. No claim on simultaneous score or proposal mass.")


if __name__=="__main__":
    main()
