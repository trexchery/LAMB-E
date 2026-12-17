"""Uniform fibre size in the accepted public-key law.
All gaps are integer inequalities. No sampling, solver or conjectured independence.
"""
from math import isqrt
from fractions import Fraction as F
from gaussian_pair import interval,mul,expc,S,PI,ZERO
from proposal_mass import weights

R=1<<28
Q=12289
C=16822
H=72107278641426

def roots():
    points=[]
    for j in range(1024):
        if j%256==0:
            points.append([(R,0),(0,R),(-R,0),(0,-R)][j//256])
            continue
        xy=expc((ZERO,mul(PI,interval(F(j,512)))))
        pair=[]
        for a,b in xy:
            x=a*R//S
            assert x*S<=a*R<=b*R<=(x+1)*S
            pair.append(x)
        points.append(tuple(pair))
    return points

def fourth(d,F):
    # ||F||_4^4 = ||F^2||_2^2. Encode the signs by exponents modulo 2d.
    u={}
    for i,e in enumerate(F):
        for j in range(i,len(F)):
            h=e+F[j]
            c=1 if i==j else 2
            if (h//d)%2:
                c=-c
            u[h%d]=u.get(h%d,0)+c
    return sum(x*x for x in u.values())

def screen():
    z=roots()
    tests=[0,0,0,0,0]
    def gap(d,F):
        vals=[]
        for j in range(1,d,2):
            xy=[z[(512//d*j*k)%1024] for k in F]
            a=sum(x for x,y in xy)
            b=sum(y for x,y in xy)
            vals.append(isqrt(a*a+b*b)-2*len(F))
        # Complex conjugation accounts for the other d/2 roots.
        return sum(vals)*(1024//d)
    least={j:(512*R*8,None) for j in (2,3,4)}
    def check(d,F):
        k=len(F)
        tests[k]+=1
        if k==4 and fourth(d,F)<=34:
            tests[0]+=1
            return
        v=gap(d,F)
        if v<least[k][0]:
            least[k]=(v,(d,F))
    for d in (2,4,8,16,32,64,128,256,512):
        check(d,[0,1])
        # One representative at each parity, both positive. The other
        # possible even index may also have a minus sign; encode it by +d.
        for e in range(2,2*d,2):
            if e==d: continue
            check(d,[0,1,e])
            for o in range(3,2*d,2):
                if o!=d+1: check(d,[0,1,e,o])
    print("cases",tests,"minimum lower bounds from direct comparisons",least)
    assert 34*137**2<4**3*100**2
    for k,u in [(2,127),(3,137),(4,137)]:
        assert 100*least[k][0] > u*512*R
    print("PASS norm gap at 1.27 for pairs and 1.37 for triples and quadruples")

def run():
    screen()
    assert C*H*100**2 < 137**2*(Q**2<<32)
    assert 3*(100*C)**2 < 4*(127*Q)**2
    # coefficient mass and harmonic--arithmetic inequality
    assert (Q**2<<32)>8995*H
    assert all(x*10000**(i*i)<=6450*9705**(i*i) for i,x in enumerate(weights))
    w=6450**1024*9705**8996
    d=10000**8996
    assert w < (d<<12571) and 16384-397-12571 == 3416
    print("PASS product bound for at most 2^384 ratios, below 2^-3416")
    print("PASS unit, determinant and mass estimates")

if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    run()
