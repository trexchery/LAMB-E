"""Fixed-point intervals for the projected spectral box, n = 512.
This module concerns analysis only. All tests in the certificate must run
with assertions. Diagnostics alone have no evidentiary force.
"""
from fractions import Fraction as F
from functools import lru_cache
from math import comb, factorial as fac, isqrt
import gaussian_pair as g
from gaussian_pair import add, sub, mul, div, inv, pad, ZERO, ONE, C1, CZ, S, PI
from gaussian_pair import plus, times, scale, recip, interval, expc, log_real
from discrete_pair import A, B, v, major, exhi, exlo, sqrt_up

s, t = F(".14"), F(".56")
a = 1 + s
d, M = 256, 52
LA, LB = 576, 256
I, J = 1467, 367
C = mul(mul(PI,PI),interval(4*v))
K = 160
U_MAX, W_MAX = F(16), F(9)

def neg(a):
    return -a[1],-a[0]

def diff(a,b):
    return sub(a[0],b[0]),sub(a[1],b[1])

def by(z,k):
    return div(z[0],k),div(z[1],k)

def bounds(z):
    return F(z[0],S),F(z[1],S)

def abs2(z):
    return sum(max(map(abs,q))**2 for q in z)

def constants():
    # Same gamma constant as gaussian_pair, for an expansion in p*z/160.
    c = sum(F((-96)**j,j*fac(j)) for j in range(1,501))
    delta = F(96**501,501*fac(501))+F(3,8)**96/96
    r = add(log_real(interval(96)),interval(c-delta,c+delta))
    harm = [F(0)]
    for i in range(1,97):
        harm.append(harm[-1]+F(1,i))
    blocks = []
    for i in range(96,1,-1):
        val = add(interval(harm[i]+harm[i-2]),mul(r,interval(2)))
        b = interval(F(K**(i-2),fac(i)*fac(i-2)))
        blocks.append((i,mul(val,b),b))
    assert -S<r[0]<r[1]<0
    # Absolute tails after inclusion of the two factors of the argument.
    # The second polynomial below has only one such factor.
    err = F(2*97*(2*97+14)*K**97,fac(97)*fac(95))
    assert err < F(1,2**208)
    return blocks

COEFF = constants()

@lru_cache(None)
def axis(real,u):
    p = interval(real),interval(u)
    return p,g.clog(p),recip(p)

def block(pa,za,derivative=False):
    """Enclose M_0 and, optionally, M_{-1} at p,z."""
    p,lp,ip = pa
    z,lz,_ = za
    x,logx = times(p,z),plus(lp,lz)
    assert abs2(x)<(K*S)**2 and abs2(logx)<(10*S)**2
    y=by(x,K)
    f,df=CZ,CZ
    for i,r,b in COEFF:
        q=(sub(r,mul(logx[0],b)),neg(mul(logx[1],b)))
        f=plus(times(y,f),q)
        if derivative:
            zc=(sub((i*q[0][0],i*q[0][1]),b),(i*q[1][0],i*q[1][1]))
            df=plus(times(y,df),zc)
    def widen(z):
        return pad(z[0]),pad(z[1])
    value=widen(plus(diff(C1,x),times(times(x,x),f)))
    m0=times(times(ip,ip),value)
    if not derivative:
        return m0
    return m0,times(ip,widen(diff(C1,times(x,df))))

def moments(pa,za,k):
    x,y=block(pa,za,True)
    a=[y,x] # M_{-1},M_0
    for i in range(2,k+2):
        # p M_{i-1} = i M_{i-2} + z M_{i-3}
        a.append(times(pa[2],plus(scale(a[-1],interval(i)),times(za[0],a[-2]))))
    return a

def average_moments():
    # For the sphere square, Taylor expand the characteristic function
    # of the difference of independent directions. Its coefficients are
    # positive convolutions in the variable -y/2.
    raw=moments(axis(a,0),axis(t,0),60)
    Z=raw[1][0]
    vals=[mul(z[0],inv(Z)) for z in raw]
    assert all(x[0]>0 for x in vals)
    return Z,vals
Z, NU = average_moments()
PRE = expc((interval(s*A+t*B),ZERO))[0]
NORM = mul(Z,interval(2))
for _ in range(8):
    NORM=mul(NORM,NORM)
NORM=div(mul(NORM,PRE),2**256)
assert 648*S<C[0] and C[1]<649*S
assert 2*(I-1)*PI[1] < U_MAX*LA*S and 2*(J-1)*PI[1]<W_MAX*LB*S
assert 1 < NORM[1] < 160000000*S

