"""High norm and moderate prime squares. Appendix R.
Integer and rational comparisons throughout. Diagnostic logs only.
"""
from fractions import Fraction as F
from math import log2
from gaussian_pair import S, PI
from discrete_tail import v, up
from discrete_moments import bounds
from log_units import ex
from proposal_mass import primes

pi=F(PI[1],S)

def likelihood():
    # One parity-conditioned table polynomial, compared with density samples.
    k=35
    ds,table,_=bounds()
    m=sum((1 if j==0 else 2)*table[j][0]*(table[j][0]/ds[j][0])**k
          for j in range(18))
    b=up(m,2**90)**512
    loss=b*k**k/((k+1)**(k+1)*2**k)
    print("diagnostic log2 excess",log2(loss))
    assert loss*2**30<1
    return loss


def field_norm(loss):
    assert 2*v*F(PI[0],S)**2>324
    # |(1-y)e^-y| <= e^(-.72y) for all nonnegative y.
    assert ex(F(-128,100))<F(28,100)
    assert 324*72>23300 and pi<233*F(14,1000)
    # Unweighted half moment through t=64 with a final atom.
    h2=pi*(F(1,2)+1/(1536*pi))**2
    z=ex(-F(233,15))
    typical=(1+2*z/(1-z**3))**512
    rare=(ex(-F(2,100)*15)*(1+F(2,65)*(ex(F(34,1000)*65)-1)))**256
    assert typical+rare<F(1001,1000)
    mass=(typical+rare)*(512*v*h2)**128
    print("diagnostic half moment",log2(mass.numerator)-log2(mass.denominator))
    assert mass<2**1625
    assert 4*mass/2**1640+loss<F(1,2**13)
    assert 4*mass/2**1653+loss<F(1,2**26)
    assert 16822**256<2**3594 and 87*38==3306
    print("PASS table field norm < 2^3280 except < 2^-13; < 2^3306 except < 2^-26")


def square_factors(loss):
    # Each candidate in the progression above 2^21 automatically exceeds
    # the entire trial range. Smaller ones have no splitting primes below 8192.
    trial=primes(8192)
    p1=[1024*j+1 for j in range(1,65536)
        if all((1024*j+1)%p for p in trial)]
    assert len(p1)==7765 and p1[0]==12289
    low=sum(up(512*(F(1,p*p)+F(2,10**16)),2**80)
            for p in p1 if p<=2**21)
    high=sum(up(F(512,p*p),2**80) for p in p1 if p>2**21)
    high+=F(1,2048*65535)
    high+=F(6,10**10)  # Appendix L: higher degrees through 2^39
    high+=F(1,2048*(2**29-1))
    # Densities on the intersection with the odd coset.
    assert 1-360+F(601,32)<-340
    bound=low+2*(high+F(1,2**40))+loss
    print("diagnostic prime squares through 2^300",float(bound))
    assert bound<F(154,10**7)
    print("PASS partial square-divisor estimate. No claim above 2^300.")


if __name__=="__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    e=likelihood()
    field_norm(e)
    square_factors(e)
