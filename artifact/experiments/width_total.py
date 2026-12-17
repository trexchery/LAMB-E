"""Whole fifth-test calculation with disjoint partner masks.
All outward scores have integer or rational arithmetic. Read T2-TOTAL
for hypotheses on the input tables and the domain of the transforms.
"""
from fractions import Fraction as F
from time import perf_counter
from functools import lru_cache
import numpy as np
import width_mesh as w
import width_layer as wl
import width_bands as wb
import guide_ordered as go
import guide_selected as gs
from shift_common import E,ceilfrac
if not __debug__:raise RuntimeError('enable assertions')

scale=10**9
m=1+F(1,2**300)
cuts=(198,205,212,220,230,240,248,256,321)
stages=((500,535,581,688),(490,525,605,708),(480,515,625,726),(475,505,650,750),
        (470,500,676,782),(470,500,700,814),(470,500,720,814),(470,500,720,814))
base=F(21203742,scale)*F(4,5)
outside=F(6930948,10**10)
mask=F('6.62')*F('1.155')
assert 3*F('1.155')**2>=4


def validate(C,R):
    assert 192<=C[0]<C[-1] and C[-1]>=300 and len(C)==len(R)+1
    assert all(a<b for a,b in zip(C,C[1:]))
    assert all(410<=a<b<=600 and b<c<d<=814 for a,b,c,d in R)
    assert all(j<=a and k<=b and l>=c and u>=d for
               (a,b,c,d),(j,k,l,u) in zip(R,R[1:]))


@lru_cache(None)
def price(ix,z):
    q=labels()[ix]
    rows=np.array(q['rows'],dtype=np.int64)
    assert rows.shape[0]+1==len(q['tail'])
    assert abs(rows).max()<10**11 and max(map(abs,z))<10**11
    hi=np.min(rows-np.array(z,dtype=np.int64),axis=1)
    finite=sum(E(F(int(a),w.I)) for a in hi)
    return 2048*(mask*finite+E(F(q['tail'][-1],w.I)))


@lru_cache(None)
def labels():return wb.read()


def grid(C,step=1):
    X=w.build(step,1)
    L=np.broadcast_to(np.array(C[:-1],dtype=np.int64)[:,None,None],(len(C)-1,*X[2].shape))
    return X,L


@lru_cache(None)
def shape(G,T,h,low):
    # Outward test for existence of W_.45 <= h/1000, or >= h/1000.
    fun=w.loglo if low else w.loghi
    a=G[:-1] if low else G[1:]
    b=T[1:] if low else T[:-1]
    X=np.array([fun(g,h)*20*256 for g in a],dtype=np.int64)
    Y=np.array([w.B*9*(t-256) for t in b],dtype=np.int64)
    return X[:,None]<=Y if low else X[:,None]>=Y


def groups(X,Y,C,R,parts):
    validate(C,R)
    G,T,A,D=X
    g,h=np.array(G[:-1])[:,None],np.array(G[1:])[:,None]
    t,u=np.array(T[:-1])[None,:],np.array(T[1:])[None,:]
    # Coverage invariant of T2-TOTAL. A real retained interval
    # contributes its first band and first cell to the group below.
    # Additional candidates only weaken the uniform suppression.
    Q={}
    def test(s,low):return shape(tuple(G),tuple(T),s,low)
    for j,(a,b,c,d) in enumerate(R):
        # Partner lower endpoint C[j]. Nonemptiness is necessary only.
        keep=A&(u>C[0])&(t+C[j]<=512)&(g<d)
        for i,B in [(4,test(a,True)),(3,test(a,False)&test(b,True)),
                    (0,test(b,False)&(g<c)),(5,test(b,False)&(h>=c))]:
            for k,(l,r) in enumerate(zip([410]+parts.get(i,[]),parts.get(i,[])+[813],strict=True)):
                J=keep&B&(g<r)&(h>=l)
                if J.any():Q.setdefault((i,k),[]).append(Y[j,J].min(axis=0))
    return {k:tuple(map(int,np.minimum.reduce(v))) for k,v in Q.items()}


def prices(X,Y,C,R,parts):
    q=groups(X,Y,C,R,parts)
    return {k:price(k[0],v) for k,v in q.items()}


@lru_cache(None)
def omission(C,D):
    # The small-T tail lies wholly within the computed histogram.
    assert gs.energy(gs.other()[-1][1])>=C[0]
    low=F(sum(u for x,y,u in gs.other() if gs.energy(x)<C[0]),gs.U)
    high=sum(gs.compare(0,0,0,d,True,C[j],C[j+1])[1] for j,d in enumerate(D) if d<813)
    return 2*m*low,2*m*high


@lru_cache(None)
def change(a,b,C,D):
    # Only one application of the residual part of (69).
    if (a,b)==(0,5):
        return gs.price(a,b,[(0,h,True,C[j],C[j+1]) for j,h in enumerate(D)])[-1],0
    return min((go.merged(a,b,h,[(C[j],C[j+1],450,t,False)
                     for j,t in enumerate(D) if t>h])[-1],h)
               for h in go.so.cuts if h>=min(D))


def constant(C,R):
    A,B,H,D=zip(*R,strict=True)
    return [change(0,3,C,B),change(3,4,C,A),change(0,5,C,H)],omission(C,D)


def show(*v):
    return [ceilfrac(q*scale) for q in v]


def combine(non,charges,e,details=False):
    z,(low,high)=charges
    v=m*(base+sum(a for a,h in z))
    rem=outside+low+high+2*F(e,10**12)
    n=sum(non.values())
    if details:
        print('low high common width',*show(low,high,outside,2*F(e,10**12)),
            'switches [price, cut]',[(show(a)[0],h) for a,h in z],flush=True)
        print('nonconstant by group',[(k,show(a)[0]) for k,a in non.items()],flush=True)
    x=v+rem+n
    r=F('.000595983')+F('1.17')*x
    g=F('.08675')-F('1.075')*x-F('.000957314')
    return (*show(v,rem,n,x,r),int(g*scale))


def main():
    start=perf_counter()
    elapsed=lambda:round(perf_counter()-start,1)
    gs.st.prerequisites()
    C=cuts
    X,L=grid(C)
    print('G T shape, retained',X[2].shape,int(X[2].sum()),'seconds',elapsed(),flush=True)
    for u,v in [(650,550),(700,600),(700,650)]:
        Y,e=wl.batch(X,u,v,L)
        print('cuts',u,v,'seconds',elapsed(),flush=True)
        print('increments, base w switches, all omissions, nonconstant, D, table upper, lower good x1e9',flush=True)
        for da,db,dc in [(0,0,0),(5,5,0),(10,10,0),(5,5,10),(5,10,10),(10,5,10)]:
            R=tuple((a+da,b+db,c+dc,d) for a,b,c,d in stages)
            z=constant(C,R)
            n=prices(X,Y,C,R,{5:[666],0:[650]})
            r=combine(n,z,e,True)
            print(da,db,dc,*r,'seconds',elapsed(),flush=True)
    print('PASS arithmetic aggregation, subject to input estimates in T2-TOTAL.',elapsed())


if __name__=='__main__':main()
