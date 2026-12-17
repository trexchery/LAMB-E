"""Combine (69) with the ordered positive measure on W_.45.
Bounds are per orientation in a symmetric choice, with 2048 rows.
No geometric feasibility claim for the printed cutoffs.
"""
from fractions import Fraction as F
from functools import lru_cache
from time import perf_counter
import shape_ordered as so
import guide_selected as gs
from shift_common import E,ceilfrac
if not __debug__:raise RuntimeError("enable assertions")


@lru_cache(None)
def bound(a,b):
    X=gs.bands(a,b)
    Y=gs.first()
    m={}
    for l in {s[2] for s in so.configs}:
        Z=gs.expgrid(1000-l)
        m[l]=[F(max(u*v for u,v in zip(z,Z,strict=True)),gs.R**2) for z in zip(*X,strict=True)]
    return m


@lru_cache(None)
def data():
    return so.read()


def main_part(a,b,h):
    i=so.cuts.index(h)
    m=bound(a,b)
    v=[(F(data()[k][i],so.scale),m[k[2]]) for k in so.configs]
    t=gs.compare(a,b,450,h,False,192,321)[1:]
    return [min(gs.B*w,F(1,20000)*w+min(p*q[j] for p,q in v)) for j,w in enumerate(t)]


def merged(a,b,h,rules=()):
    # A union of whole W_.45 tail with additional strips.
    v=[x for x in main_part(a,b,h)]
    for l,u,c,t,high in rules:
        add=gs.compare(a,b,c,t,high,l,u)[1:]
        v=[x+gs.B*y for x,y in zip(v,add,strict=True)]
    p,t,*J=v
    p=min(gs.claim,p)
    return [p,*gs.result(a,b,p,F(1),t,J)]


def main():
    start=perf_counter()
    gs.st.prerequisites()
    print('W_.45 cutoff x1k; p, main, residual, rotation, high and summed switch x1e9',flush=True)
    for a,b,l,r in [(0,3,475,525),(3,4,445,490),(1,0,485,525)]:
        for h in range(l,r+1,5):
            print(a,b,h,*[ceilfrac(x*10**9) for x in merged(a,b,h)],flush=True)
        print('seconds',round(perf_counter()-start,2),flush=True)
    for a,b,h,g in [(0,3,500,520),(3,4,470,490),(0,3,495,510),(3,4,465,480)]:
        for t in [210,215,220,225]:
            v=merged(a,b,h,[(192,t,450,g,False)])
            print('high and low',a,b,h,g,t,*[ceilfrac(x*10**9) for x in v],flush=True)
    print('PASS selected comparisons only. Seconds',round(perf_counter()-start,2))


if __name__=='__main__':main()
