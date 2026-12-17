"""Fast outward scores for the bounded-time mixture, 34 hinges on every
energy secant. The transcendental operations are integer comparisons.
"""
from fractions import Fraction as F
from functools import lru_cache
from shift_atom import slopes,test,c
from shift_common import ceilfrac,E,v
from shift_cap import cuts
import radial_table as rt
from math import isqrt
import sys

if not __debug__:raise RuntimeError("enable assertions")
B=10**12
D=10**20
Q=1024


def atanh(a,b):
    # Lower bound on 2 atanh(a/b) in D units, deficit <4.
    assert 0<=2048*a<=b
    y=a*a
    z=b*b
    x=2*a*D
    return x//b+(x*y)//(3*b*z)+(x*y*y)//(5*b*z*z)


def constants():
    assert D<2048**7
    w=[0]
    for j in range(Q,2*Q):
        w.append(w[-1]+atanh(1,2*j+1))
    return w


table=constants()


def loglo(x,y):
    assert x>0 and y>0 and type(x) is int and type(y) is int
    n=x.bit_length()-y.bit_length()
    if n>=0:y<<=n
    else:x<<=-n
    if x<y:n-=1;x*=2
    a=x*Q
    j=a//y
    assert Q<=j<2*Q
    r=atanh(a-y*j,a+y*j)
    return ((table[j-Q]+r+n*table[-1]+min(0,n)*4*Q)*B)//D


def loghi(x,y):return -loglo(y,x)


def check():
    test()
    assert c==F(4226,10000)
    assert F('.594')>F('.578')
    assert loghi(3,2)<406*B//1000
    gamma=sum(F(1,j) for j in range(1,1025))-F(10*loglo(2,1),B)
    assert gamma<F('.578')
    for a in [1,2,3,5,91,185,1000,B+1,D-1,1<<300]:
        for b in [1,2,5,8,10**13]:
            assert loghi(a,b)-loglo(a,b)<=2


@lru_cache(1)
def knots():
    t=cuts(F(1,4))
    assert len(t)==34
    return tuple((ceilfrac(b*B),loghi(r.numerator,r.denominator)) for b,r in t)


@lru_cache(1)
def coefficients():
    return tuple(ceilfrac(w*10**7) for _,w in slopes())


def divup(x,y):return -((-x)//y)


def prices(p,q):
    # p,q are lower variances times B and may be arbitrary fractions.
    # The atom uses the value c=4226/10000.
    assert p>0 and q>0
    a,b=p.numerator,p.denominator
    x,y=q.numerator,q.denominator
    u,z=4226*x*b,10000*y*a
    h=min(B,divup(u*loghi(u+z,u),z))
    r=loghi(u+z,z)+578*B//1000+divup(5774*h,4226)
    A=coefficients()
    ans=[]
    for w,_ in knots():
        val=A[0]*r
        for i in range(1,9):
            t=loghi(3*i*a+16*w*b,3*i*a)
            m=max(0,80000*w*y-i*x*4226)
            t+=divup(5774*h*m,10000*4226*8*w*y)
            val+=A[i]*min(t,r)
        # numerator times 1e7 is in B units.
        den=B*10**7*x
        ans.append(loghi(den+w*y*val,den))
    return ans


def panel(row,raw):
    l,u,phi,*_=row
    p=F(B*l*phi,rt.P*rt.X)
    out=[]
    for j in raw:
        m=int(max(j[:,0]))
        k=int(max(j[:,1]))
        assert min(m,k)>0
        L=loghi(m,rt.DEN)
        out.extend(L+h for h in prices(p,4*B*v*m/k))
    return out


def values(i):
    trial,rows,raw=rt.load(rt.table(i))
    rt.verify(trial,rows)
    M=[panel(r,j) for r,j in zip(rows,raw,strict=True)]
    print('profile',i,'panels',len(M),'terms',len(M[0]),'price extrema x1e12',
          min(map(min,M)),max(map(max,M)),flush=True)
    return rows,M


if __name__=='__main__':
    check()
    for i in map(int,sys.argv[1:] or ['0']):values(i)
    print("PASS period and mass ceilings given the complete radial tables. No tail claim.")
