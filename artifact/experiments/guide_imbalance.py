"""A nonnegative statistic of the energy difference on the odd pair.
Computes outward CDF bounds for omega*(1-cos((T_f-T_g)/80)).
"""
from fractions import Fraction as F
from functools import lru_cache
from math import comb,ceil,factorial
from time import perf_counter
from pathlib import Path
import sys
import discrete_pair as d
import guide_cdf as gc
from discrete_pair import (t,a,s,n,sqrt_up,exlo,exhi,pl,pu,alpha,zl,
  up,integral1,add,sub,times,scale,plus,mul,expc,interval,PI,S,
  ONE,ZERO,CZ,recip,inv,major,band,g)

if not __debug__:raise RuntimeError("enable assertions")
eta=F(1,80)
target=Path(__file__).with_name("guide_imbalance.txt")
WIDTHS=[F(i,100) for i in (0,20,40,60,85,110,130,155,180,200,240,280,320,360,400,440,480,510,530,540)]
HEIGHTS=[F(i,1000) for i in (0,25,50,75,100,125,150,175,200,225,250,275,300,350,400,450,500,600,750,900,1100,1300,1500)]


def basic():
    d.basic()
    c=1/(2*a)
    b=sqrt_up(2/(1-a*t))/(4*a)
    e=1/(8*a*a*(1-a*t))
    C4=F(168,100)**4*pu/(32*a**5)*(5/(5+4*a*t))**4
    # Additional errors in the short interval and outside.
    f=eta/(2*a*a*(1-a*t))
    h=eta/(a*(1-a*t))
    for floor,q,r,u in [(F(88,100),F(88,100),6,F(3,5)),
                        (F(75,100),F(42,100),14,F(9,10))]:
        assert (1-c*u)**2*(1-q*q) > (b*q*u)**2
        assert 2*e>1/F(r**2)
        assert q*(1-c*u)+b*sqrt_up(1-q*q)*u+e*u*u+u*f<floor*exlo(-u/r)
        for y in (u,F(2)):
            assert 1-c*y+e*y*y+h<floor*exlo(-y/r)
        for y in (2,r):
            l=floor*exlo(F(-y,r))-h
            assert l>0 and C4<(zl*l)**4*y**3
    print("PASS unequal-frequency spherical bounds",flush=True)


