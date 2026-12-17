"""Sharpness of the two-class result *before* coefficient table and range."""
from math import gcd
import ring
from exact_public import determinant_adjugate

q=12289
target=[q,q,0,0]

def invariants(f,g):
    N=lambda a: determinant_adjugate(a)[0]
    a,b=N(f),N(g)
    D=ring.add(ring.mul(f,ring.adj(f)),ring.mul(g,ring.adj(g)))
    assert D[2]==0 and D[1]==-D[3]
    c,h=D[:2]
    if (sum(f)*sum(g))%2==0 or gcd(a,q)>1 or gcd(a,b)>1:
        return
    if c>16822 or (q*q*c<<32)>=72107278641426*(c*c-2*h*h):
        return
    return a,b,c,h

def run():
    f,g=[121,44,1,-1],[1,0,0,0]
    x,y=[-13,-2,25,-7],[104,64,-24,9]
    assert invariants(f,g)==(214626953,1,16580,5488)
    assert invariants(x,y)==(549209,210903713,16416,3678)
    assert ring.sub(ring.mul(f,y),ring.mul(g,x))==target
    from fibre_round import classes,rot
    out=classes(f,g,[-q,0,0,0],[0]*4)
    assert out==[(3,rot(x,-1),rot(y,-1))]
    print("PASS two classes without the coefficient cap")


if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    run()
