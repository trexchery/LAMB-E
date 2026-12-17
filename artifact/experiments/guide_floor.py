"""A lower bound on the zero-frequency charge in Appendix AN.
This is a limitation of that particular majorization, not a lower
bound for actual rejection. All arithmetic is directed.
"""
from math import comb
from fractions import Fraction as F
import guide_switch as sw
from guide_projection import dc,V,histogram,pair_factor,offset_moments
from guide_cdf import data,grid

if not __debug__:raise RuntimeError("enable assertions")
keys=(0,3,4,5)
b=F(5,4)
p=F(1162,10000)
L=F(12289**2,1024*256*26**2)*260/V


def at(P,x):return sum(y*x**i for i,y in enumerate(P))


def derivative(P):return [i*a for i,a in enumerate(P) if i]


def minimum(P):
    # Bernstein ordinates of P(t/256), in unit t intervals.
    def one(t):
        x=F(t,256)
        n=len(P)-1
        c=[sum(y*comb(i,j)*x**(i-j) for i,y in enumerate(P) if i>=j)/256**j
           for j in range(n+1)]
        return min(sum(c[j]*F(comb(k,j),comb(n,j)) for j in range(k+1))
                   for k in range(n+1))
    return min(one(t) for t in range(192,300))


def low_price():
    # Single and joint tails under the normalized odd law on S.
    H=histogram(16)
    def G(a):return F(a,2)/dc.v
    l=sum(w for a,_,w in H if G(a)<192)
    u=sum(w for _,a,w in H if G(a)>=300)
    v=sum(w for a,_,w in H if G(a)<213)
    assert F(l,2**80)+F(u*v,2**160)<F(1,20000)
    assert F(16822,2)/dc.v<513
    return F(1,20000)


def check():
    R=sw.gd.read()
    Y=sw.read()
    def q(i,r):return list(map(F,R[i]['stats'][r][0]))
    def error(i,r):return F(R[i]['stats'][r][1])
    P=q(0,0)
    assert min(minimum(U) for U in [P,derivative(P),derivative(derivative(P))])>0
    # Mean of w above each combined energy cut after imposing both
    # first slot energy restrictions.
    cdf=dict(data())[57]
    w=cdf[-1][0]-F(5,100000)-2*b*low_price()
    assert w>F('.1083')
    prev=at(P,F(192,256))
    val=w*prev
    for h,(_,u) in zip(grid[:-1],cdf[:-1],strict=True):
        m=at(P,F(h,512))
        assert m>=prev
        val+=(m-prev)*max(F(0),w-u)
        prev=m
    base=dc.sqrt(b*p)*error(0,0)
    change=F(0)
    for i in keys[1:]:
        z,r,_=Y[0,i]['values'][0]
        D=[a-y for a,y in zip(q(i,0),P,strict=True)]
        assert list(map(F,z))==D
        m=minimum(D)
        assert m>0
        change+=b*F(r,10**16)**2/(4*m)
    low=mid=high=F(0)
    M,A=offset_moments()
    for r in range(1,15):
        c=pair_factor(r)
        j=(r+1)//2
        if r<=6:
            D={i:minimum(q(i,r)) for i in keys}
            assert min(D.values())>0
            if r<=2:
                low+=c*2*L*b*sum(error(i,r)**2/(4*D[i]) for i in keys)
            else:
                err=dc.sqrt(sum(error(i,r)**2 for i in keys))
                m,h=A[j]
                mid+=c*err*(dc.sqrt(b*p)*m+b*h)
        else:
            # Signed polynomials are averaged over the two signs.
            # Treat high powers as errors, without needing their sign.
            for i in keys:
                stat=R[i]['stats']
                if r>=len(stat):continue
                u,h=map(F,stat[r])
                high+=c*(u*min(b*M[j],dc.sqrt(2*L*p*b*M[2*j-1]))+
                         b*h*dc.sqrt(min(M[2*j],2*L*M[2*j-1])))
    print("lower before errors, upper errors base change low mid high x1e9",
          (val*2048*10**9)//1,*[dc.upper(x*2048*10**9) for x in [base,change,low,mid,high]])
    bound=2048*(val-base-change-low-mid-high)
    print("lower cost x1e9",bound*10**9//1)
    assert bound>F('.0074848')
    print("PASS limitation of the four fixed designs. No rejection lower bound.")


if __name__=='__main__':check()
