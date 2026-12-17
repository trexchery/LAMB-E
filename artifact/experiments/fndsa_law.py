"""Provisional FN-DSA key law at n = 512, as read from pornin/rust-fn-dsa commit 0629bb118ebf
(fn-dsa-kgen/src/{gauss.rs, lib.rs, ntru.rs}, fn-dsa-comm/src/shake.rs). Exact integer arithmetic except
where a function says float. Shared by every experiment of this stream.

Not a port of the reference solver: the completion (F, G) is the exact Babai-reduced one (see complete()).
"""
from __future__ import annotations

import hashlib
import math

import numpy as np

import ring

N = 512
Q = 12289
KGDIST_512 = [29543, 23286, 17574, 12669, 8706, 5692, 3535, 2083, 1164,
              615, 308, 146, 65, 28, 11, 4, 1]
NORM_LIMIT = 16823                      # reject when ||f||^2 + ||g||^2 >= NORM_LIMIT
ORTHO_LIMIT = 72107278641426 / 2 ** 32  # (0.999 * 1.17)^2 * q, reject when value >= ORTHO_LIMIT
BETA_MAX = 4151                         # >= sqrt(2 n * 16822) >= ||f||_1 + ||g||_1 on the support
D1_MAX = N * 16822                      # >= ||D||_1 on the support


class Stream:
    """SHAKE256(seed) as a stream of little-endian 16-bit words (SHAKE256_PRNG::next_u16)."""

    def __init__(self, seed: bytes):
        self.seed = seed
        self.buf = hashlib.shake_256(seed).digest(1 << 14)
        self.pos = 0

    def next_u16(self) -> int:
        if self.pos + 2 > len(self.buf):
            self.buf = hashlib.shake_256(self.seed).digest(2 * len(self.buf))
        x = self.buf[self.pos] | (self.buf[self.pos + 1] << 8)
        self.pos += 2
        return x


def table_value(u: int) -> int:
    v = u >> 1
    a = sum(1 for t in KGDIST_512 if v < t)
    return -a if (u & 1) else a


def sample_f(stream: Stream, n: int = N) -> list[int]:
    """gauss::sample_f for logn = 9: the last coefficient is redrawn until the total is odd."""
    out = [0] * n
    parity = 0
    i = 0
    while i < n:
        a = table_value(stream.next_u16())
        if i == n - 1:
            if ((parity ^ a) & 1) != 1:
                continue
        else:
            parity ^= a & 1
        out[i] = a
        i += 1
    return out


