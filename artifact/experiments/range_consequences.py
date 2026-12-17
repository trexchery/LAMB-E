"""Rational corollaries of the range theorem. Theorem 57 is an input,
not an inference from the finite sample of seed tapes.
"""
from fractions import Fraction as F
from proposal_mass import weights
if not __debug__:raise RuntimeError("enable assertions")

p=F('.06401')
h=F('.08739')
k=F('.09912')
b=F('.023736')
miss=F(1,2**218)
q=12289


def support():
    assert F(1,16)<p<k<F(1,8)
    assert 2**16378<p*2**16382<k*2**16382<2**16379
    assert F(1,2)<p*8<k*8<F(4,5)
    assert F(q*q*2**32,72107278641426)>8995
    assert F(4*7*q,22)**2>14542*16822
    # Per-coordinate 256th powers. The parent has 1024 sites.
    w=weights[0]
    assert w==6450 and weights[16]==3
    r=F(3,w)
    assert all(F(a,w)**256<=r**(j*j) for j,a in enumerate(weights))
    assert 2**256*r**(14542-8996)<1
    # Cancel powers of 2 before raising to 256.
    t=F(4*1024*2**3798,p)*F(w,65536)**1024
    assert (t*(1+F(1,2**171)))**256*r**8996<1
    assert 3798-384==3414
    print("PASS denominator interval, two-class gap and 3798-bit public bound")


def session(a,u,lower,upper,budget,early,late):
    # Splitting at the failures of the two competing counters. The two
    # infinite paths coincide until the first stopping event.
    s=(1-miss)*p*a
    e=((1-(1-miss)*h)/(1-(1-miss)*h+s))**64
    l=(1-a*p/(p+b))**16
    stop=((1-k)/(1-k+k*u))**64
    assert e<early and l<late and 1-early-late>lower
    assert lower<1-e-l<1-stop<upper
    # Attempts through the last permitted late failure, no refusal.
    assert 1/s<F(budget[0]) and (p+b)/(p*a)<F(budget[1])
    print('delivery between',lower,upper,'effective starts and grants below',*budget)


def main():
    assert F('.08675')-F('1.075')*F('.020261')-F('.000957314')>p
    r=F('1.083287068')*F('.020261')+F('.000772378')+F('.000367276')
    assert r<F('.023089') and r+F('.000647')<b
    support()
    session(F('.9829375738617'),F('.9829375738620'),F('.9859745'),F('.9986013'),
            ('15.894','1.395'),F('.014025415'),F('1.689e-9'))
    session(F(1),F(1),F('.9869438'),F('.9987449'),
            ('15.623','1.371'),F('.013056147'),F('8.23e-10'))
    assert F('.9869438')**100>F(1,2**2)
    print('PASS delivery and exposure implications. Honest, uninterrupted, fresh counters.')


if __name__=='__main__':main()
