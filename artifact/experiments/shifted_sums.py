"""Prime powers for the shifted inverse (Appendix S).
The local check compares cyclotomic integers by coefficient counts.
It is only a fixture, not the proof for arbitrary residue fields.
"""
from math import gcd, comb
from discrete_tail import v
from log_units import ex
from fractions import Fraction as F
from collections import Counter

def bounds():
    for k in range(1,12):
        n=1024*k+1
        assert any(n%d==0 and gcd(d,n//d)==1 for d in range(2,n))
    assert pow(3,256,1024)==1 and pow(3,128,1024)!=1
    assert 2**400<3**256<2**406
    assert 1-360+F(901,32)<-330 and 1-360+F(407,32)<-346
    cost=2*(F(512,2*1024**3*11**2)+F(1,2**30)+F(2,2**345))+F(1,2**30)
    assert cost<F(1,2**27)
    assert 16822**256<2**3594<2**(4*3*300)
    assert -360+F(1198,32)<-300 and 3*2*2<2**4
    shell=comb(512,26)*2**26
    assert 2**170<shell<2**171
    assert (1+F(1,2**360))**2*ex(26/v)<16
    print("PASS parity-preserving ternary shell size, diagonal and deletion costs")
    print("PASS exceptional first polynomial < 2^-27; shifted Gaussian deletion < 2^-296")


def one(p,r,h,b):
    # psi(bx-1/(x(x+h))) on x and x+h units, after any deletions.
    m=p**r
    result=[0,0,0]
    for j in range(p):
        if not j or not (j+h)%p:
            continue
        u=j*(j+h)
        stationary=(b*u*u+2*j+h)%p==0
        critical=(3*j*j+3*j*h+h*h)%p==0
        if critical and r>=3:
            result[0]+=1
            continue
        phases=Counter((b*x-pow(x*(x+h),-1,m))%m for x in range(j,m,p))
        # Square the modulus at a primitive m-th root. Zero is equivalent
        # to equal coefficients within each progression of step m/p.
        counts=Counter()
        for i,a in phases.items():
            for k,c in phases.items():
                counts[(i-k)%m]+=a*c
        counts[0]-=m if stationary else 0
        for i,x in counts.items():
            assert x==counts[(i+m//p)%m],(p,r,h,b,j,i)
        result[1+int(stationary)]+=1
    return result


def run():
    bounds()
    res=[0,0,0]
    for p,r in [(5,2),(5,3),(5,4),(7,2),(7,3),(7,4)]:
        for h in [0,1]:
            for b in range(p):
                res=[x+y for x,y in zip(res,one(p,r,h,b))]
    assert all(res)
    print("PASS local residue classes (deleted, zero, square-root)",res)

if __name__=="__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    run()
