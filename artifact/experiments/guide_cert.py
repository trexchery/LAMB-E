"""Certificate of a finite positive test with all signed label collisions.
The user-facing statements require the analytic comparison in T2-ROW.
No assumption or claim of an unconditional fifth-predicate probability.
"""
from fractions import Fraction as F
from math import factorial as fact,comb,isqrt,lcm
from functools import lru_cache
from pathlib import Path
import sys
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'reviews'/'tent-submission'/'alternative-acceptance'))
import direct_check as dc
sys.path.insert(0,str(ROOT/'reviews'/'tent-submission'/'range-final'))
import fourier_zero as fz

if not __debug__:
    raise RuntimeError("run with assertions enabled")


def complex_product(a,b):
    r,i=a
    s,j=b
    v=dc.V
    return ([x-y for x,y in zip(v(r,s),v(i,j),strict=True)],
            [x+y for x,y in zip(v(r,j),v(i,s),strict=True)])


def vaaler(N):
    assert 30<=N<=120
    S=dc.S
    unit=2**54
    z=dc.upper(F(unit,2*N))+4*N
    a=[0]
    b=[0]
    for j in range(1,N):
        y=dc.pi*j/N
        yy=round(y*y*S)
        A=B=0
        for i in range(45,-1,-1):
            A=((-1)**i*S)//fact(2*i)+A*yy//S
            B=((-1)**i*S)//fact(2*i+1)+B*yy//S
        s=y*B/S
        assert s>F(1,250)
        h=unit*((1-F(j,N))*F(A,S)/s+1/dc.pi)/(2*N)
        assert abs(h-round(h))<F(1,2)-F(1,10**20)
        a.append(round(F(unit*(N-j),2*N*N)))
        b.append(round(h))
    return F(z,unit),a,b,unit


