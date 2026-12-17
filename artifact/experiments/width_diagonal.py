"""Layering of diagonal scores without a continued hard cutoff charge.
The actual cutoff remains a required first-input restriction for every use.
"""
import width_errors as er
import width_prices as wp
from radial_fast import ls,moments,joint
from fractions import Fraction as F
from shift_common import ceilfrac,E,d
from shift_combine import logu,I
from time import perf_counter
from functools import lru_cache
from pathlib import Path
import json,sys
if not __debug__:raise RuntimeError('enable assertions')
target=Path(__file__).with_name('width_diagonal.txt')
UNIT=10**12
levels=(500,550,600,650,700)


@lru_cache(None)
def source():
    x=wp.inputs()
    y=er.inputs()
    assert set(x)==set(y)==set(range(len(wp.options)))
    return x,y


def prices(i,j,table=None):
    # Units 10^-12 for the total log. Use plain distribution on f.
    X,Y=source() if table is None else table
    Z=X[i]['errors'][j]
    mu,sd,R=Y[i]['data'][j]
    m,s,_=moments(F(1),F(0),[z-mu for z in Z],sd)
    # Signed tail grid. No assumption about the law conditional on a class.
    out=[]
    mass=F(1)+F(1,1<<355)
    p=mass
    v=0
    xprev=F(0)
    for k in range(0,701,25):
        t=F(k,100)
        x=E(F(ceilfrac(sd*t),UNIT))
        v+=p*x if not k else p*(x-1/E(-F(ceilfrac(sd*F(k-25,100)),UNIT)))
        if k in levels:
            assert R[er.levels.index(k)][0]==d*mu+ceilfrac(sd*t)
            # Normalized excess over the old log threshold.
            out.append(logu(v*E(-F(ceilfrac(sd*t),UNIT))))
        # Distribution is decreasing. Reuse any previous upper bound.
        y=min(ls.price(ls.discrete_upper(t,joint.choose(t,s,r)),m) for r in [6,8,10])
        assert y>=0 and x>=xprev
        p=min(p,F(ceilfrac(y*10**14),10**14))
        xprev=x
    print('option',i,'column',j,'plain upper x1e10 at seven',ceilfrac(p*10**10),
          'log ratios x1e6',*out,flush=True)
    return out


def read():
    if not target.exists():return {}
    return {z['id']:z['data'] for z in map(json.loads,target.read_text().splitlines())}


def main():
    start=perf_counter()
    ls.constants()
    X,Y=source()
    src=read()
    emit='--emit' in sys.argv
    for i in list(map(int,[s for s in sys.argv[1:] if s!='--emit'])) or X:
        v=[prices(i,j) for j in range(2,5)]
        if emit:
            src[i]=v
            target.write_text(''.join(json.dumps(dict(id=i,data=src[i]),separators=(',',':'))+'\n'
                                       for i in sorted(src)),encoding='ascii',newline='\n')
        else:assert src[i]==v
        print('seconds',round(perf_counter()-start,2),flush=True)
    print('PASS individual means. Combine with the option and policy unions separately.')


if __name__=='__main__':main()
