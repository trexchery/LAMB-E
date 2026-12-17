"""Appendix Q. Fixed-polynomial inverse laws and small resultants.
All decisions are rational. Base-two logs in diagnostics are informational.
"""
from fractions import Fraction as F
from math import comb, factorial, isqrt, log2
from gaussian_pair import expc, interval, PI, ZERO, S

pilo, pihi = (F(x,S) for x in PI)
v = F(117**2*12289,100**2*1024)
d = 256


def ex(x):
    return F(expc((interval(x),ZERO))[0][1],S)


def theta(x):
    y = ex(-x)
    return 1+2*y/(1-y**3)


def root(x):
    return F(isqrt((x*S**2)//1),S)


def count():
    # theta(9t) <= theta(100) throughout
    wu = 20807314492703920765969199041
    assert wu**32 > 2**3008 and 16822**d < 2**3840
    assert 8995*72107278641426 < 12289**2*2**32 and 2*264*17 < 8996
    assert F(384,1025)<F(1,2)
    assert pilo>3
    for n,t,bits in [(11822,46,2210),(12231,48,2222),(16822,64,2340)]:
        assert 9*t>=100
        a = ex(F(n,t))*(t*pihi)**d*theta(100)**512
        print("diagnostic cardinality exponent",n,log2(a.numerator)-log2(a.denominator))
        assert a<2**bits


def clipped_tail():
    assert 2*pilo**2*v>324
    assert F(53,100)**256<F(1,2**228)
    a = ex(-F(19*324*53,20*100*2))**2
    assert 2**228*a*theta(16)**512<1
    L = 80
    assert 9*19<=228 and L+8*18<=228
    u = 2*comb(d,19)*(ex(1)/512)**19
    s = 2*sum(comb(d,k)*comb(L-1,k-1)*(ex(1)/256)**k
              for k in range(1,19))/2**L
    return u+s


def moment():
    b = 72
    x = F(900,512)
    den = 2*root(x)*sum((-x)**j/((2*j+1)*factorial(j)) for j in range(20))
    assert den>0
    z = root(F(1,b-1))
    assert z<=1
    num = 2*(pihi/2-z+z**3/3+(30-root(b-1))/b)
    return 2**1340*(num/den)**d*theta(F(324,b))**512/(512*v)**128


def run():
    count()
    a = clipped_tail()
    b = moment()
    c = ex(F(2,3)*5000/(2*v))*F(3,5)**d*theta(100)**512
    print("diagnostic logs (deep, clipped, short)",log2(a),log2(b),log2(c))
    total = 48*(a+b+c)+F(1,2**139)
    assert total*2**32 < 1
    print("PASS exceptional slot below 2^-32. Diagnostic log2",log2(total))
    print("PASS cardinalities, lattice and integral comparisons")


if __name__=="__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    run()
