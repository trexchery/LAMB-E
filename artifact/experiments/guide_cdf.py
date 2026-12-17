"""Shortness distribution for four common guide weights, using Appendix O.
Rational enclosures only. Also emits a certificate table for tail constraints.
"""
import guide_weight as w
from guide_weight import (d,t,PI,S,CZ,ZERO,interval,F,plus,times,add,sub,
                           inv,mul,scale,expc)
from math import isqrt
from pathlib import Path
import sys

if not __debug__:raise RuntimeError("enable assertions")
high=F(16822,2)/d.v
grid=tuple(range(440,512,2))+(high,)
limits={89:6,73:2,57:2,41:2}
D=10**8
path=Path(__file__).with_name('guide_cdf.txt')


def lower2(z):
    b=mul(z[0],z[0])[0]+mul(z[1],z[1])[0]
    assert b>0
    return b*S


def alias():
    assert d.LA==576 and d.s==F(".07")
    r=d.exhi(-d.s*d.LA)
    tail=F(740,512)**512*d.exhi(-38)**6
    cost=F("4.01")*F("1.25")*r/(1-r)*d.exhi(t*d.B)*(tail+d.exhi(-t*65536/740))
    assert cost<F(".000001")
    return cost


def coeffs():
    u={}
    for n,c in w.data():
        q={}
        for j,z in enumerate(c):
            _,l,r,_=d.axis(j,d.LB,d.J,t,d.B,False)
            assert d.major(z)**2<=limits[n]**2*lower2(plus(l,r))
            p=expc((ZERO,mul(PI,interval((2*j*d.B/d.LB)%2))))
            q[j]=times(p,z)
            if j:q[-j]=(q[j][0],sub(ZERO,q[j][1]))
        u[n]=q
    return u


def rows():
    aa=[d.axis(i,d.LA,d.I,d.s,d.A,True) for i in range(d.I)]
    bb={j:d.axis(j,d.LB,d.J,t,d.B,False)[0] for j in range(1-d.J,d.J)}
    z=d.transform(aa[0][0],bb[0])[0]
    iz=inv(z)
    pre=expc((interval(d.s*high+t*d.B),ZERO))[0]
    for _ in range(8):z=mul(z,z)
    pre=mul(pre,z)
    u=coeffs()
    hh={n:[] for n in u}
    for i,(p,l,r,_) in enumerate(aa):
        assert d.major(l)**2<=4*lower2(plus(l,r))
        vals={}
        for j,q in bb.items():
            x=scale(d.transform(p,q),iz)
            for _ in range(8):x=times(x,x)
            vals[j]=x
        for n,co in u.items():
            z=CZ
            for j,y in co.items():
                z=plus(z,times(y,vals[j]))
            z=scale(z,mul(interval(1 if i==0 else 2),pre))
            hh[n].append((times(l,z),times(plus(l,r),z)))
        if i%120==0:print("energy rows",i+1,"of",len(aa),flush=True)
    out={n:[] for n in u}
    err=alias()
    for h in grid:
        e=expc((interval(d.s*(h-high)),ZERO))[0]
        q=expc((ZERO,mul(PI,interval((2*(h-d.A)/d.LA)%2))))
        v=[(e,ZERO)]
        for i in range(d.I-1):v.append(times(v[-1],q))
        for n,y in hh.items():
            lo=hi=ZERO
            for (a,b),z in zip(y,v,strict=True):
                lo=add(lo,times(a,z)[0])
                hi=add(hi,times(b,z)[0])
            r=limits[n]*F(".000000646")*F(e[1],S)
            a=max(F(0),F(lo[0],S)-2*r-err)*(1-F(1,2**300))
            b=(F(hi[1],S)+r)*(1+F(1,2**300))+F(".00005")
            out[n].append((int(a*D),-int((-b*D)//1)))
    return out


def data():
    lines=path.read_text().splitlines()
    for line in lines:
        n,*v=map(int,line.split())
        assert n in limits and len(v)==2*len(grid)
        yield n,[(F(a,D),F(b,D)) for a,b in zip(v[::2],v[1::2],strict=True)]


if __name__=='__main__':
    A=rows()
    for n,H in A.items():
        print('CDF',n,'units 1e-8',*H[::4],H[-1],flush=True)
        assert all(0<=a<=b for a,b in H)
    s=''.join(' '.join(map(str,[n]+[a for r in row for a in r]))+'\n' for n,row in A.items())
    if '--emit' in sys.argv:path.write_text(s,encoding='ascii',newline='\n')
    else:assert s==path.read_text()
    print('PASS energy mass at',len(grid),'thresholds and',len(A),'profiles')
