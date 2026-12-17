"""Independent rational certificate for Appendix J. Only Python integers and fractions.
No measured probability and no real-number library enters a decision.
"""
from fractions import Fraction as F
from math import factorial, log2

W = (6450,6257,5712,4905,3963,3014,2157,1452,919,549,307,162,81,37,17,7,3,1)
n, q = 512, 12289
size = 2*n
cap = 16822
scale = 1 << 128
sigma2 = F(117,100)**2*q/size


def lo(v):
    return F(int(v*scale//1), scale)


def hi(v):
    return -lo(-v)


def ratios():
    assert W[0]+2*sum(W[1:]) == 65536 and 2*sum(W[1::2]) == 32768
    assert cap <= size*sigma2 < cap+1 and F(72107278641426,2**32) < size*sigma2
    # exp(-x), alternating successive partial sums. Outward rounding at every cut.
    x = 1/(2*sigma2)
    assert 0 < x < 1
    def series(m):
        return sum((-x)**k/factorial(k) for k in range(m+1))
    a, b = lo(series(21)), hi(series(22))
    assert 0 < a < b < 1
    # Squares of omitted indices increase by at least 1.
    L = 1+2*sum(lo(a**(j*j)) for j in range(1,81))
    U = 1+2*sum(hi(b**(j*j)) for j in range(1,81))+2*hi(b**(81**2)/(1-b))
    lower = [lo(F(w,65536)*L/b**(i*i)) for i,w in enumerate(W)]
    upper = [hi(F(w,65536)*U/a**(i*i)) for i,w in enumerate(W)]
    assert 0 < U-L < F(1,2**100)
    assert all(0 < l <= h and h-l < F(1,2**100) for l,h in zip(lower,upper))
    print("normalizer", float(L), "width below 2^-100")
    return lower, upper


def envelope(l,u):
    # A simple combinatorial alternative to a floating-point dynamic program.
    slope1, slope2, slope3 = F("1.00014"), F("1.00005787"), F("0.99998")
    for j in range(18):
        if j not in (0,16):
            assert u[j] <= l[0]*slope1**(j*j)
        if 0 < j*j <= 182:
            assert u[j] <= l[0]*slope2**(j*j)
        if j not in (0,13):
            assert l[j] >= u[0]*slope3**(j*j)
    assert l[16] >= u[0]*slope1**256 and u[13] <= l[0]*slope3**169
    assert divmod(cap,256) == (65,182) and divmod(cap,169) == (99,91)
    def prod(data,i,k,sl):
        return data[i]**k * data[0]**(size-k) * sl**(cap-k*i*i)
    minimum = prod(l,13,99,slope3)
    maximum = max(prod(u,16,64,slope1),prod(u,16,65,slope2))
    assert minimum*F("6.05") > 1 and maximum < F("2026.5")
    assert 8106**200 < (1 << 2597)
    print("NORM sup ratio, reciprocal lower bound", float(maximum),float(1/minimum))
    # A likelihood test outside the NORM set cannot simply reuse that bound.
    # f = 1+16*(X+...+X^511) is odd and invertible: f(z) = -15+32/(1-z).
    z = 1-32*pow(15,-1,q)
    assert pow(z,n,q) != q-1 and l[1]**2*l[16]**1022 > 2027
    print("PASS norm-limited envelope, invertible out-of-budget pair counterexample")


def tail(u, t, k, claimed):
    # Relative density R is the ordinary table / Gaussian product before parity.
    # For even n the parity correction under positive tilting is <= 1.
    moment = hi(sum(F(w*(1 if j == 0 else 2),65536)*u[j]**k for j,w in enumerate(W)))
    # (1-t/R)_+ <= k^k/(k+1)^(k+1) * (R/t)^k for all R > 0.
    loss = F(k**k, (k+1)**(k+1)*t**k)*moment**size
    error = F(-(-loss*2**256//1),2**256)
    x, y = F(claimed).as_integer_ratio()
    assert error**y * (1 << x) < 1
    print("threshold",t,"moment",k,"log2 divergence <=",log2(error),"< -"+claimed)
    return error


def run():
    l, u = ratios()
    envelope(l,u)
    small = tail(u,12,46,"139.07")
    eps = tail(u,16,47,"158.29")
    starts = 4112
    assert starts*eps < F(1,2**146) and starts*small < F(1,2**127)
    # Add the optional law transfer once per prospective target.
    for val in (small, eps):
        total = F(1,2**133)+starts*val+F(2*16543936,2**147)+F(1,2**123)
        assert total < F(1,2**121)
        print("conditional interval/transfer ceiling, log2",log2(total))
    # Public ratio support bound, before division by the unknown proposal mass.
    atom = F(W[0],65536)
    assert (2**385*atom**512)**100 * 2**132759 < 1
    print("384-bit support numerator log2",385+512*log2(atom))
    print("PASS proposal comparisons")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    run()
