"""Second summation of the fixed whole-range comparison in T2-TOTAL.

Shared inputs are the printed upper bounds on exclusions and zero terms,
the stored plane and harmonic tables, and the scalar shift prices through
(63). No import of width_total, width_mesh, width_rect or width_layer.
Rational mask thresholds, direct corner evaluation and new log tables.
"""
from fractions import Fraction as F
from functools import lru_cache
from pathlib import Path
from time import perf_counter
from math import factorial
import sys,json,numpy as np
import shift_combine as sc
import shift_allocate as sa
import radial_cover as rc

if not __debug__:raise RuntimeError("enable assertions")
root=Path(__file__).parent
I=10**6
logscale=10**8
expunit=1<<51
N=1<<17
def up(a,b):return -((-a)//b)


def arrays():
    # Upper integrals of 1/x on [1,m/N].
    A=[0]
    for n in range(N,2*N):
        A.append(A[-1]+up(10**14,n))
    hi=np.array([up(x,10**8) for x in A],dtype=np.int64)
    # Upper exp(-j/2000) by a rational recurrence.
    low=sum(F(1,2000**j*factorial(j)) for j in range(4))
    J=[expunit]
    for j in range(70000):J.append(up(J[-1]*low.denominator,low.numerator))
    assert J[-1]<5000 and hi[-1]<=693150
    return hi,np.array(J,dtype=np.int64)


L,E=arrays()
bins=np.array([expunit<<j for j in range(1,10)],dtype=np.int64)


def logsum(x):
    # Consensus scale in logs is 10^-6. No libm log or exponential.
    assert x.dtype==np.int64 and 1<=x.shape[-1]<=306 and abs(x).max()<10**12
    a=x.max(axis=-1)
    s=E[np.minimum((a[...,None]-x)//500,len(E)-1)].sum(axis=-1)
    assert s.min()>=expunit and s.max()<=306*expunit
    k=np.searchsorted(bins,s,side='right')
    m=((s-1)>>(34+k))+1
    assert m.min()>=N and m.max()<=2*N
    return a+L[-1]*k+L[m-N]


@lru_cache(None)
def ratio(g,s):
    if g==s:return 0,0
    z=F(g-s,g+s)
    assert abs(z)<=F(43,100)
    v=sum(2*z**j/j for j in range(1,43,2))
    err=3*abs(z)**43
    return ((v-err)*logscale)//1,-(((-v-err)*logscale)//1)


def cutoff(s,t,c,r,g):
    # Each bound is a necessary condition. A full unit cell
    # has G in [g,g+1)/1000 and T_f in [t,t+1).
    a=ratio(g,s)[0]*256*r
    b=ratio(g+1,s)[1]*256*r
    return a<=logscale*c*(t+1-256),b>=logscale*c*(t-256)


# Table is partner lower cut, two W limits, switch G and high cut.
plan=[(198,505,540,591,688),(205,495,530,615,708),
      (212,485,520,635,726),(220,480,510,660,750),
      (230,475,505,686,782),(240,475,505,710,814),
      (248,475,505,730,814),(256,475,505,730,814)]


def assignments(g,rows=plan):
    J=[]
    for t in range(198,300):
        if ratio(g,1000)[0]*256+38*(logscale//100)*256>=logscale*(t+1-256):continue
        if not (cutoff(460,t,1,1,g)[1] and cutoff(440,t,1,2,g)[1]):continue
        # Traverse bands in order. Keep the earliest possible cutoff,
        # even if a particular point will only enter a later interval.
        seen=set()
        for l,a,b,c,d in rows:
            if g>=d or t+l>512:continue
            v,u=cutoff(a,t,9,20,g)
            w,z=cutoff(b,t,9,20,g)
            choices=[v,u and w,z and g<c and g<650,z and g<c and g>=650,
                     z and g>=c and g<666,z and g>=c and g>=666]
            assert any(choices)
            for j,r in enumerate(choices):
                if r and j not in seen:
                    seen.add(j)
                    J.append((j,t-198,l))
    return np.array(J,dtype=np.int64).reshape(-1,3).T


def read(name,key='id'):
    return {x[key]:x for x in map(json.loads,(root/name).read_text().splitlines())}


options=[0,0,0,1,1,2,2,3,3,3,3,4,4,4,5,5,6,6]
A=np.array([0,20,30],dtype=np.int64)
surcharge=np.array([0,20785,34694],dtype=np.int64)*2560
rate=np.array([0,223145,356675],dtype=np.int64)
# -log(.8) < .223145, -log(.7) < .356675 by positive series.
assert all(sum(F(int(j),I)**k/factorial(k) for k in range(12))>=F(100,100-int(l))
           for j,l in zip(rate,A,strict=True))


def exps():
    D=read('width_covers.txt')
    Y=read('width_diagonal.txt')
    T=read('width_errors.txt')
    assert sorted(D)==sorted(Y)==sorted(T)==list(range(len(options)))
    X=[]
    mass=0
    for i,p in enumerate(options):
        ii=[]
        for j,(a,b,r) in enumerate(T[i]['data']):
            t,v,_=r[6 if j==0 else 4]
            mass+=v
            x=up(t,10**6)
            if j>=2:
                h=options.count(p)*3
                x+=Y[i]['data'][j-2][1]+{6:1791760,9:2197225,12:2484907}[h]
            ii.append(x)
        X.append(ii)
    assert mass<=231827302
    W=np.array([up(x,10**6) for x in rc.transfer()],dtype=np.int64)
    H={k:np.array([D[i][k] for i in range(len(D))],dtype=np.int64) for k in ['u','main','aux']}
    return np.array(X,dtype=np.int64),W,H


def vertex(g,W,H):
    lo,hi=ratio(g,1000)
    steps=(np.arange(198,301,dtype=np.int64)-256)[:,None,None]
    def row(Q):
        assert Q.dtype==np.int64 and abs(Q).max()<3*10**7
        a,b,c=Q.transpose(2,0,1)
        z=np.where(c>=0,hi,lo)+57700000
        # Units 10^-7 for Q, 10^-8 for z. Bound numerator by 4e18.
        assert abs(z).max()<=logscale
        x=(a*256+b*steps)*logscale+c*256*z
        return up(x,10*logscale)
    v=logsum(W+row(H['main']))
    u=logsum(W+row(H['aux']))
    q=row(H['u'])
    q[...,0]+=v
    q[...,1]+=v
    q[...,2:]+=up(v[...,None]*(100-A)+u[...,None]*A,100)+surcharge
    assert abs(q).max()<10**11
    return np.maximum(q[1:],q[:-1])


def proof(g,V,ell):
    # For a given g, optimize in every energy row. First compute
    # the part independent of the partner lower energy.
    p,q=V[...,0],V[...,1]
    diag=V[...,2:]
    Z=[]
    for u in range(38,81,2):
        G=(g,g+1)
        a,b,_,X=sc.price(G,26,425,192,u)
        x=X+7238000
        y=sa.early(G,u,-8118676)
        assert x.shape==y.shape==(695,) and max(np.max(abs(x)),np.max(abs(y)))<10**11
        # Sufficient split indices around the breakpoint, in either order.
        J=np.searchsorted(y-x,q-p)
        def cost(j):
            v=np.clip(j,0,694)
            s=logsum(np.stack((q+x[v],p+y[v],p+b),axis=-1))
            t=logsum(np.stack((s[...,None]+rate,diag+a),axis=-1))
            return t.min(axis=-1)
        z=np.minimum(cost(J),cost(J-1))
        Z.append(np.stack([z[:,[i for i,b in enumerate(options) if b==p0]].min(axis=-1)
                           for p0 in range(7)],axis=-1))
    grid=np.stack(Z,axis=0)
    factor=np.arange(42,-1,-2,dtype=np.int64)*10000
    j,t,l=ell
    S=grid[:,t,:]-factor[:,None,None]*l[None,:,None]+3465736
    return (-S.min(axis=0))//2


def expneg(m):
    assert type(m) is int and -10**9<=m<0
    x=F(-m,1024*I)
    v=sum(x**i/factorial(i) for i in range(9))
    unit=10**22
    z=up(v.denominator*unit,v.numerator)
    for _ in range(10):z=up(z*z,unit)
    return F(z,unit)


def cost(row,H):
    s=expneg(row['tail'][-1])
    t=sum(expneg(min(x-y for x,y in zip(r,H,strict=True))) for r in row['rows'])
    return 2048*(s+F(662,100)*t)


def check():
    now=perf_counter()
    sc.check()
    sa.sr.prerequisites()
    assert sc.I==I and rc.S==10**7 and rc.C==577000000000
    for a,b in [(7238000,1390),(3465736,32),(1791760,6),(2197225,9),(2484907,12)]:
        assert sum(F(a,I)**k/factorial(k) for k in range(70))>=b
    X,W,H=exps()
    b=vertex(410,W,H)
    table=[[] for _ in range(6)]
    for g in range(410,813):
        a,b=b,vertex(g+1,W,H)
        e=assignments(g)
        if e.size:
            M=proof(g,np.maximum(a,b)+X,e)
            for j in range(len(table)):
                U=M[e[0]==j]
                if len(U):table[j].append(U.min(axis=0))
        if g%100==0:print('through',g,'seconds',round(perf_counter()-now,2),flush=True)
    q=read('width_bands.txt')
    total=0
    for i,B in zip((4,3,0,0,5,5),table,strict=True):
        h=list(map(int,np.minimum.reduce(B)))
        z=cost(q[i],h)
        total+=z
        print('guide',i,'suppression x1e6 incl log32',*h,'cost x1e9',-((-z*10**9)//1),flush=True)
    # Independent addition using the outward rounded entries of T2-TOTAL.
    omitted=F(6881854+2*24547,10**10)+F(2*231827302,10**12)+F(94280+56739,10**9)
    zero=(F(4*21203742,5)+1645743+609847+361413)/10**9*(1+F(1,1<<300))
    ref=zero+omitted+total
    good=F(8675,10**5)-F(43,40)*ref-F(957314,10**9)
    print('x1e9: upper nonconstant, D, lower good',-((-total*10**9)//1),-((-ref*10**9)//1),good*10**9//1,flush=True)
    assert ref<F('.0216') and good>F(1,16)
    print('PASS second grid summation with shared input allowances. Seconds',round(perf_counter()-now,2))


if __name__=='__main__':check()
