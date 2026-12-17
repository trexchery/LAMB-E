"""Differential tests of the correction subroutine only. Test-only reveals, no protocol openings."""
from pathlib import Path
import random
import sys
base = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(base), str(base.parent/"experiments")]
import abb
import ringops
import ring
import limbs
import lamb
import fndsa_law as law


def run():
    # D = 2(64+x)(64+x*) has nonconstant conjugates and permits exact half ties.
    # Use artificial numerators, not purported NTRU solutions.
    n = 512
    unit = ring.const(1,n)
    _, _, size = lamb.s6_bezout(unit,unit)
    assert size <= 2**48
    print("PASS public pair of units, size",size)
    t = [64, 1]+[0]*(n-2)
    d = law.gram(t,t)
    a = abb.Abb(coins=random.Random(7), log_schedule=True)
    tr = ringops.Transforms(a)
    _, b9, bs = lamb.s4_trace_tower(a, a.const(d))
    e = lamb.s4_reciprocal(a, a.const(d), tr)
    def unpack(level):
        return [limbs.limbs_to_int(x) for x in zip(*(a.debug_reveal(p) for p in level))]
    b = d
    adj = ring.const(1,n)
    for j in range(8):
        assert unpack(bs[j]) == b and any(b[1:])
        part = ring.galois_conjugate(b)
        while len(part)<n:
            part = ring.lift(part)
        adj = ring.mul(adj,part)
        b = ring.field_norm(b)
    h = b[0]
    assert unpack(bs[8]) == [h,0] and b[1] == 0 and unpack(b9) == [h*h]
    assert ring.mul(d,adj) == ring.const(h,n)
    pattern = [i%3-1 for i in range(n)]
    start = ring.mul([x//2 for x in d],pattern)
    one, zero = a.const(ring.const(1,n)), a.const([0]*n)
    hits = set()
    for shift in (0,-1,1):
        u = ring.add(start,ring.const(shift,n))
        z = ring.mul(u,adj)
        for v in z:
            assert abs(2*v)<3*h
            hits.add((2*v>h)-(2*v<-h) if abs(2*v)!=h else (2 if v>0 else -2))
        want = [-((2*v+h)//(2*h)) for v in z]
        args = a, {}, one, one, zero, a.const(u), a.const(u), bs
        new = lamb.s8x_real(*args,e,tr)
        old = lamb.s8x_exact(*args,b9,tr)
        assert a.debug_reveal(new[0]) == want
        assert all(a.debug_reveal(x)==a.debug_reveal(y) for x,y in zip(new,old))
    assert hits == {-2,-1,0,1,2} and not abb.e9d_violations(a.schedule)
    print("PASS nonconstant D, all tower levels, both ties, interior and both exteriors, E9-d")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    run()
