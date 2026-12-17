"""An ordered energy tilt on top of the joint log-shape price.
Applies to the 57-column majorant only, through its height and decay.
"""
from fractions import Fraction as F
from time import perf_counter
from math import factorial as fac
from functools import lru_cache
from pathlib import Path
import json,sys
import shape_joint as j
from shape_joint import (S,N,d,interval,add,sub,mul,div,inv,ls,root,pi,E,
                         center,energy,recip,ZERO,ONE,ceilfrac,pad,expo,expc)

if not __debug__:raise RuntimeError('enable assertions')
target=Path(__file__).with_name("shape_ordered.txt")
scale=10**14
planes=256
KK=136
configs=[(s,b,l) for s,b in [(0,70),(20,80)] for l in (0,30,60,90)]
cuts=[445,450,455,460,465,470,475,480,485,490,495,500,505,510,515,520,525]
assert N==20 and d==planes


def constants():
    ls.constants()
    j.grids()
    j.check_partner()
    assert F(1103,1000)*F(5,4)<=F(1175,1000)**2
    assert F('.10')*(300-d)+F('.05')*(energy-192)+F('.10')*recip< F('.05')*energy+F('.10')*recip
    assert (F('.10')+F(1,8))<F(1,4)
    # Truncated binomial series on the real quadrature grid.
    assert 8*4**3*14*10**36<2**KK
    assert (F(17,16)**8*F(256,255)**132*2)<8


def exponent(s,b,l):
    assert 0<=s<=F('.05') and F('.07')<=b<=F('.10') and 0<=l<=F('.10')
    return energy*s+recip*b-d*l


def line(t,s,b,l,c):
    assert 0<=c<=F('.50')
    r=expo(interval(t))
    h=interval(2*t+exponent(s,b,l)/d)
    v=expo(sub(h,add(mul(interval(1+s),r),mul(interval(b),inv(r)))))
    A=mul(interval(l),r)
    B=mul(interval(c/16),r)
    # R_j = ((lambda + c*u/16)*r)^j/j!,
    # Q_j = R_j/(1+j-u/16); total is sum_{j<KK} Q_j.
    R=[ONE]+[ZERO]*N
    total=[ZERO]*(N+1)
    # Positive interval operations on the quadrature line.
    for i in range(KK if l else N+1):
        last=ZERO
        Y=[]
        for k,z in enumerate(R):
            last=div(add(z,div(last,16)),i+1)
            total[k]=add(total[k],last)
            y=add(mul(A,z),mul(B,R[k-1]) if k else ZERO)
            Y.append(div(y,i+1))
        R=Y
    H=j.powers(interval(-(t+c+center)/16))
    return [mul(v,x) for x in j.product(total,H)]


@lru_cache(None)
def moments(s,b,l,c):
    V=[ZERO]*(N+1)
    for i in range(-128,96):
        row=line(F(i,16),s,b,l,c)
        V=[add(x,y) for x,y in zip(V,row,strict=True)]
    delta=F(50,2**72)+F(10,2**54)
    V=[pad(div(v,16),ceilfrac(S*((delta if k else 0)+F(2,10**36))/4**k)) for k,v in enumerate(V)]
    for _ in range(8):V=j.product(V,V)
    # Markers use the old larger real centre for the 1/32 power.
    H=j.marker(1+s,b)
    err=j.up(expc(exponent(s,b,l))*H**d*F(1,2**354))
    out=[]
    for k,(x,y) in enumerate(V):
        eps=err*3700**k
        out.append((ls.lo(F(x*fac(k),S)-eps),ls.hi(F(y*fac(k),S)+eps)))
    seed=tuple(ls.lo(F((x+y)*fac(k),2*S)) for k,(x,y) in enumerate(V))
    return tuple(out),seed


def upper(k,h,c=450):
    s,b,l=map(lambda a:F(a,1000),k)
    t=F((16*(ls.loglo(F(1000,h))-center)*10**8)//1-1,10**8)
    z,u=moments(s,b,l,F(c,1000))
    v=min(ls.price(ls.discrete_upper(t,j.choose(t,u,i)),z) for i in (8,9,10))
    ht=F(1175,1000) if b==F('.08') else F(5,4)
    return ceilfrac((1+F(1,2**300))*ht*(v+F(1,10**14))*scale)

def read():
    if not target.exists():return {}
    return {tuple(z['par']):z['price'] for z in map(json.loads,target.read_text().splitlines())}


def main():
    now=perf_counter()
    constants()
    w=read()
    for k in configs:
        y=[upper(k,h) for h in cuts]
        assert min(y)>0
        if '--emit' in sys.argv:
            w[k]=y
            target.write_text(''.join(json.dumps(dict(par=x,price=w[x]),separators=(',',':'))+'\n'
                                      for x in sorted(w)),encoding='ascii',newline='\n')
        else:assert y==w[k]
        print('params',*k,'ceilings x1e9, W .445 through .525',*[-((-v)//10**5) for v in y],
              'seconds',round(perf_counter()-now,2),flush=True)
    print('PASS ordered envelope. The .00005 excess is charged separately.')


if __name__=='__main__':main()