# Upper moments for the common scale V=max(V+,V-).
@lru_cache(None)
def envelope(U,W,pale):
    zz=t*t+W*W
    pp=a*a+(U+eta)**2
    D=sqrt_up(max(zz/t**2,pp/a**2),1000)
    Vp=2*pp/a
    L=sqrt_up(zz*pp)
    r=sqrt_up(2+F(5,2)*D,10)
    R=r**4
    assert R>2*L and 2*r*r>=9
    ratio=1+2*eta/a
    Vmin=2*(R-L)**2/(t*R+a*zz)
    direct=1+F(336,100)/F(1772,1000)*(sqrt_up(2*r*r/pl+F(1,2))-F(707,1000))+F(6,10)/r
    def more(b):
        return ratio*4*D*D*(F(6,10)/r+b/r*(2+F(5,2)*D)/(1-L/R))
    first=ratio*integral1(W,r)+more(F('1.70'))/Vmin
    mass=F(75 if pale else 88,100)*zl
    base=ceil(max(Vp,14 if pale else 6,(first+2*ratio/a)/mass))
    C=3*(pp/a+R/t)
    def weighted(num):
        delta=F(num,n)
        q=ratio*4*D*D*direct
        if not num:return q+more(F('1.70'))
        h=C/base
        assert h>1 and n%num==0
        low,high=1000,3000
        assert F(high,1000)**(n//num)>=h
        while low+1<high:
            mid=(high+low)//2
            if F(mid,1000)**(n//num)>=h:high=mid
            else:low=mid
        return F(high,1000)*(q+more(F(6,10)/(F(1,4)-delta)))
    return up(base+first/mass,10**6),{j:up(weighted(j)/mass,10**6) for j in (0,8,16)}


# Identical algebra to Lemma 25, with the modified envelope.
@lru_cache(None)
def theta(U,W,pale):
    m,dispersions=envelope(U,W,pale)
    unit=2**80
    def series(x,v):
        start=int(up(x,unit)*unit)
        step=int(up(v,unit)*unit)
        total=0
        for k in range(1,n+1):
            top=comb(n,k)*(n+3*k)*(start+step*k)**k
            total+=-((-top)//(n*unit**(k-1)))
        return F(total,unit)
    raw=series(alpha*m*m,alpha*dispersions[0]/n)
    for j,part in ((16,F(1,2)),(8,F(1,3))):
        delta=F(j,n)
        mean=m+delta*dispersions[0]/m
        var=2*delta*dispersions[0]+dispersions[j]
        h=alpha/(1-part)**2
        cost=(j*m/(F(27,10)*648*F(24,25)*part))**j
        raw=min(raw,cost*(1+series(h*mean*mean,h*var/n)))
    return up(raw,unit)

# -d chi(p,z)/dz, times p, uses the differentiated series.
def make_derivative():
    out=[]
    for i,(r,u) in zip(range(48,1,-1),g.COEFF,strict=True):
        out.append((sub(scale1(i,r),u),scale1(i,u)))
    return out


def scale1(i,z):return i*z[0],i*z[1]


co=make_derivative()
err=interval(F(2*(49*(2*49+12)+1)*14**48,factorial(49)*factorial(47)))[1]


def axis(p):
    def pick(u):
        a=(p[0],add(p[1],interval(u)))
        return a,g.clog(a),recip(a)
    return pick(-eta),pick(eta)


def primitive(P,Z):
    p,l,r=P
    z,b=Z
    w=times(p,z)
    L=plus(l,b)
    assert major(w)<14*S and major(L)<10*S
    f=CZ
    for x,y in co:
        h=times(w,f)
        f=sub(add(h[0],x),mul(L[0],y)),sub(h[1],mul(L[1],y))
    v=times(f,w)
    return times(r,(g.pad(sub(ONE,v[0]),err),g.pad(sub(ZERO,v[1]),err)))


def central(P,Z):
    lo,hi=[primitive(j,Z) for j in P]
    return scale((sub(lo[1],hi[1]),sub(hi[0],lo[0])),interval(1/(2*eta)))


def calculate(nw):
    assert nw in (41,57)
    now=perf_counter()
    aa=[d.axis(i,d.LA,d.I,s,d.A,True) for i in range(d.I)]
    bb={j:d.axis(j,d.LB,d.J,t,d.B,False) for j in range(1-nw,nw)}
    z=d.transform(aa[0][0],bb[0][0])[0]
    assert z[0]>zl*S and z[1]<S
    iz=inv(z)
    pre=expc((interval(s*gc.high+t*d.B),ZERO))[0]
    for _ in range(8):z=mul(z,z)
    pre=mul(pre,z)
    co=gc.coeffs()[nw]
    vals=[]
    group={}
    assert len(co)==len(bb)
    for i,(p,l,r,u) in enumerate(aa):
        P=axis(p[0])
        U=band(u,WIDTHS)
        ph=expc((ZERO,mul(PI,interval((-F(2*i,d.LA)/d.v)%2))))
        lm=times(ph,l)
        um=times(ph,plus(l,r))
        tot=CZ
        for j,(b,_,_,w) in bb.items():
            W=band(w,HEIGHTS)
            y=co[j]
            x=scale(central(P,b),iz)
            x0=scale(d.transform(p,b),iz)
            if not i and not j:
                assert x[0][1]<S and x[1][0]<=0<=x[1][1]
                assert x[0][0]*1000>999*S
            v=major(x)
            pale=100*v<=42*S
            H=max(interval(F(75 if pale else 88,100))[1],v)
            for _ in range(8):
                H=-((-H*H)//S)
                x=times(x,x)
                x0=times(x0,x0)
            k=(U,W,pale)
            group[k]=group.get(k,0)+(1 if i==0 else 2)*(-((-max(major(times(um,y)),
                major(times(lm,y)))*H)//S))
            tot=plus(tot,times(y,(sub(x0[0],x[0]),sub(x0[1],x[1]))))
        v=scale(tot,mul(interval(1 if i==0 else 2),pre))
        vals.append((times(lm,v),times(um,v)))
        if i%120==0:print('row',i,'seconds',round(perf_counter()-now,2),flush=True)
    cost=F(pre[1],S*S)*sum(y*theta(*k) for k,y in group.items())
    print("imbalanced dual groups and upper x1e12",len(group),g.interval(cost*10**12)[1]//S+1,flush=True)
    prices=[]
    D=10**10
    for h in gc.grid:
        e=expc((interval(s*(h-gc.high)),ZERO))[0]
        q=expc((ZERO,mul(PI,interval((2*(h-gc.high)/d.LA)%2))))
        l=H=ZERO
        m=(e,ZERO)
        for f,u in vals:
            l=add(l,times(f,m)[0])
            H=add(H,times(u,m)[0])
            m=times(m,q)
        v=F(e[1],S)
        ll=max(F(0),F(l[0],S)-(cost+gc.limits[nw]*F('.000001292'))*v-2*gc.alias())
        u0=F(H[1],S)+(cost+gc.limits[nw]*F('.000000646'))*v
        l0=ll*(1-F(1,2**300))
        u1=u0*(1+F(1,2**300))+F('.0001')
        assert 0<=l0<=u1
        prices.append([int(l0*D),-int((-u1*D)//1)])
    print("weighted difference CDF x1e10",prices[::6],prices[-1],flush=True)
    return prices


def main():
    basic()
    if '--basic' in sys.argv:return
    nw=57
    result=calculate(nw)
    out=' '.join(map(str,[nw]+[e for row in result for e in row]))+'\n'
    if '--emit' in sys.argv:target.write_text(out,encoding='ascii',newline='\n')
    else:assert target.read_text()==out
    print("PASS weighted energy difference only.")


if __name__=='__main__':main()
