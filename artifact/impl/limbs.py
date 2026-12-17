"""Multi-limb integers (base 2^128) and polynomials with multi-limb coefficients over the arithmetic black box.

Representation (paper/03-construction.md, section 3.1)
-------------------------------------------------------
* A multi-limb integer is a list of shared limbs, least significant first: X = sum_t l_t 2^(128 t).
  NORMALISED: every limb except the top one lies in [0, 2^128); the top limb is a signed integer. X is then
  negative exactly when its top limb is.
* A multi-limb polynomial ("MLP") is limb-major: `A[t][i]` is limb t of coefficient i; each `A[t]` is a shared
  polynomial of m coefficients (a scalar is the case m = 1).
* A limb product (`mlp_products`) returns POSITIONS: `pos[t][i]` is the coefficient of 2^(128 t) of coefficient i,
  a sum of products of limbs; these are NOT limbs. `normalise` turns positions into limbs exactly as section 3.1
  says: from the lowest position upward, add the carry of the previous position, keep the low 128 bits (one exact
  truncation `abb.trunc(., 128, bits)`), pass the rest on as the carry. When the result is known (public bound)
  to fit in L limbs, the positions from L - 1 upward are folded, with the last carry, into the top limb by a
  public linear combination: the top limb is then exactly floor(X / 2^(128 (L - 1))), an integer below the
  bound. Nothing is ever cut from an un-normalised position.

The limb product of an L1-limb and an L2-limb value is evaluated at K = L1 + L2 - 1 public points (0 .. K-1),
multiplied pointwise (K triples per coefficient pair) and interpolated: both maps are public and linear, and for
polynomials they are combined with the negacyclic transform of `ringops` into one linear map each way.

Nothing in this file opens a value; the comparison helpers return shared bits.
"""
from __future__ import annotations

import math
from functools import lru_cache

import ringops as R
from abb import P

LIMB = 128
BASE = 1 << LIMB

# Optional instrumentation for tests: called as AUDIT(label, handles, bound_bits) on every folded top limb.
AUDIT = None


def nlimbs(bits) -> int:
    """limbs of a signed integer with |X| < 2^bits (the formula of e10_costs.py / e13_exact_completion.py)"""
    return max(1, math.ceil((bits + 1) / LIMB))


def int_limbs(x: int, L: int):
    """normalised limbs of a public integer (top limb signed)"""
    out = []
    for _ in range(L - 1):
        out.append(x % BASE)
        x //= BASE
    out.append(x)
    return out


def limbs_to_int(vals) -> int:
    return sum(int(v) << (LIMB * t) for t, v in enumerate(vals))


# ---------------------------------------------------------------- evaluation / interpolation in the limb variable
@lru_cache(None)
def _vander(K: int, L: int):
    return tuple(tuple(pow(e, t, P) for t in range(L)) for e in range(K))


@lru_cache(None)
def _interp(K: int):
    """W with W[t][e]: coefficient t of the Lagrange basis polynomial of point e (points 0 .. K-1), mod P"""
    pts = list(range(K))
    master = [1]                                   # prod (z - j), lowest degree first
    for j in pts:
        nxt = [0] * (len(master) + 1)
        for i, c in enumerate(master):
            nxt[i] = (nxt[i] - j * c) % P
            nxt[i + 1] = (nxt[i + 1] + c) % P
        master = nxt
    W = [[0] * K for _ in range(K)]
    for e in pts:
        # quotient master / (z - e) by synthetic division, from the top
        q = [0] * K
        acc = 0
        for d in range(K, 0, -1):
            acc = (master[d] + acc * e) % P
            q[d - 1] = acc
        # q(z) = sum q[d] z^d ; normalise by q(e) = prod_{j != e} (e - j)
        den = 1
        for j in pts:
            if j != e:
                den = den * (e - j) % P
        dinv = pow(den, -1, P)
        for t in range(K):
            W[t][e] = q[t] * dinv % P
    return tuple(tuple(r) for r in W)


def _check_interp(K):
    V = _vander(K, K)
    W = _interp(K)
    for t in range(K):
        for e in range(K):
            s = sum(W[t][k] * V[k][e] for k in range(K)) % P
            assert s == (1 if t == e else 0)


def _zfwd_fn(K, L, m):
    V = _vander(K, L)

    def fn(vals):
        out = []
        for e in range(K):
            row = V[e]
            poly = [0] * m
            for t in range(L):
                c = row[t]
                if c == 0:
                    continue
                base = t * m
                if c == 1:
                    for i in range(m):
                        poly[i] += vals[base + i]
                else:
                    for i in range(m):
                        poly[i] += c * vals[base + i]
            out.extend(R.ntt(poly, m))
        return out
    return fn


