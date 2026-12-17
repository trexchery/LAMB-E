"""Certified acceptance for an explicit family, and public min-entropy.
Use Jacobi sums only to specify integer candidates. Exact convolution
verifies the relation. Displayed logarithms are diagnostics only.
"""
from fractions import Fraction as F
from math import prod, log2, isqrt
from proposal_mass import weights, counts, n, q, C
import ring


def lp(x):
    return log2(x.numerator)-log2(x.denominator)


def first():
    a = [weights[0]**n]
    for k in range(1,C-q+1):
        y = sum(((n+1)*j*j-k)*counts[j]*a[k-j*j]
                for j in range(1,min(17,isqrt(k))+1))
        z,r = divmod(y,k*weights[0])
        assert not r and z>=0
        a.append(z)
    short = F(sum(a[1::2]),2**8191)
    assert q<128**2 and 10*weights[0] < 65536
    delta = 2*((1+F(1,10)+F(9,80))/2)**256
    mass = (1-F(n,q))*short - n*delta
    print("first slot log2",lp(short),lp(delta),lp(mass))
    return mass


def field_logs():
    h = next(x for x in range(2,q) if pow(x,(q-1)//2,q)!=1 and pow(x,(q-1)//3,q)!=1)
    L = {pow(h,i,q):i for i in range(q-1)}
    assert len(L)==q-1 and 0 not in L and (q-1)%(2*n)==0
    print("base",h)
    return L


def jacobi(L,b):
    assert 1 <= b < 2*n-1
    g = [0]*n
    for x in range(2,q):
        j = (L[x]+b*L[1-x+q])%(2*n)
        g[j%n] += 1 if j<n else -1
    assert sum(g)%2==1 and sum(x*x for x in g)==q
    assert ring.mul(g,ring.adj(g))==ring.const(q,n)
    return g


def orbit(g):
    # Signed shift with the unique extremum positive at zero.
    assert max(map(abs,g))==16 and sum(abs(x)==16 for x in g)==1
    unroll = g+[-x for x in g]+g
    j = unroll.index(16)
    u = unroll[j:j+n]
    def conjugate(a):
        z = [0]*n
        for i,x in enumerate(u):
            k = (i*a)%(2*n)
            z[k%n] = x if k<n else -x
        return tuple(z)
    assert len(set(conjugate(a) for a in range(1,2*n,2)))==n
    return 2*n*n


def run():
    f = first()
    L = field_logs()
    assert L[11]==1 and 2**32*q < 72107278641426
    g = jacobi(L,2)
    hist = [sum(abs(x)==k for x in g) for k in range(18)]
    print("Jacobi(1,2), counts by magnitude", hist)
    assert hist==[46,86,77,68,52,56,45,19,19,17,10,3,3,6,2,2,1,0]
    o = orbit(g)
    mass = F(o*prod(weights[abs(j)] for j in g),2**8191)
    assert o==2**19 and mass*2**2232>1 and f*2**63>1
    assert f*mass*2**2295>1
    print("second slot, joint log2",lp(mass),lp(f*mass))
    # The cap on each ratio is a statement on the unconditioned law.
    assert 4*2**11*F(6450,65536)**1024*F(9705,10000)**8996 < F(1,2**3800)
    assert 16382-2295==14087 and 14087-10==14077
    assert 3800-2295==1505 and 1505-384==1121
    print("PASS accepted family > 2^-2295 and public min-entropy > 1505")


if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    run()
