"""Directed arithmetic for the flat shifted comparison (T2-FLAT).
Only checks the stated hypotheses and conditional bounds. No inference about
the frequency expansion as a whole or the mass on the stated first-slot set.
"""
from functools import lru_cache
from fractions import Fraction as F

from shift_common import E,expc,up,ln,d,n,pi,v,constant_checks,squarecheck,trace,local

if not __debug__:
    raise RuntimeError("run with assertions enabled")


def check_entropy():
    # Bound log(1+exp(-t/32-.067(64-t)_+)) by t/448 on t>=9.
    for t in [9,64]:
        z=-F(t,32)-F(67,1000)*(64-t)
        assert 1+E(z)<1/E(-F(t,448))
    assert 12289*512<1/E(-16)
    assert F('0.38')*360>8*v
    assert F(8*180,7)<16**2 and F(15*180,7)<20**2
    assert 16**8 < 24**7 and 20**15 < 650**7
    assert 24*E(F(16*8,7))<1/E(-22)
    assert F(512*16,9)*650*E(F(16*8,7))<1/E(-32)


@lru_cache(None)
def variance_data(P):
    # With S sum of two unit exponentials, V=min(20,1/(P S)).
    # Under mass max(1,1/(20 P S)), integrate exp(q V).
    b=F(1,20)
    M=E(-b/P)+b/P
    L=32
    # Tail is monotone. At every left endpoint use the upper value.
    a=[up(M)]+[up(M-(1+F(L,k)/P)/E(F(L,k)/P)) for k in range(1,20*L)]
    ans=[]
    for j in range(61):
        z=E(F(j,100*L))
        v1=1
        total=0
        for y in a:
            total+=up(y*v1)
            v1=up(v1*z)
        ans.append(up(M+total*(z-1)))
    return tuple(ans)


@lru_cache(None)
def lattice(P,Q,r):
    assert 0<Q<=P and 0<=r<1
    coeff=[up(((1-r)*a+r*b)**d) for a,b in
           zip(variance_data(P),variance_data(Q),strict=True)]
    # Chernoff at lower endpoint for average V; at most 20.
    s=0
    for j in range(320):
        a=F(j,16)
        z=E(-2*pi*pi/(a+F(1,16)))
        th=up((1+2*z/(1-z))**n)
        s+=up(th*min(up(c*expc(-a*F(i,100)*d)) for i,c in enumerate(coeff)))
    return up(s)


@lru_cache(None)
def scaled(j,lower):
    # Cost of one coset; j<=695. Drop the parity before changing variance.
    def option(a):
        x=2*pi*pi*v*a/E(F(j,d))
        return up(expc(-j-lower*(1-1/a))*a**d*trace(x))
    return min(option(F(i,10)) for i in range(10,25))


@lru_cache(None)
def exceptions(j,lower,s):
    assert j<=695
    # Includes parity of the first slot, count, and difference damping.
    return up(2*scaled(j,lower)*E(F(j+1,32)+F(67,1000)*s+(22 if j<695 else 32)))

def check(ell,lower,lo,hi,omega,U,p,P,Q,r,s,gain,show=True):
    lo,hi,u,p,P,Q,r=map(F,[lo,hi,U,p,P,Q,r])
    assert 0<lo<=hi and F('.38')<=u<=1 and omega<=35 and p<=P
    assert ell>=0 and lower>=0 and (r>0 or gain==0)
    # Standalone bound on the (unweighted) envelope.
    th=lattice(P,Q,r)
    L=up((P/p)**d*th*E(-gain))
    A=8*expc(-(1-u)*ell)
    mass=1+F(1,2**355)
    B=up(mass*u**(-d))
    diag=up(B*mass*(1/(2*pi*p))**d)
    deletions=up(u**(-d)*mass*E(-404))
    temp=[]
    for j in range(695):
        R=min(B,local(u,omega,j,lo,hi))
        temp.append((R,up(R*L*exceptions(j,lower,s))))
    tail=up(B*L*exceptions(695,lower,s))
    suffix=[tail]
    for a,b in reversed(temp):
        suffix.append(suffix[-1]+b)
    cur=0
    best=None
    for j,(a,b) in enumerate(temp):
        cur=max(cur,a)
        v1=up(cur*mass+suffix[694-j])
        if best is None or v1<best[0]:
            best=v1,j,cur,suffix[694-j]
    y=up(A*(diag+deletions+best[0]))
    if show:
        print("ell lower G omega u p P Q r s gain",ell,lower,float(lo),float(hi),omega,
              U,float(p),float(P),float(Q),float(r),s,gain)
        print("logs envelope + lattice / cut / diag del small large tail / sum",
              *(round(ln(x),2) for x in [L,th]),best[1],
              *(round(ln(A*x),2) for x in [diag,deletions,best[2],best[3],tail]),
              round(ln(y),3),flush=True)
    return y


if __name__=="__main__":
    constant_checks()
    squarecheck()
    check_entropy()
    rows=[
        (208,210,'.39','.71',35,'.56','.34','.77','.77','0',400,0),
        (220,210,'.43','.69',32,'.58','.32','.94','.12','.16',360,42),
        (235,215,'.44','.67',30,'.56','.34','1.02','.12','.2',350,58),
        (240,222,'.47','.64',30,'.57','.33','1.16','.12','.2',300,72),
        (250,235,'.48','.62',28,'.55','.35','1.3','.12','.24',280,90),
        (250,235,'.51','.61',27,'.58','.34','1.36','.12','.24',270,95),
        (250,235,'.51','.61',27,'.61','.32','1.4','.12','.24',270,100),
        (255,230,'.50','.59',25,'.56','.35','1.4','.12','.24',250,95),
        (250,240,'.52','.59',25,'.54','.355','1.5','.12','.24',230,105)]
    for row,b in zip(rows,[113,122,139,142,151,156,147,153,150],strict=True):
        value=check(*row)
        assert value<1/E(b)
    # Exact length and exponent costs in the obstruction example.
    assert 96*96+17==9233 and 9233<=512**2
    assert F(156,2)-F(10)-F('.0022')*9233>47
    print('PASS for nine flat prices. No bound on all frequencies or on the first-slot losses.')
