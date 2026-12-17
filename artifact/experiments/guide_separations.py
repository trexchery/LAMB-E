"""Count all signed placements by pair separations, as an upper bound.
The separation distribution is exact. All final comparisons use fractions.
"""
from guide_bands import (g,F,dc,fac,isqrt,K,d,V,policies,sites,histogram,prerequisites,upperlog)
from functools import lru_cache
from math import comb
from collections import defaultdict


def multiply(A,B,h):
    t=defaultdict(int)
    for (a,b),x in A.items():
        for (k,l),y in B.items():
            if a+k<=h:t[a+k,b+l]+=x*y
    return t


def cycle(m,h):
    # Arc count, including both directed arcs of the cycle of length two.
    t={(0,0):1}
    for j in range(1,min(h,m-1)+1):
        for k in range(1,min(j,m-j)+1):
            w=m*comb(j-1,k-1)*comb(m-j-1,k-1)
            assert w%k==0
            t[j,j-k]=w//k
    if m<=h:t[m,m]=1
    return t


@lru_cache(None)
def laws(n=512,h=14):
    # Conditional count for an ordered pair of distinguished labels.
    assert n>=h>=2 and n&(n-1)==0
    a=[0]*(h+1)
    for j in range(1,n.bit_length()):
        m=2**j
        T=cycle(m,h)
        while m<n:
            T=multiply(T,T,h)
            m*=2
        u=[T.get((h,k),0) for k in range(h+1)]
        v=sum(k*x for k,x in enumerate(u))
        assert sum(u)==comb(n,h)
        assert (n-1)*v==h*(h-1)*comb(n,h)
        for k,x in enumerate(u):
            a[k]+=(1<<(j-1))*k*x
    assert sum(a)==h*(h-1)*comb(n,h)
    return tuple(F(x,sum(a)) for x in a)


def check_small():
    from itertools import combinations
    for n,h in [(4,2),(8,4),(16,6),(16,8)]:
        v=[0]*(h+1)
        for s in combinations(range(n),h):
            a=[0]*n
            for i in s:
                for j in s:
                    if i!=j:a[(i-j)%n]+=1
            for t in a:
                v[t]+=t
        assert tuple(F(t,sum(v)) for t in v)==laws(n,h)


@lru_cache(None)
def slope(alpha):
    # Majorise integer moments 1/(1+a*j) by those of the normal
    # with mean 1/(1+a) and variance r using its two-term recurrence.
    assert F(1,2)<=alpha<=4
    def req(j):
        y=1+(j-2)*alpha
        return alpha**2*y/((1+alpha)*(y+alpha)*(y+2*alpha))
    # y/((y+a)(y+2a)) decreases for y>=sqrt(2)a.
    assert (1+2*alpha)**2>=2*alpha**2
    return max(req(j) for j in (2,3,4))


def sepbound(A):
    # E exp(A (1+N)), N by directed-edge size bias.
    Z=dc.ceilto(dc.E(A),2**112)
    q=0
    for h in laws()[::-1]:
        q=dc.ceilto((q+h)*Z,2**112)
    return q


def price(z,m,alpha,t,c):
    displacement=4*(t+c)+F(28*17,1024)*t*m+F(28,1024)*c*dc.sqrt(V*z/(2*F('2.718')*alpha))
    rem=c*z*(1+alpha/32)-F(183,2)
    A=F(c*c*z*z,d)*slope(alpha)
    x=dc.E(c*z/(1+alpha))*sepbound(A)
    return dc.E(t*z+dc.ceilto(displacement,10**12))*(x+dc.E(rem))


def schedule(pr,step,top,A,rules):
    n,R,l,k,_=pr
    acc=F(0)
    lo=0
    for hi,r,a,b in rules:
        if hi>top:break
        p=F(r,100)
        t=F(a,100000)
        c=F(b,100000)
        sub=F(0)
        for i in range(lo//step,hi//step):
            z=step*(i+7)
            m=min(isqrt(K*z),(K-4)*l+4*(n-1))
            sub+=A[i]*price(z,m,p,t,c)
        print("stop,price x10",hi,upperlog(sub),flush=True)
        acc+=sub
        lo=hi
    assert lo==top
    print("combined subtotal x10",upperlog(acc),flush=True)


def run(ix,step=128):
    pr=g.profiles[ix]
    top={0:40960,1:48640,2:64000,5:40960}[ix]
    cap=top//step
    print("profile,step,cutoff",pr,step,top,flush=True)
    mhp=sites(pr,step,cap)
    A=histogram(pr,mhp,cap,False)
    schedule(pr,step,top,A,policies)


if __name__=='__main__':
    prerequisites()
    check_small()
    print("edge law numerators x denominator (in lowest terms)")
    for i,r in enumerate(laws()):
        print(i,r)
    for ix in [1,2,0,5]:
        run(ix)
    print("The absolute tail price is unchanged. No bound on missing inputs.")
