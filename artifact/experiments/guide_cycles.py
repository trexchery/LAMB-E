"""Exploit the signs on each cycle before the positive label sum.
The numerator in the exact small checks is a moment on the edge signs.
No frequency comparison is inferred without the first-polynomial tests.
"""
from guide_separations import (d,K,V,dc,F,isqrt,g,policies,prerequisites,laws,
                               check_small,slope,sites,histogram,upperlog,comb)
from functools import lru_cache


def validate():
    # The signs on the arcs of a complete cycle have negative product.
    # Compare the exact generating function with independent signs.
    for n in (4,8):
        for r in range(1,n):
            t=[0]*12
            for w in range(1<<n):
                a=[(-1)**((w>>i)&1)*(i+2) for i in range(n)]
                z=sum(a[i]*a[(i+r)%n]*(1 if i+r<n else -1) for i in range(n))
                for j in range(len(t)):
                    t[j]+=z**j
            v=[0]*len(t)
            for w in range(1<<n):
                z=sum((-1)**((w>>i)&1)*(2+i)*(2+(i+r)%n) for i in range(n))
                for j in range(len(t)):
                    v[j]+=z**j
            assert all(a<=b and (not i%2 or a==b==0)
                       for i,(a,b) in enumerate(zip(t,v,strict=True)))


@lru_cache(None)
def atoms():
    # Equal-magnitude edge signs for n arcs of the distinguished displacement.
    B={}
    for n,h in enumerate(laws()):
        if not h:continue
        for j in range(n+1):
            v=1+F(13*(n-2*j)**2,14*n)
            B[v]=B.get(v,0)+h*F(comb(n,j),2**n)
    assert sum(B.values())==1
    return list(B.items())


@lru_cache(None)
def benefit(a):
    # Upward round each input to the next .001. One factor of exp(.014)
    # at most. This grid reduces repeated transcendental evaluations.
    return sum(w*dc.E(v*F(a,1000)) for v,w in atoms())


def cost(z,m,alpha,t,c):
    disp=4*(t+c)+F(28*17,1024)*t*m+F(28,1024)*c*dc.sqrt(V*z/(2*F('2.718')*alpha))
    rem=c*z*(1+alpha/32)-F(183,2)
    A=F(c*c*z*z,d)*slope(alpha)
    x=dc.E(c*z/(1+alpha))*benefit(dc.upper(1000*A))
    return dc.E(t*z+dc.ceilto(disp,10**12))*(x+dc.E(rem))


def schedule(pr,step,top,A,rules):
    n,R,l,k,_=pr
    lo=0
    acc=F(0)
    vals=[]
    for hi,r,a,b in rules:
        if hi>top:break
        p=F(r,100)
        t=F(a,100000)
        c=F(b,100000)
        sub=F(0)
        for i in range(lo//step,hi//step):
            z=step*(i+7)
            m=min(isqrt(K*z),(K-4)*l+4*(n-1))
            sub+=A[i]*cost(z,m,p,t,c)
        vals.append(upperlog(sub))
        acc+=sub
        lo=hi
    assert lo==top
    print("prices x10",vals,"total",upperlog(acc),flush=True)


def run(ix,step=64):
    pr=g.profiles[ix]
    top={0:40960,1:48640,2:64000,5:40960}[ix]
    cap=top//step
    print("profile,step,cutoff",pr,step,top,flush=True)
    mhp=sites(pr,step,cap)
    A=histogram(pr,mhp,cap,False)
    schedule(pr,step,top,A,policies)
    for k in [0,25]:
        schedule(pr,step,top,A,[(hi,125,8,max(190,400-30*i+k)) for i,(hi,*_) in enumerate(policies)])
    print("direct tail x10",upperlog(histogram(pr,mhp,cap,True)[-1]),flush=True)


if __name__=='__main__':
    prerequisites()
    check_small()
    validate()
    print("exact angle atoms",len(atoms()))
    for ix in [1,0,2,5]:
        run(ix)
    print("Applies to the indicated labels. The coverage and cancellation hypotheses remain separate.")
