"""Tail and change of measure for the orthogonal-transfer question.
D here is an unnormalised measure with its continuous normalising factor.
All tests are exact rational inequalities. No discrete transfer is assumed.
"""
from fractions import Fraction as F
from math import isqrt
from gaussian_pair import PI,S,ZERO,interval,expc
from proposal_mass import weights

v=F(134569,8192)
n=512
cut=16822

def up(q,d):
    return F(-((-q*d)//1),d)

def gaussian_int():
    # ceil(2^208 / sqrt(2*pi*v)), using a lower endpoint for pi
    z=1+isqrt(int(S**3//(2*v*PI[0])))
    assert z*z*2*v*PI[0] >= S**3
    def ex(k):
        return F(expc((interval(-k/(2*v)),ZERO))[0][1],S)
    w=[up(F(z,S)*ex(i*i),2**100) for i in range(26)]
    beyond=up(2*w[25]/(1-ex(51)),2**100)
    total=w[0]+2*sum(w[1:25])+beyond
    assert total < 1+F(1,2**30)
    return w,beyond,total

def tail(w,beyond,total):
    # One coefficient of absolute value at least 25, then at least 18.
    # For the second calculation all magnitudes may be restricted to 24.
    # The weight 4 is exactly the odd-odd restriction, 1024 the choices
    # of a coordinate. Both signs are already included in beyond and c.
    lost=4*1024*beyond*total**1023
    d=2**32
    c=[int(up(t,d)*d)*(1 if j==0 else 2) for j,t in enumerate(w[:25])]
    # V(x) = (sum c_j x^(j^2))^1023. Exact logarithmic derivative.
    V=[c[0]**1023]
    for k in range(1,cut-18**2+1):
        a=sum(((1024*j*j-k)*c[j])*V[k-j*j] for j in range(1,min(24,isqrt(k))+1))
        q,r=divmod(a,k*c[0])
        assert not r and q>=0
        V.append(q)
    # Opposite parities cancel in C(x)C(-x). The other terms have absolute
    # sum at most the sum of same-parity weights.
    alt=(sum(c[::2])**2+sum(c[1::2])**2)**511*sum(c)
    assert alt*2**500 < d**1023
    num=0
    for j in range(18,25):
        # even total forces the remaining square sum to have parity j.
        avail=sum(V[j%2:cut-j*j+1:2])
        # Project the other complete polynomial onto odd, divide by two.
        num += c[j]*(avail+alt)
    # Odd projection on the other polynomial halves the mass.
    # This is 4 * 1024 / 2 = 2048. Parity of the rest total is in avail.
    lost=up(lost+F(2048*num,d**1024),2**80)
    print("removed short mass below",float(lost))
    return lost

def moment(w):
    r=68
    m=up(sum(F(t*(1 if i==0 else 2),65536)*(w[i]*65536/t)**r
             for i,t in enumerate(weights)),2**80)
    # Correcting the parity of each polynomial subtracts a 512th power.
    whole=up(m**1024,2**96)
    print("unconditioned moment upper",float(whole))
    return r,whole

def threshold():
    w,beyond,total=gaussian_int()
    lost=tail(w,beyond,total)
    r,m=moment(w)
    for i in range(74000,86000):
        if (F(i,10**6)-lost)**r > F(7,100)**(r-1)*m:
            print("sufficient discrete Gaussian mass",i,"millionths")
            return i

if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    threshold()
