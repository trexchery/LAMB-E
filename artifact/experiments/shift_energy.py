"""Rational comparisons with a Gaussian in the scalar energy after Cauchy.
The prices apply to the *weighted* norm including a reciprocal. No upgrade
of first-input mass, transverse coverage, or total unconditional probability.
"""
from shift_common import (d,n,pi,v,up,E,expc,ln,F,constant_checks,
                          squarecheck,trace)
from shift_flat import check_entropy,exceptions
from math import comb
from functools import lru_cache

if not __debug__:
    raise RuntimeError('run with assertions enabled')


# Throughout the diagnostic logarithms are not used for decisions.
mass=1+F(1,2**355)
floor_term=E(-72)


@lru_cache(None)
def chirp(u,s):
    # E (1+(Z/(us))^2)^128 for Z standard normal.
    a=F(1)
    r=F(1)
    for i in range(1,129):
        a=up(a*(2*i-1)/(s*u)**2)
        r+=a*comb(128,i)
    return up(r)


@lru_cache(None)
def cost(u,lo,hi,j,omega):
    top=4**omega*(512/(4*pi*pi*v))**128
    a=lo/E(F(j+1,d))
    b=hi*E(F(-j,d))
    return up(up(top)*max(up(a**128)*trace(256*u*a),
                           up(b**128)*trace(256*u*b)))


def rates(u,c,s):
    assert s>=20 and F(".38")<=u<1 and c>=0
    for r in range(0,52,4):
        t=F(r,100)
        U=u+t
        if U>1:break
        scale=E(t*c+(s*t)**2/2)
        yield U,up(scale*mass*U**(-d)),up(scale*chirp(U,s))


def components(lower,lo,hi,omega,small,U,c,s):
    lo,hi,u=map(F,[lo,hi,U])
    assert 0<lo<=hi and lower>=0 and small>=0 and 0<omega<=35
    t=list(rates(u,c,s))
    B=up(floor_term*t[0][1]+min(r[1] for r in t))
    deletions=up((1+floor_term)*u**(-d)*mass*E(-404))
    vals=[]
    for j in range(695):
        raw=floor_term*min(t[0][1],cost(u,lo,hi,j,omega))
        z=min(min(bound,mult*cost(Z,lo,hi,j,omega)) for Z,bound,mult in t)
        vals.append(up(raw+z))
    suffix=[B*exceptions(695,lower,small)]
    for j in range(694,-1,-1):
        suffix.append(up(suffix[-1]+vals[j]*exceptions(j,lower,small)))
    Low=[]
    High=[]
    y=0
    for j in range(695):
        y=max(y,vals[j])
        Low.append(up(mass*y))
        High.append(suffix[694-j])
    return up(B*mass*(2*pi)**(-d)),deletions,Low,High


def bound(row,show=False):
    ell,L,lo,hi,om,budget,u,c,s,D,U=row
    a,b,low,high=components(L,lo,hi,om,budget,u,c,s)
    p,q=E(D),E(U)
    r,j=min((up(x+q*y),i) for i,(x,y) in enumerate(zip(low,high,strict=True)))
    A=8*expc(-(1-F(u))*ell)
    y=up(A*(a*p+b+r))
    if show:
        print("ell L G1 G2 om small u c s D U",*row)
        print("cut / logs diag del small large / all",j,
              *(round(ln(A*z),3) for z in [a*p,b,low[j],q*high[j]]),round(ln(y),4),flush=True)
    return y

rows=[
    (242,228,'.530','.580',21,250,'.53',214,29,272,310),
    (242,228,'.530','.580',21,250,'.53',214,29,280,320),
    (242,228,'.530','.580',21,250,'.53',214,29,290,330),
    (245,230,'.520','.610',24,275,'.56',225,27,280,305),
    (245,230,'.520','.610',24,275,'.56',225,27,288,315),
    (222,220,'.525','.625',28,300,'.56',226,28,280,298),
    (226,218,'.470','.580',26,300,'.60',214,24,289,304),
    (240,215,'.450','.540',25,265,'.62',215,24,282,298),
    (250,240,'.540','.610',17,190,'.51',222,30,265,290),
    (255,242,'.520','.580',16,180,'.49',220,31,257,286),
    (206,218,'.420','.685',32,380,'.61',225,27,300,290)]


if __name__=='__main__':
    constant_checks()
    squarecheck()
    check_entropy()
    # theta=2*pi/1024 in the signed offset, radius at most 130.
    assert 2*(pi+F('1e-23'))*130/1024<F(4,5)
    assert F(29,100)*(F(1,2)-F(16,25*24))>F(4,5*6)
    assert F(29,100)**2+1 < F(10413,10000)**2
    assert (F(29,100)+F(10413,10000))*1024/(2*pi)<217
    assert 14**2*16822 < 4*1024**2
    for row,b in zip(rows,[157,147,137,160,153,142,145,157,176,183,110],strict=True):
        price=bound(row,True)
        assert price<1/E(b)
    print("PASS on eleven weighted comparisons and the offset constants. No rate claim.")
