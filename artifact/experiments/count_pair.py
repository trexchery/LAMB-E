"""Finite count comparison for Appendix M. All certification uses integers.
The degree-160 dual is paired with an explicit extremal count distribution.
It tests a source hypothesis. It does not establish a deterministic rate.
"""
from fractions import Fraction as F
from math import prod,comb
from hashlib import sha256
import sys

if not __debug__:raise RuntimeError('enable assertions')
n=32768
d=80
complete=F(9998,10000)
target=F(83,20000)


def seed(t,a,b):
    # Initial adjacent roots by a discrete Christoffel transform.
    # Only the final node pattern, moments and signs matter.
    def pol(x):
        u,v=0,1
        for k in range(d+1):
            u,v=v,(b*x-n*a-k*(b-2*a))*v-k*(n-k+1)*a*(b-a)*u
        return v,u
    z,w=pol(t)
    def at(x):
        v,u=pol(x)
        return v*w-u*z
    lo=at(t+1)
    out=[t]
    for x in range(t+2,n+1):
        y=at(x)
        if (y>0)!=(lo>0):out.extend([x-1,x])
        if len(out)==2*d+1:break
        lo=y
    return out


def moments(a,b):
    p=[b**(2*d)]
    for i in range(2*d):
        assert p[-1]%b==0
        p.append((n-i)*a*(p[-1]//b))
    return p


def weights(points,m):
    # Product in falling factorials then division by one factor at a time.
    c=[1]
    for x in points:
        c=[(c[j-1] if j else 0)+(j-x)*y for j,y in enumerate(c+[0])]
    for x in points:
        den=prod(x-y for y in points if y!=x)
        num=w=0
        for k in range(len(m)-1,-1,-1):
            w=c[k+1]-(k+1-x)*w
            num+=w*m[k]
        assert c[0]==-x*w
        yield F(num,den*m[0])


def check(t,p,points=None):
    assert comb(1025,2)*10000<2*65537**2
    a,b=(p*complete).as_integer_ratio()
    m=moments(a,b)
    search=points is None
    if search:points=seed(t,a,b)
    seen=set()
    while True:
        assert tuple(points) not in seen
        seen.add(tuple(points))
        assert points[0]==t and len(points)==2*d+1 and points[-1]<=n
        assert all(x<y for x,y in zip(points,points[1:]))
        assert all(x+1==y for x,y in zip(points[1::2],points[2::2],strict=True))
        W=list(weights(points,m))
        assert sum(W)==1 and W[0]>0
        if min(W)>=0:break
        assert search
        k=W.index(min(W))
        u=points.pop(k)
        while True:
            u+=1 if k%2 else -1
            if u not in points:break
        points.append(u)
        points.sort()
    # Explicitly reconstruct all factorial moments from a common denominator.
    from math import lcm
    D=lcm(*(v.denominator for v in W))
    f=[int(v*D) for v in W]
    for j,y in enumerate(m):
        assert sum(f)*m[0]==y*D
        f=[u*(x-j) for u,x in zip(f,points,strict=True)]
    cost=W[0]
    k=cost.denominator.bit_length()-cost.numerator.bit_length()
    if cost*2**k>=1:k-=1
    assert 1<=cost*2**(k+1)<2
    print('p',p,'t',t,'pivots',len(seen)-1,'upper exponent',k,
          'scaled 1e9 floor',int(cost*2**k*10**9),
          'rational SHA256',sha256(str(cost).encode('ascii')).hexdigest(),flush=True)
    print('left endpoints',*points[1::2],flush=True)
    return cost


def fixed():
    left=(
        13,18,22,26,29,33,37,40,44,48,51,55,58,62,65,69,
        73,76,80,84,87,91,95,98,102,106,110,113,117,121,125,129,
        133,137,141,145,149,153,157,161,165,170,174,178,182,187,191,196,
        200,205,210,214,219,224,229,234,239,244,249,255,260,266,271,277,
        283,289,295,301,308,314,321,328,336,343,351,360,369,380,391,405,
    )
    nodes=[5]+[x for s in left for x in (s,s+1)]
    u=check(5,target,nodes)
    assert F(620573282,10**9)<u*(2**160)<F(620573283,10**9)
    # Another calculation with ordinary forward differences on the integers.
    # Integer values of the product polynomial through degree 160 suffice.
    h=[prod(i-x for x in nodes[1:]) for i in range(2*d+1)]
    base=h[5]
    assert base>0
    y=0
    p=complete*target
    for k in range(2*d+1):
        y+=comb(n,k)*p**k*h[0]
        h=[b-a for a,b in zip(h,h[1:])]
    assert y==base*u
    print('PASS exact upper and matching law. Source test only.')


if __name__=='__main__':
    if sys.argv[1:]==['--search']:
        check(5,target)
    elif sys.argv[1:]:
        raise SystemExit('optional argument: --search')
    else:
        fixed()
