"""A log-shape test under the simultaneous energy and reciprocal gates.
All quantitative assertions from T2-JOINT use rational interval comparisons.
"""
from fractions import Fraction as F
from math import factorial as fac,isqrt
from functools import lru_cache
import gaussian_pair as gp
from gaussian_pair import S,ZERO,ONE,interval,add,sub,mul,div,inv,pad
import log_shape as ls
from shift_common import d,E,expc,up,ceilfrac,constant_checks,pi

if not __debug__:raise RuntimeError("enable assertions")

N=20
center=F(55,100)
energy=F('512.1')
recip=F('239.36')


def root(x,k=1):
    assert k>=1 and x>0
    n=x.numerator<<(80*(2**k))
    m=(n-1)//x.denominator
    for _ in range(k):m=isqrt(m)
    return F(m+1,1<<80)


def partner(x):
    # Uses beta<=.1, 1<=rate<=1.05.
    w=F('1.05')
    a=F('.1')
    c=F('.6')
    return F('1.004')+min(a/x*root(w+1/x,5),c*F('3.63')*root(a/x,2)
                  *root(w+1/(4*x),5)-F('1.506')+F('.74')*x)


def check_partner():
    assert F('1.004')**32>F('1.05')
    # gamma(1/4) through degree 96 on [0,16] plus outer exponential tail.
    assert 8*sum(F((-16)**j,fac(j)*(4*j+1)) for j in range(97))+E(-16)<F('3.63')
    y=F('.4')
    assert (F('1.906')/F('2.4'))**4<y
    assert F('.48')*root(y,2)*y-y*y/2<F('.074')
    left=F(1,2**17)
    assert F('1.05')*left+F('.25')<F('.251')
    assert F('.6')*F('3.63')*root(F('.1'),2)*root(F('.251'),5)<F('1.18')
    assert F('.74')*left+F('1.004')<F('1.506')
    assert F('1.18')**800*left**7*expc(-64)<1
    right=F('.3')
    assert (F('1.004')+root(F('1.05')+1/right,5)/3)*E(-F('.37'))<1
    # True positive integral decreases in x. Compare the two endpoints.
    while left<right:
        t=min(right,left+F(ceilfrac(left*2**42/64),2**42))
        assert partner(left)**100*t**29*expc(-8-29*t)<1
        left=t
    assert E(5)>2**7 and expc(F('.631')*d+F('.05')*energy+F('.10')*recip)*2**3<2**360*F(1,10**14)


def marker(rate,beta):
    # Absolute cost of the signed Laplace mixture with a power 1/32.
    a=F(rate)
    t=F(beta)
    assert 1<=a<=F('1.05') and F('.07')<=t<=F('.1')
    # Split at 4. Check log((a+4)/a) <= 1.61
    assert (a+4)*E(-F('1.61'))<a
    return (root(a,5)/a+t*root(a+4,5)*F('1.61')
        +F('.60')*root(t,2)*root(1+a/4,5)*F(32,23)*root(F(1,4**23),5))


def outside():
    # Remove the exceptional log-shape tail without a reciprocal tilt.
    t=16*(F('.90')-ls.gamma)-F(1,10**8)
    m=ls.transferred(F(1))
    b=min(ls.price(p,m) for p in ls.polys(t))+ls.tiny(F(1))
    assert b>=0
    return up(b)


def expo(x):
    return gp.expc((x,ZERO))[0]


def plus(A):
    u=ZERO
    for v in A:u=add(u,v)
    return u


def product(a,b):
    return [plus(mul(a[i],b[j-i]) for i in range(j+1)) for j in range(N+1)]


def powers(z):
    v=[ONE]
    for j in range(1,N+1):v.append(div(mul(v[-1],z),j))
    return v


def exponent(rate,beta):
    return energy*(rate-1)+recip*beta


def line(t,rate,beta,c):
    # Coefficient in powers of s, where the raw observable is scaled by 1/16.
    r=expo(interval(t))
    a=interval(2*t+exponent(rate,beta)/d)
    a=sub(a,add(mul(interval(rate),r),mul(interval(beta),inv(r))))
    w=expo(a)
    z=div(mul(interval(c),r),16)
    p=powers(z)
    # For each x=r*v, v uniform in [0,1], integrate v^(l-s/16).
    q=[ZERO]*(N+1)
    for l in range(N+1):
        u=div(p[l],1+l)
        for j in range(l,N+1):
            q[j]=add(q[j],u)
            u=div(u,16*(1+l))
    h=powers(interval(-(t+c+center)/16))
    return [mul(w,a) for a in product(q,h)]

