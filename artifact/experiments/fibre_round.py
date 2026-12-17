"""Exact known-preimage examples for Proposition 13d. Research evidence only.

Checks every determinant at a given pair by parity-constrained rounding.
The starting pair and an integral completion are required. No secret inputs.
"""
from fractions import Fraction as F
from math import gcd
import ring
from exact_public import determinant_adjugate
from parent_denominator import complete_and_check, dense

q=12289
a,b=F(137,100),F(14,11)


def rot(x,r):
    n=len(x)
    k,j=divmod(r,n)
    out=[-t for t in x[n-j:]]+x[:n-j]
    return ring.neg(out) if k%2 else out


def parity_round(v,d):
    # v/d is the target. Flip a nearest integer at maximum error only
    # if the sum is even. A half tie is always dealt with in the same way.
    t=[(2*x+d)//(2*d) for x in v]
    if sum(t)%2==0:
        i=max(range(len(v)),key=lambda i:abs(t[i]*d-v[i]))
        t[i]+=1 if v[i]>=t[i]*d else -1
    assert sum(t)%2
    return t


def eligible(f,g,table):
    # In these examples we check also coprime resultants. This is a
    # condition of the table, and a sufficient witness of primitivity.
    if (sum(f)*sum(g))%2==0 or sum(t*t for t in f+g)>16822:
        return False
    if table and max(map(abs,f+g))>17:
        return False
    u,_=determinant_adjugate(f)
    v,_=determinant_adjugate(g)
    if gcd(u,q)>1 or gcd(u,v)>1:
        return False
    D=ring.add(ring.mul(f,ring.adj(f)),ring.mul(g,ring.adj(g)))
    d,j=determinant_adjugate(D)
    return (q*q*j[0]<<32)<72107278641426*d


def classes(f,g,x,y):
    n=len(f)
    assert n in (4,512) and eligible(f,g,n==512)
    assert ring.sub(ring.mul(f,y),ring.mul(g,x))==ring.const(q,n)
    fs,gs=ring.adj(f),ring.adj(g)
    D=ring.add(ring.mul(f,fs),ring.mul(g,gs))
    d,j=determinant_adjugate(D)
    c=ring.mul(j,ring.add(ring.mul(x,fs),ring.mul(y,gs)))
    assert ring.mul(D,j)==ring.const(d,n) and d>0
    out=[]
    for r in range(1,n):
        v=ring.sub(rot(c,r),c)
        t=parity_round(v,d)
        def combine(h,z):
            return ring.add(ring.sub(z,rot(z,r)),ring.mul(t,h))
        u,w=combine(f,x),combine(g,y)
        if eligible(u,w,n==512):
            k=ring.const(q,n)
            k[r]=-q
            assert ring.sub(ring.mul(f,w),ring.mul(g,u))==k
            s=sorted((abs(h*d-l) for h,l in zip(t,v)),reverse=True)
            assert 100*s[0]<51*d and 10*(s[0]+s[1])<9*d
            out.append((r,u,w))
    # Distinct exponents 1..n-1 give inequivalent determinants.
    assert len(out)<=1
    return out


def run():
    assert 16822 < a*q and F(72107278641426,2**32) < a*q
    assert a*a-b*b < F(51,100)**2
    assert (a-b*b/a)*(4*a-b*b/a) < F(9,10)**2
    assert parity_round([1,0],2)==[1,0]
    assert parity_round([1,2],2)==[0,1]
    assert parity_round([-50,-39],100)==[-1,0]
    f,g=dense(b"f"),dense(b"g")
    x,y=complete_and_check(f,g)
    out=classes(f,g,x,y)
    print("dense fixture, additional pre-range classes",len(out))
    print("PASS parity comparisons, ties and 511 signed-binomial determinants")


if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    run()