def high_powers(R,L,a,b,unit):
    # Uniform density 1/R. A_j,j+h = R v_h/(R-h) for L<h<N.
    assert L<len(a)<=R
    den=lcm(*(R-j for j in range(L+1,len(a))))
    H=unit*den
    a=[a[i]*R*(den//(R-i)) if i>L else 0 for i in range(len(a))]+[0]*(R-len(a))
    b=[b[i]*R*(den//(R-i)) if i>L else 0 for i in range(len(b))]+[0]*(R-len(b))
    def site(i):
        return [(j,a[abs(j-i)],b[abs(j-i)]*(1 if j>=i else -1))
                for j in range(R) if a[abs(j-i)] or b[abs(j-i)]]
    row=[site(i) for i in range(R)]
    U=[[int(i==j) for i in range(R)] for j in range(R)]
    V=[[0]*R for _ in range(R)]
    yield ([1],[0]),1
    for degree in range(1,5):
        X=[[0]*R for i in range(R)]
        Y=[[0]*R for i in range(R)]
        for i in range(R):
            for h,(re,im) in enumerate(zip(U[i],V[i],strict=True)):
                if not re and not im:continue
                for j,r,t in row[h]:
                    X[i][j]+=re*r-im*t
                    Y[i][j]+=im*r+re*t
        U,V=X,Y
        assert all(U[i][j]==U[j][i] and V[i][j]==-V[j][i]
                   for i in range(R) for j in range(R))
        x=[sum(U[i][i+k] for i in range(R-k)) for k in range(R)]
        y=[sum(V[i][i+k] for i in range(R-k)) for k in range(R)]
        yield (x[:0:-1]+x,[-u for u in y[:0:-1]]+y),R*H**degree


@lru_cache(None)
def weight(t,k):
    return dc.E(t*(k*k+F(2*14*17,1024)*k))


def joint(N,R,L,t,K):
    assert (K*L+R)**2+3*R**2<=512**2 and K<=14
    mu,a,b,unit=vaaler(N)
    rad=[F(1+isqrt(x*x+y*y),unit) for x,y in zip(a,b,strict=True)]
    budget=mu+2*sum(rad[j] if j<=L else rad[j]*R/(R-j) for j in range(1,N))
    assert budget<=F(5,2)
    low=(a[L:0:-1]+a[:L+1],[-j for j in b[L:0:-1]]+b[:L+1])
    moments={}
    norm={}
    for j,(p,h) in enumerate(high_powers(R,L,a,b,unit)):
        for i in range(K+1-j):
            x,y=p
            k=len(x)//2
            assert len(x)==2*k+1 and y[k]==0
            assert x[::-1]==x and y[::-1]==[-u for u in y]
            moments[i,j]=F(x[k],h)
            q=abs(x[k])
            for m in range(1,k+1):
                d=x[m+k]**2+y[m+k]**2
                if d:q+=2*weight(t,m)*F(isqrt(d*2**120)+1,2**60)
            norm[i,j]=dc.ceilto(q*F(1,h),10**52)
            p=complex_product(p,low)
            h*=unit
    assert moments[1,0]==moments[0,1]==moments[1,1]==0
    return mu,moments,norm


def design(mu,m,k):
    z=F(128,26)-1650*mu/26
    b2=F(round(m[0,2]*512*dc.v/26**2*10**6),10**6)
    D,C=fz.design(z,b2,k)
    bd=fz.add(D,fz.mul([z,-1],C))
    while bd[-1]==0:bd.pop()
    fz.positive(C)
    fz.positive(bd)
    Q=[fz.add([1],fz.mul([-z,1],D)),fz.add(D,fz.mul([-z,1],C)),C]
    P=[[0] for _ in range(5)]
    for a,A in enumerate(Q):
        for b,G in enumerate(Q): P[a+b]=fz.add(P[a+b],fz.mul(A,G))
    assert all(len(p)+j<=2*k+1 for j,p in enumerate(P))
    return {(i,j):a for j,p in enumerate(P) for i,a in enumerate(p) if a}


@lru_cache(None)
def rms(j):
    w=dc.sqrt(1/(2*dc.pi*dc.v))
    return dc.sqrt(sum((1 if a==0 else 2)*w*dc.E(-F(a*a,2)/dc.v)*a**(2*j)
                       for a in range(18)))


def absolute_price(P,mu,norm,t,K):
    # All products nonnegative, with outward rounding.
    up=lambda z:dc.ceilto(z,2**224)
    X={(i,j):up(r*rms(i+j)/(26**(i+j)*fact(i)*fact(j)))
       for (i,j),r in norm.items()}
    def product(A,B):
        return {(i,j):up(sum(A.get((a,b),0)*B.get((i-a,j-b),0)
                             for a in range(i+1) for b in range(j+1)))
                for i,j in norm}
    for _ in range(9):
        X=product(X,X)
    assert 512*16822<3300**2
    T={(i,0):up(((217+1650*mu)/26)**i/fact(i)) for i in range(K+1)}
    H=product(X,T)
    price=dc.sqrt(2)*dc.E(4*t)*sum(abs(x)*H[i,j]*fact(i)*fact(j)
                                    for (i,j),x in P.items())
    L=0
    while price*dc.E(-F(L))>=1: L+=1
    print("absolute multiplier strict upper exp",L,"log diagnostic",__import__('math').log(price))
    return L


def zero_stats(P,mu,m,d,K):
    # Include the constant term at each site for the replica series.
    U={(i,j):sum(comb(i,h)*mu**(i-h)*m[h,j] for h in range(i+1))
       /(26**(i+j)*fact(i)*fact(j)) if i+j<=K else F(0) for i,j in fz.I}
    M,J=fz.replicas(U,d)
    delta=1650*mu/26
    out=[]
    for r in range(K+1):
        entries=[]
        for i,j in fz.I:
            h=sum(P.get((l,j),0)*comb(l,r)*comb(l-r,i)*(-delta)**(l-r-i)
                  for l in range(i+r,K+1))
            if h: entries.append((i,j,h*fact(i)*fact(j)))
        assert sum(abs(u) for _,_,u in entries)<2**34
        a,b,c=fz.stats(M,J,entries)
        # fz.stats has at least 2^-84 slack on h if the list is nonempty.
        print('H',r,'mean sd upper and covariance lower times 1e12',
              dc.upper(a*10**12),dc.upper(b*10**12),(c*10**12)//1)
        out.append((a,b,c))
    return out


profiles=[
    (68,95,17,7,'0.0015'),
    (73,100,19,7,'0.00125'),
    (83,110,21,7,'0.001'),
    (63,90,15,7,'0.0018'),
    (53,80,13,7,'0.0022'),
    (68,104,17,6,'0.0015'),
]


def run(profile,d):
    N,R,L,k,s=profile
    t=F(s)
    print("N,R,L,k,t",*profile,flush=True)
    mu,m,norm=joint(N,R,L,t,2*k)
    P=design(mu,m,k)
    price=absolute_price(P,mu,norm,t,2*k)
    stats=zero_stats(P,mu,m,d,2*k)
    return price,stats


if __name__=='__main__':
    d=fz.proposal()
    for profile in profiles:
        run(profile,d)
    print("End of finite guide calculations. No fifth-test probability asserted.")
