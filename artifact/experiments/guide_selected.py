"""Positive estimates on the sets selecting a guide difference.
Each range below uses one orientation. Intersect with T_f+T_g<=512.1.
"""
from fractions import Fraction as F
from functools import lru_cache
from time import perf_counter
from bisect import bisect_right
from shift_common import ceilfrac,E
import shape_tilt as st
import guide_switch as gs
from guide_projection import dc,histogram,value,offset_moments,pair_factor
from guide_split_dual import norm as L

if not __debug__:raise RuntimeError("enable assertions")
R=10**24
B=F(5,4)
U=2**80
STEP=16
grid=tuple(range(910,1106,15))
claim=F(1162,10000)
d=256


@lru_cache(None)
def mom():
    return offset_moments()


@lru_cache(None)
def inputs():
    return gs.read()


def record(a,b):
    return [(list(map(F,x)),F(y,10**16),max(0,F(z,10**16)))
              for x,y,z in inputs()[a,b]['values']]


def energy(x):
    return F(x,2)/dc.v


@lru_cache(None)
def first():
    return tuple((x,y) for x,y,v in histogram(STEP)
                 if energy(y)>=192 and energy(x)<300)


@lru_cache(None)
def other():
    return tuple((x,y,w) for x,y,w in histogram(STEP) if 16822-x>=first()[0][0])


@lru_cache(None)
def expgrid(i):
    a=F(i,1000)
    return tuple(ceilfrac(R*E((a-1)*(energy(x if a<1 else y)-d))) for x,y in first())


def bands(a,b):
    m,rot=mom()
    H=record(a,b)
    Y=[]
    for x,y in first():
        t0,t1,t2,*g=[value(q,x,y) for q,*_ in H[:7]]
        u=t0+2*L*(t2+pair_factor(1)*t1)
        u+=sum(pair_factor(j)*rot[(j+1)//2][0]*r for j,r in enumerate(g,3))
        Y.append([R,ceilfrac(R*u),*[ceilfrac(R*r*r) for r in g]])
    return Y


@lru_cache(None)
def tilted(a,b,top=300):
    # Running maxima per energy. Round each scalar bound *up*.
    X=bands(a,b) if (a,b)!=(0,0) else [[R] for _ in first()]
    p=[x for x,y in first()]
    assert 192<top<=300
    cap=2*dc.v*top
    h=[bisect_right(p,min(16822-x,cap))-1 for x,y,w in other()]
    assert min(h)>=0
    out=[]
    for k in grid:
        A=[]
        r=[0]*len(X[0])
        for v,e in zip(X,expgrid(k),strict=True):
            r=[max(t*m,x) for t,m,x in zip(v,[e]*len(r),r,strict=True)]
            A.append(r)
        out.append([[A[i][j] for i in h] for j in range(len(r))])
    return out


@lru_cache(None)
def envelope(a,b,c,h,high,top=300):
    # E_odd[predictors 1_S 1_(shape tail)] conditional on g.
    V=tilted(a,b,top)
    factor=[ceilfrac(R*st.ratio(F(c,1000),F(i,1000),F(h,1000),high)) for i in grid]
    return [[min(t*z for t,z in zip(factor,col,strict=True)) for col in zip(*group,strict=True)]
            for group in zip(*V,strict=True)]


@lru_cache(None)
def compare(a,b,c,h,high,lo,hi,top=300):
    # Retain a superset of all the selected bins for the partner.
    Y=envelope(a,b,c,h,high,top)
    J=[(i,u) for i,(x,y,u) in enumerate(other()) if energy(x)<hi and energy(y)>=lo]
    H=min(F(1),F(sum(u for i,u in J),U))
    z=[F(sum(u*v[i] for i,u in J),R**3*U) for v in Y]
    return H,*z


def result(a,b,p,h,t,J):
    q=record(a,b)
    m,rot=mom()
    H=dc.sqrt(B*p*h)
    e=H*(q[0][1]+2*L*(q[2][1]+pair_factor(1)*q[1][1]))
    r=hi=F(0)
    for i in range(3,7):
        x,y=rot[(i+1)//2]
        v=q[i][1]
        e+=H*pair_factor(i)*x*v
        r+=pair_factor(i)*y*(dc.sqrt(B*J[i-3])+B*dc.sqrt(h)*v)
    for i in range(7,15):
        j=(i+1)//2
        _,s,u=q[i]
        hi+=pair_factor(i)*(u*min(B*m[j],dc.sqrt(2*L*p*B*m[2*j-1]))
              +B*dc.sqrt(h)*s*dc.sqrt(min(m[2*j],2*L*m[2*j-1])))
    return tuple(2048*v for v in [t,e,r,hi,t+e+r+hi])


def price(a,b,rules):
    v=[compare(a,b,*s) for s in rules]
    z=[sum(t) for t in zip(*v,strict=True)]
    h,p,t,*J=z
    p=min(B*p,claim)
    return [p,*result(a,b,p,min(F(1),h),B*t,[B*y for y in J])]

def main():
    start=perf_counter()
    st.prerequisites()
    print('partner mass upper x1e10, normalized odd',flush=True)
    for t in [196,198,200,202,204,208,210,215,218,220,225,230,235,240]:
        print(t,ceilfrac(F(10**10*sum(w for x,y,w in other() if energy(x)<t),U)))
    for g,t in [(685,204),(695,205),(705,208),(715,210),(725,215),
                (735,218),(745,221),(755,224),(765,228)]:
        _,m=compare(0,0,0,g,True,192,t)
        print('G upper test',g,t,ceilfrac(m*10**10),flush=True)
    print('each change: p, main, error, rotation, high, total, ceilings x1e9',flush=True)
    for a,b,high,v in [(0,3,False,[480,490,500,510,520,530]),
                  (3,4,False,[455,460,470,480,490]),
                  (0,5,True,[620,630,640,650,660,670]),
                  (1,0,False,[500,510,520,530,540,550])]:
        for t in v:
            out=price(a,b,[(450,t,high,192,321)])
            print('switch',a,b,t,*[ceilfrac(r*10**9) for r in out],flush=True)
    for a,b,high,v in [(0,3,False,[(550,210),(530,220),(520,230),(515,321)]),
                       (3,4,False,[(510,210),(500,220),(490,230),(485,321)]),
                       (0,5,True,[(580,210),(610,220),(635,230),(655,321)])]:
        r=[]
        for t,k in v:
            r.append((450,t,high,192 if not r else r[-1][-1],k))
        out=price(a,b,r)
        print('stair',a,b,*[ceilfrac(t*10**9) for t in out],flush=True)
    print('PASS separate restrictions only. No claim of coverage. Seconds',round(perf_counter()-start,2))


if __name__=='__main__':main()
