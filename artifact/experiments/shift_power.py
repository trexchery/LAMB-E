"""Trace and prime-factor savings on the remaining modulus (T2-POWER).
The second moment or slope cut can be selected separately at each rate.
"""
from shift_cancel import F,E,expc,up,log_ceil,root,v,ceilfrac,comb,constants
from shift_common import trace,d,tau,pi
from shape_divisors import hi,S,T,census,cover,ceildiv
from functools import lru_cache

if not __debug__:raise RuntimeError("enable assertions")


@lru_cache(None)
def thermal(y):
    # Convex in log y. Only for the unit-slope lattice.
    y=F(y)
    if y<=58:return trace(y)
    return up(1+up(trace(58)-1)*up((58/y)**58))


@lru_cache(None)
def pair(t,z):
    return up(expc(-z/2)*thermal(t/E(z/d)))


@lru_cache(None)
def subset(t,m,k,x,y):
    # m of the logs equal x, k-m equal y.
    assert 0<=m<=k and x>0 and y>0
    return up(sum(F('6.01')**(a+b)*comb(m,a)*comb(k-m,b)*pair(t,a*x+b*y)
                  for a in range(m+1) for b in range(k-m+1)))


def lifted(t,M,B,k):
    # M distinct remaining primes or fewer, total log index <= B.
    assert type(M) is int and type(k) is int and 0<=k<=M and B>=9*M
    if k==0:return thermal(t)
    H=B+9*(k-1)
    assert k*H<=420*M
    vals=[subset(t,i,k,F(9),F(H-9*i,M-i) if i<k else F(9)) for i in range(k+1)]
    return up(root(thermal(t)*max(vals))/4**k)


def fixed(t,L,k):
    # For k selected logs with total <= L and each >=9.
    assert type(k) is int and 0<k and 9*k<=L<=420
    b=max(subset(t,k-1,k,F(9),F(L-9*(k-1))),subset(t,k,k,F(9),F(9)))
    return up(root(thermal(t)*b)/4**k)


def newterminals(rate=F(1)):
    assert F(1,2)<=rate<=2
    return tuple(ceilfrac(S*thermal(2*pi*pi*v/(rate*E((j+1)*hi/d)))) for j in range(T+1))


def prerequisites():
    constants()
    assert F('6.01')>6 and F(100)**2<12289
    assert E(58/tau)<1+F(512,1)/tau
    assert E(9)<12289
    assert E(-F(2520))*2**3594<1
    assert E(-2250)*(512*v*F('.70'))**256<1
    assert E(-F('9.42'))*12289<1


def main():
    prerequisites()
    print("log multipliers relative to 4^M x10, ceilings")
    for t in [36,44,48,52,56,58,60,64,68,72,76,80,90,100,120]:
        row=[trace(t),thermal(t)]
        for M in [16,25,30]:
            row.append(min(lifted(F(t),M,2250,k) for k in range(1+M*420//2300)))
        for k,L in [(4,115),(6,165),(8,200)]:
            row.append(min(thermal(t),fixed(F(t),L,k)))
        print(t,*(log_ceil(x) for x in row),flush=True)
    M=newterminals()
    print("dual multipliers x1e4",*[(j,ceildiv(M[j]*10000,S)) for j in [0,335,400,450,500,550,600,650]])
    assert E(-hi)<F(1,2) and (512*v*F('.70'))**256<2**3210
    u=census()
    for r in [16,18,20,22,24,26,28,30,32]:
        print("distinct factors, mass ceiling x1e9",r,ceildiv(cover(u,M,r,3210+r)*10**9,S),flush=True)
    print("Universal and conditional trace prices only. No fifth-test estimate.")


if __name__=="__main__":main()