def _roots_mod_q(n: int = N, q: int = Q) -> np.ndarray:
    for cand in range(2, q):
        if pow(cand, (q - 1) // 2, q) != 1 and pow(cand, (q - 1) // 3, q) != 1:
            gen = cand
            break
    psi = pow(gen, (q - 1) // (2 * n), q)
    roots = [pow(psi, 2 * k + 1, q) for k in range(n)]
    v = np.ones((n, n), dtype=np.int64)
    for j in range(1, n):
        v[:, j] = (v[:, j - 1] * np.array(roots, dtype=np.int64)) % q
    return v


_VANDER = None


def values_mod_q(a: list[int]) -> np.ndarray:
    """Values of a at the n roots of x^n + 1 modulo q."""
    global _VANDER
    if _VANDER is None:
        _VANDER = _roots_mod_q()
    return (_VANDER @ (np.array(a, dtype=np.int64) % Q)) % Q


def invertible_mod_q(a: list[int]) -> bool:
    return bool(np.all(values_mod_q(a) != 0))


def sqnorm(f, g) -> int:
    return sum(x * x for x in f) + sum(x * x for x in g)


def gram_values(f, g) -> np.ndarray:
    """Float: D_k = |f_k|^2 + |g_k|^2 at the n embeddings."""
    fa = ring.fft(f)
    ga = ring.fft(g)
    return (fa * fa.conj() + ga * ga.conj()).real


def ortho_value(f, g) -> float:
    """Float: squared norm of the second Gram-Schmidt vector, q^2 * coeff_0(D^{-1})."""
    return float(Q * Q * np.mean(1.0 / gram_values(f, g)))


def gram(f, g) -> list[int]:
    return ring.add(ring.mul(f, ring.adj(f)), ring.mul(g, ring.adj(g)))


def norm_to_z(a: list[int]) -> int:
    while len(a) > 1:
        a = ring.field_norm(a)
    return a[0]


def reciprocal(D: list[int], p: int, log_bound: int = 23, max_iter: int = 80):
    """Integer Newton: E with D * E = 2^p + err. Returns (E, sup-norm of err). Needs D_k < 2^log_bound."""
    n = len(D)
    one = 1 << p
    x = ring.const(one >> log_bound, n)
    for _ in range(max_iter):
        dx = ring.mul(D, x)
        resid = [-c for c in dx]
        resid[0] += one
        step = [c >> p for c in ring.mul(x, resid)]
        if all(s == 0 for s in step):
            break
        x = ring.add(x, step)
    dx = ring.mul(D, x)
    dx[0] -= one
    return x, max(abs(c) for c in dx)


def babai_reduce(f, g, F, G, E=None, p: int = 256):
    """Exact Babai size reduction: the unique (F, G) + R (f, g) with |(F f* + G g*) / D| < 1/2 everywhere.
    Returns (F, G, tie_margin, passes). tie_margin = min distance of the final quotient to 1/2 (float);
    raises if the rounding cannot be certified."""
    n = len(f)
    if E is None:
        E, err = reciprocal(gram(f, g), p)
    else:
        dx = ring.mul(gram(f, g), E)
        dx[0] -= 1 << p
        err = max(abs(c) for c in dx)
    fs, gs = ring.adj(f), ring.adj(g)
    half = 1 << (p - 1)
    passes = 0
    while True:
        num = ring.add(ring.mul(F, fs), ring.mul(G, gs))
        c = ring.mul(E, num)
        k = [(x + half) >> p for x in c]
        if all(x == 0 for x in k):
            worst = max(abs(x) for x in c)
            slack = half - worst
            # |E num / 2^p - num / D| <= n * err * (1/2 + 2^-p slack) / 2^p, in units of 1
            if slack <= 2 * n * err:
                raise ArithmeticError("Babai rounding within the uncertified tie band")
            return F, G, slack / (1 << p), passes
        passes += 1
        F = ring.sub(F, ring.mul(k, f))
        G = ring.sub(G, ring.mul(k, g))


def complete(f, g, p: int = 256):
    """Exact Babai-reduced completion. Raises ValueError when gcd(N(f), N(g)) != 1."""
    F0, G0 = ring.ntru_solve(f, g, Q)
    F, G, margin, passes = babai_reduce(f, g, F0, G0, p=p)
    assert ring.ntru_check(f, g, F, G, Q)
    return F, G, margin


def candidates(seed: bytes):
    """The reference loop's candidate stream. Yields (f, g_or_None, stage) with stage in
    {'inv', 'norm', 'ortho', 'solve'}: the first test the candidate FAILED, or 'solve' when it reached
    the solver (the caller decides the solver predicates and stops at the first accepted candidate)."""
    st = Stream(seed)
    while True:
        f = sample_f(st)
        if not invertible_mod_q(f):
            yield f, None, 'inv'
            continue
        g = sample_f(st)
        if sqnorm(f, g) >= NORM_LIMIT:
            yield f, g, 'norm'
            continue
        if ortho_value(f, g) >= ORTHO_LIMIT:
            yield f, g, 'ortho'
            continue
        yield f, g, 'solve'


def accepted_key(seed: bytes, p: int = 256):
    """First candidate of the stream accepted by the mathematical predicates
    (inv, norm, ortho, gcd(N f, N g) = 1, |F_i|, |G_i| <= 127). Returns (f, g, F, G)."""
    for f, g, stage in candidates(seed):
        if stage != 'solve':
            continue
        if math.gcd(norm_to_z(f), norm_to_z(g)) != 1:
            continue
        F, G, _ = complete(f, g, p)
        if max(max(abs(x) for x in F), max(abs(x) for x in G)) <= 127:
            return f, g, F, G


if __name__ == "__main__":
    import sys
    import time
    masses = {}
    for u in range(1 << 16):
        masses[table_value(u)] = masses.get(table_value(u), 0) + 1
    even = sum(c for v, c in masses.items() if v % 2 == 0)
    print("table masses out of 65536:", dict(sorted(masses.items())))
    print("even mass", even, "odd mass", 65536 - even)
    var = sum(v * v * c for v, c in masses.items()) / 65536
    print("variance per coefficient", var, "std", math.sqrt(var))
    t = time.time()
    f, g, F, G = accepted_key(b"falcon-dkg-selftest-0")
    print("accepted key: ||f,g||^2 =", sqnorm(f, g), "ortho =", round(ortho_value(f, g), 2),
          "max|F,G| =", max(max(abs(x) for x in F), max(abs(x) for x in G)),
          "seconds", round(time.time() - t, 1))
    sys.exit(0)
