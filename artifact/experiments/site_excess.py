"""An upper transfer confined to S intersect O. The likelihood
on table support is exact before the one-site upper enclosures.
"""
from math import comb
from fractions import Fraction as F
import likelihood_grid as lg
from likelihood_grid import v,PI,S,D,counts,interval,log_real,mul,add,div
from shift_common import E,ceilfrac
if not __debug__:raise RuntimeError("enable assertions")


def hit():
    # Use (55) only on the bounded part of the mark count.
    assert counts[16]==6 and sum(counts[1::2])==32768
    b=F('.0067852721')
    x=F(counts[16],65536)
    best=min((F(k,100)*b+h*F(e,10**9)+comb(1024,h+1)*x**(h+1),k,h)
             for k,e in lg.allowances.items() for h in range(1,8))
    y,k,h=best
    print('mark upper x1e10 r x100 h',ceilfrac(y*10**10),k,h,flush=True)
    return y


def main():
    p=hit()
    # u(16) on exact D-lattice, u(j) the true log ratio elsewhere.
    c=div(log_real(mul(PI,interval(2*v))),2)
    z=add(log_real(interval(F(counts[16],2*65536))),add(c,interval(F(16**2,2*v))))
    assert F('.118')*S<z[0]<=z[1]<F('.120')*S
    # Mass left out of the distribution in likelihood_grid must be charged
    # even though no mass was added at any site there.
    x=F(20261,10**6)
    for cap in [160,192,224,256,288,320]:
        delta=F(z[1],S)-F(cap,D)
        a=1-1/E(delta)
        l,vv=lg.distribution(cap)
        H=lg.unit-sum(vv)
        assert H>=0
        # All rounded log ratios <= .121. Check uncut sites using
        # their exact lattice support before the first squaring.
        i,w=lg.base(cap)
        assert (i+len(w[0])-1)*1000<=121*D
        arr=[]
        for t in range(60,106,2):
            y=F(t,1000)
            r=E(y)
            rem=F(125*H,lg.unit)+F(sum(max(0,(i+l)*1000-t*D)*q for i,q in enumerate(vv)),1000*lg.unit*D)
            arr.append((x*r+a*p+rem,t,r,rem))
        price,t,r,h=min(arr)
        print('cap, offset x1k, r, hit price, convex remainder, total at .020261 x1e9',
              cap,t,*[ceilfrac(b*10**9) for b in (r,a*p,h,price)],flush=True)
    print('PASS clipped table comparison, subject to mark bound of T2-CLIP.')


if __name__=='__main__':main()
