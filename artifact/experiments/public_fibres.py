"""LAMB-E. Two small descriptions certifying complete short fibres of h.
These are deterministic mathematical witnesses, with no seed assumption.
"""
from math import gcd
import ring
from exact_public import determinant_adjugate
from parent_denominator import complete_and_check
from proposal_mass import weights

N,Q,C=512,12289,16822
LOW,HIGH=8900,15800

def golay(a,b):
    x,y=[a],[b]
    for _ in range(9):
        x,y=x+y,x+[-t for t in y]
    e=N*(a*a+b*b)
    assert ring.add(ring.mul(x,ring.adj(x)),ring.mul(y,ring.adj(y)))==ring.const(e,N)
    return x,y,e

def make(a,b,w,i,j):
    f,g,e=golay(a,b)
    assert f[i]==b and g[j]==b
    f[i]=g[j]=w
    shift=2*(w-b)**2
    # (sqrt(e) +/- sqrt(shift))^2 by triangle and reverse triangle.
    assert e>shift and e+shift>LOW and HIGH>e+shift
    assert min(e+shift-LOW,HIGH-e-shift)**2>4*e*shift
    return f,g

def verify(args):
    f,g=make(*args)
    F,G=complete_and_check(f,g)
    h=ring.add(ring.mul(f,ring.adj(f)),ring.mul(g,ring.adj(g)))
    d,J=determinant_adjugate(h)
    t=ring.mul(ring.add(ring.mul(F,ring.adj(f)),ring.mul(G,ring.adj(g))),J)
    assert d>0 and all(-d<2*x<d for x in t)
    # In fact the Euclidean projection alone would cost more than C.
    assert LOW*sum(x*x for x in t)>C*d*d
    assert sum(x*x for x in t) > (41 if args[0]==3 else 40)*d*d
    assert 2*LOW>C and 2*Q*Q>C*HIGH
    # One full proposal tape multiplicity. Each public fibre has 2*n copies.
    weight=1
    for x in f+g:
        weight*=weights[abs(x)]
    print("PASS",args,"max",max(map(abs,F+G)),"cell norm squared >",sum(x*x for x in t)//(d*d))
    return weight, max(map(abs, F+G)), sum(x*x for x in t)//(d*d)

def run():
    first, m, n = verify((3,3,4,0,0))
    assert first == 4905**1022*3963**2 and m == 72 and n == 41
    second, m, n = verify((5,1,8,1,1))
    assert second == 3014**512*6257**510*919**2 and m == 81 and n == 40
    assert gcd(first,second) == 1
    print("PASS coprime multiplicities before the common orbit factor 1024")


if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    run()
