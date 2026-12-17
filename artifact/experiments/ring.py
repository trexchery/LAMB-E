"""Exact arithmetic in R = Z[x]/(x^n + 1), n a power of two, plus NTRUSolve.

Research code for the Wings threshold-Falcon notes. Plain Python integers, so every
identity checked by the experiments is checked exactly, not in floating point. Floats
appear only where the reference algorithm itself uses them (Babai size reduction).

Polynomials are Python lists of ints, lowest degree first.
"""

from __future__ import annotations

import math

import numpy as np

Q = 12289


# ---------------------------------------------------------------- exact ring arithmetic

def add(a, b):
    return [x + y for x, y in zip(a, b)]


def sub(a, b):
    return [x - y for x, y in zip(a, b)]


def neg(a):
    return [-x for x in a]


def scal(c, a):
    return [c * x for x in a]


def _pack(a, k):
    """Integer sum a[i] * 2^(k*i) (coefficients may be negative)."""
    acc = 0
    for i in range(len(a) - 1, -1, -1):
        acc = (acc << k) + a[i]
    return acc


def _unpack(v, k, m):
    """Inverse of _pack for m signed digits of absolute value below 2^(k-1)."""
    out = [0] * m
    mask = (1 << k) - 1
    half = 1 << (k - 1)
    for i in range(m):
        d = v & mask
        if d >= half:
            d -= 1 << k
        out[i] = d
        v = (v - d) >> k
    if v != 0:
        raise ArithmeticError("Kronecker digit overflow")
    return out


def mul(a, b):
    """Negacyclic product in Z[x]/(x^n + 1), exact (Kronecker substitution)."""
    n = len(a)
    ma = max(1, max(abs(x) for x in a))
    mb = max(1, max(abs(x) for x in b))
    k = ma.bit_length() + mb.bit_length() + n.bit_length() + 2
    prod = _unpack(_pack(a, k) * _pack(b, k), k, 2 * n)
    return [prod[i] - prod[i + n] for i in range(n)]


def adj(a):
    """Hermitian adjoint a*(x) = a(x^-1): the complex conjugate in every embedding."""
    n = len(a)
    return [a[0]] + [-a[n - i] for i in range(1, n)]


def galois_conjugate(a):
    """a(-x)."""
    return [x if i % 2 == 0 else -x for i, x in enumerate(a)]


def field_norm(a):
    """Norm from degree n to degree n/2: a(x) a(-x) as a polynomial in x^2."""
    n = len(a)
    a0 = a[0::2]
    a1 = a[1::2]
    s0 = mul(a0, a0) if n > 2 else [a0[0] * a0[0]]
    s1 = mul(a1, a1) if n > 2 else [a1[0] * a1[0]]
    # a0^2 - x * a1^2 in Z[x]/(x^(n/2) + 1)
    h = n // 2
    res = list(s0)
    for i in range(h):
        j = i + 1
        if j < h:
            res[j] -= s1[i]
        else:
            res[0] += s1[i]
    return res


def lift(a):
    """a(x^2) in the ring of twice the degree."""
    out = [0] * (2 * len(a))
    out[0::2] = a
    return out


def is_one(a):
    return a[0] == 1 and all(x == 0 for x in a[1:])


def const(c, n):
    return [c] + [0] * (n - 1)


# ---------------------------------------------------------------- float embeddings

def fft(a):
    """Values of a at the n odd 2n-th roots of unity exp(i*pi*(2k+1)/n), k = 0..n-1."""
    n = len(a)
    tw = np.exp(1j * np.pi * np.arange(n) / n)
    return np.fft.ifft(np.asarray(a, dtype=np.complex128) * tw) * n


def ifft(v):
    n = len(v)
    tw = np.exp(-1j * np.pi * np.arange(n) / n)
    return (np.fft.fft(np.asarray(v, dtype=np.complex128)) / n * tw).real


def bitsize(a):
    return max(1, max(abs(x) for x in a)).bit_length()


# ---------------------------------------------------------------- NTRUSolve (public algorithm)

