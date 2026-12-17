"""Rational Gaussian-mixture certificate for single-coordinate Fourier twists.
Run as part of site_pair.py with assertions enabled. No scipy or numpy.
"""
from fractions import Fraction as F
from functools import lru_cache
from math import comb, isqrt
from site_transform import (a,t,d,Z,S,NORM,core,exhi,box_map,check_basics)

# All fixed-point quantities called C,R,V etc. encode integer multiples of 1/D.
D=10**24
TA=int(t*D)
A0=int(a*D)
assert TA==t*D and A0==a*D
ET=F(1,10**25)
alpha=F(235,10**7)
gamma=F(94,100)
assert gamma**d*2**22<1

def ceildiv(x,y):
    assert y>0
    return -((-x)//y)

def up(x):
    return int(-((-x*D)//1))

def hi(x,y):
    return ceildiv(x*D,y)

def product(x,y):
    return ceildiv(x*y,D)

def root(x):
    return 1+isqrt(x*D)

def damp(x):
    # Upper bound e^(-x), from e^x >= (1+x/65536)^65536.
    assert x>=0
    y=D+(x>>16)
    for _ in range(16):
        y=y*y//D
    return hi(D,y)

def path(w1):
    # Nodes are (coefficient upper, Re l lower, Re l upper, Im l lower, Im l upper).
    # The unsplit atom, then the original integral on [0,1].
    yield D,0,0,0,0
    for i in range(80):
        u=i*D//80
        assert 80*u==i*D
        yield ceildiv(12*D*D-6*D*u+u*u,960*D),u,u+D//80,0,0
    # Two vertical-endpoint integrals with sqrt(l)=x +/- i*h*(x-1).
    for sign,h in ((1,3*D//5),(-1,min(D//2,3*TA*D//(25*w1)))):
        assert D//200<=h<=3*D//5
        assert (D*D-h*h)*TA > 2*D*h*w1 or sign>0
        speed=root(D+product(h,h))
        x=D
        while h*(x-D)<100*D**2:
            y=x+x//96
            gx=h*(x-D)//D
            gy=product(h,y-D)
            # A=x^2-g^2 increases on each ray.
            amin=(x*x-product(h,x-D)**2)//D
            amax=ceildiv(y*y-(h*(y-D)//D)**2,D)
            bl,bh=sorted((2*sign*x*gx//D,ceildiv(2*sign*y*gy,D)))
            if sign<0:
                bl=-(ceildiv(2*y*gy,D))
                bh=-(2*x*gx//D)
            assert 0<amin<=amax and bl<=bh
            # gamma(3/2) and gamma(5/2) give 1/sqrt(pi) and the 3/(16x).
            radius=root(ceildiv(y*y+gy*gy,D))
            invsqrt=hi(D,isqrt(31415*x*D//10000))
            pref=product(product(hi(radius,x),speed),invsqrt)
            pref=product(pref,D+hi(3*D,16*x))
            c=product(product(pref,damp(2*gx)),y-x)
            yield c,amin,amax,bl,bh
            x=y
        assert x<=22000*D

@lru_cache(None)
def contour(w0,w1):
    # Imaginary part may change sign. R>1 uniformly on both rays.
    den0=TA*TA+w0*w0
    den1=TA*TA+w1*w1
    assert 0<=w0<w1
    nodes=[]
    for c,l,r,b,e in path(w1):
        # For a positive numerator throughout, (t*l+w*b)/(t*t+w*w)
        # has its minimum at an endpoint. For the upper bound just use den0.
        p0=TA*l+w0*b
        p1=TA*l+w1*b
        assert min(p0,p1)>=0
        rl=A0+min(p0*D//den0,p1*D//den1)
        rh=A0+ceildiv((TA*r+max(w0*e,w1*e))*D,den0)
        # Independently enclose w/(t^2+w^2).
        low=min(w0*D**2//den0,w1*D**2//den1)
        high=max(ceildiv(w0*D**2,den0),ceildiv(w1*D**2,den1))
        if w0<=TA<=w1:
            high=hi(D,2*TA)
        yl=min(TA*b*D//den0,TA*b*D//den1)-product(high,r)
        yh=max(ceildiv(TA*e*D,den0),ceildiv(TA*e*D,den1))-low*l//D
        assert rl<=rh and yl<=yh
        mn=max(0,yl,-yh)
        mx=max(yh,-yl)
        # The full imaginary-part range on the real line.
        mx=min(mx,hi(root(ceildiv(r*r+max(abs(b),abs(e))**2,D))+max(abs(b),abs(e)),2*TA))
        assert mn<=mx
        nodes.append((c,rl,rh,mn,mx))
    return nodes

def bins(u0,u1,w0,w1):
    for c,r,R,l,h in contour(w0,w1):
        low=max(0,l-u1,u0-h)
        high=u1+h
        q=ceildiv(high*high,r)
        # V=2(R+I^2/R), convex in R, so endpoints suffice.
        top=2*max(r+q,R+ceildiv(high*high,R))
        a0=ceildiv(c*D*D,r*r+low*low)
        a1=hi(2*c,r)
        a2=product(4*c,D+hi(q,r))
        yield top,a0,a1,a2

def costs(binslist,b,f,delta=0):
    # delta is 0,1/8 or 1/4. Use powers of V/b.
    assert delta in (0,1,2)
    h0=m0=m1=m2=0
    for v,c0,c1,c2 in binslist:
        if v<=b:
            fac=damp(f*(b-v)//v)
            h0+=product(min(c0,hi(c1,v)),fac)
            continue
        h0+=min(c0,hi(c1,b))
        x=b*D//v
        if delta:
            # (V/b)^delta
            q=root(root(hi(v,b)))
            if delta==1:
                q=root(q)
            # min of (1-1/r)*delta and max_{r>=1}(r^delta-1)/r.
            cap=ceildiv(delta*(8-delta)**(8//delta-1)*D,8**(8//delta))
            m0+=product(hi(c1,b),min(cap,ceildiv(delta*(D-x),8)))
            m1+=product(c1,q-x)
            m2+=product(c2,q-x*x//D)
        else:
            m1+=product(c1,D-x)
            m2+=product(c2,D-x*x//D)
    # ET bounds both extreme tails, even with the fractional power.
    return tuple(F(x,D)+ET for x in (h0,m0,m1,m2))

@lru_cache(None)
def theta(m,m2,lam):
    # m,m2 are rounded-up integer units (1/100 for m and 1 for m2).
    # m2 is raised if necessary so the overlap estimate applies.
    u=F(m,100)**2
    v=max(F(m2),u)
    alpha1=alpha/(1-lam)**2
    N=2**64
    low=ceildiv((u*alpha1).numerator*N,(u*alpha1).denominator)
    inc=(v-u)*alpha1/d
    step=ceildiv(inc.numerator*N,inc.denominator)
    total=N
    for k in range(1,d+1):
        top=comb(d,k)*(d+3*k)*(low+k*step)**k
        total+=ceildiv(top,d*N**(k-1))
    return F(total,N)

def ceil(x):
    return int(-((-x)//1))

@lru_cache(None)
def penalty(b,delta,lam):
    j=d*delta//8
    if not j:
        return F(1)
    assert 0<lam<1
    # For an extra coordinate shift use the interpolation cost c/(4b).
    return (j*b/(F("2.71828")*lam*648*gamma))**j*exhi(lam*649/(4*b))

def theta_cost(q,b,values,delta,lam,count=1):
    _,e0,e1,e2=values
    H=q*F(Z[1],S)
    m0=H+e0
    m1=H*b+e1
    m2=H*b*b+e2
    mass=F(160000000)*(m0/F(Z[0],S))**d
    factor=theta(ceil(100*m1/m0),ceil(m2/m0),lam)
    return factor*mass*penalty(b,delta,lam)/count**(d*delta//8)

def zone(i,j):
    # Bounds on the absolute angular frequencies in 1/8,1/4 units.
    q=box_map()[i,j]
    return q

def partitions():
    # The outer u grid can be coarser where all q are small.
    edges=list(range(13))+[16,20,24,28,32,40,48,56,64,80,88,96,104,112,120,128]
    for j in range(36):
        for a,b in zip(edges,edges[1:]):
            yield a,b,j

def choose(a,b,j):
    raw=max(zone(i,j) for i in range(a,b))
    if raw<=F(".2") and a>=96:
        return F(".2"),F(".38")
    if raw<=F(".25") and a>=72:
        return F(".25"),F(".4")
    if raw>F(".98"):
        cap=min(F(1),F(ceil(raw*200),200))
    elif raw>F(".80"):
        cap=F(ceil(raw*100),100)
    elif raw>F(".69"):
        cap=F(ceil(raw*50),50)
    elif raw>F(".45"):
        cap=F(ceil(raw*20),20)
    else:
        cap=F(45,100)
    h=max(cap,F(".73") if cap>F(".65") else cap+F(".06"))
    return cap,h

def bases(q):
    if q>F(".94"):
        return [F(x,4) for x in range(17,37)]
    if q>F(".83"):
        return [F(x,2) for x in range(11,33)]
    if q>F(".78"):
        return list(map(F,range(10,21)))
    return list(map(F,[14,16,18,20,22,24,26,28,30,32,34,36,40]))

@lru_cache(None)
def height(q,cap,b):
    for f in (F(21,10),F(2),F(9,5),F(3,2),F(6,5),F(1)):
        if core(q,b,f,cap):
            return f
    return None

def cell(a,bb,j,split=1):
    cap,h=choose(a,bb,j)
    binslists=[]
    for k in range(split):
        w0=(j*split+k)*D//(4*split)
        w1=ceildiv((j*split+k+1)*D,4*split)
        binslists.append(list(bins(a*D//8,bb*D//8,w0,w1)))
    def get(b,f,delta=0):
        scores=[costs(z,up(b),up(f),delta) for z in binslists]
        return tuple(map(max,zip(*scores)))
    for b in bases(h):
        f=height(h,cap,b)
        if f is None:
            continue
        state=get(b,f)
        if state[0]>h*F(Z[0],S):
            continue
        raw=theta_cost(h,b,state,0,F(0))
        p,q=raw,raw
        arg=0,0
        if raw>F(1,10**22):
            for delta in (1,2):
                val=get(b,f,delta)
                for m in (50,60,65,70,75,80,84):
                    lam=F(m,100)
                    test=theta_cost(h,b,val,delta,lam)
                    if test<p:
                        p=test
                        arg=delta,m
                    q=min(q,test/(2**(delta*32)))
        return p,q,(cap,h,b,f,state[0]/F(Z[0],S),arg)
    return F(1),F(1),("no scale",cap,h)


def certificate():
    check_basics()
    # Last two rays, including all weights of degree <= 9/4.
    assert 4*882**2*30*22000**10*200*exhi(-100)**2 < ET
    assert exhi(-1)*F("2.71828")<1
    # The alpha and Bessel constants in discrete_pair.basic also apply.
    assert alpha==F(235,10**7)
    p0=q0=F(0)
    coverage=set()
    for a,b,j in partitions():
        p,q,info=cell(a,b,j,split=2 if j<=8 and a<10 else 1)
        assert p<ONE_GAP and q<TWO_GAPS,(a,b,j,float(p),float(q),info[:4])
        p0=max(p,p0)
        q0=max(q,q0)
        for i in range(a,b):
            coverage.add((i,j))
        if b==128 and j%6==0:
            print("covered through w",float(F(j+1,4)),"max errors",float(p0),float(q0),flush=True)
    assert coverage==set(box_map()) and len(coverage)==128*36
    print("PASS per-frequency dual bounds in 1008 groups",float(p0),float(q0))

ONE_GAP=F(1,10**14)
TWO_GAPS=F(1,10**19)

if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    certificate()
