"""Independent integer replay of the two public support certificates from Revision 5.

The inputs are the degree-16 construction in §12 and the SHAKE encoding of index 1
from the earlier unhooked denominator note. Both completions are recomputed here.
"""
from hashlib import shake_256, sha256
from math import gcd
from exact_public import determinant_adjugate, schoolbook
import ring

Q = 12289


def sparse():
    a, b = [1], [1]
    for _ in range(4):
        a, b = a+b, a+[-x for x in b]
    return [[16]+[17*x for x in row[1:]] for row in (a, b)]


def dense(side):
    data = shake_256(b"lamb-e-gcd-witness-v1/1/"+side).digest(512*9)
    order = sorted(range(512), key=lambda j: (data[j*9:j*9+8], j))
    high = set(order[:123])
    return [(-1 if data[j*9+8] & 1 else 1)*(8 if j in high else 1) for j in range(512)]


def complete_and_check(f, g):
    # The q-scaled extended-gcd solution can be enormous. Exact signed division
    # after adjugate multiplication avoids a floating-point solver entirely.
    n = len(f)
    assert n in (16, 512) and len(g) == n
    assert sum(f) % 2 and sum(g) % 2 and max(map(abs, f+g)) <= 17
    assert sum(t*t for t in f+g) <= 16822
    a, jf = determinant_adjugate(f)
    b, jg = determinant_adjugate(g)
    assert a > 0 and b > 0 and gcd(a, b) == 1 and gcd(a, Q) == 1
    u = pow(a, -1, b)
    v = (1-a*u)//b
    assert a*u+b*v == 1
    F, G = ring.scal(-Q*v, jg), ring.scal(Q*u, jf)
    fs, gs = ring.adj(f), ring.adj(g)
    D = ring.add(ring.mul(f, fs), ring.mul(g, gs))
    h, j = determinant_adjugate(D)
    assert h > 0 and ring.mul(D, j) == ring.const(h, n)
    assert 2**32*Q**2*j[0] < 72107278641426*h
    def numerator(F, G):
        return ring.mul(ring.add(ring.mul(F, fs), ring.mul(G, gs)), j)
    k = [(2*t+h)//(2*h) for t in numerator(F, G)]
    F = ring.sub(F, ring.mul(f, k))
    G = ring.sub(G, ring.mul(g, k))
    assert all(-h <= 2*t < h for t in numerator(F, G))
    assert max(map(abs, F+G)) <= 127
    if n == 512:
        assert ring.sub(schoolbook(f, G), schoolbook(g, F)) == ring.const(Q, n)
    else:
        assert all(-h < 2*t < h for t in numerator(F, G))
        assert ring.sub(ring.mul(f, G), ring.mul(g, F)) == ring.const(Q, n)
    digest = sha256(",".join(map(str, f+g+F+G)).encode("ascii")).hexdigest()
    print("degree", n, "completion max", max(map(abs,F+G)), "SHA-256", digest)
    return F, G


def run():
    f, g = sparse()
    F, G = complete_and_check(f, g)
    assert F == [-20,22,-59,19,22,31,-4,-10,-33,24,-20,32,64,-7,10,27]
    assert G == [16,5,-8,36,39,14,-21,-61,-16,7,31,-19,-21,10,-41,10]
    # Multipliers of the exponent modulo 32. A fixed sign and position of
    # the unique coefficient of magnitude 16 force a stabilizing shift to be 1.
    images = set()
    for a in range(1, 32, 2):
        row = [0]*16
        for i, t in enumerate(f):
            row[(i*a) % 16] = (-1 if i*a % 32 >= 16 else 1)*t
        images.add(tuple(row))
    assert len(images) == 16
    first = 6450**992 * 3**2
    f, g = dense(b"f"), dense(b"g")
    complete_and_check(f, g)
    assert sum(abs(x) == 1 for x in f+g) == 778
    assert sum(abs(x) == 8 for x in f+g) == 246
    second = 6257**778 * 919**246
    assert gcd(first, second) == 1 and 2**24*first > 2**12581
    print("PASS coprime full-key counts, tie-free sparse orbit, N > 2^12581")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    run()
