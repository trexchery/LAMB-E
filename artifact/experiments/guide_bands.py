"""A signed label count by approximate squared length with exact upper prices.
No floating value enters a certificate. See T2-ANGULAR for the first-slot
conditions needed in addition to these counts.
"""
from fractions import Fraction as F
from math import factorial as fac, isqrt, log
from functools import lru_cache
import guide_cert as g

dc=g.dc
BITS=208
S=1<<BITS
K=14
Q=512
V=dc.v*Q
d=Q//2


def up(x):
    return dc.upper(x*S)


def trim(a):
    while a and a[-1]==0:
        a.pop()
    return a


@lru_cache(None)
def moment(r,direct):
    if direct:
        w=dc.sqrt(1/(2*dc.pi*dc.v))
        return sum((1 if j==0 else 2)*j**r*w*dc.E(-F(j*j,2)/dc.v) for j in range(18))
    return dc.sqrt(dc.v**r*fac(2*r)/(2**r*fac(r)))


def sites(profile,step,cap):
    N,R,L,k,_=profile
    assert 2*k<=K and L<N and R-1<=2*(N-1) and (K*L+R)**2+3*R**2<=512**2
    mu,a,b,unit=g.vaaler(N)
    low=(a[L:0:-1]+a[:L+1],[-j for j in b[L:0:-1]]+b[:L+1])
    M={}
    H={}
    for j,(p,h) in enumerate(g.high_powers(R,L,a,b,unit)):
        for i in range(2*k-j+1):
            x,y=p
            m=len(x)//2
            assert x==x[::-1] and y==[-u for u in y[::-1]]
            M[i,j]=F(x[m],h)
            v=[0]*(cap+1)
            for w in range(m+1):
                r=x[m+w]**2+y[m+w]**2
                if r:
                    assert w<=i*L+j*(N-1)
                    v[min(cap,(2*w*w+step)//(2*step))]+=(1 if not w else 2)*(1+isqrt(r<<120))
            H[i,j]=[F(vv,h<<60) for vv in trim(v)]
            h*=unit
            p=g.complex_product(p,low)
    P=g.design(mu,M,k)
    return mu,H,{k:abs(c)*fac(k[0])*fac(k[1]) for k,c in P.items()}


def product(A,B,keys,cap):
    # Bins 0 through cap-1 are exact before rounding back to S. All larger
    # indices, including pre-existing overflows, are charged to cap.
    sa={k:sum(v) for k,v in A.items()}
    sb=sa if A is B else {k:sum(v) for k,v in B.items()}
    bound=sum(sa.values())*sum(sb.values())
    w=max(1,(bound.bit_length()+7)//8)
    assert 1<<(8*w)>bound
    def pack(T):
        return {k:int.from_bytes(b''.join(x.to_bytes(w,'little') for x in v[:cap]),'little')
                for k,v in T.items()}
    U=pack(A)
    W=U if A is B else pack(B)
    mask=(1<<(8*w*cap))-1
    out={}
    for i,j in keys:
        x=z=0
        for a in range(i+1):
            for b in range(j+1):
                l=(a,b)
                r=(i-a,j-b)
                if l not in A or r not in B:continue
                if A is B and l>r:continue
                factor=2 if A is B and l!=r else 1
                x+=factor*(U[l]*W[r])
                z+=factor*sa[l]*sb[r]
        u=(x&mask).to_bytes(cap*w,'little')
        t=[int.from_bytes(u[h:h+w],'little') for h in range(0,len(u),w)]
        t.append(z-sum(t))
        assert t[-1]>=0
        out[i,j]=[(a+S-1)>>BITS for a in trim(t)]
    return out


def histogram(profile,mhp,cap,direct):
    mu,H,P=mhp
    k=profile[3]
    X={}
    for (i,j),h in H.items():
        w=moment(i+j,direct)/(26**(i+j)*fac(i)*fac(j))
        X[i,j]=[up(w*t) for t in h]
    for _ in range(9):
        X=product(X,X,H,cap)
    q=((142 if direct else 217)+1650*mu)/26
    T={(i,0):[up(q**i/fac(i))] for i in range(2*k+1)}
    Y=product(X,T,P,cap)
    out=[0]*(cap+1)
    for key,p in P.items():
        v=up(p)
        for i,x in enumerate(Y[key]):
            out[i]+=x*v
    # Price first polynomial parity, and for direct also second-slot
    # normalisation and the height of w/R_B^14.
    unit=F(5,2)*(1+F(1,1<<355)) if direct else dc.sqrt(F(2))
    return [unit*F(x,S*S) for x in out]


def prerequisites():
    assert dc.E(183)*F(40**14,2**360)*F(20,19)**264<1
    assert (1+F(29,100)**2)*12289**2*260/(d*V)<142**2
    assert F(2718,1000)*dc.E(F(-1))<1


@lru_cache(None)
def ratebound(alpha,L):
    if not L:return F(0)
    assert 0<L<=16
    x=sum(L**i/(fac(i)*(1+alpha*i)) for i in range(160))
    x+=2*L**160/fac(160)
    l=0
    h=10001
    assert x*dc.E(-L*F(h,10000))<1
    while h-l>1:
        mid=(l+h)//2
        if x*dc.E(-L*F(mid,10000))<1:h=mid
        else:l=mid
    return F(h,10000)


def charge(z,m,alpha,t,c):
    # Uniform for true squared length <=z and l1 <=m.
    L=F(2*c*m*m,d)
    h=ratebound(alpha,L)
    displacement=4*(t+c)+F(28*17,1024)*t*m+F(28,1024)*c*dc.sqrt(V*z/(2*F('2.718')*alpha))
    # (1+alpha)^(1/32) <= 1 + alpha/32 by concavity.
    rem=2*c*z*(1+alpha/32)-183
    assert rem<=512
    return dc.E(t*z+dc.ceilto(displacement,10**12))*dc.sqrt(dc.E(2*c*z*h)+dc.E(rem))


def upperlog(x):
    # The integer result is certified in tenths, even though its initial
    # estimate comes from a diagnostic float.
    a=round(10*log(x))
    while x*dc.E(F(-a,10))>=1:a+=1
    return a


# Upper exclusive binned length, alpha, 10^5 t, 10^5 c.
policies=(
    (10240,125,25,350),
    (17920,125,25,300),
    (25600,75,8,240),
    (33280,75,8,200),
    (40960,75,8,175),
    (48640,75,8,154),
    (56320,75,8,140),
    (64000,75,8,120),
)


def run(ix,step=128):
    pr=g.profiles[ix]
    n,R,l,k,_=pr
    top={0:40960,1:48640,2:64000,5:40960}[ix]
    assert all(h%step==0 for h,*_ in policies)
    cap=top//step
    print("profile,step,cutoff",pr,step,top,flush=True)
    mhp=sites(pr,step,cap)
    A=histogram(pr,mhp,cap,False)
    B=histogram(pr,mhp,cap,True)
    print("uniform total and direct overflow strict upper logs x10",upperlog(sum(A)),upperlog(B[-1]),flush=True)
    acc=F(0)
    lo=0
    for hi,r,a,b in policies:
        if hi>top:break
        p=F(r,100)
        t=F(a,100000)
        c=F(b,100000)
        sub=F(0)
        for i in range(lo//step,hi//step):
            z=step*(i+7)
            m=min(isqrt(K*z),(K-4)*l+4*(n-1))
            sub+=A[i]*charge(z,m,p,t,c)
        print("exclusive stop, price x10, direct remaining x10",hi,upperlog(sub),upperlog(sum(B[hi//step:])),flush=True)
        acc+=sub
        lo=hi
    assert lo==top
    print("combined subtotal x10",upperlog(acc),flush=True)


if __name__=='__main__':
    prerequisites()
    for ix in [1,2,0,5]:
        run(ix)
    print("No coverage, complete loss, or crossing assertion.")
