"""Odd Gaussian divisor tails with variable terminal prices.
This is a covering computation, not an independence assumption on ideals.
"""
from functools import lru_cache
from fractions import Fraction as F
from math import isqrt
from shift_common import d,E,trace,constant_checks,ceilfrac,pi,v
from prime_budget import reciprocals,ceildiv,S,T as old

if not __debug__:raise RuntimeError("enable assertions")

T=665
cut=93
lo=F('.69314')
hi=F('.69315')


def census():
    a=reciprocals()
    assert len(a)==old+1 and old==335
    for i in range(old+1,T+1):
        j=i-1
        h=ceildiv(S*(j+4),j*j)
        # The explicit rational-prime sieve above stops at bin 335.
        # In these new bins bound *every* p with p**f >= 2**j by the
        # integral over the integers above 2**floor(j/f).  The previous
        # cutoff max(20,j//f) gave the same grid entry (one unit) but
        # by itself only priced the p > 2**20 remainder.
        for f in (2,4,8,16,32,64,128,256):
            q=ceildiv(S*(512//f),(f-1) << ((j//f)*(f-1)))
            assert q==1==ceildiv(S*(512//f),(f-1) << (max(20,j//f)*(f-1)))
            h+=q
        a.append(h)
    return tuple(a)


@lru_cache(None)
def terminals(rate=F(1)):
    assert F(1,2)<=rate<=2
    def f(j):
        t=2*pi*pi*v/(rate*E((j+1)*hi/d))
        return ceilfrac(S*trace(t))
    return tuple(f(j) for j in range(T+1))


def cover(u,M,r,H,cap=None):
    # A witness has r distinct prime ideals with sum b_i <= H, b_i<=cap.
    # Every terminal may have its own upper mass relative to 1/index.
    assert len(u)==len(M)==T+1 and r>0 and H>=14*r
    if cap is None:cap=H
    last=M
    for k in reversed(range(min(T//14,r))):
        curr=list(M)
        for z in range(14*k,min(T,H-14*(r-k))+1):
            if k==0 and z:break
            left=r-k
            total=val=0
            denom=-(H-z)
            # Extend with b<=m, continuation weight (m+1-b)_+.
            # A child with b>H-z-14*(left-1) cannot be part of the witness.
            mmax=min(T-z,H-z-14*(left-1),cap)
            if mmax<14:continue
            denom+=14*left
            ans=curr[z]
            for m in range(14,mmax+1):
                total+=u[m]*last[z+m]
                val+=total
                denom+=left
                if denom>0:
                    a=ceildiv(val,denom*S)
                    if a<ans:ans=a
            # If cap <= T-z and includes every feasible b, all left
            # remaining witness ideals are available, with equal weights.
            if mmax==min(H-z-14*(left-1),cap):
                ans=min(ans,ceildiv(total,left*S))
            curr[z]=ans
        last=curr
    return last[0]


def small(u,M,amount,stop=17):
    # Only primes with log P <64 matter. Then b_i<=93.
    assert 64<cut*lo
    capmin=ceilfrac(F(amount)/(64-13*lo))
    assert capmin<=stop
    a=0
    for m in range(capmin,stop):
        H=m+int((64*m-amount)/lo)
        if H>=14*m:
            a+=cover(u,M,m,H,cut)
    b=cover(u,M,stop,stop*cut,cut)
    return a+b,b


def run():
    constant_checks()
    assert E(lo)<2 and E(-hi)<F(1,2)
    assert E(F(9))<2**13
    u=census()
    M=terminals()
    def disp(z):return ceildiv(z*10**9,S)
    print("dual mass multipliers, ceilings x1e4",
          *[(j,ceildiv(M[j]*10000,S)) for j in [0,335,400,450,500,550,600,650]])
    # G<=1.15 gives the first cutoff. G<=.7 gives the second.
    for B,g in [(3400,F('1.15')),(3210,F('.70'))]:
        assert (512*v*g)**256 < 2**B
        for r in [18,20,22,24,26,28,30,32,34,36]:
            print("log2 norm, r, upper x1e9",B,r,disp(cover(u,M,r,B+r)),flush=True)
    for amount in [220,250,275,300,325,350,375,400]:
        a,b=small(u,M,amount)
        print("s0>=, total upper, >=17 part x1e9",amount,disp(a),disp(b),flush=True)
    print("Unnormalised one-slot costs, no transfer, no inference on crossing.")


if __name__=='__main__':run()