@lru_cache(None)
def shape_nodes():
    # Average and second moment of Omega through degree 60. The upper
    # sum ends at 60 and the lower at 59, by the cosine inequalities.
    # Use powers, since individual coefficients can fall below 2^-208.
    def u(i):
        return F(1,2**i*fac(i)*fac(i+1))
    coeff=[]
    for i in range(61):
        w=u(i)
        z=sum(u(j)*u(i-j) for j in range(i+1))
        lo,hi=bounds(NU[i+1])
        # Polynomial in y/12
        coeff.append(tuple(interval(lo*p*12**i,hi*p*12**i) for p in (w,z)))
    out=[]
    # y from 1/8 to 12, step 1/80, use nearest grid point.
    for index in range(10,961):
        u=interval(F(-index,960))
        def val(j):
            y=(0,coeff[60][j][1])
            for i in range(59,-1,-1):
                y=add(mul(y,u),coeff[i][j])
            return bounds(y)
        lm,hm=val(0)
        _,h2=val(1)
        m=max(abs(lm),abs(hm))
        hvar=h2 - (min(abs(lm),abs(hm))**2 if lm*hm>0 else 0)
        assert 0<hvar<1 and 0<h2<1
        out.append((F(index,80),m,sqrt_up(hvar,10**10),sqrt_up(h2,10**10)))
    return out

def quantities():
    # Bounds on the slope and the quadratic remainder at 0.
    xl,xh=bounds(NU[2])
    x2=bounds(NU[3])[1]
    return xl/4,xh/4,sqrt_up(x2-xl**2)/4,x2/48

def check_basics():
    # Center by the true means before interpolating the phase.
    assert bounds(NU[3])[1]-bounds(NU[2])[0]**2 < F(17,10)
    # M_{-2} = (p M_0-M_{-1})/z
    vv=(a-bounds(NU[0])[0])/t-bounds(NU[0])[0]**2
    assert vv<F(".32")
    # |Omega| <= 1.68*r^(-3/2), Jensen with E[1/X]^(3/4).
    assert F("1.68")**4*bounds(NU[0])[1]**3<8*F(".8")**4
    print("tilt",s,t,"Z",float(bounds(Z)[0]),"normalized outside factor",float(bounds(NORM)[1]))
    print("mu, E[1/X], variance upper, near constants",float(bounds(NU[2])[1]),float(bounds(NU[0])[1]),float(vv),list(map(float,quantities())))

@lru_cache(None)
def box_map():
    # A bilinear interpolation error after centering by the two means.
    # Grid values need only be computed once for adjacent cells.
    ustep,wstep=F(1,8),F(1,4)
    error=(F(17,10)*ustep**2+F(".32")*wstep**2)/8
    @lru_cache(None)
    def vertex(i,j):
        p=axis(a,i*ustep)
        return max(F(major(block(p,axis(t,h*j*wstep))),Z[0]) for h in (1,-1))
    out={}
    for i in range(int(U_MAX/ustep)):
        for j in range(int(W_MAX/wstep)):
            val=min(F(1),error+max(vertex(i+r,j+h) for r in (0,1) for h in (0,1)))
            out[i,j]=val
    return out


@lru_cache(None)
def core(q,base,height,cap=None):
    cap=cap if cap is not None else q
    assert 0<cap<=q
    assert q<=1 and base>=3 and height>=1
    c,l,r,e=quantities()
    up=sqrt_up(1-cap*cap)
    y=F(1,8)
    assert 1-l*y>=0
    if q==1:
        if 1-c*y+e*y*y>exlo(-y/base):
            return False
    elif (1-l*y)**2*(1-cap*cap)<(r*y*cap)**2 or \
          cap*(1-c*y)+r*y*up+e*y*y>q*exlo(-y/base):
        return False
    if 2*e<q/base**2:
        return False
    for z,m,r0,h in shape_nodes():
        if z>base*height+F(1,160):
            break
        # maximise m*x+r0*sqrt(1-x*x) over 0 <= x <= cap.
        x=h
        if m*m*(1-cap*cap)>=(r0*cap)**2:
            x=min(x,m*cap+r0*up)
        if x+l/F(160)>q*small_exp(z+F(1,160),base):
            return False
    for z in [F(12),base*height]:
        if base*height>=12 and F(".8")**4>(q*exlo(-z/base))**4*z**3:
            return False
    return True

@lru_cache(None)
def small_exp(y,b):
    # Alternating degree 15 lower bound to exp(-y/b), for y/b <= 3.
    x=interval(-y/b)
    r=ONE
    for i in range(15,0,-1):
        r=add(ONE,div(mul(r,x),i))
    return bounds(r)[0]

def diagnose():
    check_basics()
    q=box_map()
    for i in (0,1,2,3,4,5,6,7,8,10,12,16,24,32,64,96):
        print("max q row",F(i,8),"peak",round(float(max(v for (x,y),v in q.items() if x==i)),4),
              [round(float(q[i,j]),3) for j in (0,1,2,3,4,5,6,7,8,10,12,14,16,20,24,28,33)])
    for j in (0,1,2,3,4,5,6,7,8,9,10,12,14,16,20,24,28,30,33):
        print("max q col",F(j,4),round(float(max(v for (x,y),v in q.items() if y==j)),4))
    geom=shape_nodes()
    for y,m,w,h2 in geom:
        if y*2==int(y*2):
            print("shape",float(y),*map(float,(m,w,h2)))

if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    diagnose()
