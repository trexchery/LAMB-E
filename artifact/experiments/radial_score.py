"""Radial scores on a log-spaced mesh with a dual error from two
logarithmic derivatives. Rational bounds only. See T2-RADIAL.
"""
from fractions import Fraction as F
from math import factorial as fac,comb
from functools import lru_cache
import shape_joint as joint
from shape_joint import (d,ls,S,ZERO,ONE,interval,add,sub,mul,div,inv,pad,plus,
                         E,ceilfrac,expo,root,marker,exponent,N)
from gaussian_pair import LN2,atan_small

if not __debug__:raise RuntimeError("run with assertions enabled")

left=F(1,2**40)
right=F(512)
degree=46


def mesh(steps):
    assert steps>=32 and steps<=1024
    return tuple([F(2)**i*(1+F(j,steps)) for i in range(-40,9)
                  for j in range(steps)]+[right])


def edge(x,h,a,b):
    # F(t)=exp(-a (x+h*t)-b/(x+h*t)); h<=x/32.
    if b>0 and b/(x+h)>160:return [pad(ZERO,1)]*(N+1),pad(ZERO,1)
    F0=expo(interval(-a*x-b/x))
    s=interval(-h/x)
    # e_i of exponent regular part. F_n=sum i e_i F_(n-i) / n .
    D=[ZERO]
    m=interval(-b/x)
    for i in range(1,degree+1):
        m=mul(m,s)
        e=sub(m,interval(h*a)) if i==1 else m
        D.append((i*e[0],i*e[1]))
    Q=[F0]
    for n in range(1,degree+1):
        Q.append(div(plus(mul(u,w) for u,w in zip(D[1:n+1],reversed(Q),strict=True)),n))
    # local tail at |t|<=1, Cauchy on |t|<=16
    assert h*32<=x
    r=ceilfrac(F(S,15*16**degree))
    H=interval(h)
    T=[pad(plus(div(u,j+k+1) for k,u in enumerate(Q)),r)
       for j in range(N+2)]
    # integral_0^1 t^j int_t^1 F(u) du dt = T[j+1]/(j+1)
    return [div(mul(H,t),j+1) for j,t in enumerate(T[1:])],mul(H,T[0])


@lru_cache(4)
def panels(a,b,n):
    # moments on each [x,x+h] of W times powers of (s-x)/h
    assert (a==1 and not b) or 1<=a<=F('1.05') and F('.07')<=b<=F('.1')
    A=mesh(n)
    assert E(-160)*S*right<1 and left==A[0] and A[-1]==right
    data=[]
    W=(0,1)
    for l,u in zip(reversed(A[:-1]),reversed(A[1:]),strict=True):
        h=u-l
        H=interval(h)
        M,G=edge(l,h,a,b)
        Z=[mul(H,add(div(W,j+1),m)) for j,m in enumerate(M)]
        W=add(W,G)
        # common constants for upper variation and interval length
        t=F(expo(interval(-l))[1],S)*root(1/l,5)
        data.append((Z,ls.hi(t)))
    head=mul(interval(left),add(W,interval(0,left)))
    return head,list(reversed(data))