def _zinv_fn(K, m):
    W = _interp(K)

    def fn(vals):
        evals = [R.intt(vals[e * m:(e + 1) * m], m) for e in range(K)]
        out = []
        for t in range(K):
            row = W[t]
            poly = [0] * m
            for e in range(K):
                c = row[e]
                if c == 0:
                    continue
                ev = evals[e]
                for i in range(m):
                    poly[i] += c * ev[i]
            out.extend(x % P for x in poly)
        return out
    return fn


def _flat(A):
    return [h for poly in A for h in poly]


class _Fwd:
    """cache of forward transforms of MLPs by (identity, K)"""

    def __init__(self, abb):
        self.abb = abb
        self._c = {}

    def __call__(self, A, K):
        k = (id(A), K)
        hit = self._c.get(k)
        if hit is not None and hit[0] is A:
            return hit[1]
        L, m = len(A), len(A[0])
        t = self.abb.linear(_zfwd_fn(K, L, m), _flat(A), key=("zfwd", K, L, m))
        self._c[k] = (A, t)
        return t


def mlp_products(abb, pairs):
    """limb products of multi-limb polynomials (or scalars, m = 1), all in ONE round of multiplications:
    for (A, B) with L_A and L_B limbs and m coefficients, K = L_A + L_B - 1 points, K m triples.
    Returns, for each pair, the list of K positions (each a shared polynomial of m coefficients)."""
    fw = _Fwd(abb)
    xs, ys, meta = [], [], []
    for A, B in pairs:
        m = len(A[0])
        assert len(B[0]) == m
        K = len(A) + len(B) - 1
        xs.extend(fw(A, K))
        ys.extend(fw(B, K))
        meta.append((K, m))
    prod = abb.mul(xs, ys)
    out, pos = [], 0
    for K, m in meta:
        chunk = prod[pos:pos + K * m]
        pos += K * m
        flat = abb.linear(_zinv_fn(K, m), chunk, key=("zinv", K, m))
        out.append([flat[t * m:(t + 1) * m] for t in range(K)])
    return out


# ---------------------------------------------------------------- local operations on positions
def zero_poly(abb, m):
    return abb.const([0] * m)


def pos_add(abb, X, Y):
    """position-wise X + Y (lists of polynomials of equal m, possibly of different lengths)"""
    out = []
    for t in range(max(len(X), len(Y))):
        if t < len(X) and t < len(Y):
            out.append(abb.add(X[t], Y[t]))
        else:
            out.append(X[t] if t < len(X) else Y[t])
    return out


def pos_scale(abb, c, X):
    return [abb.scale(c, p) for p in X]


def pos_sub(abb, X, Y):
    return pos_add(abb, X, pos_scale(abb, -1, Y))


def pos_map(fn, X):
    return [fn(p) for p in X]


def pos_shift(abb, X, k, m):
    """X * 2^(128 k): k positions up"""
    return [zero_poly(abb, m) for _ in range(k)] + list(X)


def pub_scalar_positions(abb, pub_int: int, A, Lp=None):
    """positions of a PUBLIC integer times a shared multi-limb scalar A: local (public linear combination)"""
    Lp = Lp or nlimbs(abs(pub_int).bit_length())
    pl = int_limbs(pub_int, Lp)
    out = []
    for t in range(Lp + len(A) - 1):
        terms = [(pl[i], A[t - i][0]) for i in range(Lp) if 0 <= t - i < len(A) and pl[i] != 0]
        out.append([abb.lin(terms)] if terms else abb.const([0]))
    return out


# ---------------------------------------------------------------- carry normalisation
def normalise(abb, pos, L_out: int, bits: int, label: str = "norm", inject=None, top_bits: int = 127):
    """positions -> L_out normalised limbs. `bits`: public bound (|position + carry| < 2^bits) for every
    truncation. Positions 0 .. L_out-2 are normalised in order (one exact truncation by 128 each, batched over
    the coefficients); position L_out-1 and everything above it are folded into the top limb.
    `inject`: optional {t: callable(limbs_so_far) -> list of handles} added to position t before it is processed
    (used by S11 to add a threshold carry exactly where the paper's rounding puts it)."""
    m = len(pos[0])
    out = []
    carry = None
    for t in range(L_out - 1):
        v = pos[t] if t < len(pos) else zero_poly(abb, m)
        if carry is not None:
            v = abb.add(v, carry)
        if inject and t in inject:
            v = abb.add(v, inject[t](out))
        h = abb.trunc(v, LIMB, bits)
        out.append(abb.sub(v, abb.scale(BASE, h)))
        carry = h
    t0 = L_out - 1
    if inject and t0 in inject:
        extra = inject[t0](out)
    else:
        extra = None
    top = []
    for i in range(m):
        terms = [(BASE ** k, pos[t0 + k][i]) for k in range(len(pos) - t0)]
        if carry is not None:
            terms.append((1, carry[i]))
        if extra is not None:
            terms.append((1, extra[i]))
        top.append(abb.lin(terms) if terms else abb.const([0])[0])
    out.append(top)
    if AUDIT is not None:
        AUDIT(label, top, top_bits)
    return out


