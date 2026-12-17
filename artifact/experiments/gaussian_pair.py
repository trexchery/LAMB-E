"""Gaussian comparison for LAMB-E. All bounds from outward integer intervals.

Computes a bivariate tilted Fourier series and proves a narrow unconditional
interval in the continuous Gaussian reference model. This script makes
no claim about the discrete proposal or about the five-test probability.
"""
from fractions import Fraction as F
from math import factorial as fac

BITS = 208
S = 1 << BITS
ONE = S,S
ZERO = 0,0
C1 = ONE,ZERO
CZ = ZERO,ZERO


def interval(x, y=None):
    if y is None:
        y = x
    return int(x*S//1), int(-(-y*S//1))


def add(a,b):
    return a[0]+b[0],a[1]+b[1]


def sub(a,b):
    return a[0]-b[1],a[1]-b[0]


def mul(a,b):
    p,q,r,s = a[0]*b[0], a[0]*b[1], a[1]*b[0], a[1]*b[1]
    return min(p,q,r,s)>>BITS,-((-max(p,q,r,s))>>BITS)


def div(a,k):
    assert k>0
    return a[0]//k,-((-a[1])//k)


def inv(a):
    assert a[0]>0
    return (S*S)//a[1],-((-S*S)//a[0])


def pad(a,r=1):
    return a[0]-r,a[1]+r


def plus(x,y):
    return add(x[0],y[0]),add(x[1],y[1])


def scale(x,a):
    return mul(x[0],a),mul(x[1],a)


def times(x,y):
    return sub(mul(x[0],y[0]),mul(x[1],y[1])),add(mul(x[0],y[1]),mul(x[1],y[0]))


def recip(x):
    a,b = x
    return scale((a,sub(ZERO,b)),inv(add(mul(a,a),mul(b,b))))


def expc(x):
    # exp(x/2048) via 64th Taylor polynomial then 11 squarings
    v = div(x[0],2048),div(x[1],2048)
    assert sum(max(map(abs,i)) for i in v)<=S
    assert 3*S < fac(65)
    f = C1
    for k in range(64,0,-1):
        z = times(v,f)
        f = add(ONE,div(z[0],k)),div(z[1],k)
    f = pad(f[0]),pad(f[1])
    for _ in range(11):
        f = times(f,f)
    return f


def atan_small(v, hyper=False):
    assert max(map(abs,v))*2 <= S
    # tail from degree 225 bounded by (4/3) 2^-225
    x = mul(v,v)
    if not hyper:
        x = sub(ZERO,x)
    f = ZERO
    for i in range(111,-1,-1):
        f = add(div(ONE,2*i+1),mul(x,f))
    return pad(mul(v,f))


PI = sub(mul(interval(16),atan_small(div(ONE,5))),mul(interval(4),atan_small(div(ONE,239))))
LN2 = mul(interval(2),atan_small(div(ONE,3),True))
assert PI[0] > 314*S//100 and PI[1]*7 < 22*S


def atan(v):
    if v[1] < 0:
        return sub(ZERO,atan(sub(ZERO,v)))
    if v[0] > S:
        return sub(div(PI,2),atan(inv(v)))
    if v[1]*2 > S:
        return add(div(PI,4),atan_small(mul(sub(v,ONE),inv(add(v,ONE)))))
    return atan_small(v)


def log_real(t):
    assert t[0]>0
    k = t[0].bit_length()-1-BITS
    m = div(t,1<<k) if k>=0 else mul(t,interval(1<<-k))
    v = mul(sub(m,ONE),inv(add(m,ONE)))
    return add(mul(interval(k),LN2),mul(interval(2),atan_small(v,True)))


def clog(z):
    a,b = z
    return div(log_real(add(mul(a,a),mul(b,b))),2),atan(mul(b,inv(a)))


def constants():
    # c = lim_(t -> 0+) [log t + integral_t^infty exp(-s) ds / s].
    # Split at 96. The power series is alternating with decreasing tail.
    part = sum(F((-96)**j,j*fac(j)) for j in range(1,501))
    # integral_96^infty exp(-s)/s <= (3/8)^96 / 96 since e > 8/3
    tail = F(96**501,501*fac(501))+F(3,8)**96/96
    c = add(log_real(interval(96)),interval(part-tail,part+tail))
    assert -S<c[0]<=c[1]<0
    H = [F(0)]
    for i in range(1,49):
        H.append(H[-1]+F(1,i))
    coeff = []
    for i in range(48,1,-1):
        den = fac(i)*fac(i-2)
        coeff.append((div(add(interval(H[i]+H[i-2]),add(c,c)),den),div(ONE,den)))
    # |z| < 10, |log z| < 10, |coefficient numerator| <= 2j+12.
    # For j >= 49 majorant ratio < 1/2. Enclose omitted terms.
    err = F(2*(2*49+12)*10**49,fac(49)*fac(47))
    return coeff,interval(err)[1]


COEFF, ERR = constants()


def transform(a,b):
    """Integral x exp(-a*x-b/x) dx from zero to infinity."""
    av,al,ai = a
    bv,bl,_ = b
    z = times(av,bv)
    logz = plus(al,bl)
    assert sum(max(map(abs,i))**2 for i in z) < (10*S)**2
    assert sum(max(map(abs,i))**2 for i in logz) < (10*S)**2
    f = CZ
    for r,s in COEFF:
        zz = times(f,z)
        f = sub(add(zz[0],r),mul(logz[0],s)),sub(zz[1],mul(logz[1],s))
    w = times(f,times(z,z))
    w = pad(add(sub(ONE,z[0]),w[0]),ERR),pad(sub(w[1],z[1]),ERR)
    return times(w,ai)


def axis(i,lo,hi,reciprocal=False):
    w = mul(div(PI,128),interval(i))
    z = (div(ONE,16) if reciprocal else ZERO),w
    a = z if reciprocal else (ONE,w)
    ia = recip(a)
    f = a,clog(a),times(ia,ia)
    if not reciprocal and not i:
        return f,(interval((hi-lo)/256),ZERO)
    x,y = expc(scale(z,interval(hi))),expc(scale(z,interval(lo)))
    d = sub(x[0],y[0]),sub(x[1],y[1])
    return f,scale(times(d,recip(z)),div(ONE,256))


def certificate():
    # Variance recomputed from the signed table as a rational.
    mass = [6450,6257,5712,4905,3963,3014,2157,1452,919,549,307,162,81,37,17,7,3,1]
    var = F(2*sum(i*i*w for i,w in enumerate(mass)),65536)
    assert var == F(134569,8192)
    x,y = F(16822,2)/var,F(72107278641426*512**2,2*12289**2*2**32)*var
    assert 512 < x < 513 and 239 < y < 240
    # |chi|^2 bounds. For |u|>=2 use 1/2^(3/2)<.354 in the last term.
    assert F(15,64)*F(22,7)+F(9,128)*F(22,7)/2+F(354,8000)<F(9,10)
    assert F(9,10)**2 < 2*F(2,3)**2
    assert F(9,16)*F(22,7)<F(4,3)**2
    # i=-82..82 and j=-164..164 contain all frequencies below 2,4.
    assert 83*PI[0] > 256*S and 165*PI[0] > 512*S
    # dyadic shells max(|u|/2,|v|/4) in [2^h,2^(h+1))
    assert 1+8*128/F(314,100)<328 and 1+16*128/F(314,100)<654
    # exp(15)<(11/4)^15 and integral weights bounded by exp(15)
    omitted = F(11,4)**15 * 328*654*F(2,3)**128 / (1-F(1,2**62))
    assert omitted < F(1,10**10)
    bvec = [axis(j,F(0),y,True) for j in range(-164,165)]
    ans = ZERO
    for i in range(83):
        a,p = axis(i,F(392),x)
        row = CZ
        for b,q in bvec:
            t = transform(a,b)
            for _ in range(8):
                t = times(t,t)
            row = plus(row,times(q,t))
        term = times(p,row)[0]
        ans = add(ans,term if not i else add(term,term))
    print("central rectangle sum / 2^208:",ans)
    # Gamma(512,1) deviation bounds M(t)=(1-t)^-512 optimized at t=1-512/z.
    # Exp(-16) bounds wrapped large reciprocal sums. Gamma tail upper for
    # wrapped small direct sums as well as any omitted direct sums below 392.
    def deviation(z):
        # The power at z=257 is far below 2^-208. Keep it rational
        # through multiplication by the compensating large exponential.
        e_hi = expc((interval(512-z),ZERO))[0][1]
        return -((-F(z,512)**512*e_hi)//1)
    alias = deviation(648)+deviation(257)+interval(F(3,8)**16)[1]
    lo = F(ans[0]-alias,S)-omitted
    hi = F(ans[1]+deviation(392),S)+omitted
    print("omitted frequencies <",float(omitted),"alias and missed mass <=",alias/S,deviation(392)/S)
    print("Gaussian short and ortho interval (rounded out in millionths)",
          (lo*10**6)//1,-((-hi*10**6)//1))
    assert F(96013,10**6)<lo<=hi<F(96014,10**6) and hi-lo<F(1,10**6)
    print("PASS Gaussian reference only; no inference for parity-conditioned table proposals")


if __name__=="__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    certificate()
