"""Signed table vs sampled density on the short ball.
The integer arithmetic below needs the discrete spectral argument separately.
"""
from fractions import Fraction as F
from math import isqrt
from gaussian_pair import PI,S,ZERO,interval,expc
from discrete_tail import gaussian_int,v,up,cut
from proposal_mass import weights

scale=1<<52

def bounds():
    hi=gaussian_int()[0]
    z=isqrt(int(S**3//(2*v*PI[1])))
    lo=[F(z*expc((interval(-j*j/(2*v)),ZERO))[0][0],S*S) for j in range(18)]
    table=[F(x,65536) for x in weights]
    pair=[list(zip(lo,hi)),list(zip(table,table)),
          [(x*x/b,x*x/a) for x,a,b in zip(table,lo,hi)]]
    return pair

def integral(pairs,exc):
    # parity of sum of squares equals parity of coefficient sum.
    c=[]
    for i,(a,b) in enumerate(pairs):
        x=int(a*scale)
        assert 0<x<=scale*a<=scale*b<=x*(1+F(1,2**32))
        c.append(0 if exc and i==16 else x*(1 if i==0 else 2))
    poly=[c[0]**512]
    for j in range(1,cut):
        y=sum((513*k*k-j)*c[k]*poly[j-k*k] for k in range(1,min(17,isqrt(j))+1))
        q,r=divmod(y,j*c[0])
        assert not r and q>=0
        poly.append(q)
    accum=num=0
    for j in range(1,cut,2):
        accum+=poly[j]
        num+=accum*poly[cut-j]
    val=F(4*num,scale**1024)
    den=1<<72
    err=F(1,4*10**6)
    assert (1+F(1,2**32))**1024 < 1+err
    return F(int(val*den),den),up(val*(1+err),den)

def splits():
    a=bounds()
    base=[integral(row,True) for row in a]
    allm=[integral(row,False) for row in a]
    rest=[(x-b,y-a) for (x,y),(a,b) in zip(allm,base)]
    assert all(0<x<=y for p in (base,rest) for x,y in p)
    return base,rest

def sqrt_upper(x):
    return F(1+isqrt(int(x*2**128)),2**64)

def excess(parts,c,positive=True):
    # D-mass, first and second moment of the likelihood T/D
    total=F(0)
    for ((a,b),(x,y),(_,z)) in parts:
        signed=y-c*a if positive else c*b-x
        absolute=sqrt_upper(b*(z-2*c*x+c*c*b))
        total+=up((signed+absolute)/2,2**60)
    return total

def run():
    parts=splits()
    for p in parts:
        print("moment enclosures",p,flush=True)
    c=F("1.03")
    loss=excess(parts,c)
    assert loss < F(".006205")
    # Use the verified upper limits on the zero and nonzero frequencies
    # in discrete_pair.py. No acceptance lower bound is used.
    assert c*F(".110602646")+F(".006205") < F(".12013")
    print("PASS table excess < .006205. With the spectral bound, S,O below .12013.")


if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    run()
