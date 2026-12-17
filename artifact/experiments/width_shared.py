"""A shared set of five one-plane residuals for three frequency bands.
Each envelope takes the maximum at all mesh vertices before forming
the common interpolation. Output can be checked with no optimizer.
"""
from fractions import Fraction as F
from functools import lru_cache
from pathlib import Path
from time import perf_counter
import sys,json
import width_prices as wp
import width_errors as er
import width_diagonal as dx
from shift_common import ceilfrac

if not __debug__:raise RuntimeError("enable assertions")
target=Path(__file__).with_name('width_shared.txt')
angles=(470,960,1375)


@lru_cache(None)
def source():
    return wp.inputs()


@lru_cache(None)
def inputs(g):
    assert g in angles
    new=wp.parts.load(120,g)
    assert new[0]==wp.data()[0]
    return new


def coefficients(i,g,z=None):
    q=source()[i]['settings']
    r,marks,M,H=wp.radial(i,q,inputs(g),g)
    if z is None:
        W=wp.c.transfer()
        a,b=([list(x) for x in wp.c.design(Y,W,r)[:-3]] for Y in [M,H])
    else:
        a,b=z['main'],z['aux']
    ix,T=wp.plane((r,marks,M,H,a,b))
    u=wp.fit(ix,T) if z is None else z['u']
    y=wp.form(ix,T,u)
    return dict(main=a,aux=b,u=u),y


def read():
    if not target.exists():return {}
    return {u['id']:u for u in map(json.loads,target.read_text().splitlines())}


def store(D):
    target.write_text(''.join(json.dumps(D[i],separators=(',',':'))+'\n'
                        for i in sorted(D)),encoding='ascii',newline='\n')


def build(i,z):
    a=[]
    Y=[]
    for j,g in enumerate(angles[:-1]):
        q,E=coefficients(i,g,None if z is None else z['plans'][j])
        a.append(q)
        Y.append(E)
    # The last column uses the same data as width_prices.
    a.append({k:source()[i][k] for k in ['main','aux','u']})
    Y.append(source()[i]['errors'])
    errs=[[max(x) for x in zip(*v,strict=True)] for v in zip(*Y,strict=True)]
    data=dict(id=i,errors=errs)
    s=er.pack(i,data,None if z is None else z['threshold'])
    diag=[dx.prices(i,j,({i:data},{i:s})) for j in range(2,5)]
    return dict(id=i,plans=a,threshold=s,diag=diag)


def main():
    now=perf_counter()
    wp.h.check()
    wp.rt.common()
    er.rf.ls.constants()
    er.rf.joint.check_partner()
    assert set(source())==set(range(len(wp.options)))
    D=read()
    for i in list(map(int,[x for x in sys.argv[1:] if x!='--emit'])) or source():
        emit='--emit' in sys.argv
        v=build(i,None if emit else D[i])
        if emit:
            D[i]=v
            store(D)
        else:assert v==D[i]
        print('shared',i,'thresholds x1e6',
              *(ceilfrac(F(t[2][4+(j==0)*2][0],10**6)) for j,t in enumerate(v['threshold']['data'])),
              'seconds',round(perf_counter()-now,2),flush=True)
    for p,r in [(650,550),(700,550),(700,600),(700,650)]:
        x=sum(t[2][er.levels.index(p if j==0 else r)][1] for i in D
               for j,t in enumerate(D[i]['threshold']['data']))
        print('checked entries',len(D),'plain rest one-slot x1e12',p,r,x,flush=True)
    print('PASS simultaneous residual scores. No combined probability computed.')


if __name__=='__main__':main()
