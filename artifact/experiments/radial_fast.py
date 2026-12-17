"""Compute the radial moments on a common denominator before dividing.
The one-block measures and the variation estimate are from radial_score.
"""
from fractions import Fraction as F
from math import factorial,comb,isqrt
from functools import lru_cache
from time import perf_counter
import radial_score as rs
from radial_score import ls,joint,N,interval,expo,S,d,ceilfrac,mul,root
import numpy as np
if not __debug__:raise RuntimeError("enable assertions")

target_n=32
unit=10**12
a0=F("1.025")
b0=F(".08")


@lru_cache(4)
def details(a,b,n):
    H,p=rs.panels(a,b,n)
    grid=rs.mesh(n)
    out=[]
    for (M,t),x,u in zip(p,grid[:-1],grid[1:],strict=True):
        r=u-x
        f=ceilfrac(t*r*(2+2*u)*S)
        g=ceilfrac(t*(1+2*u)*S)
        m=ceilfrac(t*S)
        q=ceilfrac(t*u/r*S)
        out.append((M,f,g,m,q,x/r,u/r))
    left=ceilfrac(4*rs.left*root(1/rs.left,5)*S)
    right=ceilfrac(4+2*rs.right)
    return H,left,right,out


def moments(a,b,Y,den,n=target_n):
    # Y/den, with Y an arbitrary integer list, signed values allowed.
    assert type(den) is int and den>0 and all(type(x) is int for x in Y)
    H,p0,p1,data=details(a,b,n)
    assert len(Y)==len(data)+1
    J=range(N+1)
    C=[[comb(i,k) for k in range(i+1)] for i in J]
    V=[0]*(N+1)
    V1=[0]*(N+1)
    B=[0]*(N+1)
    for j in J:
        r=Y[0]**j
        t=Y[-1]**j
        V[j]=min(H[0]*r,H[1]*r)+min(0,t)
        V1[j]=max(H[0]*r,H[1]*r)+max(0,t)
        B[j]=p0*abs(r)+p1*abs(t)
    last=F(0)
    for idx,((M,w,g,m,q,l,u),y,z) in enumerate(zip(data,Y[:-1],Y[1:],strict=True)):
        c=z-y
        r=max(abs(y),abs(z))
        p=abs(l*c-last)
        last=u*c
        if idx+1==len(data):p+=abs(last)
        b1=g*abs(c)+ceilfrac(m*p)
        b2=q*c*c
        # Integer endpoints for S times den^j times the unscaled moment.
        P=[1]
        X0=[M[0][0]]
        X1=[M[0][1]]
        power=1
        T=[0,0,1]
        for j in J:
            if j:
                P.append(P[-1]*y)
                T.append(T[-1]*r)
                power*=c
                lo,hi=M[j]
                X0.append(min(power*lo,power*hi))
                X1.append(max(power*lo,power*hi))
            lo=hi=0
            for k,t0 in enumerate(C[j]):
                v=P[j-k]*t0
                if v>=0:
                    lo+=v*X0[k]
                    hi+=v*X1[k]
                else:
                    lo+=v*X1[k]
                    hi+=v*X0[k]
            V[j]+=lo
            V1[j]+=hi
            B[j]+=w*T[-1]+j*b1*T[-2]+j*(j-1)*b2*T[-3]
    C=joint.exponent(a,b)
    g=expo(interval(C/d))
    A=[]
    M=[interval(joint.marker(a,b) if b else F(1))]
    for j in J:
        k=factorial(j)*den**j
        A.append(mul(g,(V[j]//k,-((-V1[j])//k))))
        if j:M.append((0,-((-39*B[j])//k)))
    for _ in range(8):
        A=joint.product(A,A)
        M=joint.product(M,M)
    r=F(expo(interval(C))[1],S*2**358)
    out=[]
    design=[]
    err=[]
    for j,((l,h),(_,p)) in enumerate(zip(A,M,strict=True)):
        g=F(factorial(j),S)
        err.append(r*p*g)
        out.append((ls.lo(l*g-err[-1]),ls.hi(h*g+err[-1])))
        design.append(ls.lo((l+h)*g/2))
    return tuple(out),tuple(design),err


def fit(Y,a=a0,b=b0,n=target_n):
    # Set the origin and scale from the first two moments on the same
    # panel integrals. No error estimate for this design step is needed.
    H,_,_,data=details(a,b,n)
    p,q,r=H[0]/S,0.,0.
    q=p*Y[0]
    r=p*Y[0]**2
    for y,z,(I,*_) in zip(Y[:-1],Y[1:],data,strict=True):
        c=z-y
        f,g,h=[i[0]/S for i in I[:3]]
        p+=f
        q+=f*y+g*c
        r+=f*y*y+2*g*y*c+h*c*c
    x=round(q/p)
    y=max(10**8,round(max(0,d*(r/p-(q/p)**2))**.5))
    return int(x),int(y)


def standardize(Y,a=a0,b=b0,n=target_n,scale=None):
    mu,sd=fit(Y,a,b,n)
    if scale is not None:sd=scale
    return d*mu,sd,moments(a,b,[y-mu for y in Y],sd,n)


def thresholds(Y,a=a0,b=b0,levels=(300,350,400,450,500,550,600),replay=False):
    origin,sd,(m,s,e)=standardize(Y,a,b)
    if replay:
        q,w,_=rs.moments(a,b,target_n,tuple(F(y-origin//d,sd) for y in Y))
        assert len(q)==len(m)
        assert all(l<=r1 and l1<=r for (l,r),(l1,r1) in zip(q,m,strict=True))
        assert all(abs(u-v)<F(1,10**12)*max(1,abs(u)) for u,v in zip(s,w,strict=True))
    E=[]
    for k in levels:
        t=F(k,100)
        g,j=joint.upper(m,s,t)
        E.append([origin+ceilfrac(sd*t),ceilfrac(g*10**12),j])
    return origin,sd,E


def main():
    import width_prices as wp
    then=perf_counter()
    ls.constants()
    joint.check_partner()
    X=wp.inputs()
    print("cost columns: origin,sd, at 3:0.5:6 thresholds x1e6,tail x1e12,halfdegree")
    for i in [0,8,12,15]:
        for j,r in enumerate(X[i]['errors']):
            h0,h,A=thresholds(r,replay=i==0 and j<=1)
            print("id",i,j,h0//10**6,h//10**6,*(f"{-((-a)//10**6)}/{b}/{d0}" for a,b,d0 in A),
                  round(perf_counter()-then,2),flush=True)
    print('PASS integer moments and single-direction tails. Add common exclusions separately.')


if __name__=='__main__':main()