def reduce(f, g, F, G):
    """Babai size reduction of (F, G) against (f, g), as in the Falcon reference keygen."""
    n = len(f)
    size = max(53, bitsize(f), bitsize(g))
    fa = fft([x >> (size - 53) for x in f])
    ga = fft([x >> (size - 53) for x in g])
    den = (fa * fa.conj() + ga * ga.conj()).real
    while True:
        Size = max(53, bitsize(F), bitsize(G))
        if Size < size:
            break
        Fa = fft([x >> (Size - 53) for x in F])
        Ga = fft([x >> (Size - 53) for x in G])
        kf = (Fa * fa.conj() + Ga * ga.conj()) / den
        k = [int(round(x)) for x in ifft(kf)]
        if all(x == 0 for x in k):
            break
        sh = Size - size
        fk = mul(f, k)
        gk = mul(g, k)
        F = [x - (y << sh) for x, y in zip(F, fk)]
        G = [x - (y << sh) for x, y in zip(G, gk)]
    return F, G


def ntru_solve(f, g, q=Q):
    """Return (F, G) with f*G - g*F = q in Z[x]/(x^n + 1). Raises if no solution is found."""
    n = len(f)
    if n == 1:
        f0, g0 = f[0], g[0]
        if math.gcd(f0, g0) != 1:
            raise ValueError("resultants not coprime")
        # u*f0 + v*g0 = 1
        if g0 == 0:
            u, v = (1 if f0 == 1 else -1), 0
        else:
            u = pow(f0, -1, abs(g0)) if abs(g0) != 1 else 0
            v = (1 - u * f0) // g0
        assert u * f0 + v * g0 == 1
        return [-q * v], [q * u]
    fp = field_norm(f)
    gp = field_norm(g)
    Fp, Gp = ntru_solve(fp, gp, q)
    F = mul(lift(Fp), galois_conjugate(g))
    G = mul(lift(Gp), galois_conjugate(f))
    return reduce(f, g, F, G)


def ntru_check(f, g, F, G, q=Q):
    n = len(f)
    return sub(mul(f, G), mul(g, F)) == const(q, n)


# ---------------------------------------------------------------- key sampling

def gram_profile(f, g):
    """D_k = |f_k|^2 + |g_k|^2 at the n embeddings (floats)."""
    ff = fft(f)
    gf = fft(g)
    return (ff * ff.conj() + gf * gf.conj()).real


def sample_annulus_key(n, alpha, rng, q=Q, inner=0.92, max_tries=10000):
    """Antrag-style (f, g): every embedding norm D_k in [q/alpha^2, alpha^2 q].

    Sample each embedding pair on a 3-sphere of radius in a slightly narrower annulus,
    round to integers, keep the key if the rounded profile is still inside the annulus.
    """
    lo, hi = q / alpha ** 2, q * alpha ** 2
    lo_s = q / (alpha * inner) ** 2
    hi_s = q * (alpha * inner) ** 2
    half = n // 2
    for _ in range(max_tries):
        z = rng.normal(size=(half, 4))
        z /= np.linalg.norm(z, axis=1, keepdims=True)
        rad = np.sqrt(rng.uniform(lo_s, hi_s, size=half))
        fh = np.zeros(n, dtype=np.complex128)
        gh = np.zeros(n, dtype=np.complex128)
        fh[:half] = rad * (z[:, 0] + 1j * z[:, 1])
        gh[:half] = rad * (z[:, 2] + 1j * z[:, 3])
        # embeddings k and n-1-k are complex conjugates for a real polynomial
        fh[half:] = fh[:half][::-1].conj()
        gh[half:] = gh[:half][::-1].conj()
        f = [int(round(x)) for x in ifft(fh)]
        g = [int(round(x)) for x in ifft(gh)]
        D = gram_profile(f, g)
        if D.min() >= lo and D.max() <= hi:
            return f, g
    raise RuntimeError("no annulus key found")


def sample_gaussian_key(n, rng, q=Q):
    sigma = 1.17 * math.sqrt(q / (2 * n))
    f = [int(round(x)) for x in rng.normal(scale=sigma, size=n)]
    g = [int(round(x)) for x in rng.normal(scale=sigma, size=n)]
    return f, g
