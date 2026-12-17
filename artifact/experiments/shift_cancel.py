"""Removing cancelled local factors in the squared inverse sum.
T2-CANCEL. All upper comparisons use rational arithmetic.
"""
from shift_marker import (d,F,E,up,expc,rows,rates,logs,baseline,pi,log_ceil,
                          floor_term,mass,cost,bill,constant_checks,squarecheck)
from shift_common import ceilfrac,ln,v
from math import isqrt,log,ceil,comb
from functools import lru_cache

if not __debug__:raise RuntimeError("enable assertions")


def log1000(x):
    # Enclose log x from above on a thousandth grid.
    k=ceil(ln(x)*1000)
    while x*expc(F(-k,1000))>=1:k+=1
    return F(k,1000)


def root(x):
    x=F(x)
    return F(1+isqrt((x.numerator<<160)//x.denominator),1<<80)


def entropy(w,l,m):
    # For t>=9, log(1+w*e^{-lt-m(64-t)+})/t
    a=max(ceil(1e6*log(1+float(w*E(-l*t-m*(64-t))))/t) for t in [9,64])
    while any((1+w*E(-l*t-m*(64-t)))*E(-F(a*t,10**6))>=1 for t in [9,64]):a+=1
    return F(a,10**6)


@lru_cache(None)
def lattice_power(a):
    # log of sup x^a exp(-x^2/360) on x>0.
    assert a>0
    return a*(log1000(180*a)-1)/2


@lru_cache(None)
def weights(w,qroot):
    assert w>0 and qroot in [0,1,2]
    out=[]
    for L in range(0,51,2):
        for M in range(L,81,2):
            l,m=F(L,1000),F(M,1000)
            h=entropy(w,l,m)
            # x=||D|| >=1 and ||xi|| <=512, q-primes separately.
            q=w*E(-l*F('9.42')-m*F('54.58'))
            qsum=sum(comb(512,j)*q**j for j in range(qroot+1))
            delta=log1000(qsum)
            u=512*h
            z=u*F('6.239')+delta+lattice_power(u)
            # One extra prime available, counting repeats.
            tail=u*F('6.239')+delta+lattice_power(u+1)+F('6.82')
            out.append((l,m,z,tail,h))
    return out


@lru_cache(None)
def price(w,j,S,qroot):
    assert 0<=j<=695 and S>=0
    ix=3 if j==695 else 2
    row=min(weights(w,qroot),key=lambda t:float(t[0])*(j+1)+float(t[1])*float(S)+float(t[ix]))
    val=row[0]*(j+1)+row[1]*S+row[ix]
    return val,row


def constants():
    constant_checks()
    squarecheck()
    assert 12289*E(-F('9.42'))<1
    assert 512*E(-F('6.239'))<1
    assert F(512*16,9)*E(-F('6.82'))<1
    assert 12289*512*E(-16)<1
    assert 8*v/F('.38')<360
    assert 12289>E(9)


def logceil(x):
    return ceilfrac(10*x)


def tables():
    print("S, j, log counts x10. Original, all/weighted with two roots, all/weighted with zero roots.")
    for S in (200,270,380):
        for j in (200,275,350,419,440,580,695):
            row=[logceil(F(j+1,32)+F(67,1000)*S+(22 if j<695 else 32))]
            for q in [2,0]:
                for w in [F(1),F(1,4)]:
                    if j==695 and w<1:row.append("-")
                    else:row.append(logceil(price(w,j,S,q)[0]))
            print(S,j,*row)

def billnew(row,which,roots):
    ell,L,lo,hi,om,S,u,rate,center,sig,D,U,H=map(F,row)
    assert om.denominator==1 and F(".38")<=u<=1 and 0<rate<=2-u
    assert 0<lo<hi and 0<om<=35 and S>=0 and ell>=0
    T=list(rates(u,center,sig))
    B=up(floor_term*T[0][1]+min(q[1] for q in T))
    delt=up((1+floor_term)*u**(-d)*mass*E(-404))
    pc=logs(which,L)
    orig=logs(baseline(which),L)
    large=[]
    small=[]
    for j in range(696):
        if j==695:R=B
        else:
            tiny=floor_term*cost(u,lo,hi,j,int(om))
            unc=up(tiny+min(m*cost(v0,lo,hi,j,int(om)) for v0,_,m in T))
            a0=min(tiny,floor_term*T[0][1])
            R=up(a0+min(min(payment,m*cost(v0,lo,hi,j,int(om)))
                         for v0,payment,m in T))
        x=min(U+orig[j],H+pc[j])
        y=up(R*expc(price(F(1),j,S,roots)[0]))
        if j<695:
            t=unc*(4 if j>=420 else 1)
            y=min(y,up(t*expc(price(F(1,4),j,S,roots)[0])))
        large.append(up(2*expc(x-j)*y))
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


def main():
    constants()
    tables()
    print("T2-MARK rows, old and new with 2,0 q-prime allowances",flush=True)
    for plan,row in rows:
        print(*bill(row,plan),"/",*billnew(row,plan,2),"/",*billnew(row,plan,0),flush=True)
    print("Conditional norm comparison after extension only. No acceptance claim.")


if __name__=="__main__":main()