def normalise_mod(abb, pos, mbits: int, bits: int):
    """X mod 2^mbits on normalised limbs: positions 0 .. k-1 normalised (k = mbits // 128), then position k plus
    its carry is cut to its low r = mbits % 128 bits by one exact truncation. Returns k (+1) limbs, all in
    [0, 2^128) (the last in [0, 2^r))."""
    m = len(pos[0])
    k, r = divmod(mbits, LIMB)
    out = []
    carry = None
    for t in range(k):
        v = pos[t] if t < len(pos) else zero_poly(abb, m)
        if carry is not None:
            v = abb.add(v, carry)
        h = abb.trunc(v, LIMB, bits)
        out.append(abb.sub(v, abb.scale(BASE, h)))
        carry = h
    if r:
        v = pos[k] if k < len(pos) else zero_poly(abb, m)
        if carry is not None:
            v = abb.add(v, carry)
        h = abb.trunc(v, r, bits)
        out.append(abb.sub(v, abb.scale(1 << r, h)))
    return out


def split(abb, xs, L: int, bits: int):
    """single field elements (|x| < 2^bits) -> L normalised limbs: L - 1 exact truncations by 128 per element"""
    out = []
    x = xs
    b = bits
    for _ in range(L - 1):
        h = abb.trunc(x, LIMB, b)
        out.append(abb.sub(x, abb.scale(BASE, h)))
        x = h
        b = max(1, b - LIMB)
    out.append(x)
    return out


def negate(abb, A):
    """-X limb by limb. The result is NOT normalised (limbs in (-2^128, 0]); it is used only as a factor of a
    limb product, where |limb| <= 2^128 is all the convolution bound needs."""
    return [abb.scale(-1, p) for p in A]


def minus_poly(abb, A):
    """B^-(y) = B(-y) for a multi-limb polynomial: odd-index coefficients negated limb by limb (as `negate`)"""
    return [R.minus(abb, p) for p in A]


def lift_poly(abb, A):
    return [R.lift(abb, p) for p in A]


def even_poly(A):
    return [p[0::2] for p in A]


def odd_poly(A):
    return [p[1::2] for p in A]


def mul_y_poly(abb, X):
    return [R.mul_y(abb, p) for p in X]


# ---------------------------------------------------------------- sign tests, Norm
def ltz_top(abb, A, top_bits: int):
    """[X < 0] for normalised limbs: the sign of the top limb (|top| < 2^top_bits, public)"""
    return abb.ltz(A[-1], top_bits)


def norm_pow2(abb, X, K: int, shifts=(0,)):
    """The command Norm. X: normalised limbs of a scalar with 1 <= X < 2^K (so every limb is non-negative and the
    top limb is below 2^(K - 128 (L - 1))). Returns {e: limbs of 2^(s + e)} for each e in `shifts`, where 2^s is
    the power of two with 2^(K-1) <= 2^s X < 2^K. Bit decomposition of every limb, prefix-OR from the most
    significant bit, one-hot of the leading bit by differences (local), and 2^(s + e) as a public linear
    combination of the one-hot bits. Nothing is opened."""
    L = len(X)
    top_w = K - LIMB * (L - 1)
    assert 1 <= top_w <= LIMB
    low_bits = abb.bitdec([x[0] for x in X[:-1]], LIMB) if L > 1 else []
    top_bits = abb.bitdec([X[-1][0]], top_w)[0]
    bits_lsb = [b for word in low_bits for b in word] + list(top_bits)
    assert len(bits_lsb) == K
    msb_first = bits_lsb[::-1]
    pref = abb.prefix_or(msb_first)
    onehot = [pref[0]] + abb.sub(pref[1:], pref[:-1])       # onehot[i] = 1 iff bit K-1-i is the leading one
    # leading bit at position K-1-i  =>  s = i
    out = {}
    for e in shifts:
        Lo = nlimbs(K + e)
        groups = [[] for _ in range(Lo)]
        for i, o in enumerate(onehot):
            t, r = divmod(i + e, LIMB)
            groups[t].append((1 << r, o))
        out[e] = [[abb.lin(g)] if g else abb.const([0]) for g in groups]
    return out
