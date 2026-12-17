"""Discrete spectral box, LAMB-E, n=512. Integer and rational certificates.

Use from the DKG root: python experiments/discrete_pair.py .
The mathematical proof is in the discrete spectral appendix. Floats appear
only in diagnostics. No numerical integration or empirical rate is used.
"""
from fractions import Fraction as F
from functools import lru_cache
from math import ceil, comb, factorial, isqrt
import gaussian_pair as g
from gaussian_pair import interval, add, sub, mul, times, plus, scale, div, inv, recip
from gaussian_pair import ZERO, ONE, CZ, C1, S, PI, expc
from discrete_tail import gaussian_int, moment, tail, v, up

s,t=F(7,100),F(16,100)
a=1+s
A,B=F(16824,2)/v,F(72107278641426*512**2,2*12289**2*2**32)*v
LA,LB=576,256
I,J=496,89
pl,pu=F(31415,10000),F(31416,10000)
zl=F(753,1000)
alpha=F(235,10**7)
n=256

def sqrt_up(q,d=10**6):
    r=isqrt(int(q*d*d//1))
    return F(r+(r*r < q*d*d),d)

def exlo(x):
    return F(expc((interval(x),ZERO))[0][0],S)

def exhi(x):
    return F(expc((interval(x),ZERO))[0][1],S)

def basic():
    assert pl*S < PI[0] and PI[1] < pu*S
    assert A<LA and B<LB and 4*pl**2*v>648 and F(1,16)/(pl*v)**2<alpha
    assert (2*pu*(I-1)/LA)**2+a*a < 31
    assert (2*pu*(J-1)/LB)**2+t*t < 5
    # E_0=g'^2+(1+1/(4x^2))g^2, E_1=g^2+g'^2/(1-3/(4x^2))
    # for g=sqrt(x)*J_nu(x) at x=2. Alternating Taylor sums.
    def series(nu,k):
        return sum(F((-1)**i,factorial(i)*factorial(i+nu)) for i in range(k+1))
    j0,J0,j1,J1=F(2238,10000),F(2240,10000),F(5767,10000),F(5768,10000)
    assert j0 < series(0,9) < series(0,10) < J0
    assert j1 < series(1,9) < series(1,10) < J1
    assert J1>j1>J0/4 and j0>J1/4
    assert 2*(J1-j0/4)**2+F(17,8)*J0**2 < F(66,100)
    assert 2*J1**2+F(32,13)*(J0-j1/4)**2 < F(84,100)**2
    assert F(84,100)**2<2*F(6,10)**2
    assert 2*(1-F(8,16)+F(32,384))**2<F(84,100)**2
    assert 4*F(66,100)*(1+F(1,18)) < F(17,10)**2
    # |Omega| envelope for y >= 2, using Gamma(5/4) <= pi^(1/4)/sqrt(2)
    big=F(168,100)**4*pu/(32*a**5)*(5/(5+4*a*t))**4
    c=1/(2*a)
    d=sqrt_up(2/(1-a*t))/(4*a)
    e=1/(8*a*a*(1-a*t))
    for floor,q,pivot,u in [(F(88,100),F(88,100),6,F(3,5)),
                            (F(75,100),F(42,100),14,F(9,10))]:
        # increasing in q until the chosen cutoff; convex in y after subtraction
        assert (1-c*u)**2*(1-q*q) > (d*q*u)**2
        assert 2*e > 1/F(pivot**2)
        assert q*(1-c*u)+d*sqrt_up(1-q*q)*u+e*u*u < floor*exlo(-u/pivot)
        for y in (u,F(2)):
            assert 1-c*y+e*y*y < floor*exlo(-y/pivot)
        for y in (2,pivot):
            assert big < (floor*zl*exlo(F(-y,pivot)))**4*y**3
    # one-dimensional theta and centered estimates
    # (1+2r/(1-r^3))^4-1 <= 9r for r<=exp(-5), and theta(pi)^4<2
    r=exhi(-5)
    assert sum(comb(4,i)*2**i*r**(i-1)/(1-r**3)**i for i in range(1,5))<9
    r=exhi(-pl)
    assert (1+2*r/(1-r**3))**4<2
    assert exlo(1)>F(27,10)
    print("PASS Bessel, central majorant and shifted theta constants")

@lru_cache(None)
def integral1(W,R4):
    # R=R4^4. First moment of the part over [0,R].
    H=t+W*W/t
    def f(x):
        return up(1/(a+x/H),10**12)
    low=sum(f(F(i,128)) for i in range(128))/64
    # bound |F| by .6 x^(-3/4) for x>=1; set x=u^4
    hi=sum(f(F(i,40)**4) for i in range(40,int(R4*40)))*F(12,100)
    assert R4*40==int(R4*40)
    return low+hi

def envelope(U,W,pale):
    # U,W upper bounds on |u|, |w|
    zz=t*t+W*W
    pp=a*a+U*U
    D=sqrt_up(max(zz/t**2,pp/a**2),1000)
    Vp=2*pp/a
    L=sqrt_up(zz*pp)
    r=sqrt_up(2+F(5,2)*D,10)
    R=r**4
    assert R>2*L and 2*r*r>=9
    # The J0 endpoint, then the integrated derivative after one integration by parts
    out=4*D*D*(F(6,10)/r+F(17,10)/r*(2+F(5,2)*D)/(1-L/R))
    Vmin=2*(R-L)**2/(t*R+a*zz)
    # Total variation of J0 by its extrema: zeros separated by at least pi.
    direct=1+F(336,100)/F(1772,1000)*(sqrt_up(2*r*r/pl+F(1,2))-F(707,1000))+F(6,10)/r
    assert F(1772,1000)**2 < pl and F(707,1000)**2<F(1,2)
    r1=integral1(W,r)+out/Vmin
    r2=4*D*D*direct+out
    floor=F(75 if pale else 88,100)
    mass=floor*zl
    base=ceil(max(Vp,14 if pale else 6,(r1+2/a)/mass))
    # Scales from l <= R are at most C. Above R use C*l/R.
    C=3*(pp/a+R/t)
    def weighted(num):
        delta=F(num,n)
        if not num:
            return r2
        # round (C/base)^delta up to a multiple of 1/1000.
        h=C/base
        assert h>1 and n%num==0
        low,high=1000,3000
        assert F(high,1000)**(n//num)>=h
        while low+1<high:
            mid=(high+low)//2
            if F(mid,1000)**(n//num)>=h: high=mid
            else: low=mid
        out_d=4*D*D*(F(6,10)/r+F(6,10)/(F(1,4)-delta)/r*(2+F(5,2)*D)/(1-L/R))
        return F(high,1000)*(4*D*D*direct+out_d)
    m=up(base+r1/mass,10**6)
    return m,{j: up(weighted(j)/mass,10**6) for j in (0,8,16)}

def theta_bound(U,W,pale):
    # Dual cosets for a single invertibility test, including t=0.
    m,vars=envelope(U,W,pale)
    assert F(24,25)**n * (2*12289) < 1
    unit=2**80
    def series(x,v):
        start=int(up(x,unit)*unit)
        step=int(up(v,unit)*unit)
        # upward per term; base rounded upwards before taking powers
        total=0
        for k in range(1,n+1):
            top=comb(n,k)*(n+3*k)*(start+step*k)**k
            total+=-((-top)//(n*unit**(k-1)))
        return F(total,unit)
    raw=series(alpha*m*m,alpha*vars[0]/n)
    shifted=1+raw
    for j,part in ((16,F(1,2)),(8,F(1,3))):
        delta=F(j,n)
        mean=m+delta*vars[0]/m
        var=2*delta*vars[0]+vars[j]
        scale=alpha/(1-part)**2
        cost=(j*m/(F(27,10)*648*F(24,25)*part))**j
        if cost>=shifted:
            continue
        new=cost*(1+series(scale*mean*mean,scale*var/n))
        shifted=min(new,shifted)
    ordinary=min(raw,shifted)
    return up(ordinary,unit),up(shifted,unit)

def transform(a_axis,b_axis):
    # Same expansion as Appendix N, larger rectangle, explicit |z| <= 14 tail.
    av,al,ai=a_axis
    bv,bl=b_axis
    z=times(av,bv)
    logz=plus(al,bl)
    assert sum(max(map(abs,i))**2 for i in z) < (14*S)**2
    assert sum(max(map(abs,i))**2 for i in logz) < (10*S)**2
    f=CZ
    for r,u in g.COEFF:
        zz=times(z,f)
        f=sub(add(zz[0],r),mul(logz[0],u)),sub(zz[1],mul(logz[1],u))
    j=times(f,times(z,z))
    out=g.pad(add(sub(ONE,z[0]),j[0]),ERR),g.pad(sub(j[1],z[1]),ERR)
    return times(out,ai)

ERR=interval(F(2*(2*49+12)*14**49,factorial(49)*factorial(47)))[1]

def axis(i,L,k,tilt,target,first):
    u=mul(PI,interval(F(2*i,L)))
    z=interval(tilt+(1 if first else 0)),u
    if first:
        v=recip(z)
        axis_data=z,g.clog(z),times(v,v)
    else:
        axis_data=z,g.clog(z)
    phase=expc((ZERO,mul(PI,interval((2*i*target/L)%2))))
    lam=interval(tilt*L/k)
    w=interval(F(k-abs(i),k))
    p,q=expc((lam,mul(PI,interval(F(2*i,k)))))
    pole=recip((sub(p,ONE),q))
    pole0=inv(sub(expc((lam,ZERO))[0],ONE))
    signed=mul(lam,mul(interval(F((i>0)-(i<0),2)),inv(PI)))
    second=mul(sub(ZERO,pole[1]),signed),mul(sub(pole[0],pole0),signed)
    lo=plus(scale(pole,w),second)
    def put(x):
        z=times(x,phase)
        return div(z[0],k),div(z[1],k)
    return axis_data,put(lo),put((w,ZERO)),F(2*abs(i),L)*pu

def major(z):
    return 1+isqrt(max(map(abs,z[0]))**2+max(map(abs,z[1]))**2)

def band(h,grid):
    return next(x for x in grid if h<=x)

def spectral():
    # Normalize by the tilted one-block mass to avoid working at a tiny scale.
    aa=[axis(i,LA,I,s,A,True) for i in range(I)]
    bb=[axis(j,LB,J,t,B,False) for j in range(1-J,J)]
    z=transform(aa[0][0],bb[J-1][0])[0]
    assert zl*S<z[0]<=z[1]<S
    iz=inv(z)
    pre=expc((interval(s*A+t*B),ZERO))[0]
    zpow=z
    for _ in range(8):
        zpow=mul(zpow,zpow)
    pre=mul(pre,zpow)
    cap=F(42,100)*S
    fc=[interval(F(c,100)) for c in (88,75)]
    widths=[F(i,100) for i in (0,20,40,60,85,110,130,155,180,200,240,280,320,360,400,440,480,510,530,540)]
    heights=[F(i,1000) for i in (0,25,50,75,100,125,150,175,200,225,250,275,300,350,400,450,500,600,750,900,1100,1300,1500,1700,1850,2000,2100,2160)]
    binned=[(b,l,m,band(w,heights)) for b,l,m,w in bb]
    main=ZERO
    upper=ZERO
    costs={}
    more={}
    step=expc((interval(-s/v),ZERO))[0]
    # For the upper bound keep the even boundary point 16822.
    for i,(p,la,wa,u) in enumerate(aa):
        U=band(u,widths)
        mult=1 if i==0 else 2
        phase=expc((ZERO,mul(PI,interval((-F(2*i,LA)/v)%2))))
        ma=times(plus(la,wa),phase)
        for r,lb,wb,W in binned:
            val=times(wa,wb)
            y=times(la,lb)
            c=sub(y[0],div(val[0],4)),sub(y[1],div(val[1],4))
            cp=times(ma,plus(lb,wb))
            ch=scale(transform(p,r),iz)
            h=major(ch)
            pale=h<=cap
            H=max(fc[pale][1],h)
            for _ in range(8):
                ch=times(ch,ch)
                H=-((-H*H)//S)
            main=add(main,mul(interval(mult),times(c,ch)[0]))
            upper=add(upper,mul(interval(mult),times(cp,ch)[0]))
            group=(U,W,pale)
            more[group]=more.get(group,0)+mult*(-((-major(cp)*H)//S))
            costs[group]=costs.get(group,0)+mult*(-((-major(c)*H)//S))
        if i%100==0:
            print("frequency rows",i+1,"of",I,flush=True)
    main=mul(main,pre)
    preup=mul(pre,step)
    upper=mul(upper,preup)
    dual=F(0)
    dualup=F(0)
    shifts=F(0)
    details=[]
    for (U,W,pale),sumup in costs.items():
        theta,thetaq=theta_bound(U,W,pale)
        shifts+=thetaq*F(more[U,W,pale]*preup[1],S*S)
        val=theta*F(sumup*pre[1],S*S)
        dual+=val
        dualup+=theta*F(more[U,W,pale]*preup[1],S*S)
        details.append((val,U,W,pale,theta))
    print("zero lattice frequency enclosure / 2^208",main)
    assert len(costs)==688
    print("nonzero lattice bound",float(dual),"groups",len(costs))
    for val,U,W,pale,theta in sorted(details,reverse=True)[:5]:
        print("group",float(U),float(W),pale,"theta",float(theta),"charge",float(val))
    print('majorant, dual, upper',float(F(upper[1],S)),float(dualup),float(F(upper[1],S)+dualup))
    print('one shifted majorant remainder',float(shifts))
    return F(main[0],S),dual,F(upper[1],S),dualup,shifts

def run():
    basic()
    w,beyond,total=gaussian_int()
    lost=tail(w,beyond,total)
    r,m=moment(w)
    assert total**1024 < F(401,400)
    alias=F(401,100)*(1/((1-exhi(-s*LA))*(1-exhi(-t*LB)))-1)
    print("periodic excess",float(alias))
    main,dual,upper,dualup,shifts=spectral()
    margin=main-dual-alias
    full=margin-512*(upper+dualup+12288*shifts)/12289
    print('plus invertibility mass lower',float(full))
    print("discrete Gaussian mass lower",float(margin))
    assert main>F("0.0825182") and alias<F(2,10**17)
    assert dual < F("0.000000417") and upper < F("0.110602")
    assert max(dualup,shifts) < F("0.000000646")
    low,low_i=F("0.0825177"),F("0.077578")
    assert F("0.0825182")-F("0.000000417")-F(2,10**17) > low
    assert low-512*(F("0.110602646")+12288*F("0.000000646"))/12289 > low_i
    assert margin > low and full > low_i
    assert lost < F("0.005176") and m < F("6.263") and r==68
    for x,y in [(low,F(".07243")),(low_i,F(".067739"))]:
        assert (x-F(".005176"))**68 > F("6.263")*y**67
    assert F(".067739")-F(".00311926") > F(".064619")
    print("PASS S,O above .07243 and S,O,I above .067739 under the table")
    print("With the Appendix L bound: S,O,I,C above .064619. Range still needed.")


if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    run()
