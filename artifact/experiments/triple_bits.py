"""A fair private bit from one authenticated arithmetic triple (Appendix AE).

Clear identities and arithmetic implications only. No implementation of
preprocessing, networking or controllers. All data are synthetic.
"""
from fractions import Fraction as F
from itertools import product
from math import comb

from grant_budget import lifts, masks, moment_prices, rounding
from residual_rows import P
from tent_bounds import check


def dyad(a,b,p,g):
    # Only the checked product c and then the indicated linear combination
    # are opened. All remaining choices and scalar factors are public.
    c = a*b % p
    z = g*c % p if c else 1
    s = (a+z*b) % p
    D = (s*s-4*z*c) % p
    assert D == (a-z*b)**2 % p
    return c,z,s,D


def toy(p):
    g = next(i for i in range(2,p) if pow(i,(p-1)//2,p) == p-1)
    roots = {x*x%p:x for x in range(1,(p+1)//2)}
    seen = {}
    for a,b in product(range(p),repeat=2):
        c,z,s,D = dyad(a,b,p,g)
        if D == 0:
            assert a == b == c == s == 0
            continue
        bit = ((a-z*b)*pow(roots[D],-1,p)+1)*pow(2,-1,p)%p
        assert bit in (0,1)
        other = z*b%p, a*pow(z,-1,p)%p
        assert other != (a,b) and dyad(*other,p,g) == (c,z,s,D)
        seen.setdefault((c,s),[]).append(bit)
    assert len(seen) == (p*p-1)//2
    assert all(sorted(x)==[0,1] for x in seen.values())
    # With a fixed slope the whole diagonal is unusable.
    assert sum((a-b)**2 % p == 0 for a,b in product(range(p),repeat=2)) == p
    print("toy prime, nonsquare, usable pairs",p,g,2*len(seen))


def accept(x,p):
    # Scan from the least significant end. At a difference, overwrite
    # the comparison of the suffix. Each update needs at most one product.
    t = 0
    assert 0 <= x < 1 << p.bit_length()
    for i in range(p.bit_length()):
        a = (x >> i)&1
        t = (1-a)+a*t if (p>>i)&1 else (1-a)*t
    assert t == int(x<p)
    return t


def prices():
    # Cross-check the parameters of the synthetic evaluator. Price all
    # conversions as if each needed a full pad, even bit returns.
    from pathlib import Path
    import sys
    sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"impl"))
    import lamb
    assert (lamb.N,lamb.Q,lamb.P_FRAC,lamb.GRID) == (512,12289,187,192)
    assert (lamb.W1_LOG,lamb.W2_LOG,lamb.W1S_LOG,lamb.K2) == (26,104,3600,7262)
    assert (lamb.FLOOD_M_BITS,lamb.FLOOD_M2_BITS) == (175,188)
    assert lamb.P == P
    assert (lamb.RC.RS,lamb.RC.KS,lamb.RC.RR,lamb.RC.KR) == (24,6,30,68)
    assert pow(7,(P-1)//2,P)==P-1
    assert P.bit_length() == 456
    for x in (0,1,P//2,P-1,P,P+1,2**456-1):
        accept(x,P)
    proposal = 2*16*513+1024*14+512*(175+188)
    late = 97*512*(27+2*104+2*187)+29*(3601+2*7262+2*192)
    blocks = [
        (4176, 1024+1024+930, proposal),
        (80, 32768, 0),
        (16, 97*2561+2048+17960+1025+2877+29*627+59+1024+12288, late),
    ]
    assert sum(count*pads for count,pads,_ in blocks) == 19919664
    failure = F(2**456-P,2**456)
    assert 0 < failure < F(31,2**228)
    bits, raw, lost = 0,0,0
    print("blocks, pads, tape, total bits per block")
    for count,pads,tape in blocks:
        w = pads+2
        s = tape+456*w
        print(count,pads,tape,s)
        bits += count*s
        raw += count*w
        lost += count*comb(w,3)*failure**3
    print("bits, pad trials",bits,raw)
    print("two-party triples for supply",(1+4)*bits+(456*(1+4)+2)*raw)
    bit_loss = F(bits,P**2)
    tag_loss = F(128,P)
    check("any unusable sign",bit_loss,"878")
    check("any shortage of uniform pads",lost,"600")
    extra = tag_loss+bit_loss+lost
    check("total extra loss",extra,"448.99")
    norm = moment_prices()
    for label,c in (("discard",F(".98290")),("recovery",F(1))):
        e = rounding(3,norm)+masks(3)+lifts(c)
        check(label+" online from triple resource",e+extra,
              "141.35" if label=="discard" else "141.36")


def main():
    for p in (3,5,7,11,13,17,31,101,257):
        toy(p)
        assert sum(accept(x,p) for x in range(1 << p.bit_length())) == p
    prices()
    print("PASS single-triple sign, pad supply and online budgets")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    main()
