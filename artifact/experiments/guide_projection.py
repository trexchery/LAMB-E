"""A one-slot energy projection for the constant Fourier term.
Only shell costs are measured. The indicated mass and symmetry assumptions
on a scalar weight are hypotheses, see reviews/T2-GUIDE.md.
"""
from guide_cert import (F,dc,fz,fact,lru_cache,profiles,joint,design,
                        absolute_price,comb,isqrt)
from collections import defaultdict
import sys

if not __debug__:raise RuntimeError("enable assertions")

V=512*dc.v
N=5
M=2*N
S=2**240


def series(U):
    # Projection against (sum f_i^2 / V)^j. Use all one-slot values up to 128.
    norm=fz.sq(2*(fz.pi+fz.eps)*dc.v)
    w=[fz.fixed(fz.negexp(F(i*i,2)/dc.v)[0]/norm) for i in range(129)]
    d=[w[0]*(j==0)+2*sum(w[i]*i**j for i in range(1,129))
       for j in range(15+2*M)]
    I=[(i,j,r) for i,j in fz.I for r in range(M+1)]
    a={(i,j,r):int(S*U[i,j]*d[i+j+2*r]/(V**r*fact(r))) for i,j,r in I}
    err=2**80
    for _ in range(9):
        err=((2*sum(map(abs,a.values()))+err)*err+S-1)//S+len(a)
        a={(i,j,r):sum(a[x,y,z]*a[i-x,j-y,r-z]
           for x in range(i+1) for y in range(j+1) for z in range(r+1))//S for i,j,r in I}
    assert err<2**120
    return {(i,j,r):F(x*fact(r),S) for (i,j,r),x in a.items()}


def projection(A,K,S2):
    # All entries include factorials. The odd law here is normalized.
    h=[sum(a*K[i,j,r] for i,j,a in A) for r in range(N+1)]
    H=[[K[0,0,i+j] for i in range(N+1)] for j in range(N+1)]
    q=[F(round(a*10**13),10**13) for a in fz.solve([r+[x] for r,x in zip(H,h,strict=True)])]
    n=sum(map(abs,q))
    assert n<8 and sum(abs(a) for i,j,a in A)<2**34
    e=sum(x*y*u for x,r in zip(q,H) for y,u in zip(q,r))-2*sum(x*y for x,y in zip(q,h))
    # S2 is an upper bound on E H_r^2.
    e+=S2+(2*n*2**34+n*n)*fact(M)*F(1,2**118)
    assert e>0
    return q,dc.ceilto(dc.sqrt(e),10**17)


def terms(P,mu,m,d,T):
    U={(i,j):sum(comb(i,h)*mu**(i-h)*m[h,j] for h in range(i+1))
       /(26**(i+j)*fact(i)*fact(j)) if i+j<=T else F(0) for i,j in fz.I}
    R,J=fz.replicas(U,d)
    K=series(U)
    delta=1650*mu/26
    out=[]
    for r in range(T+1):
        A=[]
        for i,j in fz.I:
            h=sum(P.get((l,j),0)*comb(l,r)*comb(l-r,i)*(-delta)**(l-r-i)
                  for l in range(i+r,T+1))
            if h:A.append((i,j,h*fact(i)*fact(j)))
        assert sum(abs(a) for i,j,a in A)<2**34
        a,b,c=fz.stats(R,J,A)
        assert a>F(1,2**70)
        if r<=6:
            q,res=projection(A,K,a*a+b*b)
            print('projection',r,'times 1e13',*[int(x*10**13) for x in q],
                  'L2 upper times 1e12',dc.upper(res*10**12))
            out.append((q,res,dc.ceilto(a,10**17),dc.ceilto(b,10**17)))
        else:out.append((dc.ceilto(a,10**17),dc.ceilto(b,10**17)))
    return out


@lru_cache(None)
def histogram(step):
    # Total mass upper bounds for one normalized slot. Odd iff energy odd.
    B=2**80
    A=[0]*(129**2+1)
    for i in range(130):
        A[i*i]=dc.upper(B*(1 if i==0 else 2)*dc.sqrt(1/(2*dc.pi*dc.v))
                        *dc.E(-F(i*i,2)/dc.v))
    assert 130**2>16822
    for _ in range(9):
        assert sum(A)**2<2**176
        z=int.from_bytes(b''.join(a.to_bytes(22,'little') for a in A),'little')
        y=(z*z).to_bytes((2*len(A)-1)*22,'little')
        A=[(int.from_bytes(y[i:i+22],'little')+B-1)//B for i in range(0,22*16823,22)]
    return [(a,min(16822,a+step-1),2*sum(A[a+1:a+step:2])+1)
            for a in range(0,16823,step)]


def value(q,a,b):
    # Bernstein coefficients on the short interval via Horner at a.
    l=F(a,V)
    h=F(b-a,V)
    c=[sum(q[i]*comb(i,j)*l**(i-j) for i in range(j,N+1))*h**j for j in range(N+1)]
    v=max(sum(c[j]*F(comb(i,j),comb(N,j)) for j in range(i+1)) for i in range(N+1))
    return max(F(0),v)


def price_table(stats,step,L,rot):
    # Return an integer histogram of the predictor upper bounds for short pairs.
    bins=histogram(step)
    H=[]
    unit=10**10
    delta=F(29,100)*26*(dc.pi+dc.eps)/1024
    for a,b,w in bins:
        t,u,v,*z=[value(q,a,b) for q,*_ in stats[:7]]
        for j,g in enumerate(z,3):
            t+=g*pair_factor(j)*rot[(j+1)//2][0]
        H.append((a,dc.upper(unit*t/2),dc.upper(unit*L*(v+delta*u)),w))
        assert all(type(i) is int for i in H[-1])
    d=defaultdict(int)
    for i,(a,x,y,t) in enumerate(H):
        if a*2>16822:break
        for j in range(i,len(H)):
            b,u,v,w=H[j]
            if a+b>16822:break
            d[x+u+max(y,v)]+=(1 if i==j else 2)*t*w
    return sorted(d.items(),reverse=True),unit


def quantile(table,p,b):
    d,unit=table
    mass=val=0
    q=p*2**160/b
    for t,w in d:
        if mass+w>=q:
            ans=b*(val+t*(q-mass))/(unit*2**160)
            assert isinstance(ans,F)
            return ans
        val+=t*w
        mass+=w
    return b*F(val,unit*2**160)


def pair_factor(r):
    d=F(29,100)*26*(dc.pi+dc.eps)/1024
    u=F(1042,1000)
    assert u**2>1+F(29,100)**2
    return u**(r-2) if r%2==0 else r*d*u**(r-1)


def rotation_prices(block,p,a,h,err):
    # Logarithmic series for the mixed moment at two distinct positions.
    # The linear cross term cancels. Bound the absolute coefficients of
    # the remaining mixed logarithm, retaining the lack of odd powers.
    M=3
    K=2*M
    f=[F(0)]+[block(i) for i in range(1,K+1)]
    g=[F(1)]
    c=[F(0)]*(K+1)
    for r in range(1,K+1):
        g=fz.mul(g,f)[:K+1]
        for i,x in enumerate(g):c[i]+=x/r
    c[2]=max(f[2],f[1]**2/2)
    I=[(i,j) for i in range(1,M+1) for j in range(1,M+1)]
    E={(i,j):256*c[i+j]*comb(2*(i+j),2*j) for i,j in I}
    T={(0,0):F(1)}
    U={k:F(0) for k in I}
    for t in range(1,M+1):
        T={(i,j):sum(T.get((i-l,j-r),0)*E[l,r]
                for l in range(1,i+1) for r in range(1,j+1))/t for i,j in I}
        for k in I:U[k]+=T[k]
    rot={}
    for i in range(2,M+1):
        co=fact(2*i)**2*sum(U[l,r]*p[i-l]*p[i-r] for l,r in I if l<=i and r<=i)
        var=co+a[2*i]/512+F(1,2**76)
        err2=sum(comb(2*i,j)*comb(2*i,k)*err**(4*i-j-k)*h[j+k]
                 for j in range(2*i) for k in range(2*i))
        sd=dc.sqrt(var)+dc.sqrt(err2)
        rot[i]=dc.ceilto(a[i],10**25),dc.ceilto(sd,10**25)
        print("rotation",2*i,"mean and L2 error upper in 1e12",*[dc.upper(x*10**12) for x in rot[i]])
    return rot


def offset_moments():
    c2=F(12289**2,256**2*26**2)/V
    T=1536
    assert T+1<2**11 and 12*28*33<32*347
    assert F(21,10)**32>2**33
    assert (2*256*dc.sqrt(c2)*dc.sqrt(T)*F(21,10))**28<2**275
    assert dc.E(F(-7))*768<1 and dc.E(F(-1))<F(1,2)
    def block(j):
        if j==0:return F(1)
        r=F(1) if j==1 else F(8) if j==2 else (F(1,2)+F(1,j-2))*768**(j-2)
        return c2**j*r/(4**j*fact(j)*fact(j+1))
    p=[block(i) for i in range(15)]
    for _ in range(8):p=fz.mul(p,p)[:15]
    a=[F(1)]+[fact(2*i)*u+F(1,2**79) for i,u in enumerate(p[1:],1)]
    # B-126 bounds every 1/s_i on the event S.
    assert F(255**2,513)>126
    assert F(16822,2)/dc.v<513
    # R = exp(-(B-260)_+/120), t = Y/26.
    # |Rt| <= |truncated t| + error globally on S.
    err=F(2,1000)
    for j in range(126,3198):
        q=dc.sqrt(c2)*F(j+1)*dc.sqrt(F(1,j+1-126))
        assert q*dc.E(-F(T,j+1-126)-F(max(0,j-260),120))<err
    assert 55**2<2*T and dc.sqrt(c2)*3198*dc.E(-F(3198-260,120))/55<err
    h=[dc.sqrt(a[i//2]*a[(i+1)//2]) if i%2 else a[i//2] for i in range(29)]
    m=[sum(comb(2*i,j)*h[j]*err**(2*i-j) for j in range(2*i+1)) for i in range(15)]
    return [dc.ceilto(x,10**40) for x in m],rotation_prices(block,p,a,h,err)




def sum_bound(H,p,b,L,table,m,rot):
    assert 0<p<b
    d=F(29,100)*26*(dc.pi+dc.eps)/1024
    x=quantile(table,p,b)
    e=dc.sqrt(p*b)*H[0][1]+L*dc.sqrt(2*p*b)*(H[2][1]+d*H[1][1])
    high=F(0)
    for r,(_,res,mu,sd) in enumerate(H[3:7],3):
        u,w=rot[(r+1)//2]
        e+=pair_factor(r)*(u*dc.sqrt(p*b)*res+w*(dc.sqrt(p*b)*mu+b*sd))
    for r,(mu,sd) in enumerate(H[7:],7):
        j=(r+1)//2
        high+=pair_factor(r)*(mu*min(b*m[j],dc.sqrt(L*p*b*m[2*j-1]))
            +sd*b*dc.sqrt(min(m[2*j],2*L*m[2*j-1])))
    a=x+e+high
    assert all(isinstance(z,F) for z in (x,e,high,a))
    print("p cap",p,b,"principal residual high total in 1e-10",
          *[dc.upper(y*10**10) for y in [x,e,high,a]],
          "2048*1.25 upper in 1e-8",dc.upper(a*2560*10**8),flush=True)
    return a


def main():
    d=fz.proposal()
    m,rot=offset_moments()
    print("offset even moment ceilings in 1e-12",*[dc.upper(a*10**12) for a in m])
    # Normalized average of squared offsets over 1024 positions.
    L=F(12289**2,1024*256*26**2)*260/V
    print('L upper in 1e-10',dc.upper(L*10**10))
    rows=[(F(".11061"),F(1)),(F(".10036"),F(1)),(F(".11"),F("1.25"))]
    for i in map(int,sys.argv[1:] or range(len(profiles))):
        N,R,K,k,s=profiles[i]
        print("profile",i,*profiles[i],flush=True)
        mu,mom,norm=joint(N,R,K,F(s),2*k)
        P=design(mu,mom,k)
        a=absolute_price(P,mu,norm,F(s),2*k)
        H=terms(P,mu,mom,d,2*k)
        table=price_table(H,12,L,rot)
        for p,b in rows:
            sum_bound(H,p,b,L,table,m,rot)
    print("PASS projected coefficients. The weight and nonconstant terms are separate.")


if __name__=='__main__':main()
