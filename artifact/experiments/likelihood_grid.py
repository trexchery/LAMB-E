"""Positive-part comparison to the unnormalised odd Gaussian.
All likelihood divisions are on the finite table support. Upper bounds
by a centred dyadic randomisation, with lost mass charged in full.
"""
from fractions import Fraction as F
from gaussian_pair import PI,S,interval,log_real,div,mul,add,expc,ZERO
from discrete_pair import v
from proposal_mass import counts

if not __debug__:raise RuntimeError("enable assertions")
D=8192
R=2**40
unit=1<<76
width=20


def base(cap=None):
    assert sum(counts)==65536 and sum(counts[1::2])==32768
    c=div(log_real(mul(PI,interval(2*v))),2)
    y=[]
    for i,n in enumerate(counts):
        w=F(n,65536*(2 if i else 1))
        z=add(log_real(interval(w)),add(c,interval(F(i*i,2)/v)))
        a=-((-D*R*z[1])//S)
        if cap is not None and i==16:a=cap*R
        y.append(divmod(a,R))
    lo=min(i for i,j in y)
    top=2+max(i for i,j in y)
    L=[[0]*(top-lo) for _ in range(2)]
    for index,((i,j),n) in enumerate(zip(y,counts,strict=True)):
        w=n*(unit//(R*65536))
        L[index%2][i-lo]+=w*(R-j)
        L[index%2][i+1-lo]+=w*j
    assert sum(map(sum,L))==unit
    return lo,L


def square(x):
    assert 0<=min(x) and sum(x)<=2*unit and (2*unit)**2<1<<(8*width)
    a=int.from_bytes(b''.join(j.to_bytes(width,'little') for j in x),'little')
    v=(a*a).to_bytes((2*len(x)-1)*width,'little')
    return [int.from_bytes(v[i:i+width],'little') for i in range(0,len(v),width)]


def distribution(cap=None):
    l,(even,odd)=base(cap)
    for _ in range(9):
        m=square([x+y for x,y in zip(even,odd,strict=True)])
        a=square(even)
        b=square(odd)
        lo=max(-D//2,2*l)
        hi=min(D+1,2*l+len(m))
        r=range(lo-2*l,hi-2*l)
        even=[(a[i]+b[i])//unit for i in r]
        odd=[(m[i]-a[i]-b[i])//unit for i in r]
        l=lo
        assert min(odd)>=0
    assert sum(odd)<=unit//2
    return 2*l,[4*z//unit for z in square(odd)]


allowances={100:24532987,114:1258595,115:973659,116:757411,
            117:595983,118:475984,120:316602,125:118701}


def main():
    l,h=distribution()
    assert 0<=unit-sum(h)<unit//10**7
    decay=expc((interval(-F(1,D)),ZERO))[0][0]
    u=expc((interval(-F(l,D)),ZERO))[0][0]
    y=[]
    for _ in h:
        assert u>0
        y.append(u)
        u=u*decay//S
    error=F(1024,8*D**2)
    print("lost mass and rounding x1e12",
          -((sum(h)-unit)*10**12//unit),-((-error*10**12)//1),flush=True)
    tested=set()
    for n in [100,*range(108,131),135]:
        a=sum(w*min(100*S,n*z) for w,z in zip(h,y,strict=True))
        x=1-F(a,100*S*unit)+error
        assert 0<x<1
        if n in allowances:
            assert x*10**9<=allowances[n]
            tested.add(n)
        print("threshold x100, upper x1e9, total for .018 or .004 reference x1e9",
              n,*[-((-r*10**9)//1) for r in (x,x+F(n,100)*F('.018'),x+F(n,100)*F('.004'))])
    assert tested==set(allowances)
    print("PASS full proposal comparison. No range or acceptance conclusion.")


if __name__=="__main__":main()
