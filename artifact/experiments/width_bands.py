"""Exact label price tables, with signed-placement comparison (27).
Each column is independent of the geometric-mean and arithmetic prices.
"""
from pathlib import Path
from fractions import Fraction as F
from math import isqrt
from functools import lru_cache
import json,sys
from time import perf_counter
import guide_cycles as gc
import width_prices as wp
from shift_combine import logu,check

if not __debug__:raise RuntimeError('enable assertions')
target=Path(__file__).with_name("width_bands.txt")
tops={1:48640,0:40960,3:36608,5:40960,4:28416}
step=64


@lru_cache(None)
def price(z,m,i):
    t,c,a=wp.policies[i]
    return logu(gc.cost(z,m,F(a,100),F(t,100000),F(c,100000)))


def read():
    if not target.exists():return {}
    return {q['id']:q for q in map(json.loads,target.read_text().splitlines())}


def pack(ix):
    n=gc.g.profiles[ix]
    N,R,L,k,_=n
    top=tops[ix]
    assert not top%step
    cap=top//step
    M=gc.sites(n,step,cap)
    A=gc.histogram(n,M,cap,False)
    D=gc.histogram(n,M,cap,True)
    rows=[]
    tail=[0]
    v=F(0)
    for b in reversed(D):
        v+=b
        tail.append(logu(v))
    tail=tail[:0:-1]
    for j,x in enumerate(A[:-1]):
        z=(j+7)*step
        m=min(isqrt(14*z),10*L+4*(N-1))
        assert x>0
        b=logu(x)
        rows.append([b+price(z,m,i) for i in range(len(wp.policies))])
    print('guide',ix,'params',n,'step',step,'from',top,'direct log x1e6',tail[-1],
          'minimax slice',max(map(min,rows)),flush=True)
    return dict(id=ix,rows=rows,tail=tail)


def main():
    start=perf_counter()
    check()
    gc.prerequisites()
    gc.check_small()
    gc.validate()
    q=read()
    for ix in list(map(int,[x for x in sys.argv[1:] if x!='--emit'])) or tops:
        z=pack(ix)
        if '--emit' in sys.argv:
            q[ix]=z
            target.write_text(''.join(json.dumps(q[k],separators=(',',':'))+'\n' for k in sorted(q)),
                              encoding='ascii',newline='\n')
        else:assert z==q[ix]
        print('elapsed',round(perf_counter()-start,2),flush=True)
    print("Labels only. Additional first-input and shift bounds required.")


if __name__=='__main__':main()
