"""Per-score tail prices on the widths in width_covers.txt.
The event includes S,O and first-input regularity from (46).
"""
from fractions import Fraction as F
from pathlib import Path
from time import perf_counter
import json,sys
import width_prices as wp
import radial_fast as rf

if not __debug__:raise RuntimeError("enable assertions")
target=Path(__file__).with_name("width_errors.txt")
levels=(350,400,450,500,550,600,650,700)


def inputs():
    if not target.exists():return {}
    return {u['id']:u for u in map(json.loads,target.read_text().splitlines())}


def pack(ix,x,raw=None):
    q=[]
    for j,Y in enumerate(x['errors']):
        if raw is None:mu,sd=rf.fit(Y)
        else:mu,sd=raw['data'][j][:2]
        assert type(mu) is int and type(sd) is int and sd>0
        m,s,e=rf.moments(rf.a0,rf.b0,[y-mu for y in Y],sd)
        row=[]
        for i in levels:
            t=F(i,100)
            val,k=rf.joint.upper(m,s,t)
            # Partner replacement on the regular set (46), per score.
            val+=F(1,10**14)
            row.append([rf.d*mu+rf.ceilfrac(sd*t),rf.ceilfrac(10**12*val),k])
        q.append([mu,sd,row])
    return dict(id=ix,data=q)


def main():
    start=perf_counter()
    rf.ls.constants()
    rf.joint.check_partner()
    prev=inputs()
    X=wp.inputs()
    assert set(X)==set(range(len(wp.options)))
    emit='--emit' in sys.argv
    for i in X:
        z=pack(i,X[i],None if emit else prev[i])
        if emit:
            prev[i]=z
            target.write_text(''.join(json.dumps(prev[k],separators=(',',':'))+'\n' for k in sorted(prev)),
                              encoding='ascii',newline='\n')
        else:assert z==prev[i]
        print('width',i,'example thresholds x1e6',
              *(rf.ceilfrac(F(a[2][3+(j==0)][0],10**6)) for j,a in enumerate(z['data'])),
              round(perf_counter()-start,2),flush=True)
    for a in (450,500,550,600,650,700):
        b=min(700,a+100)
        t=[sum(x['data'][j][2][levels.index(b if j==0 else a)][1] for x in prev.values())
           for j in range(len(wp.names))]
        print('plain',b,'others',a,'one orientation x1e12',*t,'sum',sum(t),flush=True)
    print("Scores only. Add common exclusions and both orientations before using.")


if __name__=='__main__':main()
