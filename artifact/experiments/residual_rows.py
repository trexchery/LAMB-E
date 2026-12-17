"""LAMB-E, Appendix AD. Checks on the residual opening with rushing.

Exact accounting in the prime field. Exhaustive small instances cover
the hiding and salt marginals, acceptance equations, mixed-field packing
and the best response after seeing a target. Only synthetic public data.
There is no network, setup generator or production authentication here.
"""
from collections import Counter
from fractions import Fraction as F
from functools import reduce
from itertools import product
from operator import xor

from grant_budget import lifts, masks, moment_prices, rounding
from tent_bounds import check, sqrt_up, tiny


P = ((1 << 228)-31)*(1 << 228)+1


def ceildiv(n, d):
    return (n+d-1)//d


def layout(n, p, bits):
    """Return the number of other senders per group and bits per word."""
    assert n >= 2 and p > 2 and bits > 0
    g = min(n-1, p-1)
    t = 1
    while t < bits and (g+1)**(t+1) <= p:
        t += 1
    assert (g+1)**t <= p and (t == bits or (g+1)**(t+1) > p)
    return g, t


def encode(i, r, n, p, bits):
    # i indexes a sender in the verifier's list of n-1 *other* parties.
    # All nonverifiers contribute to every row. Nonmembers encode zero.
    assert 0 <= i < n-1 and 0 <= r < 1 << bits
    g, t = layout(n,p,bits)
    return tuple(sum(((r >> (j+l)) & 1)*(g+1)**l for l in range(t))
                 if u == i//g else 0
                 for u in range(ceildiv(n-1,g)) for j in range(0,bits,t))


def column_sum(rows, p):
    return tuple(sum(t) % p for t in zip(*rows,strict=True))


def decode(words,n,p,bits):
    g, t = layout(n,p,bits)
    assert len(words) == ceildiv(n-1,g)*ceildiv(bits,t)
    it = iter(words)
    out = 0
    for _ in range(ceildiv(n-1,g)):
        for j in range(0,bits,t):
            a = next(it)
            assert 0 <= a < p
            for l in range(t):
                a, count = divmod(a,g+1)
                out ^= (count & 1) << (j+l)
            assert a == 0
    assert out < 1 << bits
    return out


def packed_game(n,p,bits,corrupted):
    # The corrupt aggregate has to predict a uniform target. After
    # disclosure let the sender pick *any* decomposition of that target,
    # even if it conflicts with the aggregate fixed in the first phase.
    # Exactly h independent row mismatches cost p^-h by row_equation().
    assert 0 < len(corrupted) and len(set(corrupted)) == len(corrupted)
    M = 1 << bits
    table = [[encode(i,r,n,p,bits) for r in range(M)] for i in corrupted]
    seen = {}
    by_target = [set() for _ in range(M)]
    for chosen in product(range(M),repeat=len(corrupted)):
        d = column_sum([row[x] for row,x in zip(table,chosen,strict=True)],p)
        y = reduce(xor,chosen)
        assert seen.setdefault(d,y) == y == decode(d,n,p,bits)
        by_target[y].add(d)
    length = len(d)
    # Search the committed sum even outside the image of the encoding.
    best = 0
    for u in product(range(p),repeat=length):
        wins = 0
        for choices in by_target:
            wins += max(p**sum(a == b for a,b in zip(u,s,strict=True)) for s in choices)
        best = max(best,wins)
    prob = F(best,M*p**length)
    assert prob <= F(1,M)+(1-F(1,M))/p
    print("Boolean game",n,p,bits,corrupted,"rows",length,"best",prob)
    return prob


def row_equation(p):
    # True triple is (A,B,AB). Claim check is C+v=(B+u)(A+d).
    # Test every possible post-disclosure choice of errors u, v.
    for A,d,u,v in product(range(p),repeat=4):
        valid = [B for B in range(p) if (A*B+v-(B+u)*(A+d))%p == 0]
        assert valid == [B for B in range(p) if (v-u*(A+d)-B*d)%p == 0]
        assert len(valid) == (1 if d else p*int((v-u*A)%p == 0))
    # One arithmetic block, including the unchanged target.
    assert F(2*p-1,p*p) == F(1,p)+(1-F(1,p))/p
    print("row identity, arithmetic game",p,F(2*p-1,p*p))


