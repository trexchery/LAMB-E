"""A bound in the independent-cube comparison, Appendix V. It does not
replace the modular inverse in the actual test. All decisions are rational.
"""
from fractions import Fraction as F
from math import isqrt, comb, factorial as fac
from gaussian_pair import S, PI, ZERO, interval, expc
from discrete_moments import bounds
from discrete_tail import up, v

q,d = 12289,256
B = 72107278641426
T = 768
scale = 26
p0 = F("0.11061")


def sqrtu(x):
    assert x>=0
    return F(1+isqrt(int(x*2**160)),2**80)


def ex(x):
    return F(expc((interval(x),ZERO))[0][1],S)


def transfer(k=29, z=F(27,20)):
    D,t,_ = bounds()
    m = sum((1 if j==0 else 2)*t[j][0]*(t[j][0]/D[j][0])**k for j in range(18))
    cost = (F(k**k,(k+1)**(k+1))/z**k)*up(m,2**100)**1024
    print("diagnostic transfer",float(cost))
    assert cost<F(".000067")
    return cost


def moments():
    # x_i split, offset truncation and dual error
    c2=F(q*q,scale**2*d*d*512)/v
    assert d*512*v*B/(2**32*q**2)<240 and F(16822,2)/v<513
    assert 114+F(255**2,513)>240 and 120+F(254**2,513)>240
    assert scale*sqrtu(c2)*(11*ex(-F(T,114))+255*8*ex(-F(T,60)))<F(1,100)
    assert F(B,2**32)<16789<130**2
    assert 2*F(PI[0],S)**2*v>324
    # One polynomial on a parity coset. The 20 Gaussian insertions
    # leave the nonzero theta sum below one. Then multiply the two bounds.
    assert 33*(1+11*20)<360*32
    assert F(21,10)**32>2**33 and (1+T)<2**10
    # Derivative factor sqrt(10)+sqrt(20/e) < 6.
    assert sqrtu(10)+sqrtu(20*F(3,8))<6
    assert 3*sum(F(1,fac(i)) for i in range(6))>8
    assert 1 < 6*d*sqrtu(c2)*2*sqrtu(T)*F(21,10) < 2**12
    assert 360-3-20*12>=115
    # Moments of a real coordinate on the 3-sphere
    assert ex(F(-6))*384<1 and ex(F(-1))<F(1,2)
    poly=[F(1)]
    for j in range(1,11):
        if j==1:
            r=F(1)
        elif j==2:
            r=F(7)
        else:
            r=(F(1,2)+F(1,j-2))*384**(j-2)
        poly.append(c2**j*r/(4**j*fac(j)*fac(j+1)))
    for _ in range(8):
        poly=[sum(poly[j]*poly[k-j] for j in range(k+1)) for k in range(11)]
    m=[fac(2*j)*x+F(1,2**115) for j,x in enumerate(poly)]
    assert p0>F(".110602646")
    m[0]=p0
    m[1]=p0*F(16789,1024*scale**2)
    for j in range(2,6):
        m[j]=min(m[j],sqrtu(m[1]*m[2*j-1]))
    print("diagnostic upper moments",*[float(x) for x in m])
    return m


def concentration(t):
    # Upper bound for the transform of one tilted uniform random variable.
    z=(17*t/2)**2
    k=F(233,1000)
    assert k<=F(1,3) and t>0
    # (1-k*u) * (1+u/3+2*u^2/45+u^3/315) >= 1 for 0 <= u <= z.
    assert F(2,45)-k/3 < 0 and F(1,315)-2*k/45 < 0
    assert (1-k*z)*(1+z/3+2*z*z/45+z**3/315)>=1
    return k


def combine(m,loss,t,r):
    b=t*t/24
    k=concentration(t)
    # Bound the contribution of a tilted uniform sum and the signed
    # energy difference, including the small-norm branch.
    b2=F(comb(2*r-2,r-1),4**(r-1))**2/(k*17**2*t**2)
    assert 4*v*b < F(1,10)
    assert 2*F(PI[0],S)**2*v/(1+4*v*b) > 290
    assert F(1,2**360)*F(324,290)**264*2**2 < F(1,2**300)
    assert (1+F(1,2**300))**2 < 1+F(1,2**298)
    mgf=(1+F(1,2**298))*(1-(4*v*b)**2)**(-d)
    first=b2*sqrtu(p0*(1+F(1,2**298)+mgf)/2)
    first+=p0*ex(2*b*(2*17**2*r-8411))
    # cosh squared. Bound the entire tail from degree 20 by using |Y|<5.
    second=p0+sum(m[j]*(2*scale*t)**(2*j)/(2*fac(2*j)) for j in range(1,10))
    second+=m[10]*(ex(260*t)+1)/(4*5**20)
    single=ex(8411*b-t*F("127.99"))*sqrtu(first*second)
    total=loss+F(13824,5)*single
    print("diagnostic",float(t),r,float(k),"first",float(first),"second",float(second),
          "one side",float(single),"total",float(total))
    return single,total


def run():
    m=moments()
    e=transfer()
    single,total = combine(m,e,F(33,200),11)
    u = F(".000000546")
    b = F(".001577")
    assert single < u and total < F(".000067")+F("2764.8")*u < b
    upper = b + F("2764.8")/2**20
    assert F(".064619")-upper > F(".06")
    assert F(".00311926")+upper < F(".02")
    assert F(".064619")-b-F("2764.8")/2**23 > F(1,16)
    print("PASS comparison < 0.001577, transfer requires control of")
    print("the signed expectation for the actual law.")


if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    run()
