"""Private recovery circuit semantics for Appendix K, used only INSIDE the ideal box.

The clear interpreter uses Python words (including exact negacyclic products).
It is neither constant-time nor a gate-level implementation. Public circuit
bounds are padded ceilings, not benchmark figures. No secrets may be used.
"""
from math import isqrt
import ring

N, Q = 512, 12289
NBITS = 3594
WORD = 32768
BINARY_AND, SOLVE_AND = 1 << 30, 1 << 61
KR, RR, KS, RS = 68, 30, 6, 24  # stop AT the specified count
SMALL = 1 << 16


def public_factors(m):
    """Strip powers of two and primes <65536 from a public gcd.
    Return the distinct small odd primes in order and the entire residual
    cofactor, which need not be prime. No general factorisation oracle.
    """
    assert 0 < m < 1 << 3601
    while not (m & 1):
        m >>= 1
    out = []
    for p in range(3,min(SMALL,isqrt(m)+1),2):
        if p*p > m:
            break
        if m % p == 0:
            out.append(p)
            while m % p == 0:
                m //= p
    if 1 < m < SMALL:
        out.append(m)
        m = 1
    assert len(out) <= 447
    return out, m


def binary_test(a, b):
    """For two positive odd norms use one halving per live step."""
    assert 0 < a < 1 << NBITS and 0 < b < 1 << NBITS and a & b & 1
    x, y = a, b
    for _ in range(2*NBITS):
        # A fixed circuit selects the live update by multiplexers.
        if x != y:
            if not (x & 1):
                x >>= 1
            elif not (y & 1):
                y >>= 1
            elif x > y:
                x = (x-y) >> 1
            else:
                y = (y-x) >> 1
    assert x == y
    return int(x == 1)


def bezout(a, b):
    """Extended Euclid, padded. Return the coefficients and the gcd."""
    assert 0 < a < 1 << NBITS and 0 < b < 1 << NBITS
    x, y, u, v, s, t = a, b, 1, 0, 0, 1
    for _ in range(2*NBITS+2):
        if y:  # the circuit uses a safe divisor 1 and holds state on inactive steps
            k, r = divmod(x, y)
            x, y, u, v, s, t = y, r, s, t, u-k*s, v-k*t
    assert not y and u*a+v*b == x and abs(u) <= b and abs(v) <= a
    return u, v, x


def norm_adj(v):
    """Return d and J with v J=d. The signed width bounds use the input one-norm."""
    if len(v) == 1:
        return v[0], [1]
    w = ring.galois_conjugate(v)
    d, j = norm_adj(ring.mul(v,w)[::2])
    return d, ring.mul(w,ring.lift(j))


def completion(f, g):
    """Only for coprime norms and the early predicates, including ORTHO."""
    assert len(f) == len(g) == N and max(map(abs, f+g)) <= 17
    assert sum(x*x for x in f+g) <= 16822
    a, ja = norm_adj(f)
    b, jb = norm_adj(g)
    u, v, gcd = bezout(a, b)
    assert gcd == 1
    F, G = ring.scal(-Q*v,jb), ring.scal(Q*u,ja)
    fs, gs = ring.adj(f), ring.adj(g)
    d, j = norm_adj(ring.add(ring.mul(f,fs),ring.mul(g,gs)))
    assert 0 < d < 1 << 7188
    p = ring.mul(ring.add(ring.mul(F,fs),ring.mul(G,gs)), j)
    k = [(2*x+d)//(2*d) for x in p]
    assert all(-d <= 2*(x-y*d) < d for x,y in zip(p,k))
    F = ring.sub(F,ring.mul(k,f))
    G = ring.sub(G,ring.mul(k,g))
    assert max(map(abs,F+G)) < 2048
    return F+G
