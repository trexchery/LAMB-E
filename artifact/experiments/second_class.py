"""A necessary condition for a second class of short pairs (Appendix P).
Analytic certificate. Only the lines labelled diagnostic use floating point.
"""
from fractions import Fraction as F
from functools import lru_cache
from math import comb, factorial, log2
import gaussian_pair as g
from gaussian_pair import add, mul, div, sub, expc, interval, ZERO, ONE, S, PI
from discrete_tail import up

q,d,C=12289,256,16822
v=F(117**2*q,100**2*1024)        # variance parameter of Appendix J
A=C/(512*v)
beta=C*512*v/q**2
beta0=F(72107278641426,2**32)*512*v/q**2
alpha=F(235,10**7)


def exp_upper(x):
    return F(expc((interval(x),ZERO))[0][1],S)


def basic():
    assert 4*F(PI[0],S)**2*v>648 and 1/(16*(F(PI[0],S)*v)**2)<alpha
    assert 168**4<8*100**4
    # Pareto integral through u=13/4. Strip off u^(5/2) before squaring.
    u=F(13,4)
    val=sum(F(5,2*i+5)*(-u)**i/factorial(i) for i in range(20))
    assert val>0 and u**5*val**2>F(12,5)**2
    for b,z in [(8,19),(7,10)]:
        assert 96**2*z < F(12,5)**2*b**5
        assert exp_upper(F(4*5*5,7*b))<(1+F(5,3))**3
        for t in (5,u*b):
            assert exp_upper(4*F(5*t,7*b)) < t**3
    print("PASS radial, Pareto and theta constants")


@lru_cache(None)
def weight(m):
    assert 0<=m<1024
    c=expc((ZERO,mul(PI,interval(F(m,512)))))[0]
    return mul(interval(2),sub(ONE,c))


# Appendix N gives a real series. Scale its factorials *inside* the
# iteration so that the rounding of tiny coefficients is not amplified.
c2=sub(mul(interval(2),g.COEFF[-1][0]),interval(F(3,2)))
H=[F(0)]
for j in range(1,121):
    H.append(H[-1]+F(1,j))
terms=[interval(H[j]+H[j-2]) for j in range(2,121)]
err=interval(F(2*(2*121+12)*256**121,factorial(121)*factorial(119)))[1]


@lru_cache(None)
def z_upper(h):
    # h dropped at this point is represented by omission of the factor.
    assert S//8<=h[0]<=h[1]<=256*S
    z=sub(c2,g.log_real(h))
    assert max(map(abs,z))<12*S
    out=sub(ONE,h)
    term=div(mul(h,h),2)
    for j,u in enumerate(terms,2):
        if j>2:
            term=div(mul(term,h),j*(j-2))
        out=add(out,mul(add(u,z),term))
    l,r=g.pad(out,err)
    assert 0<l<=r<S and (r-l)<<50 < l
    return F(r,S)


def theta(a,b):
    m=5*b*a/3
    var=5*(b*a)**2-m*m
    # Coefficients in Lemma 25. Keep all four parity cosets.
    return sum(F(comb(d,j)*(d+3*j),d)*(alpha*(m*m+j*var/d))**j
               for j in range(d+1))


def certificate(a,t,x,b):
    assert a>1 and t>0 and x>=0 and b in (7,8)
    bound=theta(a,b)
    piece=exp_upper((a-1)*A+t*beta+x*beta0/a)/(a*a)
    scale=bound*F(4053,2)*piece**d
    total=F(0)
    print("parameters",a,t,x,b)
    for j in (1,2,4,8,16,32,64,128,256):
        prod=F(1)
        dropped=0
        for i in range(d):
            h=add(mul(interval(a*t),weight((j*(4*i+1))%1024)),interval(x))
            if h[0] < S//(8 if b==8 else 4):
                dropped+=1
            else:
                prod*=z_upper(h)
        value=up(scale*prod,2**512)
        total+=value*(d//j)
        print("diagnostic",j,d//j,dropped,"log2",log2(value))
    print("diagnostic total log2",log2(total),"theta",log2(bound))
    return total


def run():
    basic()
    result = certificate(F(5,2),F(16,5),F(0),7)
    assert result*2**149 < 1
    print("PASS second class below 2^-149 under the proposal")


if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    run()
