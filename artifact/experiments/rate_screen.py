"""Post-sample sensitivity check for the same frozen Appendix M experiment.

Use the G, E, U counts independently verified by rate_audit.py. The
probability is over the original uniform source model. No new rows are made.
"""
from fractions import Fraction as F
from math import comb,log2

N=32768
DEG=80

def polynomial(n,k,t,a,b):
    return sum(comb(t,r)*comb(n-t,k-r)*(b-a)**r*(-a)**(k-r)
               for r in range(k+1))

def pvalue(t,a,b,k=DEG):
    # Newton expansion from t. For t > n-k only the relevant differences
    # are needed. Every order includes a positive multiplier b**d.
    assert 0<a<b and 0<=t<=N
    y=polynomial(N,k,t,a,b)
    if y<=0 or any(polynomial(N-d,k-d,t,a,b)<0 for d in range(1,min(N-t,k)+1)):
        return F(1)
    return min(F(1),F(comb(N,k)*(a*(b-a))**k,y*y))

def range_tail(r):
    # Complete and failing range after the first four predicates.
    assert comb(1025,2)*10000 < 2*65537**2
    assert r==5
    b=2000*10000
    j=9
    p=pvalue(N-r,b-9998*j,b)
    assert p*2**170 < 1 and 160000 < 2**18
    print("retrospective range test",r,j,"/ 2000, log2",
              log2(p.numerator)-log2(p.denominator))


def run(G,E,U):
    assert G+E+U==N and (G,E,U)==(3044,29689,35)
    below,above=pvalue(G,1,16),pvalue(E,7,8)
    assert max(below,above)*2**221 < 1
    print("PASS joint retrospective power-of-two test, level 2^-221")


if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    run(3044,29689,35)
    range_tail(5)
