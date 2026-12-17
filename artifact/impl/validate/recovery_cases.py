"""Appendix K. Purely synthetic tests. Exercises the actual profile caps on fixed tapes.
Uses debug access only to validate returned handles. No cryptographic security in Python.
"""
from pathlib import Path
from math import gcd
import random
import sys

here = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(here), str(here.parent/"experiments")]
import abb
import lamb
import recovery as R
import limbs
import ring
import parent_denominator as parent


def digits(box, x):
    return [[d] for d in box.const(limbs.int_limbs(x,29))]


def scalar_units():
    n = 0
    for k in range(1,65536):
        p,residual = R.public_factors(k)
        assert residual == 1
        left = k
        while not left & 1:
            left //= 2
        for d in p:
            assert all(d%i for i in range(2,1+int(d**0.5)))
            assert left % d == 0
            while left % d == 0:
                left //= d
        assert left == 1 and len(set(p)) == len(p)
    rnd = random.Random(259)
    big = (1 << R.NBITS)-1
    pairs = [(1,1),(1,big),(big,1),(big,big),(big,big-2),(big//3,9)]
    pairs += [(rnd.getrandbits(R.NBITS)|1,rnd.getrandbits(R.NBITS)|1) for _ in range(24)]
    for a,b in pairs:
        ok = gcd(a,b) == 1
        assert bool(R.binary_test(a,b)) == ok
        u,v,t = R.bezout(a,b)
        assert t == gcd(a,b) == a*u+b*v
        n += 1
    paths = set()
    prime = 65537
    cases = [(3,5,2),(13,5,3),(21,15,12),(1,1,3*5*7*11*13),(11*13,11,3*5*7*11*13),
             (big,big-2,65535),(big,3,3),(big,3,0),(big,big-2,0),(big,big-2,65536),
             (1,big,2**3599),(big,big,3*big),(1,1,prime),
             (prime,prime,prime**2),(prime,13*prime,prime*64),
             (prime**2,prime**2,prime**2),(prime,prime,prime**2*5),
             (prime*7,prime*11,3**140*5**120*prime**3),(prime,prime,65521*prime),
             (3**64,5*3**50,(2**317)*3**99*7**21)]
    for a,b,h in cases:
        assert not (h%gcd(a,b))
        box = abb.Abb(log_schedule=True)
        att = {"meter": {}, "meter_calls": {}, "opened_bits": []}
        try:
            ok = lamb._recover_scalar(box,att,digits(box,a),digits(box,b),h)
        except lamb.Fail as fail:
            assert fail.stage == "RES"
            ok = False
        assert bool(ok) == (gcd(a,b)==1)
        assert not abb.e9d_violations(box.schedule)
        path = att["coprime_path"]
        paths.add(path)
        exp = []
        cost = 0
        if h:
            pp,rest = R.public_factors(h)
            for d in pp+([rest] if rest>1 else []):
                t = int(gcd(a,b)%d == 0)
                exp.append(("common divisor",t))
                cost += 4 if d<R.SMALL else 116
                if t:
                    break
        if h==0 or (rest>1 and not exp[-1][1]):
            exp.append(("coprime",int(ok)))
            cost += 59
        assert box.meter.masked_openings == cost <= 4*447+116+59
        assert att["opened_bits"] == exp
    assert paths == {"small","binary","power of two","cofactor"}
    print("PASS all 65535 factor lists;",n,"extended and binary gcd pairs;",len(cases),"scalar path tests")


def division_edges():
    # At most 3594 bits for the private arguments. Includes zero, endpoints,
    # exact multiples near the limit and deviations by one on either side.
    rnd = random.Random(1717)
    big = (1 << R.NBITS)-1
    tests = 0
    for bits in (2,4,8,15,16,17,127,128,129,256,257,512,3593,3594,3600):
        for p in ((1<<bits)-1,1+(1<<(bits-1)),rnd.getrandbits(bits)|3):
            h = big//p*p
            for a in (0,1,max(0,h-1),h,min(big,h+1),big,rnd.getrandbits(R.NBITS)):
                for b in (h,big):
                    box = abb.Abb(log_schedule=True)
                    # _recover_scalar accepts singleton polynomials. Its
                    # internal divisibility helper accepts scalar handles.
                    l,r = (box.const(limbs.int_limbs(v,29)) for v in (a,b))
                    bit = lamb._divides_both(box,l,r,p)
                    assert box.debug_reveal([bit])==[int(a%p==0 and b%p==0)]
                    assert box.meter.masked_openings == (4 if p < R.SMALL else 116)
                    assert not abb.e9d_violations(box.schedule)
                    tests += 1
    print("PASS",tests,"public divisor boundaries, signed and limb widths and E9-d")


def bad_proposal():
    a,b = [1],[1]
    for _ in range(5):
        a,b = a+b, a+[-x for x in b]
    return [[(12 if i==0 else 15*row[i//16]) if i%16 == 0 else 0 for i in range(512)]
            for row in (a,b)]


def full(f, g, mode, want=None, *, box_type=abb.Abb):
    stream = iter([f,g])
    box = box_type(coins=random.Random(8192),poly_source=lambda:next(stream),log_schedule=True)
    if mode in ("kept", "rejected"):
        # Actual tapes. At the centre, the output is exactly zero at all thresholds.
        # At the left endpoint, the margin forces a rejection. Use the public
        # test inputs to manufacture the centre at the exact secret scale.
        base = box.rand_ints
        a,b = (R.norm_adj(x)[0] for x in (f,g))
        s = 7189-(a*a+b*b).bit_length()
        def draw(k,n,purpose="ints"):
            if purpose in ("S5 U","S5 V"):
                out = [1 << 103]*n
            elif purpose == "S5 w1":
                out = [1 << 26 if mode == "kept" else 0]*n
            elif purpose in ("S11 w1","S11 U","S11 V"):
                v = ((1 << 3600 if mode == "kept" else 0)
                     if purpose == "S11 w1" else 1 << (7261-s))
                start = 0 if k == 128 else (28 if purpose == "S11 w1" else 56)
                out = [(v >> (128*(start+i))) % (1 << k) for i in range(n)]
            else:
                return base(k,n,purpose)
            assert all(0 <= x < 1 << k for x in out)
            return box.const(out)
        box.rand_ints = draw
    ctrl = lamb.Enrollment(recover=True)
    session = ctrl.begin(box)
    h = session.step()
    att = session.log[0]
    print("profile",mode,"state",session.state,"failed",att["failed"],
          "scalar/ring",att.get("s11_masks"),att["masks"],"conversions",box.meter.masked_openings)
    assert ctrl.counts == (1,1,1)
    assert not abb.e9d_violations(box.schedule)
    assert sum(t["masked_openings"] for t in att["meter"].values()) == box.meter.masked_openings
    assert not any(k == "TIESAFE" for k,v in att["opened_bits"])
    assert not any(k == "TIESAFE" for _,k,_ in box.transcript)
    if mode == "bad":
        assert att["failed"] == "RES" and att["coprime_path"] == "small"
        assert h is None and att["masks"] == 0 and not att["s8x"]
        session.abort()
        return box
    assert h and att["s8x"] and att["failed"] is None and session.state == "revealed"
    key = session.deliver()
    F,G = [box.debug_reveal(key[j]) for j in ("F","G")]
    assert key["h"] == h and (F,G) == want
    assert all(t%12289 == 0 for t in ring.sub(ring.mul(f,h),g))
    assert ring.sub(ring.mul(f,G),ring.mul(g,F)) == ring.const(12289,512)
    if mode == "natural":
        assert not att.get("private_solution",False)
    else:
        assert att["private_solution"] and att["coprime_path"] == "binary"
        assert att["meter"]["private solution"]["masked_openings"] == 1024+12288
        assert att["meter"]["private solution"]["bool_and"] == R.SOLVE_AND
        assert att["meter"]["binary gcd"]["masked_openings"] == 58+1
        assert (att["s11_masks"],att["masks"]) == ((6,68) if mode == "kept" else (24,30))
    return box


def run():
    scalar_units()
    division_edges()
    f,g = [[row[i//32] if i%32==0 else 0 for i in range(512)] for row in parent.sparse()]
    want = parent.complete_and_check(f,g)
    full(f,g,"natural",want)
    full(f,g,"kept",want)
    f,g = parent.dense(b"f"),parent.dense(b"g")
    full(f,g,"rejected",parent.complete_and_check(f,g))
    full(*bad_proposal(),"bad")
    for opts in (dict(kernel="uniform"),dict(variant="LAMB-X"),dict(hooks={"H1":None})):
        try:
            lamb.attempt(abb.Abb(),0,recover=True,**opts)
        except ValueError:
            continue
        raise AssertionError("unsupported recovery profile")
    print("PASS real kept and rejected caps, private solve, S8x, range, public key and negative cases")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    run()
