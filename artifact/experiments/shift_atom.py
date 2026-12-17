"""Conditional lattice prices for the integrated-Laplacian norm.
Use the corrected score including the positive part at each knot.
The column depending on the reciprocal alone uses the full slope e.
The inequalities in this check use fractions. No spectrum coverage.
"""
from fractions import Fraction as F
from shift_common import d,up,expc,E,constant_checks
from shift_cap import cuts

if not __debug__:
    raise RuntimeError("enable assertions")


c=F(4226,10000)
e=F(271829,100000)


def test():
    assert c-c*c/2<=F(1,3)
    assert 2*(1-c)>=1
    assert E(1)<e
    # gamma <= H_n-log n. Check gamma < .58 using n=256.
    assert expc(sum(F(1,j) for j in range(1,257))-F('.58'))<256
    assert F('.58')+(1-c)/c< F('1.947')


def slopes():
    # Convex polygon for e^g. Upper bounds on the successive slope
    # increases suffice, since every hinge function is nonnegative.
    n=8
    a=[F(j,n) for j in range(n+1)]
    l=[1/E(-t) for t in a]
    u=[E(t) for t in a]
    w=[n*(u[1]-1)]
    for j in range(1,n):
        w.append(n*(u[j-1]+u[j+1]-2*l[j]))
    w.append(e-n*(l[n]-u[n-1]))
    w=[F(-((-t*10**7)//1),10**7) for t in w]
    assert min(w)>0 and sum(w)<F('2.71830')
    return list(zip(a,w,strict=True))


def price(score,step=F(1,4)):
    t=cuts(step)
    assert t[-1][0]<F('0.113')
    return sum(up(h*(1+b*score)**d) for b,h in t)


def main():
    constant_checks()
    test()
    print("upper slopes and changes times 1e7",*[int(w*10**7) for _,w in slopes()])
    def ceiling(p):
        t=price(p)
        lo,hi=0,40960
        while hi-lo>1:
            g=(hi+lo)//2
            if t*expc(F(-g,10))<1:hi=g
            else:lo=g
        assert t*expc(F(-hi,10))<1
        return hi
    print("all values x10, threshold, log upper with corrected score / with mean alone")
    for j in range(10,61,2):
        p=F(j,10)
        print(j,ceiling(p),ceiling(p*e))
    print("No cost assigned to missed spectra.")


if __name__=='__main__':main()
