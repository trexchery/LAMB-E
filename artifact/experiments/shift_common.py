"""Rational upward checks for a shifted inverse with a reduced ideal.
No sampled rejection rate or crossing claim. This uses the analytic
inputs in T2-SHIFT, in particular the heat trace inequality (4.6)
of Letwin, Reis and Rothvoss and Appendix S's local character bounds.
"""
from math import comb, log2
from functools import lru_cache
from fractions import Fraction as F

if not __debug__:
    raise RuntimeError('run with assertions enabled')

pi=F('3.141592653589793238462643')
tau=2*(pi+F('1e-24'))*F('2.718281828459045235361')
v=F(134569,8192)
d=256
n=512


def ceilfrac(x):
    return -((-x)//1)


def up(x):
    """Positive with 75 or more leading binary digits."""
    assert x>0
    k=max(0,76+x.denominator.bit_length()-x.numerator.bit_length())
    return F(ceilfrac(x*(1<<k)),1<<k)


@lru_cache(None)
def E(z):
    # e^z <= (1-z/2^42)^(-2^42)
    z=F(z)
    assert z<2**42
    unit=1<<110
    x=ceilfrac(unit/(1-z/(1<<42)))
    for j in range(42):
        if x < (1<<84):
            return up(F(x,unit)**(1<<(42-j)))
        x=(x*x+unit-1)//unit
    return up(F(x,unit))


def expc(z):
    # cut into pieces to cap exponentiation of the rational denominator
    assert abs(z)<=4096
    return E(z) if z>=-20 else up(E(z/256)**256)


def ln(x):
    # Display only
    return (log2(x.numerator)-log2(x.denominator))*.6931471805599453


def constant_checks():
    def at(a):
        return sum(F((-1)**j,(2*j+1)*a**(2*j+1)) for j in range(30))
    t=16*at(5)-4*at(239)
    assert pi<t-F(4,239**61) and t+F(16,5**61)<pi+F('1e-24')
    k=F(1)
    for j in range(30,0,-1):
        k=1+k/j
    assert k+F(2,2**94)<F('2.718281828459045235361')
    assert E(9)<12289
    assert (512*160)**512 < 12289**616
    assert (1+2*E(-324)/(1-E(-324)))**n < 1+F(1,2**355)


@lru_cache(None)
def trace(x):
    return up((1-E(-x/tau))**(-n))


@lru_cache(None)
def classcost(j):
    # One coset under unconditioned discrete Gaussian. j <= log A.
    j=min(j,695)
    q=2*pi*pi*v/E(F(j,d))
    return up(expc(F(-j))*trace(q))


@lru_cache(None)
def ideals(j,omega):
    # At most two distinct q-roots, exponent one. First prefix
    # at 695 can include large factors with multiplicity.
    k=min(omega+1, (j+1)//9)
    count=0
    for i in range(3):
        for r in range(max(0,k-i+1)):
            # At most omega distinct non-q factors, no repeated
            # ones below exp(420). e^695 prefix adds at most one copy.
            if r+i<=omega:
                count+=comb(512,i)*comb(616,r)
            if j>=695 and r>=2 and r+i<=omega+1:
                count+=comb(512,i)*comb(616,r-1)*(r-1)
    return up(2*count*classcost(j))


def local(u,omega,j,lo,hi):
    # log J in [j,j+1), U = (B^(1/d))/(n v).
    # U^128 trace(256 u U) is log-convex as a function of log U.
    x=lo/E(F(j+1,d))
    y=hi*E(F(-j,d))
    def end(t):
        return up(t**128*trace(256*u*t))
    return up(4**omega*(512/(4*pi*pi*v))**128*max(end(x),end(y)))


def squarecheck():
    # Removal of additional small squares with exp(420) cutoff.
    assert E(207)<2**300
    z=sum(E(j+1)*classcost(2*j) for j in range(207,420))
    assert 2*z<1/E(F(94))
    assert classcost(420)<1/E(F(406))
    assert 6*classcost(420)<1/E(F(404))
    assert classcost(695)<1/E(F(523))
    return z

def cap(T,z):
    assert z*T<1
    e=E(-T)
    a=F(1)
    u=F(1)
    # sum a_k z^k. a_k is k-th moment of truncated exponential.
    for i in range(1,9):
        a=i*a-T**i/(E(T)-1)
        u+=a*z**i
    return up(u+a*z**8*(T*z)/(1-T*z))


def diag(T,z,p):
    # 1/(s+t-2 z s t) <= 1/S + z/(2(1-z S/2)).
    # E 1/S <= (1-e^-T)^-2, with S=s+t.
    h=1/(1-E(-T))**2+z*cap(T,z)/2
    return up((h/(2*pi*p))**d)


def bigmass(T,z,P):
    # For each pair s,t replace their sum S by max(b,S).
    # Bound the angular pivot at the average capped reciprocal.
    b=F(1,8)
    step=F(1,128)
    tables=[]
    for j in range(2*T*128):
        lo=j*step
        hi=lo+step
        # A(t) A(s), monotone with maximum at edge t=0 or t=T.
        loss=1/((1-z*min(T,hi))*(1-z*max(0,hi-T)))
        # Integral of the triangular density factor times max(1,b/S).
        if hi<=b:
            width=b*step
        elif hi<=T:
            width=(hi+lo)*step/2
        else:
            width=(4*T-hi-lo)*step/2
        weight=up(loss*width*E(-lo)/(1-E(-T))**2)
        tables.append((weight,1/max(lo,b)))
    def mgf(q):
        return up(sum(up(m*E(q*s)) for m,s in tables))
    marker=[F(i,40) for i in range(21)]
    coeff=[up(mgf(q)**d) for q in marker]
    total=0
    for j in range(128):
        a=F(j,16)
        x=2*pi*pi*P/(a+F(1,16))
        theta=up((1+2*E(-x)/(1-E(-x)))**n)
        total+=up(theta*min(c*expc(-a*q*d) for q,c in zip(marker,coeff)))
    return up(total)


def evaluate(ell,lower,upper,omega,U,geom,top,T=4,show=False):
    u,p,P,lo,hi=map(F,[U,geom,top,lower,upper])
    assert 0<u<=1 and 0<p<=P and T==4 and omega<=35
    w=(1+u)/2
    lam=w/(v*u)
    z=lam*P
    M=up(cap(T,z)**512)
    L=up((P/p)**d*bigmass(T,z,P))
    B=expc(-(1-u)*ell)
    trivial=up((1+F(1,2**355))*u**(-d))
    # All rates have r=1. First factor of Cauchy times the parity cost.
    outer=8*B
    mass=1+F(1,2**355)
    prices=[outer*trivial*mass*diag(T,z,p),
            outer*M*mass*expc(F(-404))*u**(-d),
            outer*trivial*mass*M*expc(-w*w*160**2/(2*v*u))]
    # Split off the common low range just once.
    q=up(mass*M)
    tmp=[]
    for j in range(695):
        price=min(trivial,local(u,omega,j,lo,hi))
        tmp.append((price,up(price*L*ideals(j,omega))))
    tail=up(trivial*L*ideals(695,omega))
    low=0
    best=None
    suffix=[tail]
    for a,b in reversed(tmp):
        suffix.append(suffix[-1]+b)
    for j,(a,b) in enumerate(tmp):
        low=max(low,a)
        trial=(up(q*low+suffix[694-j]),j)
        if best is None or trial<best:
            best=trial
    prices.append(outer*best[0])
    if show:
        print('ell, omega, u, geom, cap',ell,omega,U,geom,top,'log M, L, cutoff',
              round(ln(M),2),round(ln(L),2),best[1])
        print('diag deletion long offdiag | total',*[round(ln(up(t)),3) for t in (*prices,sum(prices))],flush=True)
    return up(sum(prices))

if __name__=='__main__':
    constant_checks()
    squarecheck()
    tests=[
        (200,'.38','.70',35,'.50','.36','.54'),
        (225,'.40','.71',35,'.49','.36','.57'),
        (240,'.42','.68',35,'.50','.35','.6'),
        (250,'.48','.62',30,'.49','.37','.60'),
        (250,'.48','.62',30,'.55','.34','.66'),
        (250,'.48','.62',30,'.6','.32','.68'),
        (250,'.53','.58',27,'.46','.40','.56'),
        (250,'.53','.58',27,'.55','.34','.66')]
    for a,b in zip(tests,[90,91,90,140,117,110,153,134],strict=True):
        x=evaluate(*a,show=True)
        assert x < 1/E(b)
    k=2*(pi+F('1e-24'))*12289/(256*512*v)
    t=F('.68')/(4*v)
    h=F('.225')
    assert E(192)*F('.32')**256 < F('.68')**256
    assert 64*F(1,5)*F(5,6)**6 < F('2.071')**2
    C=d*k*k*(t*F(9,16)**2/h**3+t*t*F('2.071')**2/(2*h**4))
    assert C < F('.1242')
    assert (1+F(1,2**355))*E(2*F('.1242')*16**2-110)<1/E(46)
    print('PASS for the shift theorem and its restricted nonlinear example.')
    print('This calculation by itself covers no full range event.')
