"""Exact crossing witnesses in the five complete failures of Appendix M.
Only the public, frozen file is used. There is no fresh draw.
"""
from math import gcd,prod
from hashlib import sha256
from time import perf_counter
import numpy as np
import ring
from rate_coins import P,COLS,K,read
from rate_audit import N,Q,A,B,MASS,proposal
from exact_public import determinant_adjugate

if not __debug__:raise RuntimeError("enable assertions")
indices=(286,14222,14565,27939,29445)


def rows():
    # Direct Horner evaluation at the five one-based file indices.
    c=np.array(read(),dtype=np.int64).reshape(COLS,K)
    assert (P,K,COLS)==(65537,160,1025)
    for i in indices:
        a=pow(9,i-1,P)
        y=np.zeros(COLS,dtype=np.int64)
        for v in c.T[::-1]:y=(a*y+v)%P
        assert np.count_nonzero(y==65536)<=1
        yield i,proposal(y).tolist()


def check(a):
    d,J=determinant_adjugate(a)
    assert d>0 and ring.mul(a,J)==ring.const(d,N)
    return d,J


def row(f,g):
    assert all(len(h)==N and sum(h)%2==1 for h in (f,g))
    assert sum(x*x for x in f+g)<=16822
    fs,gs=ring.adj(f),ring.adj(g)
    D=ring.add(ring.mul(f,fs),ring.mul(g,gs))
    n,j=check(D)
    assert A*j[0]<B*n
    a,Jf=check(f)
    b,Jg=check(g)
    assert gcd(a,b)==1 and a%Q and b%Q
    # This solver is only a hint. Validate the solution in the integer ring.
    x,y=ring.ntru_solve(f,g,Q)
    assert ring.sub(ring.mul(f,y),ring.mul(g,x))==ring.const(Q,N)
    def num(F,G):
        return ring.mul(ring.add(ring.mul(F,fs),ring.mul(G,gs)),j)
    k=[(2*t+n)//(2*n) for t in num(x,y)]
    x=ring.sub(x,ring.mul(f,k))
    y=ring.sub(y,ring.mul(g,k))
    assert ring.sub(ring.mul(f,y),ring.mul(g,x))==ring.const(Q,N)
    assert all(-n<2*t<n for t in num(x,y))
    assert max(map(abs,x+y))>=128

    def orientation(label,f,x,a,Jf):
        z=ring.mul(x,Jf)
        h=[(2*t+a)//(2*a) for t in z]
        r=[t-a*l for t,l in zip(z,h,strict=True)]
        assert all(-a<2*t<a for t in r)
        R=ring.sub(x,ring.mul(f,h))
        assert ring.mul(f,r)==ring.scal(a,R)
        # h = -k in Appendix AF. Directly add the signed convolution
        # contributions on every failed position, without Kronecker packing.
        tails=[]
        for t,v in enumerate(x):
            if abs(v)<128:continue
            s=1 if v>0 else -1
            u=[s*l*f[(t-i)%N]*(1 if i<=t else -1) for i,l in enumerate(h)]
            assert sum(u)+s*R[t]==s*v
            tails.append((label,t,s,s*R[t],sum(u),s*v,sum(z>0 for z in u),sum(z<0 for z in u)))
        return max(map(abs,R)),tails
    X,u=orientation('F',f,x,a,Jf)
    Y,v=orientation('G',g,y,b,Jg)
    return (X,Y),u+v


def orbit(f,g,seen):
    # Energy distinguishes the swapped pairs, both within and across rows.
    x,y=(sum(t*t for t in h) for h in [f,g])
    assert x!=y and (min(x,y),max(x,y)) not in seen
    seen.add((min(x,y),max(x,y)))
    # If a nonidentity odd automorphism stabilized f up to signed
    # shift, so would one of order two in its cyclic subgroup.
    involutions=[a for a in range(3,2*N,2) if a*a%(2*N)==1]
    assert involutions==[511,513,1023]
    u=f+ring.neg(f)
    for a in involutions:
        t=[0]*N
        for i,v in enumerate(f):t[a*i%N]=(-1)**(a*i//N)*v
        assert all(t!=u[i:i+N] for i in range(2*N))
    m=prod(MASS[abs(v)] for v in f+g)
    print('energies',x,y,'single numerator bits',m.bit_length())
    return 2*(2*N)**2*N*m


def main():
    start=perf_counter()
    rows_out=[]
    total=0
    pairs=set()
    for i,(f,g) in rows():
        xy,ex=row(f,g)
        total+=orbit(f,g,pairs)
        rows_out.append((i,xy,ex))
        print(i,'max reps',*xy,'signed excursions',*ex,flush=True)
    n=sum(max(xy)<128 for _,xy,_ in rows_out)
    h=sha256(repr(rows_out).encode('ascii')).hexdigest()
    assert n==5 and h=='5036c2dcf802b5ee3e5f61668b4455eac45b9a233ac9b7f5bbf715e704208843'
    print('complete crossings among the five',n,'SHA256',h)
    assert max(max(xy) for _,xy,_ in rows_out)==93
    assert total>0 and total&(total-1)
    assert total.bit_length()==12279
    print('2^-16382 units. Total numerator bits',total.bit_length(),
          'strict lower exponent',16383-total.bit_length())
    print('total hex SHA256',sha256(hex(total).encode('ascii')).hexdigest())
    print('seconds',round(perf_counter()-start,2))
    print('PASS orbit lower bound only. No deterministic upper bound from the sample.')


if __name__=='__main__':main()