def grids():
    # Grid expense incl. trapezoid alias, both tails, and analytic log cut.
    assert 2*F(1000)*E(-2*pi*16)/(1-E(-2*pi*16)) < F(1,10**39)
    assert F(1,2)<1-F(1,2)+F(1,24)-F(1,720)
    assert F('0.07')*2980/2>100 and 2980*E(-8)<1 and 400*E(-6)<1
    # Tail at low end: 8 exp(1.75t - .035 e^(-t)).
    assert 8*E(-100)*(1+1/((1-E(-F(7,64)))*16))<F(1,10**40)
    # High end: 8 exp(2.25t-.75e^t) <= 8 exp(-.7 e^t)
    assert 400*F('.05')>F('2.25')*6 and 16*E(-280)<F(1,10**40)
    # Strip integral. Split at t=0. Use r^1.25 <= r^2 above 1.
    assert 8*(F(4,7)+2*4**3)<1100
    assert 2*F(1100)*E(-2*pi*16)/(1-E(-2*pi*16)) + F(2,10**40)<F(1,10**38)
    assert E(F('.05')*energy/d+F('.1')*recip/d)<F('1.22')
    assert F(1,4)*F('1.55')<F('.4')
    assert F(17,16)**8 * F(256,255)**132 * 2**1 < 8
    assert E(F('.4'))*F('1.22')<2


@lru_cache(None)
def discrete(rate,beta,c):
    assert 0<=c<=1 and 1<=rate<=F('1.05') and F('.07')<=beta<=F('.1')
    h=16
    V=[ZERO]*(N+1)
    for i in range(-8*h,6*h):
        z=line(F(i,h),rate,beta,c)
        V=[add(a,b) for a,b in zip(V,z,strict=True)]
    # Per-coefficient padding for the strip quadrature and replacing the log.
    delta=F(30,2**72)+F(6,2**54)
    V=[pad(div(v,h),ceilfrac(S*((delta if j else 0)+F(1,10**38))/4**j))
       for j,v in enumerate(V)]
    assert V[0][0]>0
    for _ in range(8):V=product(V,V)
    # Transfer the truncated moments to the lattice.
    H=marker(rate,beta)
    err=up(expc(exponent(rate,beta))*H**d*F(1,2**355))
    out=[]
    for j,(a,b) in enumerate(V):
        eps=err*3700**j
        out.append((ls.lo(F(a*fac(j),S)-eps),ls.hi(F(b*fac(j),S)+eps)))
    # Choose possible contacts using the grid without the Poisson allowance.
    design=[ls.lo(F((a+b)*fac(j),2*S)) for j,(a,b) in enumerate(V)]
    print("parameters",str(rate),str(beta),str(c),"marker x1000",ceilfrac(1000*H),
          "mass x1e9",ceilfrac(10**9*out[0][1]),flush=True)
    return tuple(out),tuple(design)


@lru_cache(None)
def inverse(seq,m):
    n=m+1
    h=[list(seq[j:j+n])+[int(i==j) for i in range(n)] for j in range(n)]
    for j in range(n):
        if h[j][j]<=0:return None
        h[j]=[y/h[j][j] for y in h[j]]
        for i in range(n):
            if i!=j:h[i]=[x-h[i][j]*y for x,y in zip(h[i],h[j],strict=True)]
    return [r[n:] for r in h]


def choose(t,seq,m):
    H=inverse(seq,m)
    if H is None:return []
    v=[int(2**150*sum(c*t**j for j,c in enumerate(row))) for row in H]
    unit=1<<18
    def positive(a):
        z=0
        for j,k in enumerate(v[::-1]):z=z*a+(k<<(18*j))
        return z>=0
    out=[]
    for r in range(-28*unit,32*unit,unit//8):
        if positive(r)==positive(r+unit//8):continue
        l=r
        u=r+unit//8
        while u-l>1:
            h=(l+u)//2
            if positive(h)==positive(l):l=h
            else:u=h
        y=F(l,unit)
        if y!=t and y not in out:out.append(y)
    return out


def upper(mom,seed,t):
    y,k=min((ls.price(ls.discrete_upper(t,choose(t,seed,r)),mom),r)
            for r in range(4,N//2+1))
    assert y>=0
    return y,k


def price(a,b,c,x,floor):
    t=F((16*(ls.loglo(1/x)-center)*10**8)//1-1,10**8)
    assert t>0
    u,r=upper(*discrete(a,b,c),t)
    return ceilfrac(10**10*(u+floor+F(1,10**14))),r


def main():
    ls.constants()
    grids()
    check_partner()
    floor=outside()
    print("outside x1e10",ceilfrac(floor*10**10))
    for c in [1,0,F(1,2)]:
        for a,b in [(1,'.07'),('1.025','.08'),('1.04','.08'),('1.05','.10')]:
            a,b=F(a),F(b)
            table=[price(a,b,c,F(k,100),floor) for k in [40,41,42,43,44,45,46,47,48,49,50]]
            print("x=40..50/100. ceilings x1e10, contact search degree half",*table,flush=True)
            for target,degree,rate,k,charge,contacts in [
                (1,1,F('1.04'),46,892249,9),
                (0,1,F(1),41,302547,10),
                (1,2,F(1),44,269020,10)]:
                if c==F(target,degree) and a==rate:
                    assert b==F('.08' if a>1 else '.07')
                    assert table[k-40]==(charge,contacts)
                    print('joint transfer c a beta k cost contacts',c,a,b,k,charge,contacts,flush=True)
    print("Simultaneous real gates and one shape event, no fifth-test estimate.")


if __name__=="__main__":main()
