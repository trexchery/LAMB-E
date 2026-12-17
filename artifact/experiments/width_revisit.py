"""Another traversal of the range calculation in Appendix AN.

Reads the same plane designs, shared envelopes and harmonic rows. Uses
the log tables, scalar prices and energy-first assignment of width_reverse.
No call to the main cell, selection or accumulation routines. The six
zero/omission inputs are taken as printed, not redetermined here.
"""
from fractions import Fraction as F
from math import factorial
from time import perf_counter
import numpy as np
import width_reverse as w

if not __debug__:raise RuntimeError("enable assertions")
# Rows are (first possible partner energy, a, b, c, upper).
rows=((198,500,530,606,688),(205,490,520,630,708),
      (212,480,510,650,726),(220,475,500,675,750),
      (230,470,495,701,782),(240,470,495,725,814),
      (248,470,495,745,814),(256,470,495,745,814))
norm=(781262782,242781518,78706055)
guides=(4,3,0,0,5,5)
scale=10**9
I=w.I


def inputs():
    D=w.read('width_shared.txt')
    assert sorted(D)==list(range(18))
    W=np.array([w.up(x,10**6) for x in w.rc.transfer()],dtype=np.int64)
    T=[]
    mass=0
    for i,p in enumerate(w.options):
        ii=[]
        for j,(mu,s,r) in enumerate(D[i]['threshold']['data']):
            # 350,400,...,700. The shared diagonal means start at 500.
            t,m,_=r[7 if not j else 4]
            assert s>0 and t==256*mu+w.up((14 if not j else 11)*s,2)
            mass+=m
            x=w.up(t,10**6)
            if j>=2:
                n=3*w.options.count(p)
                x+=D[i]['diag'][j-2][1]+{6:1791760,9:2197225,12:2484907}[n]
            ii.append(x)
        assert len(ii)==5
        T.append(ii)
    assert mass==182688930
    H=[{k:np.array([D[i]['plans'][j][k] for i in range(18)],dtype=np.int64)
        for k in ('main','aux','u')} for j in range(3)]
    return np.array(T,dtype=np.int64),W,H


def check():
    now=perf_counter()
    w.sc.check()
    w.sa.sr.prerequisites()
    assert I==10**6 and w.rc.S==10**7 and w.rc.C==577000000000
    for a,b in [(7238000,1390),(3465736,32),(1791760,6),(2197225,9),(2484907,12)]:
        assert sum(F(a,I)**k/factorial(k) for k in range(70))>=b
    T,W,H=inputs()
    def v(g):return np.stack([w.vertex(g,W,h) for h in H])
    b=v(410)
    table=[[[] for _ in guides] for _ in norm]
    for g in range(410,813):
        a,b=b,v(g+1)
        e=w.assignments(g,rows)
        if e.size:
            for j,u in enumerate(np.maximum(a,b)+T):
                R=w.proof(g,u,e)
                for k,t in enumerate(table[j]):
                    z=R[e[0]==k]
                    if len(z):t.append(z.min(axis=0))
        if g%100==0:print('through',g,'seconds',round(perf_counter()-now,2),flush=True)
    q=w.read('width_bands.txt')
    whole=0
    for k,i in enumerate(guides):
        x=q[i]
        z=w.expneg(x['tail'][-1])
        for j,m in enumerate(norm):
            h=list(map(int,np.minimum.reduce(table[j][k])))
            finite=sum(w.expneg(min(a-b for a,b in zip(row,h,strict=True))) for row in x['rows'])
            z+=6*F(m,scale)*finite
            print('group',k,'band',j,'log32 margin x1e6',*h,flush=True)
        whole+=2048*z
        print('charge x1e9',w.up(2048*scale*z,1),flush=True)
    omit=F(6881854+2*24547,10**10)+F(2*182688930,10**12)+F(94280+56739,scale)
    zero=(F(4*21203742,5)+865556+451279+201581)/scale*(1+F(1,1<<300))
    D=zero+omit+whole
    good=F('.08675')-F(43,40)*D-F('.000957314')
    bad=F('1.083287068')*D+F(772378+367276,scale)
    print('nonzero, D, lower good, upper range x1e9',
          w.up(whole*scale,1),w.up(D*scale,1),(good*scale)//1,w.up(bad*scale,1),flush=True)
    assert D<F('.020261') and good>F('.06401') and bad<F('.023089')
    print('PASS second three-band traversal on shared inputs. Seconds',round(perf_counter()-now,2))


if __name__=='__main__':check()
