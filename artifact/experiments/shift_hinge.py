"""Exact upper hinge score for arbitrary lists of rational scales.
Rational smoke examples illustrate the conditional score only.
"""
from fractions import Fraction as F
from functools import lru_cache
from shift_common import d,up,expc,constant_checks
from shift_atom import c,slopes,price,test

if not __debug__:raise RuntimeError("enable assertions")


def poslog(x):
    # log x for x>=1 by argument reduction and the atanh expansion.
    x=F(x)
    assert x>=1
    n=x.numerator.bit_length()-x.denominator.bit_length()
    if x<2**n:n-=1
    y=x/(2**n)
    assert 1<=y<2
    def val(t):
        z=(t-1)/(t+1)
        assert 0<=z<=F(1,3)
        return 2*(sum(z**(2*k+1)/(2*k+1) for k in range(24))
                  +z**49/(49*(1-z*z)))
    return up(val(y)+n*val(F(2))) if x>1 else F(0)


@lru_cache(None)
def score(p,Q,b=F('.113')):
    # Return Q-normalised R and full score (both already include 1/Q).
    p,Q=map(F,(p,Q))
    assert p>0 and Q>0 and 0<b<=F('.113')
    r=poslog(1+c*Q/p)+F('1.947')
    h=0
    for a,w in slopes():
        v=r
        if a:
            z=poslog(1+b/(a*p))+(1-c)*max(0,1/c-a*Q/b)
            v=min(r,z)
        h+=w*v
    return up(r/Q),up(h/Q)


def product_charge(rows,limit):
    assert sum(n for n,_,_ in rows)==d
    assert all(type(n) is int and n>0 for n,_,_ in rows)
    H=sum(n*score(p,Q)[1] for n,p,Q in rows)/d
    def out(x):return -( (-x*1000000)//1)
    # Prove the log comparison by multiplication by an upper exp(-bound).
    val=price(H)
    while val*expc(-F(limit,10))>=1:
        limit+=1
    print("H upper x1e6 and strict log upper x10",out(H),limit,flush=True)
    return H,limit


if __name__=='__main__':
    constant_checks()
    test()
    for v in [[(256,'.4','3')],[(64,'.05','1'),(64,'.23','2'),(128,'.8','4')],
              [(12,'.002','.6'),(24,'.02','.8'),(48,'.09','1'),
               (60,'.32','1.8'),(64,'.85','3.6'),(48,'1.4','12')]]:
        product_charge(v,0)
    print("No mass or continuum bound is inferred from these examples.")
