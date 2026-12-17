"""Rational enclosures for an upper weight on the inverse-energy event.
Uses the angular and shifted-lattice certificates of Appendices N, O and AA.
Fixed coefficients are public mathematical data, no optimization at replay.
"""
from fractions import Fraction as F
from math import factorial as fac,comb
from pathlib import Path
from functools import lru_cache
import discrete_pair as d
from gaussian_pair import (PI,S,C1,CZ,ZERO,ONE,interval,expc,plus,add,sub,
                           scale,times,pad,inv,mul,div)
import sys


if not __debug__:raise RuntimeError("enable assertions")
D=2**62
kappa=F(14,120)
t=d.t
L=d.LB
assert L==256 and t==F(".16")
assert F(239)<d.B<F("239.5")
assert F(256**2)*2*d.v/16822>d.B-F("111.5")


def data():
    for row in Path(__file__).with_name("guide_weights.txt").read_text().splitlines():
        n,*c=map(int,row.split())
        assert 2<n<=89 and len(c)==2*n-1
        yield n,[(interval(F(x,D)),interval(F(y,D)))
                 for x,y in zip(c[:n],[0]+c[n:],strict=True)]


@lru_cache(None)
def phase(i):
    return expc((ZERO,mul(PI,interval(F(2*i,1024)))))


K=18
C=[comb(K,i) for i in range(K+1)]


def positive(p,remain,depth=12):
    # Require the lower power polynomial to exceed the uniform remainder.
    a=[x[0] for x in p]
    a[0]-=remain
    z=[sum((a[j]*comb(i,j))//C[j] for j in range(i+1)) for i in range(K+1)]
    def rec(z,h):
        if min(z)>0:return True
        if min(z[0],z[-1])<=0 or h==0:return False
        a,b=[z[0]],[z[-1]]
        while len(z)>1:
            z=[(x+y)//2 for x,y in zip(z,z[1:])]
            a.append(z[0])
            b.append(z[-1])
        return rec(a,h-1) and rec(b[::-1],h-1)
    return rec(z,depth)


def powers(c):
    a=[]
    for j,z in enumerate(c):
        p=[scale(z,interval(1 if j==0 else 2))]
        r=ZERO,mul(PI,interval(F(2*j,1024)))
        for h in range(1,K+1):
            u,v=times(p[-1],r)
            p.append((div(u,h),div(v,h)))
        a.append(p)
    return a


def cell(a,i):
    y=[ZERO]*(K+1)
    for j,m in enumerate(a):
        u,v=phase((i*j)%1024)
        for r,(b,c) in enumerate(m):
            y[r]=add(y[r],sub(mul(u,b),mul(v,c)))
    return y


def weighted(y,i,z,h=F(0)):
    q=interval(z/4)
    a=[expc((interval(z*i/4+h),ZERO))[0]]
    for k in range(1,K+1):
        a.append(div(mul(a[-1],q),k))
    return [(sum(l),sum(u)) for k in range(K+1)
            for l,u in [zip(*(mul(y[j],a[k-j]) for j in range(k+1)))]]


def height(n,c):
    ell=F(sum((2 if j else 1)*d.major(z) for j,z in enumerate(c)),S)
    assert ell<F(5,4)
    assert F(88*2,1024)**2*d.pu**2+(t/4)**2<F(".55")**2
    # In each quarter interval the exponential is at most exp(18).
    rem=interval(ell*d.exhi(F(18))*F(".55")**(K+1)/fac(K+1))[1]
    rem0=interval(ell*F(".55")**(K+1)/fac(K+1))[1]
    c0=[interval(F("1.249"))]+[ZERO]*K
    c1=[ONE]+[ZERO]*K
    c9=[interval(F(9))]+[ZERO]*K
    eps=[interval(F(".00005"))]+[ZERO]*K
    a=powers(c)
    def diff(x,y):return [sub(a,b) for a,b in zip(x,y,strict=True)]
    for i in range(-576,448):
        y=cell(a,i)
        w=weighted(y,i,t)
        if i<0 or i>=446:assert positive(y,rem0),("sign",n,i)
        else:assert positive(diff(w,c1),rem),("major",n,i)
        assert positive(diff(c0 if i<446 else c9,w),rem),("height",n,i)
        if i<-80:
            r=weighted(y,i,t-kappa,-20*kappa)
            assert positive(diff(eps,diff(r,w)),2*rem0),("excess",n,i)
    # For y <= -256 use the absolute Fourier sum. In the gap to -144
    # use y+256 in [0,112] and the exponential tilt at the actual point.
    cap=F(".00005")
    assert ell*d.exhi(-(t-kappa)*256-20*kappa)<cap
    assert 9*d.exhi(-(t-kappa)*256-20*kappa)<cap
    print("PASS height",n,"L1 ceiling times 1e6",-((-ell*10**6)//1),
          "angular frequency upper",2*(n-1)*d.pu/256,flush=True)

def moment_row(m):
    # Gaussian zero dual frequency as in Appendix O. Sum over both signs
    # of the reciprocal frequencies and half of the energy frequencies.
    aa=[d.axis(i,d.LA,d.I,d.s,d.A,True) for i in range(d.I)]
    bb={j:d.axis(j,L,d.J,t,d.B,False)[0] for j in range(1-m,m)}
    z=d.transform(aa[0][0],bb[0])[0]
    iz=inv(z)
    pre=expc((interval(d.s*(d.A-1/d.v)+t*d.B),ZERO))[0]
    for _ in range(8):z=mul(z,z)
    pre=mul(pre,z)
    total={j:CZ for j in bb}
    for i,(p,la,wa,_) in enumerate(aa):
        a=expc((ZERO,mul(PI,interval((-F(2*i,d.LA)/d.v)%2))))
        ma=scale(times(plus(la,wa),a),interval(1 if i==0 else 2))
        for j,r in bb.items():
            x=scale(d.transform(p,r),iz)
            for _ in range(8):x=times(x,x)
            total[j]=plus(total[j],times(ma,x))
        if i%120==0:print("energy rows",i+1,"of",len(aa),flush=True)
    return {j:scale(a,pre) for j,a in total.items()}


def mass(n,c,A,limit):
    r=0
    val=ZERO
    for j,z in enumerate(c):
        w=d.axis(j,L,d.J,t,d.B,False)
        den=plus(w[1],w[2])
        base=mul(den[0],den[0])[0]+mul(den[1],den[1])[0]
        assert base>0
        mod=d.major(z)**2
        while r*r*S*base<mod:r+=1
        f=expc((ZERO,mul(PI,interval((2*j*d.B/L)%2))))
        v=times(f,z)
        val=add(val,times(v,A[j])[0])
        if j:
            val=add(val,times((v[0],sub(ZERO,v[1])),A[-j])[0])
    u=F(val[1],S)
    est=(u+r*F(".000000646"))*(1+F(1,2**300))+F(".00005")
    print("mass",n,"dual ratio",r,"origin and total in 1e9",
          -((-u*10**9)//1),-((-est*10**9)//1),flush=True)
    assert est<limit


def main():
    profiles=dict(data())
    assert set(profiles)=={89,73,57,41}
    for n,c in profiles.items():height(n,c)
    if '--height' in sys.argv:return
    A=moment_row(max(profiles))
    for n,x in [(89,'.11'),(73,'.1125'),(57,'.1162'),(41,'.123')]:
        mass(n,profiles[n],A,F(x))
    print("PASS four nonnegative weights and the common majorant mass. No acceptance claim.")


if __name__=='__main__':main()