def moments(a,b,n,Y):
    A=mesh(n)
    assert len(Y)==len(A) and all(type(v) is F for v in Y)
    H,p=panels(a,b,n)
    # Tails on both sides where Y is held constant.
    V=[ZERO]*(N+1)
    B=[ZERO]*(N+1)
    def start(z,t,m):
        q=ONE
        for j in range(N+1):
            V[j]=add(V[j],mul(t,q))
            B[j]=add(B[j],mul(m,(0,max(map(abs,q)))))
            # Both constant extensions are exponential generating series.
            q=div(mul(q,interval(z)),j+1)
    start(Y[0],H,interval(4*left*root(1/left,5)))
    start(Y[-1],(0,1),interval((4+2*right)*F(1,S)))
    old=F(0)
    for j,((I,t),x,u,y,z) in enumerate(zip(p,A[:-1],A[1:],Y[:-1],Y[1:],strict=True)):
        r=u-x
        c=z-y
        slope=c/r
        m=interval(max(abs(y),abs(z)))
        # Use polynomial recursion to form moments of y+c*t.
        iv,ic=interval(y),interval(c)
        coeff=[ONE]
        win=interval(t*r*(2+2*u))
        jump=x*abs(slope-old)
        if j+1==len(p):jump+=u*abs(slope)
        b1=interval(t*(abs(c)*(1+2*u)+jump))
        b2=interval(t*abs(c)*u*abs(slope))
        old=slope
        # E_j=m^j/j!
        e=[ZERO,ZERO,ONE]
        for i in range(N+1):
            v=plus(mul(h,g) for h,g in zip(I,coeff))
            V[i]=add(V[i],v)
            u0=add(mul(win,e[-1]),add(mul(b1,e[-2]),mul(b2,e[-3])))
            B[i]=add(B[i],u0)
            if i<N:
                e.append(div(mul(e[-1],m),i+1))
                coeff=[div(add(mul(h,iv),mul(w,ic)),i+1)
                       for h,w in zip(coeff+[ZERO],[ZERO]+coeff,strict=True)]
    C=exponent(a,b)
    # The common factor exp(C/d) multiplies every one-block integral.
    scalar=expo(interval(C/d))
    Q=[mul(scalar,v) for v in V]
    aux=marker(a,b) if b else F(1)
    B=[interval(aux)]+[(0,z[1]*39) for z in B[1:]]
    print("rates, scores range, unmarked and first marker ceilings x1000",
          a,b,*[ceilfrac(t*1000) for t in (min(Y),max(Y),aux,F(B[1][1],S))],flush=True)
    for _ in range(8):
        Q=joint.product(Q,Q)
        B=joint.product(B,B)
    r=F(expo(interval(C))[1],S*2**358)
    out=[]
    design=[]
    err=[]
    for j,((l,h),(_,p)) in enumerate(zip(Q,B,strict=True)):
        g=F(fac(j),S)
        err.append(r*p*g)
        out.append((ls.lo(l*g-err[-1]),ls.hi(h*g+err[-1])))
        design.append(ls.lo((l+h)*g/2))
    return tuple(out),tuple(design),err


@lru_cache(None)
def logi(x):
    return joint.gp.log_real(interval(x))


def scores(mode,n):
    # Nonnegative log hinge. The secant dominates the statistic.
    def term(x):
        if mode==0:return x-1-F('.55')-F(logi(x)[0],S)
        if mode==1:return max(F(0),F(logi(F(1,10)/x)[1],S))-F('.095')
        if mode==2:return max(F(0),F(logi(F(1,32)/x)[1],S))-F('.03')
        raise ValueError()
    return tuple(ls.hi(term(x)/16) for x in mesh(n))


def test(a,b,n,mode,extra):
    m,s,err=moments(a,b,n,scores(mode,n))
    if mode==0:tests=[(-F(logi(F(k,100))[1],S)-F('.55'))*16 for k in (45,46,47)]
    elif mode==1:tests=[F(k,16)-16*F('.095') for k in (48,52,56,60,64)]
    else:tests=[F(k,16)-16*F('.03') for k in (24,28,32,36,40)]
    print('degree and exponent of Poisson allowance in bits, rounded up',
          *[(j,z.numerator.bit_length()-z.denominator.bit_length()+1) for j,z in enumerate(err) if j%4==0])
    for value in tests:
        t=ls.lo(value)
        res,k=joint.upper(m,s,t)
        print('mode, t floor 1e-6, half degree, upper x1e10',mode,(10**6*t)//1,k,ceilfrac(10**10*(res+extra)),flush=True)


def main():
    ls.constants()
    joint.check_partner()
    assert (39*7)**32>4*(32*8)**32
    assert 1*2**33<=4**32
    extra=joint.outside()+F(1,10**14)
    for a,b in [(F(1),F('0')),(F('1.025'),F('.08'))]:
        for mode in range(3):
            test(a,b,32,mode,extra if b else ls.tiny(F(1)))
    print("Radial test ceilings. These tests alone do not bound the nonlinear character.")


if __name__=='__main__':main()