def shares():
    # Three parties, verifier 0, sender 1 honest, 2 corrupt. Corrupt
    # preprocessed value shares and the first mask of sender 1 are visible.
    # Count all triples by first sampling A,B then sharing each of A,B,AB.
    p = 3
    counts = []
    for r1 in range(p):
        view = Counter()
        salt = Counter()
        for A,B,a1,a2,b1,b2,c1,c2 in product(range(p),repeat=8):
            a0,b0,c0 = (A-a1-a2)%p,(B-b1-b2)%p,(A*B-c1-c2)%p
            d1 = (r1+a1)%p
            view[a2,b2,c2,d1] += 1
            salt[a0,a1,a2,b1,b2,c1,c2,B] += 1
            # A correct transcript has every local check, including at 0.
            r2 = (a2+c2)%p
            d2 = (r2+a2)%p
            assert (c0+c1+c2-(b0+b1+b2)*(a0+d1-r1+d2-r2))%p == 0
        counts.append(view)
        assert len(view) == p**4 and set(view.values()) == {p**4}
        assert len(salt) == p**8 and set(salt.values()) == {1}
    assert all(x == counts[0] for x in counts)
    print("three-party view and hidden multiplier",p**9,"transcripts")


def budget():
    assert P > 2**455 and P < 2**456 and pow(7,(P-1)//2,P) == P-1
    assert (P-1) % (1 << 228) == 0 and P < (2**228+1)**2
    auth = 64*(tiny(256)+F(1,P))
    assert auth < tiny(249)
    check("extra term relative to simultaneous case",F(64,P),"449.99")
    # Recompute Appendix AB without treating any rounded displayed bound
    # as exact. All statements about the protocols need the paper's proof.
    norms = moment_prices()
    for label,c in (("discard",F(".98290")), ("recover",F(1))):
        e = rounding(3,norms)+masks(3)+lifts(c)
        a = e+auth
        recovery = label == "recover"
        print(label)
        check("full pad, rows", a, "141.36" if recovery else "141.35")
        check("interval pad, rows", a+3630992*tiny(147), "125.20")
        check("equal high words, rows", a+sqrt_up(F(3*3630992))*tiny(155),"141.02")
        check("unequal high words, rows", a+sqrt_up(F("2.492901")*54619)*tiny(157),
              "141.35" if recovery else "141.34")

def packing():
    # For affine encoders a group with g other senders has at least
    # (g+1)^256 distinct count vectors, each requiring its own encoding.
    for n in (2,3,4,5,8,16,32,64,128,256,512,1024,2**16,2**24,2**32,2**64,P,P+1):
        g,t = layout(n,P,256)
        blocks = ceildiv(256,t)
        lower = 1
        while P**lower < (g+1)**256:
            lower += 1
        assert lower <= blocks
        if n <= 1024:
            assert lower == blocks
        if n <= 3:
            assert t == 256
        if n < P:
            print("per verifier, parties, bits, columns, affine lower",n,t,blocks,lower)
        else:
            assert blocks == 256 and ceildiv(n-1,g) == (1 if n == P else 2)
    for n in (2,3,4,16,64,512):
        x = [((1 << 256)-1) ^ (i**7 << (i%110)) for i in range(n-1)]
        rows = [encode(i,w,n,P,256) for i,w in enumerate(x)]
        assert decode(column_sum(rows,P),n,P,256) == reduce(xor,x)
        rows = [encode(i,(1 << 256)-1,n,P,256) for i in range(n-1)]
        assert decode(column_sum(rows,P),n,P,256) == ((n-1)%2)*((1 << 256)-1)
    # A common encoding on a group of p senders loses at least one bit.
    assert 5 * 0 % 5 == 5 * 1 % 5 and reduce(xor, [1]*5) == 1



def folded_matrix(b,p,bits,t,k):
    # t local words contain k low base-b digits each, r high digits
    # are distributed across those same words. Coefficients are integral.
    r = bits-t*k
    L = b**k
    m = p//(L+r*(b-1))
    assert r > 0 and m >= 2 and m**t >= b**r
    def nearest(a,d):
        return (2*a+d)//(2*d)
    mat = [[nearest(p*b**j, m**i) % p for j in range(r)] for i in range(1,t+1)]
    return b,p,bits,t,k,L,m,mat


def fold(digits,params):
    b,p,bits,t,k,L,m,mat = params
    assert len(digits) == bits and all(0 <= x < b for x in digits)
    y = digits[t*k:]
    return tuple((sum(digits[i*k+j]*b**j for j in range(k))
                  + sum(x*w for x,w in zip(y,row,strict=True))) % p
                 for i,row in enumerate(mat))


def unfold(z,params):
    b,p,bits,t,k,L,m,mat = params
    assert len(z) == t
    y = 0
    for i,x in enumerate(z):
        # Subtract the already decoded part of y. The unknown local
        # integer lies between 0 and L-1, so centre this interval.
        u = F(m*(2*x-L+1),2*p)-F(y,m**i)
        assert abs(u-round(u)) < F(1,2)
        y += (round(u)%m)*m**i
    assert 0 <= y < b**(bits-t*k)
    high = [(y//b**j)%b for j in range(bits-t*k)]
    digits = []
    for x,row in zip(z,mat,strict=True):
        local = (x-sum(w*d for w,d in zip(row,high,strict=True)))%p
        assert local < L
        digits.extend((local//b**j)%b for j in range(k))
    return digits+high


def folded_test():
    # Nonlinear decoder but a single affine encoder, shared by all
    # senders. Exhaust the full box of count vectors on small instances.
    from math import isqrt
    cases = 0
    for b,p,d,t,k in ((3,101,5,2,1),(4,97,6,2,2),(5,103,4,2,1)):
        params = folded_matrix(b,p,d,t,k)
        for digits in product(range(b),repeat=d):
            assert unfold(fold(digits,params),params) == list(digits)
            cases += 1
    print("exhaustive folded count vectors",cases)
    assert P**35 < (1 << 64)**256 < P**36
    # Each fixed optimal width defines an interval of party counts.
    # Its worst capacity margin occurs at the right endpoint.
    endpoints = []
    for t in range(1,37):
        v = P**t
        n = v
        for _ in range(8):
            n = isqrt(n)
        assert n**256 <= v < (n+1)**256
        n = min(n,1 << 64)
        assert n**256*(2**100+1) <= v*2**100
        endpoints.append(n)
    assert endpoints[-1] == 1 << 64
    assert all(a<b for a,b in zip(endpoints,endpoints[1:]))
    assert 36*tiny(150) < tiny(100)/(1+tiny(100))
    print("all 36 width intervals through 2^64 certified")
    tested = 0
    for n in sorted(set(endpoints + [x+1 for x in endpoints[:-1]] +
                        [2**s for s in range(1,65)])):
        t = next(i for i in range(1,37) if P**i >= n**256)
        k = 0
        while n**(k+1) <= 2**288:
            k += 1
        if k*t >= 256:
            assert n**ceildiv(256,t) <= P
            continue
        params = folded_matrix(n,P,256,t,k)
        b,p,bits,t,k,L,m,mat = params
        assert 2**224 < L <= 2**288 and m*L*2**150 >= P*(2**150-1)
        patterns = [[0]*256,[n-1]*256,[i*(i+17)%n for i in range(256)],
                    [(n-1)*(i%2) for i in range(256)]]
        for digits in patterns:
            z = fold(digits,params)
            assert unfold(z,params) == digits
            # Any additive split of the counts gives that same word.
            first = [a//2 for a in digits]
            other = [a-b for a,b in zip(digits,first,strict=True)]
            assert column_sum((fold(first,params),fold(other,params)),P) == z
            tested += 1
    print("large radix boundary examples",tested)

def run():
    for p in (3,5,7,11):
        row_equation(p)
    shares()
    assert packed_game(2,5,2,(0,)) == F(2,5)
    assert packed_game(3,11,2,(0,1)) == F(7,22)
    packed_game(3,7,2,(0,1))
    packed_game(4,5,2,(0,2))
    packed_game(7,5,2,(0,1,2,3,4,5))
    packing()
    folded_test()
    budget()
    print("PASS aggregate residual checks and online costs with ideal triples")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    run()
