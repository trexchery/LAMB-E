"""Differences of constant-character polynomials with common f.
Exactly two independent torus/auxiliary replicas. The original distribution
of f and g is not replaced by an independent torus distribution.
"""
from math import comb,factorial as fac
from fractions import Fraction as F
from functools import lru_cache
from pathlib import Path
import sys,json
from time import perf_counter
import guide_split_dual as gd
import guide_projection as gp
from guide_cert import joint,design,dc,fz,profiles

if not __debug__:raise RuntimeError('enable assertions')
target=Path(__file__).with_name('guide_switch.txt')
pairs=[(1,0),(0,3),(3,4),(1,5),(0,5),(1,3),(1,4),(0,4)]
power=fz.I
S=1<<240
assert fz.B==S and gp.S==S and gp.N==5
precision=F(1,2**119)
jerr=F(fac(10),2**118)


def replicas(U,V,d):
    # The moments share the absolute coefficients, with distinct labels.
    indices=[a+b for a in power for b in power]
    M=[int(S*U[i,j]*V[l,k]*d[i+j+l+k]) for i,j,l,k in indices]
    n=len(power)
    # Enumerate all decompositions of a given output coefficient.
    decomp=[]
    table={p:k for k,p in enumerate(power)}
    for i,j in power:
        decomp.append([(table[x,y],table[i-x,j-y])
                 for x in range(i+1) for y in range(j+1)])
    err=2**80
    for _ in range(9):
        out=[]
        for A in decomp:
            for B in decomp:
                v=0
                for i,j in A:
                    p=i*n
                    q=j*n
                    if p>q:continue
                    t=sum(M[p+k]*M[q+l] for k,l in B)
                    v+=t if p==q else 2*t
                out.append(v//S)
        err=((2*sum(map(abs,M))+err)*err+S-1)//S+len(out)
        M=out
    assert err<2**120
    return {k:F(x,S) for k,x in zip(indices,M,strict=True)}


def read():
    if not target.exists():return {}
    return {(u['a'],u['b']):u for u in map(json.loads,target.read_text().splitlines())}


@lru_cache(None)
def one(ix):
    n,R,L,k,s=profiles[ix]
    mu,m,_=joint(n,R,L,F(s),2*k)
    W=design(mu,m,k)
    delta=1650*mu/26
    U={(i,j):sum(comb(i,x)*mu**(i-x)*m[x,j] for x in range(i+1))
       /(26**(i+j)*fac(i)*fac(j)) if i+j<=2*k else F(0) for i,j in power}
    K=gp.series(U)
    A=[]
    S0=gd.read()[ix]['stats']
    for r in range(15):
        a=[]
        for i,j in power:
            h=sum(W.get((l,j),0)*comb(l,r)*comb(l-r,i)*(-delta)**(l-r-i)
                  for l in range(i+r,2*k+1))
            if h:a.append((i,j,h*fac(i)*fac(j)))
        assert sum(abs(w) for i,j,w in a)<2**34
        H=[sum(w*K[i,j,l] for i,j,w in a) for l in range(6)]
        Q=list(map(F,S0[r][0])) if r<=6 else [F(0)]*6
        assert sum(map(abs,Q))<8
        A.append((a,H,Q))
    J=[K[0,0,j] for j in range(11)]
    return U,A,J


@lru_cache(None)
def bracket(a,b):
    U,A,_=one(a)
    V,B,_=one(b)
    Z=replicas(U,V,fz.proposal())
    return [sum(x*y*Z[i,j,l,m] for i,j,x in g for l,m,y in h)
            for (g,_,_),(h,_,_) in zip(A,B,strict=True)]

def pack(a,b):
    _,A,J=one(a)
    _,B,K=one(b)
    assert K==J
    L=[]
    for r,((g,G,p),(h,H,q)) in enumerate(zip(A,B,strict=True)):
        s=bracket(a,a)[r]+bracket(b,b)[r]-2*bracket(a,b)[r]
        f=[y-x for x,y in zip(G,H,strict=True)]
        y=[u-v for u,v in zip(q,p,strict=True)]
        u=sum(abs(x) for k in (g,h) for i,j,x in k)
        v=sum(map(abs,y))
        e=s+sum(c*z*J[i+j] for i,c in enumerate(y) for j,z in enumerate(y))-2*sum(
             z*t for z,t in zip(f,y,strict=True))
        e+=precision*u**2+jerr*(v*v+2*u*v)
        if r>=7:
            # For high orders take the mean and a centered error.
            e-=max(F(0),abs(f[0])-jerr*u)**2
        assert e>=0
        err=dc.upper(dc.sqrt(e)*10**16)
        mean=dc.upper((f[0]+jerr*u)*10**16)
        L.append([list(map(str,y)),err,mean])
    print("switch",a,b,"residual ceilings x1e12",*[-((-r)//10**4) for _,r,_ in L],flush=True)
    return dict(a=a,b=b,values=L)


def main():
    start=perf_counter()
    z=read()
    for i,j in pairs:
        v=pack(i,j)
        if '--emit' in sys.argv:
            z[i,j]=v
            target.write_text(''.join(json.dumps(z[k],separators=(',',':'))+'\n' for k in sorted(z)),
                              encoding='ascii',newline='\n')
        else:assert z[i,j]==v
        print('elapsed',round(perf_counter()-start,2),flush=True)
    print("PASS coefficient comparisons. The measure selecting each difference is still required.")


if __name__=='__main__':main()
