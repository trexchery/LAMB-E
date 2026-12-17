"""Simultaneous arithmetic and real envelope for both orientations.
The score tests on the smoothed amplitudes are outside this envelope.
"""
from shift_power import newterminals,census,cover,S,ceildiv,prerequisites
from shape_threshold import threshold
from shape_divisors import lo
from shift_common import v,E,expc,ceilfrac,F,up,d,squarecheck
import log_shape as ls
from math import comb

if not __debug__:raise RuntimeError("enable assertions")


def reflection(u):
    # min x>=2^-40 and sum (x-1-log x) <= du.
    m=ls.transferred(F(1))
    neg=[(a,b) if j%2==0 else (-b,-a) for j,(a,b) in enumerate(m)]
    t=16*(F('.57721')-u)-F(1,10**8)
    # Negative contacts can also be made by reflection of the design sequence.
    tot=min(ls.price(ls.discrete_upper(t,[-z for z in ls.contacts(-t,k)]),neg)
            for k in range(7,19))
    assert tot>=0
    return up(tot+ls.tiny(F(1)))


def firstprice(c):
    # Evidence for the spectral tests in T2-JOINT in units 10^-10.
    table={1:[207677,892249,3628571],2:[269020,1107906],0:[93298,302547,957499]}
    return F(sum(table[i][k] for i,k in enumerate(c)),10**10)


def squares(u):
    # P <= 2^299, odd parity intersection. Keep bit-length bins for the first term.
    a=sum(F(u[j],S*2**(j-1)) for j in range(14,300))
    # A<=2^(2*299+1), Theorem 29 error <=2^-330 per prime. Fewer than 2^299.
    assert 33+598<32*30
    assert E(207)<2**299
    # Two degree-256 ideals above 3 use (43) or Theorem 29.
    assert 3**256>2**400 and 3**256<2**406
    # P == 1 mod 1024, P > 1, at most 512 ideals per P.  The count
    # up to exp(j+1) is at most exp(j+1)/2.  This pays the factor
    # 2 from the odd measure, so the single sum squarecheck() suffices.
    assert 2*512==1024
    return up(a+F(1,2**31)+squarecheck()+F(1,2**295))


def run():
    prerequisites()
    ls.constants()
    # gamma >= H_n - log n - 1/(2n) by trapezoids
    assert sum(F(1,j) for j in range(1,1025))-10*F('.69314719')-F(1,2048)>F('.57721')
    assert 2*E(-F('.69314719'))<1
    assert E(lo)<2
    cutoff=F('.38')
    assert (512*v)**d*expc(44-d*cutoff)<2**3261
    assert (512*v)**d*expc(44-d*cutoff-2261)<1
    assert E(F(44,d)-cutoff)<F('.813')
    t=reflection(cutoff)
    u=census()
    M=newterminals()
    sq=squares(u)
    def bound(y):return ceilfrac(y*10**10)
    print("single-slot ceilings x1e10. squares/3",bound(sq),"high normalized",bound(t),flush=True)
    print("normalized upper alternate x1e10",
          *[(h,bound(reflection(F(h,100)))) for h in [36,37,38,39,40,41,42]],flush=True)
    div={h:F(cover(u,M,h,3261+h),S) for h in [24,25,26,27,28]}
    sm={s:F(threshold(u,M,s),S) for s in [400,415,425,435,450]}
    print("distinct",[(h,bound(q)) for h,q in div.items()],flush=True)
    print("small",[(h,bound(q)) for h,q in sm.items()],flush=True)
    q=F(comb(512,3))*(F(1,12289**3)+F(1,2**350))
    assert q<F('.0000121')
    m=1+F(1,2**355)
    for h,s,g in [(26,435,(1,1,0)),(27,425,(1,1,0)),(26,450,(2,1,0)),
                  (27,450,(1,1,1)),(28,425,(2,1,0)),(25,450,(1,0,0))]:
        # Theorem 55 energy price per slot, no root test needed on the invertible one.
        p=firstprice(g)
        charge=m*(q+2*(F('.000015765')+t+sq+div[h]+sm[s]))+2*p
        print("caps",h,s,g,"both slots total x1e10",bound(charge),flush=True)
    print("Arithmetic and shape restrictions only. Amplitude score still required.")


if __name__=="__main__":run()
