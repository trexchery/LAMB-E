"""Independent standard-library replay for the direct inverse bound.
No local imports. Input analytic inequalities are listed in DIRECT.md.
"""
from fractions import Fraction as Q
from math import comb as C, factorial as fact, isqrt
from functools import lru_cache
if not __debug__:raise RuntimeError("Run with assertions")
v=Q(134569,8192)
pi=Q('3.1415926535897932384626433832795028841971693993751')
def at(a):return sum(Q((-1)**j,(2*j+1)*a**(2*j+1)) for j in range(100))
assert pi<4*(at(2)+at(3))<pi+Q(1,10**49)-Q(8,2**201)
eps=Q(1,10**49)
S=10**80
def upper(z):return -((-z)//1)
def ceilto(z,d=10**35):return Q(upper(z*d),d)
def sqrt(z):return Q(1+isqrt(int(z*S*S)),S)
@lru_cache(None)
def E(z):
    # degree 60 at |z|/1024 < 1/2, 2/factorial(61) * 2^-61, scaled integer
    if z<-32:
        return E(Q(z,16))**16
    x=Q(z,1024)
    assert abs(x)<=Q(1,2) and 2*S<fact(61)*2**61
    a=S
    for j in range(60,0,-1):a=S+(a*x)//j
    a+=5
    for j in range(10):a=(a*a+S-1)//S
    return Q(a,S)
def weights():
    a=[6450,6257,5712,4905,3963,3014,2157,1452,919,549,307,162,81,37,17,7,3,1]
    p=[Q(x,65536) for x in a]
    d=[1]+[2]*17
    assert sum(d[i]*p[i]*i*i for i in range(18))==v and sum(p[1::2])==Q(1,4)
    u=sum(w*k*ceilto(w*sqrt(2*(pi+eps)*v)*E(Q(i*i,2)/v))**26 for i,(w,k) in enumerate(zip(p,d)))
    assert Q(26**26,27**27)*u**1024*Q(4,5)**26<Q('.000501766')
    base=Q('.000338')+Q('.0000308')+Q('.000501766')
    for deg,t,cut,b in [(1,Q(2,25),1940,Q('.000003')), (4,Q(1,20000),850000,Q('.000001'))]:
        z=E(-t*cut)*sum(k*w*E(t*i**deg) for i,(k,w) in enumerate(zip(d,p)))**512
        assert z<b
        base+=4*ceilto(z)
    # Histogram using base 2^144, round only upward, to 64 fractional bits.
    scale=2**64
    A=[0]*290
    for i,k in enumerate(d):
        A[i*i]=upper(scale*k*sqrt(1/(2*pi*v))*E(-Q(i*i,2)/v))
    for j in range(9):
        assert sum(A)**2<2**144
        top=min(2*len(A)-1,16823)
        digits=b''.join(a.to_bytes(18,'big') for a in reversed(A))
        buf=(int.from_bytes(digits,'big')**2).to_bytes((2*len(A)-1)*18,'big')[::-1]
        A=[(int.from_bytes(buf[i:i+18],'little')+scale-1)>>64 for i in range(0,18*top,18)]
    return base,[Q(x if j%2 else 0,scale//2) for j,x in enumerate(A)]
def V(x,y):
    # A real convolution by nonnegative bias, recovering signed coefficients by prefix sums.
    a=max(map(abs,x));b=max(map(abs,y))
    if a*b==0:return [0]*(len(x)+len(y)-1)
    w=(4*a*b*min(len(x),len(y))).bit_length()//8+1
    def encode(p,r):
        return int.from_bytes(b''.join((t+r).to_bytes(w,'little') for t in p),'little')
    n=len(x)+len(y)-1
    z=(encode(x,a)*encode(y,b)).to_bytes(n*w,'little')
    sx=sy=cnt=0
    ans=[]
    for i in range(n):
        if i<len(x):sx+=x[i];cnt+=1
        if i>=len(y):sx-=x[i-len(y)];cnt-=1
        if i<len(y):sy+=y[i]
        if i>=len(x):sy-=y[i-len(x)]
        ans.append(int.from_bytes(z[i*w:(i+1)*w],'little')-a*sy-b*sx-a*b*cnt)
    return ans
def vaaler():
    # Independent trig check by direct powers at angles <= pi.
    N=640
    unit=2**54
    z=upper(Q(unit,2*N))+4*N
    assert Q(z,unit)<Q('.000781251')
    a=[0];b=[0]
    for j in range(1,N):
        y=pi*j/N
        yy=round(y*y*S)
        A=B=0
        for i in range(45,-1,-1):
            A=((-1)**i*S)//fact(2*i)+A*yy//S
            B=((-1)**i*S)//fact(2*i+1)+B*yy//S
        # sin and cos errors < 1e-47 including pi. Check integer rounding margin.
        s=y*B/S
        assert s>Q(1,250)
        h=unit*((1-Q(j,N))*Q(A,S)/s+1/pi)/(2*N)
        assert abs(h-round(h))<Q(1,2)-Q(1,10**20)
        a.append(round(Q(unit*(N-j),2*N*N)))
        b.append(round(h))
    assert Q(z+2*sum(isqrt(x*x+y*y)+1 for x,y in zip(a,b)),unit)<Q('2.1634')
    a=a[:0:-1]+a;b=[-j for j in b[:0:-1]]+b
    # Multiple independent repeated products by the base.
    P=[([1],[0]),(a,b)]
    for power in range(2,10):
        r,s=P[-1]
        t=V(r,a);u=V(s,b);w=V([x+y for x,y in zip(r,s)],[x+y for x,y in zip(a,b)])
        P.append(([x-y for x,y in zip(t,u)],[x-y-z for x,y,z in zip(w,t,u)]))
    h=[]
    for j in range(19):
        A,B=P[j//2];D,F=P[(j+1)//2]
        l=(len(D)-len(A))//2
        p=Q(sum(x*D[k+l]+y*F[k+l] for k,(x,y) in enumerate(zip(A,B))),fact(j)*unit**j)
        if j==2:alpha=p
        h.append(p-sum(h[j-2*i]*alpha**i/fact(i) for i in range(1,j//2+1)))
    assert Q('.0832539')<2*alpha<Q('.083254') and h[4]<Q('-.0003449')
    cap=[Q(x) for x in '1 0 0 2.033e-5 3.45e-4 2.671e-7 5.467e-6 3.916e-10 4.272e-8 3.776e-11 1.737e-10 4.421e-13 3.949e-14 2.94e-15 6.094e-15 1.248e-17 5.122e-17 2.783e-20 2.758e-19'.split()]
    assert all(abs(x)<=b for x,b in zip(h,cap))
    print('All 19 shifted moments passed')
    return cap

def gates(A):
    assert Q(3,4)**128*E(34)*(1+2/(1/E(Q(-512,75))-1))**512 < 1
    assert 2*pi**2*Q(2,3)*v*Q(18,25)>155
    H=sqrt(pi+eps)/2+sqrt(1/pi)/1536
    b=(1+2/(1/E(Q(-155,19))-1))**512+(E(Q(-38,100))*(1+(E(Q(41*65,1000))-1)*Q(2,65)))**256
    assert b<Q('1.4') and H<Q('.8866')
    a=2*Q('1.4')*E(Q(353,2))*Q('.8866')**256*Q(2,3)**384
    # Use a tighter pivot than 1.4 to check the same printed upper.
    assert 2*b*E(Q(353,2))*Q('.8866')**256*Q(2,3)**384<Q('.000120419')
    assert sum(A[:upper(384*v)])+sum(A[upper(600*v):])*sum(A[:upper(426*v)])<Q('.000015765')
    assert Q('.000126536')>Q(510513+754830,10**10)+Q(1,10**9)
    return 2*Q('.000262720')+Q(C(512,2)*545,1000*12289**2)
def arithmetic():
    assert 13313**505>(18*639)**512 and 12289**23>2**300
    assert Q('0.029')**8>Q(1,13313**3) and Q('0.030')**8>Q(1,12289**3)
    assert 115**2<13313 and 110**2<12289
    J=Q(1017,2**242)+Q(513*sum(C(505,j) for j in range(24)),2**338)
    assert Q('.037')**20*13313**7>1 and Q('.038')**20*12289**7>1
    assert J+Q('1.037')**505*(1+512*Q('.038'))/2**195<Q(1,2**162)
    # Enclosure of the majorant transform, from its exact even coefficients.
    u=[Q(171,512),Q(235,288),Q(-23,162),Q(8,729)]
    a,b,c,d=u
    for x in [Q(3,4),Q(9,4)]:
        assert sum(t*x**(2*i) for i,t in enumerate(u))==x
        assert sum(2*i*t*x**(2*i) for i,t in enumerate(u))==x
    m=a+b+3*c+15*d
    assert m*m*v<Q('3.602')**2
    assert m+(2*b+12*c+90*d)*Q(50,27)+abs(4*c+60*d)*Q(100,27)**2+8*d*Q(150,27)**3<22*m
    assert Q(5,4)**264*22**18*1000<2**180
    assert Q(2,3)**2*v*E(1)<Q('4.47')**2
    assert 1+Q(6,5)**2/2+Q(6,5)**4/24-Q(9,5)>(Q(6,5)+Q(6,5)**3/6-Q(3,2))**2/2
    assert E(Q('-2.2'))<Q(1,9)
    print("Arithmetic and gate constants passed")
def poly(k,w,z):
    # Solve a Gaussian moment system by elimination in place of Hermite recurrence.
    m=[1,0]
    for j in range(2,2*k+1):m.append((j-1)*w*m[-2])
    A=[m[j:j+k+1]+[z**j] for j in range(k+1)]
    for i in range(k+1):
        assert A[i][i]>0
        A[i]=[Q(x,A[i][i]) for x in A[i]]
        for j in range(k+1):
            if j!=i:A[j]=[x-A[j][i]*y for x,y in zip(A[j],A[i])]
    a=[round(r[-1]*10**32) for r in A]
    h=sum(x*z**j for j,x in enumerate(a))
    assert all(sum(C(i,j)*x*z**(i-j) for i,x in enumerate(a) if i>=j)>0 for j in range(k+1))
    return [Q(sum(a[j]*a[i-j] for j in range(max(0,i-k),min(k,i)+1)),h*h) for i in range(2*k+1)]
def heat(P,x):
    return [sum(P[j+2*i]*fact(j+2*i)*(x/2)**i/fact(i) for i in range(1+(len(P)-1-j)//2))
            for j in range(len(P))]
def partitions(B):
    y=[Q(0)]*19
    def visit(j,t,z):
        y[t]+=z
        for i in range(j,19-t):
            c=z
            for m in range(1,1+(18-t)//i):
                c*=B[i]*(93000 if i==3 else 850000*17**(i-4))/m
                visit(i+1,t+i*m,c)
    visit(3,0,Q(1))
    return [ceilto(x,10**26) for x in y]
def occ(j,c):
    # Number of onto maps by inclusion-exclusion
    return Q('2.1634')**j*sum(C(512,r)*17**(j-r)*c**r*
                  sum((-1)**(r-i)*C(r,i)*i**j for i in range(r+1)) for r in range(1,j+1))
@lru_cache(None)
def tail(t,lower=False):
    return (1/E(t) if lower else E(-t))*sum(Q(t**i,fact(i)) for i in range(256))
def evaluate(target,arr,B):
    Z=W=Q(0)
    M=[0]*19;J=[0]*19
    for t in range(194,301,2):
        a=2*v*(t-2);b=2*v*t
        mass=sum(arr[upper(a):upper(b)])
        k=6+sum(t<=p for p in (246,262,284))
        P=poly(k,Q((a*Q('83.2539'))//1,1000),target-Q('.000781251')*min(1940,1+isqrt(int(512*b))))
        A=heat(P,a*Q('.0832539'));D=heat(P,b*Q('.083254'))
        assert min(A)>0
        z=D[0]+sum(D[j]*B[j] for j in range(3,len(P)) if j!=4)-Q('.0003449')*a*a*A[4]/512
        L=round(Q(199)+Q(27,100)*max(t-248,0))
        e=515-t
        u=r=Q(1)
        if e<252:
            c=1/E(Q(256,250)+Q(256,250*(256-e)))
            c=Q(int(c*10**26),10**26)
            denom=Q(int(10**26/E(Q(e,250))),10**26)-c
            s=Q(250,251)**256
            u=(Q(250,252)**256-2*c*s+c*c+Q(1,10**40))/denom**2
            r=(1+c)**2/denom**2
        Z+=ceilto(2048*mass*u*z)
        W+=ceilto(4*mass*(1-tail(L,True)))
        assert u<=1
        h=(2*2**35)*(128/v/pi**2)**128*(E(Q(t-353,2))*tail(2*L)+E(-108))
        for i,x in enumerate(P):
            M[i]=max(M[i],abs(x)*r*h)
            J[i]=max(J[i],abs(x))
    small=(1+Q(1,115))**505*(1+Q(512,110))
    big=Q('1.029')**505*(1+512*Q('.03'))/2**21
    H=2048*Q('1.001')*sum(M[j]*(small*occ(j,Q('3.602'))+big*occ(j,Q('4.47'))) for j in range(1,19))
    G=Q(2048,2**162)*sum(J[j]*occ(j,Q(17)) for j in range(1,19))
    print('zero, cut, two harmonic contributions x 1e10',*[upper(x*10**10) for x in (Z,W,H,G)])
    return sum(ceilto(x) for x in (Z,W,H,G))
if __name__=='__main__':
    arithmetic()
    orig,arr=weights()
    post=gates(arr)
    assert orig<Q('.000885180') and post<Q('.000997532')
    B=partitions(vaaler())
    for t in (128,127):
        r=evaluate(t,arr,B)
        total=Q('.000885180')+Q(5,4)*(Q('.000997532')+r)+Q(1,10**12)
        print(t,'ceiling x 1e9',upper(total*10**9))
        assert total<{128:Q('.02010'),127:Q('.02292')}[t]
    print("PASS for raw inverse excursions only")

