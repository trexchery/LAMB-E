"""Integer/rational certificate. No use of external packages. Run with assertions."""
from fractions import Fraction as F
from math import comb, factorial as fac, isqrt
from functools import lru_cache
import sys
if not __debug__: raise RuntimeError('assertions required')
v=F(134569,8192)
B=1<<240
def up(x): return -(-x.numerator//x.denominator)
def sq(x):
    assert isinstance(x,(int,F)) and x>=0
    return F(1+isqrt(int(x*B**2)),B)
def fixed(x): return F(int(B*x),B)
# long integers. exp(-x), 0<=x<=600, by interval powering.
def negexp(x):
    assert 0<=x<=600
    x=F(x,1024)
    t=s=F(1)
    for i in range(1,69):
        t=fixed(-t*x/i)
        s+=t
    lo,hi=int(s*B)-200,int(s*B)+200
    assert fac(69)>B
    for i in range(10):
        lo,hi=lo*lo//B,(hi*hi+B-1)//B
    return F(max(0,lo),B),F(hi,B)
def atan(d):
    return sum(F((-1)**k,(2*k+1)*d**(2*k+1)) for k in range(64))
pi=fixed(16*atan(5)-4*atan(239))
eps=F(1,2**230)
assert 16*B < 5**129
# atan remainder smaller than one grid, pi within eps.
def proposal():
    table=[6450,6257,5712,4905,3963,3014,2157,1452,919,549,307,162,81,37,17,7,3,1]
    assert table[0]+2*sum(table[1:])==65536 and sum(table[1::2])==16384
    z=sq(2*(pi+eps)*v)
    d=[fixed(negexp(F(j*j,2)/v)[0]/z) for j in range(129)]
    assert d[17]>0
    # one-coefficient density moments lower samples; errors bounded in notes
    w=[F(i,65536) for i in table]
    for t,k in [(F(6,5),24),(F(5,4),26),(F(13,10),28),(F(27,20),29),(F(3,2),30)]:
        u=sum((1 if j==0 else 2)*w[j]*(w[j]/d[j])**k for j in range(18))
        bound=F(k**k,(k+1)**(k+1))*F(up(u*B),B)**1024/t**k
        print('cutoff',t,'remainder in 1e-10, upper',up(bound*10**10))
        if t==F(5,4): assert bound<F(1,1800)
    return [d[0]*(j==0)+2*sum(d[i]*i**j for i in range(1,129)) for j in range(31)]

def trig(j,N):
    # pi*j/N in (0, pi/2]. Errors <2^-215 even after dividing by sin.
    rev=2*j>N
    x=pi*min(j,N-j)/N
    x2=fixed(x*x)
    a=b=F(1)
    for k in reversed(range(1,49)):
        a=1-fixed(x2*a/(2*k*(2*k-1)))
        b=1-fixed(x2*b/(2*k*(2*k+1)))
    assert 2**97*B<fac(97) and b*x>F(1,100)
    return (-a if rev else a)/(b*x)
# polynomial multiplication in one variable
def mul(a,b):
    c=[0]*(len(a)+len(b)-1)
    for i,u in enumerate(a):
        for j,w in enumerate(b): c[i+j]+=u*w
    return c
def add(a,b):
    return [(a[i] if i<len(a) else 0)+(b[i] if i<len(b) else 0) for i in range(max(len(a),len(b)))]
def scaled(a,r): return [x*r for x in a]
def moment(p):
    return sum(p[j]*F(fac(j),2**(j//2)*fac(j//2)) for j in range(0,len(p),2))
def solve(a):
    n=len(a)
    for i in range(n):
        assert a[i][i]>0
        a[i]=scaled(a[i],F(1,a[i][i]))
        for j in range(n):
            if j!=i: a[j]=add(a[j],scaled(a[i],-a[j][i]))
    return [row[-1] for row in a]
def positive(p):
    # exact Bernstein subdivision on [0,1] for (1-u)^d p(+-u/(1-u))
    def split(c,level):
        if min(c)>0: return
        assert level<36, 'failed global positivity'
        a,b=[c[0]],[c[-1]]
        while len(c)>1:
            c=[(x+y)/2 for x,y in zip(c,c[1:])]
            a.append(c[0]); b.append(c[-1])
        split(a,level+1); split(b[::-1],level+1)
    for sign in [-1,1]:
        split([F(x*sign**j,comb(len(p)-1,j)) for j,x in enumerate(p)],0)
def design(z,b2,k=7):
    # reference modelling only fixes rational coefficients. Proof uses positivity and measured moments.
    a=[([1],[0],[0])]
    assert 4<=k<=7
    even=k%2==0
    for i in range(k-even):
        a.append(([0]*i+[-z,1],[0]*i+[1],[0]))
    for i in range(k-2+even):
        a.append(([0]*i+[b2],[0]*i+[-z,1],[0]*i+[1]))
    if even:
        x,y,g=a[-1]
        a[-1]=add(x,[0]*(k-1)+[-z,1]),add(y,[0]*(k-1)+[1]),g
    H=[[moment(mul(A,U))+b2*moment(mul(D,V))+2*b2*b2*moment(mul(C,W)) for U,V,W in a] for A,D,C in a]
    u=solve([r[1:]+[-r[0]] for r in H[1:]])
    def unpack(u):
        D,C=u[:k-even],u[k-even:]
        if even:D.append(C[-1])
        slope=add(D,mul([z,-1],C))
        if even: assert slope.pop()==0
        return D,C,slope
    for it in range(30):
        u=[F(round(x*10**15),10**15) for x in u]
        D,C,slope=unpack(u)
        try:
            positive(C); positive(slope)
            break
        except AssertionError:
            def at(h,t): return sum(r*t**i for i,r in enumerate(h))
            grid=[F(t,32) for t in range(-320,321)]+[F(1024,t) for t in range(-102,103) if t]
            score,j,x=min((at(h,t)/(1+t**4),j,t) for j,h in [(1,C),(2,slope)] for t in grid)
            score=at(unpack(u)[j],x)
            if it in (0,5,15,29):print('adjust',it,j,x,score)
            a=[at(unpack([int(i==l) for i in range(len(u))])[j],x) for l in range(len(u))]
            d=solve([r[1:]+[b] for b,r in zip(a,H[1:])])
            u=add(u,scaled(d,(F(1,5000)+x**4/100000-score)/sum(s*t for s,t in zip(d,a))))
    else: raise ArithmeticError('design failed')
    positive(C);positive(slope)
    print('D,C in 1e-15',*[int(t*10**15) for t in D+C])
    print("Gaussian design in 1e-9, upper",up(sum(x*y*t for x,r in zip([1]+u,H) for y,t in zip([1]+u,r))*10**9))
    return D,C
# dyadic complex Fourier arrays, indexed by signed frequencies from -m to m
def times(a,b):
    x,y=[0]*(len(a)+len(b)-1),[0]*(len(a)+len(b)-1)
    for i,(r,s) in enumerate(a):
        if r or s:
            for j,(p,q) in enumerate(b):
                x[i+j]+=r*p-s*q
                y[i+j]+=r*q+s*p
    return list(zip(x,y))
def powers(a,n):
    p=[[(1,0)],a]
    for _ in range(2,n+1): p.append(times(a,p[-1]))
    return p
def dot0(a,b):
    if len(a)>len(b): return dot0(b,a)
    d=(len(b)-len(a))//2
    return sum(r*b[j+d][0]+s*b[j+d][1] for j,(r,s) in enumerate(a))
I=[(a,b) for a in range(15) for b in range(5) if a+b<=14]
def fourier(N,L):
    S=2**64
    x=[(0,0)]*(2*L+1)
    y=[(0,0)]*(2*N-1)
    x[L]=(up(F(S,2*N))+4*N,0)
    for j in range(1,N):
        t=F(j,N)
        r=round(S*(1-t)/(2*N))
        s=round(S*((1-t)*trig(j,N)+1/pi)/(2*N))
        a,m=(x,L) if j<=L else (y,N-1)
        a[m+j],a[m-j]=(r,s),(r,-s)
    X,Y=powers(x,14),powers(y,4)
    moments={(a,b):F(dot0(X[a],Y[b]),(26*S)**(a+b)*fac(a)*fac(b)) for a,b in I}
    def moduli(z):
        return [isqrt(r*r+s*s)+1 if r or s else 0 for r,s in z[len(z)//2:]]
    return moments,moduli(x),moduli(y)
def replicas(U,d):
    # exponential moments in 2 or 4 variables and the energy derivative in two
    indices=[a+b for a in I for b in I]
    def mat(u): return [int(B*t) for t in u]
    M=mat(U[a,b]*U[c,e]*d[a+b+c+e] for a,b,c,e in indices)
    J=mat(U[a,b]*d[a+b+2] for a,b in I)
    # l1 multiplication bound for total approximation error of moments
    err=2**80
    jerr=2**80
    # convolution in truncated power series, table of unordered pairs
    def rows(L):
        where={t:i for i,t in enumerate(L)}
        ans=[[] for _ in L]
        for i,t in enumerate(L):
            for j in range(i+1):
                k=where.get(tuple(x+y for x,y in zip(t,L[j])))
                if k is not None: ans[k].append((i,j,1 if i==j else 2))
        return ans
    # product of two two-variable convolutions
    s=rows(I); n=len(I)
    for step in range(9):
        m=M[::n]
        jerr=2*((sum(map(abs,m))+err)*jerr+sum(map(abs,J))*err+B-1)//B+len(J)
        J=[2*sum(m[i]*J[j]+(m[j]*J[i] if i!=j else 0) for i,j,_ in r)//B for r in s]
        M2=[]
        for r in s:
            for t in s:
                val=0
                for i,j,f in r:
                    p,q=i*n,j*n
                    for k,l,g in t:
                        val+=f*(M[p+k]*M[q+l]+(M[p+l]*M[q+k] if g==2 else 0))
                M2.append(val//B)
        err=((2*sum(map(abs,M))+err)*err+B-1)//B+len(M)
        M=M2
        assert sum(map(abs,J)) < B*10**9
    print('EGF state error numerator (2^-240 units)',err)
    assert err<2**120
    assert jerr<2**146
    return {i:F(x,B) for i,x in zip(indices,M)},{i:F(x,B) for i,x in zip(I,J)}
def poly(N,L,U,k=7):
    delta=F(824,26*N)
    z=F(12799,2600)-delta
    b2=F(round(2*U[0,2]*512*v*10**6),10**6)
    print('N,L,z,b2,k',N,L,z,b2,k)
    D,C=design(z,b2,k)
    Q=[add([1],mul([-z,1],D)),add(D,mul([-z,1],C)),C]
    P=[[0] for _ in range(5)]
    for a,A in enumerate(Q):
        for b,G in enumerate(Q): P[a+b]=add(P[a+b],mul(A,G))
    A={}
    for r in range(15):
        A[r]=[(i,j,fac(i)*fac(j)*sum(p[k]*comb(k,r)*comb(k-r,i)*(-delta)**(k-r-i) for k in range(i+r,len(p)))) for i,j in I if (p:=P[j]) and len(p)>i+r]
        assert sum(abs(u) for _,_,u in A[r])<2**34
    return A
def stats(M,J,A):
    if not A:return F(0),F(0),F(0)
    errors=F(1,2**50)
    h=sum(a*M[i,j,0,0] for i,j,a in A)
    cross=sum(a*J[i,j] for i,j,a in A)
    second=sum(a*b*M[i,j,k,l] for i,j,a in A for k,l,b in A)
    var=second-h*h
    assert abs(h)<1
    small=F(1,2**84)
    variance_error=3*small+F(sum(abs(x) for _,_,x in A)**2,2**120)
    assert var+variance_error>0
    return h+small,sq(var+variance_error),cross-h*512*v-errors
def transverse():
    # moments of the normalized offset with the truncated reciprocal
    q=12289
    d=256
    T=768
    c2=F(q*q,d*d*26*26*512)/v
    assert d*512*v*F(72107278641426,2**32)/q**2 < 240
    assert F(16822,2)/v<513
    # D_i>1/114, at most one D_i<1/60
    assert 114+F(255**2,513)>240 and 120+F(254**2,513)>240
    assert 26*sq(c2)*(11*negexp(F(T,114))[1]+255*8*negexp(F(T,60))[1]) < F(1,100)
    assert F(21,10)**32>2**33
    assert (1+T)<1024 and 11*28*33<32*340
    assert (2*d*sq(c2)*sq(T)*F(21,10))**28<2**270
    assert negexp(F(6))[1]*384<1 and negexp(F(1))[1]<F(1,2)
    def block(j):
        if j==0:return F(1)
        R=F(1) if j==1 else F(7) if j==2 else (F(1,2)+F(1,j-2))*384**(j-2)
        return c2**j*R/(4**j*fac(j)*fac(j+1))
    a=[block(i) for i in range(15)]
    for _ in range(8): a=mul(a,a)[:15]
    return [fac(2*i)*u+F(1,2**80) for i,u in enumerate(a)]
def evaluate(H,A,wx,wy):
    # D normalized on both odd cosets.
    p=F(11061,100000)
    M=transverse()
    V=1024*v*v+F(1,2**70)
    mu,sd,cv=H[0]
    assert cv>0 and mu>0
    beta=cv/V
    # S gives a favourable covariance with the common direction
    Z=[p*(mu+beta*(8411-512*v))+sq(p*(1-p)*(sd**2-cv**2/V)/2)]
    L=F(16789,1024*26*26)
    mu,sd,cv=H[1]
    assert mu>0
    assert cv>0
    beta=cv/V
    Z.append(L*min(p*mu+sq(2*p)*sd,p*(mu+beta*(8411-512*v))+beta*sq(p*V/2)+sq(2*p*(sd**2-cv**2/V))))
    for i,(mu,sd,cv) in enumerate(H[2:],2):
        assert mu>=0
        Z.append(mu*min(M[i],sq(L*p*M[2*i-1]))+sd*sq(min(M[2*i],2*L*M[2*i-1])))
    print('offset normalized moment upper x 10^12 (orders 2..28)',*[up(x*10**12) for x in M[1:]])
    print('contributions in 1e-10, upper',*[up(a*10**10) for a in Z])
    total=sum(Z)
    print('zero character upper 1e-10',up(total*10**10))
    print('transfer and union incl remainder /1e8',up((F(501766,10**9)+2560*(1+F(1,2**300))*total)*10**8))
    print('wx,wy upper in thousandths',up(wx*1000),up(wy*1000))
    for rscale in (1,5):
        budget=sum(abs(z)*rscale**r*(wx*1880/26)**i*(wy*1880/26)**j/(fac(i)*fac(j)) for r in A for i,j,z in A[r])
        print('Wiener upper at t scale',rscale, 'bits',up(budget).bit_length())
    return total
def main(N,L,k=7):
    assert 1<L<N<=256
    d=proposal()
    U,X,Y=fourier(N,L)
    wx,wy=[F(2*sum(t)-t[0],2**64) for t in (X,Y)]
    assert wx+wy<2
    A=poly(N,L,U,k)
    M,J=replicas(U,d)
    H=[stats(M,J,A[r]) for r in range(0,15,2)]
    for j,row in enumerate(H):
        print('t power',2*j,'mean, sd, covariance (1e-10)',*[up(u*10**10) for u in row])
    return evaluate(H,A,wx,wy)
if __name__=='__main__':
    k=5 if '--five' in sys.argv else 7
    if k==5: sys.argv.remove('--five')
    if '--six' in sys.argv:
        k=6
        sys.argv.remove('--six')
    for i in range(1,len(sys.argv),2): main(*map(int,sys.argv[i:i+2]),k)
