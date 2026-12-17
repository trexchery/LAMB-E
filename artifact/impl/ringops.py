"""Shared polynomials in Z[y]/(y^m + 1) over the arithmetic black box (m a power of two, 1 <= m <= 512).

A shared polynomial is a list of m handles (coefficient i first at index i). Every map here is either local (a
public F_P-linear map, applied with `abb.linear`, `abb.add`, ...) or one round of `abb.mul` (m triples per product
of two shared polynomials, all products of one call in the same round).

The product of two shared polynomials goes through the negacyclic number-theoretic transform over F_P: the
transform is the evaluation at the m odd powers zeta_k = psi^(2k+1) of a primitive 2m-th root of unity psi, a
public linear map; the pointwise product is `abb.mul`; the inverse transform is public and linear again. The
results are exact integers because every value LAMB forms is far below P / 2 (paper/05-costs.md, section 5.2).

Roots of unity are derived from P generically: a quadratic non-residue g, psi_512 = g^((P - 1) / 1024), whose
order is asserted to be exactly 1024; psi_m = psi_512^(512 / m) (so psi_m^2 = psi_(m/2)).
"""
from __future__ import annotations

from functools import lru_cache

from abb import P, HALF_P

MAX_M = 512


def _qnr() -> int:
    g = 2
    while pow(g, (P - 1) // 2, P) != P - 1:
        g += 1
    return g


@lru_cache(None)
def _psi_max() -> int:
    assert (P - 1) % (2 * MAX_M) == 0, "2 * 512 must divide P - 1"
    psi = pow(_qnr(), (P - 1) // (2 * MAX_M), P)
    # order exactly 2 * MAX_M: psi^MAX_M = -1 (2 * MAX_M is a power of two)
    assert pow(psi, MAX_M, P) == P - 1 and pow(psi, 2 * MAX_M, P) == 1
    return psi


@lru_cache(None)
def psi(m: int) -> int:
    """a primitive 2m-th root of unity in F_P"""
    assert m >= 1 and m & (m - 1) == 0 and m <= MAX_M
    r = pow(_psi_max(), MAX_M // m, P)
    assert pow(r, m, P) == P - 1 and pow(r, 2 * m, P) == 1, "psi(m) does not have order 2m"
    return r


@lru_cache(None)
def zeta(m: int):
    """the evaluation points of the transform: zeta_k = psi^(2k+1), k = 0 .. m-1 (the roots of y^m + 1)"""
    ps = psi(m)
    return tuple(pow(ps, 2 * k + 1, P) for k in range(m))


@lru_cache(None)
def _tables(m: int):
    ps = psi(m)
    ips = pow(ps, -1, P)
    inv_m = pow(m, -1, P)
    tw = [pow(ps, i, P) for i in range(m)]
    itw = [pow(ips, i, P) * inv_m % P for i in range(m)]
    lg = m.bit_length() - 1
    rev = [int(format(i, "0%db" % lg)[::-1], 2) if lg else 0 for i in range(m)]
    w = ps * ps % P                                     # primitive m-th root
    iw = pow(w, -1, P)
    stages, istages = [], []
    length = 2
    while length <= m:
        wl = pow(w, m // length, P)
        iwl = pow(iw, m // length, P)
        half = length // 2
        stages.append([pow(wl, j, P) for j in range(half)])
        istages.append([pow(iwl, j, P) for j in range(half)])
        length *= 2
    return tw, itw, rev, stages, istages


def _cyclic(a, rev, stages):
    m = len(a)
    a = [a[r] for r in rev]
    length = 2
    for ws in stages:
        half = length // 2
        for start in range(0, m, length):
            for j in range(half):
                u = a[start + j]
                v = a[start + j + half] * ws[j] % P
                a[start + j] = (u + v) % P
                a[start + j + half] = (u - v) % P
        length *= 2
    return a


def ntt(vals, m: int):
    """values at zeta_0 .. zeta_(m-1) of the polynomial with coefficients `vals` (integers mod P)"""
    if m == 1:
        return [v % P for v in vals]
    tw, _itw, rev, stages, _ = _tables(m)
    return _cyclic([v * t % P for v, t in zip(vals, tw)], rev, stages)


def intt(vals, m: int):
    if m == 1:
        return [v % P for v in vals]
    _tw, itw, rev, _stages, istages = _tables(m)
    a = _cyclic(list(vals), rev, istages)
    return [x * t % P for x, t in zip(a, itw)]


def _centred(v: int) -> int:
    v %= P
    return v - P if v > HALF_P else v


# ---------------------------------------------------------------- local maps on shared polynomials
def fwd(abb, a):
    m = len(a)
    return abb.linear(lambda v: ntt(v, m), a, key=("ntt", m))


def inv(abb, ah):
    m = len(ah)
    return abb.linear(lambda v: intt(v, m), ah, key=("intt", m))


def adj(abb, a):
    """a*(x) = a(1/x) = a_0 - sum_{i >= 1} a_(m-i) x^i"""
    m = len(a)
    return abb.linear(lambda v: [v[0]] + [(-v[m - i]) % P for i in range(1, m)], a, key=("adj", m))


def mul_y(abb, a):
    """y * a modulo y^m + 1"""
    m = len(a)
    return abb.linear(lambda v: [(-v[m - 1]) % P] + list(v[:m - 1]), a, key=("mul_y", m))


def minus(abb, a):
    """a(-y): the sign of every odd-index coefficient changed"""
    m = len(a)
    return abb.linear(lambda v: [x if i % 2 == 0 else (-x) % P for i, x in enumerate(v)], a, key=("minus", m))


def lift(abb, a):
    """a(y^2) in the ring of twice the degree (zeros at the odd positions)"""
    m = len(a)
    return abb.linear(lambda v: [x for c in v for x in (c, 0)], a, key=("lift", m))


def even(a):
    return a[0::2]


def odd(a):
    return a[1::2]


def _negacyclic_int(pub, vals):
    """negacyclic product of a public integer polynomial with integer values (exact, then reduced mod P)"""
    m = len(pub)
    c = [_centred(v) for v in vals]
    out = [0] * m
    for i, pi in enumerate(pub):
        if pi == 0:
            continue
        for j, cj in enumerate(c):
            k = i + j
            if k < m:
                out[k] += pi * cj
            else:
                out[k - m] -= pi * cj
    return [x % P for x in out]


def pub_mul(abb, pub, a):
    """product of a PUBLIC integer polynomial with a shared one: local (a public linear map)"""
    assert len(pub) == len(a)
    pub = [int(x) for x in pub]
    return abb.linear(lambda v: _negacyclic_int(pub, v), a, key=None)


class Transforms:
    """caches the forward transform of shared polynomials used in several products (Python time only: a
    transform is local and costs nothing in the black box)"""

    def __init__(self, abb):
        self.abb = abb
        self._c = {}

    def __call__(self, a):
        k = id(a)
        hit = self._c.get(k)
        if hit is not None and hit[0] is a:
            return hit[1]
        t = fwd(self.abb, a)
        self._c[k] = (a, t)
        return t


def products(abb, pairs, tr=None):
    """the negacyclic products a_i b_i of shared polynomials, all in ONE round of multiplications
    (sum of len(a_i) triples). Returns the list of coefficient vectors."""
    tr = tr or Transforms(abb)
    xs, ys, cuts = [], [], [0]
    for a, b in pairs:
        xs.extend(tr(a))
        ys.extend(tr(b))
        cuts.append(len(xs))
    prod = abb.mul(xs, ys)
    return [inv(abb, prod[cuts[i]:cuts[i + 1]]) for i in range(len(pairs))]


def mul(abb, a, b, tr=None):
    return products(abb, [(a, b)], tr)[0]


def sum_of_products(abb, pairs, tr=None):
    """sum_i a_i b_i, one round"""
    ps = products(abb, pairs, tr)
    acc = ps[0]
    for p in ps[1:]:
        acc = abb.add(acc, p)
    return acc
