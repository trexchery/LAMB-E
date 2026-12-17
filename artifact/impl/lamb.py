"""LAMB key generation (paper/03-construction.md, steps S1 to S12; variants LAMB, LAMB-X and LAMB-E with S8x;
hooks H1 and H2), written over the arithmetic black box of abb.py, at the LAMB-E/121 set (paper/05-costs.md 5.11).

Research prototype: an exact, executable description of every step as black-box commands, instrumented by the
back end's meter. Not a secure implementation. Protocol code below uses only the public methods of `abb.Abb`;
it reads values only through `open`. Public computations on opened values (S6, the decisions, the gcd of S11,
the interpolation of h) are ordinary Python on those values.

Variants (`keygen(abb, variant=...)`): "LAMB-E" (the default since task lamb-port-121) runs S8x on every
candidate that reaches S8 and never computes or opens TIESAFE. Its default kernel is "tent" (T2).
Enrollment(recover=True) enables the separate bounded, unhooked Appendix K profile.
Use kernel="uniform" to replay the earlier mask law. The two diagnostic variants keep the uniform law.
"LAMB" opens TIESAFE and discards the attempt when
it is 0; "LAMB-X" opens TIESAFE and runs S8x when it is 0 (its search-game corollary is withdrawn, review R4-1).

Every `bits` argument of a derived command is one of the named constants below, derived from public parameters
only; the comment beside each names its line of experiments/params121.py at the set (or the formula).
"""
from __future__ import annotations

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
_EXP = os.path.join(HERE, "..", "experiments")
if _EXP not in sys.path:
    sys.path.insert(0, _EXP)
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import fndsa_law as FL          # noqa: E402  public table, public roots mod q, norm of PUBLIC polynomials
from exact_public import public_solution  # noqa: E402  Appendix A, only on public inputs
import ring                     # noqa: E402  public ring arithmetic and the PUBLIC NTRU solver (S6)
import ringops as R             # noqa: E402
import recovery as RC
import limbs as LB              # noqa: E402
from abb import KAPPA, FIELD_BITS, P   # noqa: E402  public parameters of the black box (147, 455)

# ---------------------------------------------------------------- public parameters (paper/03 3.2; paper/05 5.11)
# The LAMB-E/121 set (task lamb-port-121, 2026-12-05): p = 187, kappa = 147, the 456-bit prime of abb.py,
# p_s = 3819, flooding masks of 175 and 188 bits, the Newton residual of S4 in two limbs (layout S2, k = 89).
# Every other parameter is that of paper/03 3.2. (Until then the port ran the set of 03: p = 144, kappa = 80,
# the 384-bit prime, p_s = 3776, flooding masks of 108 and 121 bits, the S4 layout of 03.)
N = 512
Q = 12289
KGDIST = FL.KGDIST_512
NORM_MAX = 16822                       # NORM: ||f||^2 + ||g||^2 <= 16822 (reference: reject at >= 16823)
THR_NUM = 72107278641426               # ORTHO threshold = THR_NUM / 2^32
P_FRAC = 187                           # p (Lemma R: p <= 190 for T_N = 27)
T_N = 27
NEWTON_DIRECT = 23        # j >= 23: upper recurrence from 70 gives |e_j|_sp < 2^-99
DIRECT_BITS = 270         # |E r|_sp < 2^(2p+1-99)/70 < 2^270
K_SPLIT = 89                           # layout S2: r_j = 2^89 r_hi + r_lo (paper/05 5.11)
W1_LOG, W2_LOG = 26, 104
BETA_MAX = 4151
CAP_KEPT, CAP_REJ = 16, 8
X_MAX_LOG = 48
T1 = 64
KS, PS, TS = 7189, 3819, 12           # K_s, p_s, T_s (K_s + p_s = 86 * 128: a limb boundary)
W1S_LOG, BETAS_LOG = 3600, 3595
K2 = 7262                              # kernel half-width 2^(7262 - s)
GRID = 192
S_KEPT, S_MAXREJ = 6, 6
FLOOD_M_BITS = 175                     # m_j < 2^175 >= 2^(41 + kappa) / q = 2^174.42   (S2)
FLOOD_M2_BITS = 188                    # m'_j < 2^188 >= 2^(54 + kappa) / q = 2^187.42  (S12)
assert FLOOD_M_BITS == math.ceil(41 + KAPPA - math.log2(Q))
assert FLOOD_M2_BITS == math.ceil(54 + KAPPA - math.log2(Q))
LOG_S = math.log2(N * 16822)           # log2 d_max

# ---------------------------------------------------------------- public magnitude bounds (bits arguments)
# Each bound is floor(log2 B) + 1 for the bound B of its line in experiments/params121.py, lines(187, 104, 147,
# "S2") (the longest are printed in results-params121.txt, P4); "needs" is bits + 1 + kappa, at most 455.
# test_lamb.py (T3) compares every constant here with that function.
NORM_CMP_BITS = 19        # "||f||^2 + ||g||^2", 18.18 bits (needs 167); the value compared is sum - 16823
TT_SINGLE = 3             # trace tower levels 1..3 in single field elements (05, section 5.3)
TT3_BITS = 161            # "trace tower, level 3 (then split into limbs)", 160.30 bits (needs 309)
LIMB_CONV_BITS = 264      # "one coefficient of a limb convolution", 263.00 bits (needs 412): at most 128
#                           products of two limbs of magnitude <= 2^128 (checked by _conv_terms below), plus a
#                           carry below 2^136
RJ_BITS = 188             # layout S2, "r_j, split off its top limb": |2^p - D E_j| < 2^187 (needs 336)
ERLO_BITS = 281           # layout S2, "E_j r_0, truncated by k": |E_j|_s n 2^k < 2^280.87 (needs 429)
ERHI_BITS = 281           # layout S2, "E_j r_top + carry, truncated by p - k": below 2^280.87 (needs 429)
EY_BITS = 307             # "E Y", 306.88 bits (needs 455 of 455: the binding line of the set)
EYDX_BITS = 214           # "E (Y - D x1)", 213.90 bits (needs 362)
GAMMA_CMP_BITS = 27       # "gamma", 26.00 bits (needs 175): |gamma| < W1 + beta_max, so gamma -+ (W1 - beta_max)
#                           stays below 2^27 as well
NUM1_BITS = 166           # "numerator, pass 1", 165.59 bits (needs 314)
ENUM1_BITS = 293          # "E num', pass 1", 292.45 bits (2^292.45 + 2^122 < 2^293; needs 441)
ENUM2_BITS = 272          # "E num, pass 2", 271.78 bits (2^271.78 + 2^186 < 2^272; needs 420)
ENUM3_BITS = 213          # "E num, pass 3 and final", 212.90 bits (2^212.90 + 2^186 < 2^213; needs 361)
TIESAFE_CMP_BITS = 214    # the same line plus one bit for the added constant (LAMB and LAMB-X only; needs 362)
RANGE_CMP_BITS = 13       # "F, G before RANGE", 12.02 bits (+-128 added stays below 2^13; needs 161)
LIMB_CMP_BITS = 130       # 2 a_t -+ b_t + carry with a_t, b_t limbs in [0, 2^128): below 2^130 (S8x comparisons)
assert max(EY_BITS, ERLO_BITS, ERHI_BITS, ENUM1_BITS, LIMB_CONV_BITS) + 1 + KAPPA <= FIELD_BITS
# ORTHO: X = q^2 2^32 A_9 - THR_NUM B_9 with |A_9|, |B_9| < 2^(2^9 (log2(n 16822) - 9)) (Lemma T(ii))
TT9_BITS = 2 ** 9 * (LOG_S - 9)
ORTHO_LIMB_BITS = math.ceil(math.log2(Q * Q * 2 ** 32 + THR_NUM)) + LB.LIMB + 1   # q^2 2^32 a_t - THR b_t + carry
ORTHO_X_BITS = math.ceil(TT9_BITS + math.log2(Q * Q * 2 ** 32 + THR_NUM))
# S11 sizes (paper/04 section 4.6, paper/05 section 5.2, E8): a, b < 2^3594, D_s < 2^7189, E_s < 2^(p_s + 2)
# (Lemma R_s: 0 <= e_s, so E_s <= 2^P' / D' <= 2^(p_s + 1); 2^3778 at p_s = 3776, 2^3821 at p_s = 3819),
# 2^s Y < 2^10857, r, lambda < 2^3669, gamma^s < W1s + beta_s < 2^3601 (the last three do not depend on p_s)
NT_SINGLE = 5             # norm tower levels 1..5 in single field elements (05, section 5.3)
AB_BITS = 3594
ES_BITS = PS + 2
Y_BITS_S = 10857
R_BITS_S = 3669
GS_BITS = 3601
ALIGN = (-(KS + PS)) % LB.LIMB      # 0 at p_s = 3819 (it was 43 at p_s = 3776: D'' = 2^43 D', P'' = P' + 43)
assert ALIGN == 0
P2 = KS + PS + ALIGN
assert P2 % LB.LIMB == 0
TH_POS, TH_SHIFT = divmod(P2 - GRID, LB.LIMB)  # bits P''-192 .. P''-1 of the product: limb 84 from bit 64, limb 85


def tt_bits(j):
    """Lemma T(ii): coefficients of A_j, B_j below 2^(2^j (log2(n 16822) - j))"""
    return 2 ** j * (LOG_S - j)


def nt_bits(j):
    """norm tower of f (e10_costs.py, tower_limb_levels): level-j coefficients below 2^(2^(j-1) (log2(n 16822) - j))"""
    return 2 ** (j - 1) * (LOG_S - j)


NT_SPLIT_BITS = math.floor(nt_bits(NT_SINGLE)) + 1      # 289: level-5 values split into limbs (289 + 148 <= 455)


def p_bits(j):
    """e13_exact_completion.py (Proposition 10(iii)): coefficients of P_j below 2^(t log2(n 16822 / t)), t = n - 2^j"""
    t = N - 2 ** j
    return t * math.log2(N * 16822 / t)


A_S8X_BITS = 7197         # paper/03 section 3.8: |a_i| < 2^7197


def _conv_terms(terms, what):
    """row 'one coefficient of a limb convolution' assumes at most 128 products of two limbs <= 2^128"""
    assert terms <= 128, "%s: %d limb products per coefficient exceeds the bound of results-e9" % (what, terms)


def _top_bits(xbits, L):
    """public bound (bits) of the top limb floor(X / 2^(128 (L-1))) of |X| < 2^xbits"""
    return max(1, math.ceil(xbits) - LB.LIMB * (L - 1) + 1)


# ---------------------------------------------------------------- public tables mod q (S2, S12)
_VAN = None
_VINV = None


def _tables_q():
    global _VAN, _VINV
    if _VAN is None:
        v = FL._roots_mod_q()
        _VAN = [[int(x) for x in row] for row in v]                    # _VAN[j][i] = omega_j^i mod q
        ninv = pow(N, -1, Q)
        _VINV = [[pow(_VAN[j][i], -1, Q) * ninv % Q for j in range(N)] for i in range(N)]
    return _VAN, _VINV


def _eval_map(vals):
    """s_j = sum_i omega_j^i vals_i (integers; omega_j^i mod q as integers): a public linear map"""
    from abb import P, HALF_P
    V, _ = _tables_q()
    c = [v - P if v > HALF_P else v for v in (x % P for x in vals)]
    return [sum(a * b for a, b in zip(row, c)) % P for row in V]


def _interpolate_h(hv):
    _, VI = _tables_q()
    return [sum(a * b for a, b in zip(VI[i], hv)) % Q for i in range(N)]


# ---------------------------------------------------------------- instrumentation
_METER_KEYS = ("triples", "truncations", "comparisons", "and_equiv", "masked_openings", "opened",
               "rand_bits", "rand_int_bits", "rounds_const", "rounds_log", "bitdec_bits", "bool_and",
               "checks", "checks_e9d", "layers")


def _snap(abb):
    m = abb.meter
    return dict(triples=m.triples, truncations=m.n_trunc(), comparisons=m.n_cmp(), and_equiv=m.and_equiv(),
                masked_openings=m.masked_openings, opened=m.opened, rand_bits=sum(m.rand_bits.values()),
                rand_int_bits=sum(k * c for k, c in m.rand_ints.items()), rounds_const=m.rounds_c,
                rounds_log=m.rounds_l, bitdec_bits=m.bitdec_bits, bool_and=m.bool_and,
                checks=m.n_checks(), checks_e9d=m.checks["E9-d"], layers=m.rounds_d)


class _Stage:
    def __init__(self, abb, att, name):
        self.abb, self.att, self.name = abb, att, name

    def __enter__(self):
        self.s0 = _snap(self.abb)
        return self

    def __exit__(self, *exc):
        s1 = _snap(self.abb)
        acc = self.att["meter"].setdefault(self.name, {k: 0 for k in _METER_KEYS})
        for k in _METER_KEYS:
            acc[k] += s1[k] - self.s0[k]
        self.att["meter_calls"][self.name] = self.att["meter_calls"].get(self.name, 0) + 1
        return False


class Fail(Exception):
    def __init__(self, stage, event=None):
        super().__init__(stage)
        self.stage = stage
        self.event = event


def _open_bit(abb, att, bit_handle, label):
    v = abb.open([bit_handle], label)[0]
    assert v in (0, 1), label
    att["opened_bits"].append((label, v))
    return v


def _all_ok(abb, oks):
    """shared bit [every ok_i = 1] from shared bits ok_i: their sum, one comparison of n.bit_length() bits"""
    n = len(oks)
    s = abb.lin([(1, o) for o in oks], -n)                    # in [-n, 0]
    neg = abb.ltz([s], n.bit_length())[0]
    return abb.lin([(-1, neg)], 1)


def _interval_product_bits(abb, xs, lo, hi, bits):
    """One sign per coordinate. Each factor is at most 2^bits, at least one strictly smaller."""
    assert lo <= hi and 2 * bits + 1 + KAPPA <= FIELD_BITS
    left = abb.add_const(xs, [-lo] * len(xs))
    right = abb.add_const(abb.scale(-1, xs), [hi] * len(xs))
    bad = abb.ltz(abb.mul(left, right), 2 * bits)
    return abb.add_const(abb.scale(-1, bad), [1] * len(xs))


def _in_range_bits(abb, xs, lo, hi, bits):
    """ok_i = [lo <= x_i <= hi] = [x_i - hi - 1 < 0] - [x_i - lo < 0]: two comparisons per element"""
    m = len(xs)
    both = abb.ltz(abb.add_const(xs, [-(hi + 1)] * m) + abb.add_const(xs, [-lo] * m), bits)
    return abb.sub(both[:m], both[m:])


def _zeros(abb, m):
    return abb.const([0] * m)


# ---------------------------------------------------------------- S1 .. S3
def s1_sample(abb):
    return abb.sample_poly(N, KGDIST)


def s2_inv(abb, att, f, cap=None):
    s = abb.linear(_eval_map, f, key="eval_mod_q_roots")
    rho = abb.rand_nonzero_mod(Q, N, max_trials=cap)
    if rho is None:
        raise Fail("BLINDERS")
    m = abb.rand_ints(FLOOD_M_BITS, N, purpose="S2 flooding")
    y = abb.add(abb.mul(rho, s), abb.scale(Q, m))
    ys = abb.open(y, "S2 y")
    inv = all(v % Q != 0 for v in ys)
    att["opened_bits"].append(("INV", int(inv)))
    return ys, rho, inv


def s3_norm(abb, att, f, g):
    fg = f + g
    sq = abb.mul(fg, fg)
    tot = abb.lin([(1, x) for x in sq], -(NORM_MAX + 1))
    return _open_bit(abb, att, abb.ltz([tot], NORM_CMP_BITS)[0], "NORM")


# ---------------------------------------------------------------- S4: D, exact ORTHO by trace descent
def s4_gram(abb, f, g, fs, gs, tr):
    return R.sum_of_products(abb, [(f, fs), (g, gs)], tr)


def _tower_level(abb, Xs, single, bits_fn, j, split_bits, what):
    """one level j -> j+1 of the descent for a list of jobs. Each job is ('norm', B) giving B_e^2 - y B_o^2, or
    ('trace', A, B) giving (A_e B_e - y A_o B_o, B_e^2 - y B_o^2); A, B are MLPs (lists of limb polynomials).
    All products of all jobs are one round."""
    pairs, plan = [], []
    for job in Xs:
        if job[0] == "norm":
            B = job[1]
            Be, Bo = LB.even_poly(B), LB.odd_poly(B)
            plan.append(("norm", len(pairs)))
            pairs += [(Be, Be), (Bo, Bo)]
        else:
            _, A, B = job
            Be, Bo = LB.even_poly(B), LB.odd_poly(B)
            if A is None:                                   # A_0 = 1 (public): A_1 = B_0,e, no product
                plan.append(("trace1", len(pairs), Be))
                pairs += [(Be, Be), (Bo, Bo)]
            else:
                Ae, Ao = LB.even_poly(A), LB.odd_poly(A)
                plan.append(("trace", len(pairs)))
                pairs += [(Be, Be), (Bo, Bo), (Ae, Be), (Ao, Bo)]
    L = len(Xs[0][-1])
    m = len(Xs[0][-1][0])
    if j >= single:                     # limb levels: m/2 terms per product, two products, L limb products each
        _conv_terms(m * L, what + " level %d" % j)
    prods = LB.mlp_products(abb, pairs)

    def combine(pe, po):
        return LB.pos_sub(abb, pe, LB.mul_y_poly(abb, po))

    def finish(pos):
        if j + 1 <= single:
            assert len(pos) == 1
            v = pos[0]
            if j + 1 == single:
                return LB.split(abb, v, LB.nlimbs(bits_fn(j + 1)), split_bits)
            return [v]
        Lo = LB.nlimbs(bits_fn(j + 1))
        return LB.normalise(abb, pos, Lo, LIMB_CONV_BITS, label=what, top_bits=_top_bits(bits_fn(j + 1), Lo))

    out = []
    for pl in plan:
        k = pl[1]
        Bn = finish(combine(prods[k], prods[k + 1]))
        if pl[0] == "norm":
            out.append(("norm", Bn))
        elif pl[0] == "trace1":
            An = pl[2]
            if j + 1 == single:
                An = LB.split(abb, An[0], LB.nlimbs(bits_fn(j + 1)), split_bits)
            out.append(("trace", An, Bn))
        else:
            An = finish(combine(prods[k + 2], prods[k + 3]))
            out.append(("trace", An, Bn))
    return out


def s4_trace_tower(abb, D):
    """returns (A_9, B_9, [B_0 .. B_9]) as normalised multi-limb values (B_0 .. B_3 as single elements, B_3
    split into limbs as the tower uses it)"""
    jobs = [("trace", None, [D])]
    Bs = [[D]]
    for j in range(9):
        jobs = _tower_level(abb, jobs, TT_SINGLE, tt_bits, j, TT3_BITS, "trace tower")
        Bs.append(jobs[0][2])
    _, A9, B9 = jobs[0]
    return A9, B9, Bs


def s4_ortho(abb, att, A9, B9):
    """bit [q^2 2^32 A_9 < THR_NUM B_9] = [X < 0], X = q^2 2^32 A_9 - THR_NUM B_9 (multi-limb, normalised)"""
    c1, c2 = Q * Q * 2 ** 32, THR_NUM
    pos = [[abb.lin([(c1, a[0]), (-c2, b[0])])] for a, b in zip(A9, B9)]
    Lx = LB.nlimbs(ORTHO_X_BITS)
    X = LB.normalise(abb, pos, Lx, ORTHO_LIMB_BITS, label="ORTHO", top_bits=_top_bits(ORTHO_X_BITS, Lx))
    return _open_bit(abb, att, LB.ltz_top(abb, X, _top_bits(ORTHO_X_BITS, Lx))[0], "ORTHO")


def s4_reciprocal(abb, D, tr, compact=True):
    """T_N steps E <- E + floor(E (2^p - D E) / 2^p) from the public E_0 = 2^(p-23), in layout S2 (paper/05 5.11).
    Step 1 is the local map E_1 = 2^(p-22) - 2^(p-46) D (exact for p >= 46; truncating E_0 r_0 < 2^(2p-23) would
    need 2p - 23 + 1 + kappa bits, review PARAMS-121 P1). General step: r = 2^p - D E (one product), split
    r = 2^K_SPLIT r_hi + r_lo with 0 <= r_lo < 2^K_SPLIT (one exact truncation), then E r_hi and E r_lo (one round)
    and E <- E + floor((E r_hi + floor(E r_lo / 2^K_SPLIT)) / 2^(p - K_SPLIT)) (two exact truncations). That is
    floor(E r / 2^p) exactly, coefficient by coefficient, so every E_j is that of paper/03 (Lemma R unchanged)."""
    assert 46 <= P_FRAC and 0 < K_SPLIT < P_FRAC
    E = abb.add_const(abb.scale(-(1 << (P_FRAC - 46)), D), [1 << (P_FRAC - 22)] + [0] * (N - 1))
    if compact:
        assert P_FRAC == 187 and T_N == 27
        inv_scale = pow(1 << P_FRAC, -1, P)
    for j in range(1, T_N):
        DE = R.mul(abb, D, E, tr)
        r = abb.add_const(abb.scale(-1, DE), [1 << P_FRAC] + [0] * (N - 1))
        if compact and j <= 2:
            # E_1, E_2 have factors 2^141, 2^95. Each r_j has the same factor.
            # The exact quotient of this product is integral before reduction modulo P.
            inc = abb.scale(inv_scale, R.mul(abb, E, r, tr))
            E = abb.add(E, inc)
            continue
        if compact and j >= NEWTON_DIRECT:
            # The harmonic lower bound on a single D(z) makes the full product small.
            inc = abb.trunc(R.mul(abb, E, r, tr), P_FRAC, DIRECT_BITS)
            E = abb.add(E, inc)
            continue
        r_hi = abb.trunc(r, K_SPLIT, RJ_BITS)
        r_lo = abb.sub(r, abb.scale(1 << K_SPLIT, r_hi))
        e_hi, e_lo = R.products(abb, [(E, r_hi), (E, r_lo)], tr)
        carry = abb.trunc(e_lo, K_SPLIT, ERLO_BITS)
        inc = abb.trunc(abb.add(e_hi, carry), P_FRAC - K_SPLIT, ERHI_BITS)
        E = abb.add(E, inc)
    return E


# ---------------------------------------------------------------- S5, S6
def _kernel(compact, kernel):
    if kernel is None:
        return "tent" if compact else "uniform"
    if kernel != "uniform" and not (compact and kernel == "tent"):
        raise ValueError("tent masks are specified only for LAMB-E")
    return kernel


def ring_kernel(abb, tent):
    # Sum in the field as signed integers. Never reduce the sum modulo 2^104.
    if tent:
        w = abb.add(abb.rand_ints(W2_LOG, N, purpose="S5 U"),
                    abb.rand_ints(W2_LOG, N, purpose="S5 V"))
    else:
        w = abb.rand_ints(W2_LOG + 1, N, purpose="S5 w2")
    return abb.add_const(w, [-(1 << W2_LOG)] * N)


def s5_mask(abb, att, f, g, fs, gs, D, E, tr, compact=True, kernel=None):
    W1 = 1 << W1_LOG
    w1 = abb.add_const(abb.rand_ints(W1_LOG + 1, N, purpose="S5 w1"), [-W1] * N)
    w2 = ring_kernel(abb, _kernel(compact, kernel) == "tent")
    p = R.products(abb, [(fs, w1), (g, w2), (gs, w1), (f, w2)], tr)
    Y1, Y2 = abb.sub(p[0], p[1]), abb.add(p[2], p[3])
    EY = R.products(abb, [(E, Y1), (E, Y2)], tr)
    x1 = abb.trunc(EY[0] + EY[1], P_FRAC, EY_BITS)
    x1a, x1b = x1[:N], x1[N:]
    DX = R.products(abb, [(D, x1a), (D, x1b)], tr)
    res = R.products(abb, [(E, abb.sub(Y1, DX[0])), (E, abb.sub(Y2, DX[1]))], tr)
    x2, _taus = abb.trunc_th(res[0] + res[1], P_FRAC, EYDX_BITS, label="S5 tau")
    r = abb.add(x1a, x2[:N])
    lam = abb.add(x1b, x2[N:])
    gamma = R.sum_of_products(abb, [(f, r), (g, lam)], tr)
    test = _interval_product_bits if compact else _in_range_bits
    oks = test(abb, gamma, -(W1 - BETA_MAX), W1 - 1 - BETA_MAX, GAMMA_CMP_BITS)
    keep = _open_bit(abb, att, _all_ok(abb, oks), "keep")
    gam = abb.open(gamma, "S5 gamma") if keep else None
    return r, lam, gam, keep


def s6_bezout(gk, gj, exact=True):
    """Public inputs only. Return x, y and size, or None for a refused pair."""
    if exact:
        sol = public_solution(gk, gj)
        if sol is None:
            return None
        x, y, _ = sol
    else:
        Fp, Gp = ring.ntru_solve(gk, gj, 1)
        x, y = Gp, ring.neg(Fp)
    one = ring.add(ring.mul(x, gk), ring.mul(y, gj))
    assert one == ring.const(1, N), "public Bezout identity does not hold"
    return x, y, sum(abs(t) for t in x) + sum(abs(t) for t in y)


# ---------------------------------------------------------------- S8, S8x, S9
def s8_passes(abb, f, g, fs, gs, F, G, E, tr):
    """the three Babai passes of S8; returns (F, G, num), num = F f* + G g* of the pair after pass 3 (S8x uses it)"""
    for ps in range(3):
        num = R.sum_of_products(abb, [(F, fs), (G, gs)], tr)
        if ps == 0:
            nump = abb.trunc(num, T1, NUM1_BITS)
            c = R.mul(abb, E, nump, tr)
            k = abb.trunc(abb.add_const(c, [1 << (P_FRAC - T1 - 1)] * N), P_FRAC - T1, ENUM1_BITS)
        else:
            c = R.mul(abb, E, num, tr)
            k = abb.trunc(abb.add_const(c, [1 << (P_FRAC - 1)] * N), P_FRAC, ENUM2_BITS if ps == 1 else ENUM3_BITS)
        kf, kg = R.products(abb, [(k, f), (k, g)], tr)
        F, G = abb.sub(F, kf), abb.sub(G, kg)
    num = R.sum_of_products(abb, [(F, fs), (G, gs)], tr)
    return F, G, num


def s8_babai(abb, att, f, g, fs, gs, F, G, E, tr, mt_log):
    """S8 of the variants LAMB and LAMB-X: the three passes, [c~] = E num, and the guard TIESAFE (opened)"""
    F, G, num = s8_passes(abb, f, g, fs, gs, F, G, E, tr)
    ctil = R.mul(abb, E, num, tr)
    H = (1 << (P_FRAC - 1)) - (1 << (P_FRAC - mt_log))       # (1/2 - m_T) 2^p
    oks = _in_range_bits(abb, ctil, -H, H, TIESAFE_CMP_BITS)
    tiesafe = _open_bit(abb, att, _all_ok(abb, oks), "TIESAFE")
    return F, G, num, ctil, tiesafe


# See manuscript/LAMB-E.typ, exact correction. H=B_8 is a positive integer.
# Bit ceilings for products of t=256-2^j distinct conjugate pairs, j=3..6.
REAL_BITS = {3: 3493, 4: 3392, 5: 3188, 6: 2775}
REAL_CARRY_BITS = 301     # fused 2 c H + (2 s - 1) H including a signed carry
REAL_SIGN_BITS = 141      # floor of the difference divided by 2^3456


def s8x_real(abb, att, f, g, F, G, num, Bs, E, tr):
    """LAMB-E only. Fuse the lower factors into num and compare one signed difference."""
    t0 = abb.meter.triples
    # Keep P_7 in signed digits. Each next result is normalised for reuse.
    tail = LB.minus_poly(abb, Bs[7])
    for j in range(6, 2, -1):
        b = LB.minus_poly(abb, Bs[j])
        _conv_terms(len(b[0]) * min(len(b), len(tail)), "real S8x level %d" % j)
        pos = LB.mlp_products(abb, [(b, LB.lift_poly(abb, tail))])[0]
        length = LB.nlimbs(REAL_BITS[j])
        tail = LB.normalise(abb, pos, length, LIMB_CONV_BITS, label="real S8x P_%d" % j,
                            top_bits=_top_bits(REAL_BITS[j], length))

    # v = c B_3. No conversion between these three field products.
    v = num
    for j in range(3):
        b = R.minus(abb, Bs[j][0])
        for _ in range(j):
            b = R.lift(abb, b)
        v = R.mul(abb, v, b, tr)
        tail = LB.lift_poly(abb, tail)
    raw = LB.mlp_products(abb, [([v], tail)])[0]  # signed positions of c H
    # The approximation only chooses the boundary. Inside (-1/2,1/2)
    # either selection works. The comparison itself must remain exact.
    s = abb.ltz(R.mul(abb, E, num, tr), ENUM3_BITS)
    h = [p[0] for p in Bs[8][:29]]
    assert len(raw) == 28 and len(h) == 29
    sh = abb.mul(s * len(h), [b for b in h for _ in range(N)])
    pos = []
    for j, b in enumerate(h):
        a = raw[j] if j < len(raw) else _zeros(abb, N)
        pos.append([abb.lin([(2, x), (2, y), (-1, b)]) for x, y in zip(a, sh[j*N:(j+1)*N])])
    # Fold positions 27 and 28 in the field. Only floor(X / 2^3456) needs a sign.
    top = LB.normalise(abb, pos, 28, REAL_CARRY_BITS, label="real S8x signed difference",
                       top_bits=REAL_SIGN_BITS)[-1]
    neg = abb.ltz(top, REAL_SIGN_BITS)
    k = [abb.lin([(-1, x), (-1, y)], 1) for x, y in zip(s, neg)]
    kf, kg = R.products(abb, [(k, f), (k, g)], tr)
    att.setdefault("s8x_counts", {})["triples"] = abb.meter.triples - t0
    return abb.sub(F, kf), abb.sub(G, kg)


def s8x_exact(abb, att, f, g, F, G, num, Bs, B9, tr):
    """S8x (section 3.8): Adj = prod_j B_j^-(x^(2^j)), a = num Adj, k'_i = [2 a_i >= B_9] - [2 a_i < -B_9]"""
    cnt = att.setdefault("s8x_counts", {})
    t0 = abb.meter.triples
    Pj = LB.minus_poly(abb, Bs[8])                          # P_8 = B_8^-
    for j in range(7, -1, -1):
        Bm = LB.minus_poly(abb, Bs[j])
        Pl = LB.lift_poly(abb, Pj)
        m = len(Bm[0])
        _conv_terms(m * min(len(Bm), len(Pl)) if len(Bm) > 1 else 0, "S8x level %d" % j)
        pos = LB.mlp_products(abb, [(Bm, Pl)])[0]
        Lp = LB.nlimbs(p_bits(j))
        Pj = LB.normalise(abb, pos, Lp, LIMB_CONV_BITS, label="S8x P_%d" % j, top_bits=_top_bits(p_bits(j), Lp))
    Adj = Pj
    apos = LB.mlp_products(abb, [([num], Adj)])[0]
    La = LB.nlimbs(A_S8X_BITS)
    a = LB.normalise(abb, apos, La, LIMB_CONV_BITS, label="S8x a", top_bits=_top_bits(A_S8X_BITS, La))
    # X1 = 2 a - B_9, X2 = 2 a + B_9, normalised together (coefficients side by side)
    Lc = LB.nlimbs(A_S8X_BITS + 1)
    pos = []
    for t in range(Lc):
        at = a[t] if t < len(a) else _zeros(abb, N)
        bt = B9[t][0] if t < len(B9) else abb.const([0])[0]
        pos.append([abb.lin([(2, x), (-1, bt)]) for x in at] + [abb.lin([(2, x), (1, bt)]) for x in at])
    X = LB.normalise(abb, pos, Lc, LIMB_CMP_BITS, label="S8x cmp", top_bits=_top_bits(A_S8X_BITS + 1, Lc))
    sg = abb.ltz(X[-1], _top_bits(A_S8X_BITS + 1, Lc))
    # k' = [X1 >= 0] - [X2 < 0] = 1 - [X1 < 0] - [X2 < 0]
    k = [abb.lin([(-1, s1), (-1, s2)], 1) for s1, s2 in zip(sg[:N], sg[N:])]
    kf, kg = R.products(abb, [(k, f), (k, g)], tr)
    cnt["triples"] = abb.meter.triples - t0
    return abb.sub(F, kf), abb.sub(G, kg)


def s9_range(abb, att, F, G, compact=True):
    test = _interval_product_bits if compact else _in_range_bits
    oks = test(abb, F + G, -127, 127, RANGE_CMP_BITS)
    return _open_bit(abb, att, _all_ok(abb, oks), "RANGE")


# ---------------------------------------------------------------- S11: the scalar certificate
def s11_norms(abb, f, g):
    jobs = [("norm", [f]), ("norm", [g])]
    for j in range(9):
        jobs = _tower_level(abb, jobs, NT_SINGLE, nt_bits, j, NT_SPLIT_BITS, "norm tower")
    a, b = jobs[0][1], jobs[1][1]
    assert len(a) == LB.nlimbs(AB_BITS) and len(b) == LB.nlimbs(AB_BITS)
    return a, b


def _unstack(Y, k):
    return [[[p[i]] for p in Y] for i in range(k)]


def _stack_pos(abb, Ps):
    L = max(len(Pp) for Pp in Ps)
    out = []
    for t in range(L):
        out.append([(Pp[t][0] if t < len(Pp) else abb.const([0])[0]) for Pp in Ps])
    return out


def scaled_masks(abb, p2s, u1, tent):
    """Return unnormalised positions for w1 and bounded signed digits for w2, both scaled.
    A shared power of two is used without revealing its exponent. All lengths are public.
    """
    width = K2 if tent else K2 + 1
    full, hi = divmod(width, LB.LIMB)
    assert ALIGN == 0 and full == 56 and hi == (94 if tent else 95)
    halves = []
    for name in (("S11 U", "S11 V") if tent else ("S11 u",)):
        u = abb.rand_ints(LB.LIMB, full, purpose=name) + abb.rand_ints(hi, 1, purpose=name)
        halves.append([[x] for x in u])
    _conv_terms(min(len(p2s), full + 1), "S11 2^s u")
    pw1, *products = LB.mlp_products(abb, [(p2s, u) for u in [u1] + halves])
    # Stacking keeps the carries separate. A final reduction of the sum would destroy T2.
    reduced = LB.normalise_mod(abb, _stack_pos(abb, products), width, LIMB_CONV_BITS)
    parts = _unstack(reduced, len(halves))
    sw2 = LB.pos_add(abb, *parts) if tent else parts[0]
    # Low digits are < 2B for T2. Top digit belongs to [-2^94, 2^94).
    sw2[-1] = abb.add_const(sw2[-1], [-(1 << (K2 - LB.LIMB * full))])
    return pw1, sw2


def _divides_both(abb, left, right, modulus):
    """Test whether a public odd divisor >1 divides BOTH private norms.
    Return a private arithmetic bit. All loops depend only on public data.
    """
    assert 1 < modulus < 1 << 3601 and modulus & 1
    if modulus < RC.SMALL:
        # Compress modulo the small divisor before multiplying by its inverse.
        # Retain the raw weighted sum, less than 2^149. Both products fit 298 bits.
        radix = 1 << 149
        inverse = pow(modulus,-1,radix)
        offset = radix-1-(radix-1)//modulus
        def test(digits):
            t = abb.lin([(pow(2,128*i,modulus)*inverse, x)
                         for i,x in enumerate(digits)])
            lo,hi = abb.trunc([t,abb.lin([(1,t)],offset)],149,298)
            return abb.lin([(1,lo),(-1,hi)],1)
    else:
        # Only the 29 low positions matter modulo B^29. Carry twice on
        # precisely that same low product, once with the public comparison offset.
        radix = 1 << (128*29)
        mask = (1<<128)-1
        inverse = pow(modulus,-1,radix)
        offset = radix-1-(radix-1)//modulus
        def test(digits):
            lo,hi = abb.const([0,0])
            for i in range(29):
                t = abb.lin([((inverse >> (128*(i-j))) & mask, digits[j])
                             for j in range(i+1)])
                lo,hi = abb.trunc([abb.lin([(1,t),(1,lo)]),
                                   abb.lin([(1,t),(1,hi)],(offset >> (128*i)) & mask)],
                                  128,262)
            return abb.lin([(1,lo),(-1,hi)],1)
    return abb.mul([test(left)],[test(right)])[0]


def _recover_scalar(abb, att, a, b, gg):
    """gg is the PUBLIC gcd after six keeps, or zero on the rejection cap.

    Open the common-divisor tests in order. On a coprime proposal they
    are all zero, even if the public gcd has a large composite factor.
    """
    left, right = ([d[0] for d in poly] for poly in (a,b))
    assert len(left) == len(right) == 29
    if gg:
        primes, rest = RC.public_factors(gg)
        att["coprime_path"] = "small" if primes else "power of two"
        for p in primes+([rest] if rest>1 else []):
            is_large = p>=RC.SMALL
            if is_large:
                att["coprime_path"] = "cofactor"
            with _Stage(abb,att,"cofactor" if is_large else "small divisor"):
                both = _divides_both(abb,left,right,p)
                if _open_bit(abb,att,both,"common divisor"):
                    raise Fail("RES")
        if rest==1:
            return True
    att["coprime_path"] = "binary"
    with _Stage(abb, att, "binary gcd"):
        ok = abb.coprime_test(left,right)
    with _Stage(abb, att, "coprime"):
        if not _open_bit(abb,att,ok,"coprime"):
            raise Fail("RES")
    return True


def s11_certificate(abb, att, f, g, compact=True, kernel=None, recover=False):
    """S11 (paper/03 3.5): metered as stage "S11" (the norms, D_s, Norm, D'', the reciprocal: once per
    occurrence) and stage "S11 mask" (one per scalar mask)"""
    with _Stage(abb, att, "S11"):
        a, b = s11_norms(abb, f, g)
        La = len(a)
        _conv_terms(2 * La, "S11 a^2 + b^2")
        pa, pb = LB.mlp_products(abb, [(a, a), (b, b)])
        Lds = LB.nlimbs(KS)
        Ds = LB.normalise(abb, LB.pos_add(abb, pa, pb), Lds, LIMB_CONV_BITS, label="S11 D_s",
                          top_bits=_top_bits(KS, Lds))
        # Norm: 2^(s + ALIGN) with 2^7188 <= 2^s D_s < 2^7189  (s secret; ALIGN = 0 at p_s = 3819, 43 at 3776)
        p2s = LB.norm_pow2(abb, Ds, KS, shifts=(ALIGN,))[ALIGN]
        Ld2 = LB.nlimbs(KS + ALIGN)
        _conv_terms(min(len(p2s), len(Ds)), "S11 D''")
        D2 = LB.normalise(abb, LB.mlp_products(abb, [(p2s, Ds)])[0], Ld2, LIMB_CONV_BITS, label="S11 D''",
                          top_bits=_top_bits(KS + ALIGN, Ld2))
        # reciprocal: E_s = 2^(p_s) (public), T_s steps E <- E + floor(E (2^P'' - D'' E) / 2^P'')
        Le = LB.nlimbs(ES_BITS)
        Lr = P2 // LB.LIMB                                       # R'' in [0, 2^P''): 86 limbs, top limb unsigned
        E_pub = 1 << PS
        E = None
        for _ in range(TS):
            if E is None:
                posDE = LB.pub_scalar_positions(abb, E_pub, D2, Lp=Le)
            else:
                _conv_terms(min(Le, Ld2), "S11 D'' E")
                posDE = LB.mlp_products(abb, [(D2, E)])[0]
            neg = LB.pos_scale(abb, -1, posDE) + [abb.const([1])]          # 2^P'' - D'' E: +1 at position 86
            Rr = LB.normalise(abb, neg, Lr, LIMB_CONV_BITS, label="S11 R", top_bits=LB.LIMB)
            if E is None:
                posER = LB.pub_scalar_positions(abb, E_pub, Rr, Lp=Le)
                Eadd = [abb.const([v]) for v in LB.int_limbs(E_pub, Le)]
            else:
                _conv_terms(min(Le, Lr), "S11 E R")
                posER = LB.mlp_products(abb, [(E, Rr)])[0]
                Eadd = E
            posER = LB.pos_add(abb, posER, LB.pos_shift(abb, Eadd, Lr, 1))
            full = LB.normalise(abb, posER, Lr + Le, LIMB_CONV_BITS, label="S11 E", top_bits=_top_bits(ES_BITS, Le))
            E = full[Lr:]
        assert len(E) == Le
    # scalar masks
    LW1 = LB.nlimbs(W1S_LOG)                                 # u1 < 2^3601: 29 limbs
    Lsw1 = LB.nlimbs(KS - 2 + ALIGN + W1S_LOG)                # |2^(s+ALIGN) w1| <= 2^(7187 + ALIGN + 3600)
    tent = _kernel(compact, kernel) == "tent"
    Ly = LB.nlimbs(Y_BITS_S + ALIGN)
    Lrl = LB.nlimbs(R_BITS_S)
    Lg = LB.nlimbs(GS_BITS)
    kept, rej = [], 0
    att["s11_masks"] = 0
    if recover and not tent:
        raise ValueError("private recovery requires T2")
    while len(kept) < (RC.KS if recover else S_KEPT):
        with _Stage(abb, att, "S11 mask"):
            att["s11_masks"] += 1
            hi1 = W1S_LOG + 1 - LB.LIMB * (LW1 - 1)
            u1 = [[x] for x in abb.rand_ints(LB.LIMB, LW1 - 1, purpose="S11 w1")] + \
                 [[x] for x in abb.rand_ints(hi1, 1, purpose="S11 w1")]
            pw1, sw2 = scaled_masks(abb, p2s, u1, tent)
            # 2^(s+A) w1 = 2^(s+A) u1 - 2^3600 2^(s+A), A = ALIGN: the second term is local (one-hot limbs shifted)
            sh_t, sh_r = divmod(W1S_LOG, LB.LIMB)
            pw1 = list(pw1)
            for t, limb in enumerate(p2s):
                pw1[t + sh_t] = abb.sub(pw1[t + sh_t], abb.scale(1 << sh_r, limb))
            sw1 = LB.normalise(abb, pw1, Lsw1, LIMB_CONV_BITS, label="S11 sw1",
                               top_bits=_top_bits(KS - 2 + ALIGN + W1S_LOG, Lsw1))
            _conv_terms((3 if tent else 2) * La, "S11 2^s Y")  # count a double digit twice
            q1, q2, q3, q4 = LB.mlp_products(abb, [(a, sw1), (b, sw2), (b, sw1), (a, sw2)])
            Y1 = LB.pos_sub(abb, q1, q2)
            Y2 = LB.pos_add(abb, q3, q4)
            Yn = LB.normalise(abb, _stack_pos(abb, [Y1, Y2]), Ly, LIMB_CONV_BITS, label="S11 Y",
                              top_bits=_top_bits(Y_BITS_S + ALIGN, Ly))
            Ys = _unstack(Yn, 2)
            _conv_terms(min(Le, Ly), "S11 E Y")
            e1, e2 = LB.mlp_products(abb, [(E, Ys[0]), (E, Ys[1])])
            taus = []

            def threshold(limbs_so_far):
                # bits P''-192 .. P''-1 of E 2^(s+A) Y: limb 84 from bit 64, and limb 85 (both normalised)
                lo, hi = limbs_so_far[TH_POS], limbs_so_far[TH_POS + 1]
                h = abb.trunc(lo, TH_SHIFT, LB.LIMB)
                v = abb.add(h, abb.scale(1 << (LB.LIMB - TH_SHIFT), hi))           # in [0, 2^192)
                c, ts = abb.trunc_th(v, GRID, GRID, label="S11 tau")
                taus.extend(ts)
                return c
            r_pos = _stack_pos(abb, [e1, e2])
            Lfull = Lr + Lrl
            # positions 0 .. 113 (with the shift of 43 at p_s = 3776 they were 0 .. 114); |E_s 2^s Y| < 2^14678 fits in
            # 115 limbs, so normalise folds the last carry into limb 114. r, lambda are limbs 86 .. 114
            assert len(r_pos) <= Lfull and (ES_BITS + Y_BITS_S + ALIGN + 1) <= LB.LIMB * Lfull
            full = LB.normalise(abb, r_pos, Lfull, LIMB_CONV_BITS, label="S11 r", inject={Lr: threshold},
                                top_bits=_top_bits(R_BITS_S, Lrl))
            rl = _unstack(full[Lr:], 2)
            _conv_terms(2 * La, "S11 gamma")
            g1, g2 = LB.mlp_products(abb, [(a, rl[0]), (b, rl[1])])
            gam = LB.normalise(abb, LB.pos_add(abb, g1, g2), Lg, LIMB_CONV_BITS, label="S11 gamma",
                               top_bits=_top_bits(GS_BITS, Lg))
            # keep = [-(W1s - beta_s) <= gamma <= W1s - 1 - beta_s]; the bounds are multiples of 2^(128 (Lg - 1)),
            # so the test is on the top limb t: -c' <= t < c', c' = (W1s - beta_s) / 2^3584
            cprime = ((1 << W1S_LOG) - (1 << BETAS_LOG)) >> (LB.LIMB * (Lg - 1))
            assert cprime << (LB.LIMB * (Lg - 1)) == (1 << W1S_LOG) - (1 << BETAS_LOG)
            tb = _top_bits(GS_BITS, Lg) + 1
            top = gam[-1][0]
            test = _interval_product_bits if compact else _in_range_bits
            keep = _open_bit(abb, att, test(abb, [top], -cprime, cprime-1, tb)[0], "keep_s")
            if keep:
                vals = abb.open([p[0] for p in gam], "S11 gamma")
                kept.append(LB.limbs_to_int(vals))
            else:
                rej += 1
                if recover and rej >= RC.RS:
                    break
                if not recover and rej > S_MAXREJ:
                    raise Fail("S11", "certificate cap")
    gg = 0
    for v in kept:
        gg = math.gcd(gg, v)
    att["s11_rejected"] = rej
    if recover and (rej >= RC.RS or gg != 1):
        return _recover_scalar(abb,att,a,b,0 if rej >= RC.RS else gg)
    if gg != 1:
        raise Fail("S11", "certificate gcd != 1")
    return True


# ---------------------------------------------------------------- S12
def s12_public_key(abb, att, g, ys, rho):
    s = abb.linear(_eval_map, g, key="eval_mod_q_roots")
    t = abb.mul(rho, s)
    yinv = [pow(v % Q, -1, Q) for v in ys]
    m2 = abb.rand_ints(FLOOD_M2_BITS, N, purpose="S12 flooding")
    z = abb.add(abb.scale_each(yinv, t), abb.scale(Q, m2))
    hv = [v % Q for v in abb.open(z, "S12")]
    return _interpolate_h(hv)


# ---------------------------------------------------------------- one attempt, keygen
def attempt(abb, index, variant="LAMB-E", hooks=None, mt_log=80, kernel=None, reserve=None, recover=False):
    compact = variant == "LAMB-E"
    kernel = _kernel(compact, kernel)
    hooks = hooks or {}
    if recover and (hooks or not compact or kernel != "tent"):
        raise ValueError("private recovery is defined only for unhooked T2")
    att = dict(index=index, kernel=kernel, grant=None, failed=None, event=None, opened_bits=[], events=[], meter={}, meter_calls={},
               masks=0, kept=0, rejected=0, bezout=[], xbits=[], s8x=False)
    out = dict(att=att, ok=False)
    try:
        with _Stage(abb, att, "S1"):
            f = s1_sample(abb)
        with _Stage(abb, att, "S2"):
            ys, rho, inv = s2_inv(abb, att, f, 1024 if kernel == "tent" else None)
        if not inv:
            raise Fail("INV")
        with _Stage(abb, att, "S1"):
            g = s1_sample(abb)
        with _Stage(abb, att, "S3"):
            if not s3_norm(abb, att, f, g):
                raise Fail("NORM")
        tr = R.Transforms(abb)
        with _Stage(abb, att, "S4 ORTHO"):
            fs, gs = R.adj(abb, f), R.adj(abb, g)
            D = s4_gram(abb, f, g, fs, gs, tr)
            A9, B9, Bs = s4_trace_tower(abb, D)
            if not s4_ortho(abb, att, A9, B9):
                raise Fail("ORTHO")
        if "H1" in hooks:
            with _Stage(abb, att, "H1"):
                if not _open_bit(abb, att, hooks["H1"](abb, f, g, D), "H1"):
                    raise Fail("H1")
        with _Stage(abb, att, "S4 reciprocal"):
            E = s4_reciprocal(abb, D, tr, compact)
        if reserve is not None:
            att["grant"] = reserve()
            if att["grant"] is None:
                raise Fail("REFUSED")
        if recover:
            att["recovery"] = True
            s11_certificate(abb,att,f,g,compact,kernel,recover=True)
        kept, rej, pair = [], 0, None
        while pair is None:
            if recover and len(kept) >= RC.KR:
                break
            if not recover and len(kept) >= CAP_KEPT:
                raise Fail("S5", "no admissible pair")
            with _Stage(abb, att, "S5"):
                r, lam, gam, keep = s5_mask(abb, att, f, g, fs, gs, D, E, tr, compact, kernel)
            att["masks"] += 1
            if not keep:
                rej += 1
                att["rejected"] += 1
                if recover and rej >= RC.RR:
                    break
                if not recover and rej > CAP_REJ:
                    raise Fail("S5", "mask cap")
                continue
            att["kept"] += 1
            kept.append((r, lam, gam, FL.norm_to_z(gam)))
            j = len(kept) - 1
            for k in range(j):
                if math.gcd(kept[k][3], kept[j][3]) != 1:
                    continue
                sol = s6_bezout(kept[k][2], kept[j][2], exact=(kernel == "tent"))
                if sol is None:
                    att["events"].append("S6 size check refused a pair")
                    continue
                x, y, X = sol
                att["bezout"].append(X)
                if X <= (1 << X_MAX_LOG):
                    pair = (k, j, x, y)
                    att["xbits"].append(math.log2(X))
                    break
                att["events"].append("S6 size check refused a pair")
        if pair is None:
            # Both publicly visible ring exhaustion cases. The private branch
            # already returns canonical coefficients. S8x still runs uniformly
            # on every completed solution before testing the range.
            assert recover
            att["private_solution"] = True
            with _Stage(abb, att, "private solution"):
                F, G = abb.private_completion(f,g)
                num = R.sum_of_products(abb, [(F, fs), (G, gs)], tr)
                ctil = tiesafe = None
        else:
            k, j, x, y = pair
            with _Stage(abb, att, "S7"):
                u = abb.add(R.pub_mul(abb, x, kept[k][0]), R.pub_mul(abb, y, kept[j][0]))
                v = abb.add(R.pub_mul(abb, x, kept[k][1]), R.pub_mul(abb, y, kept[j][1]))
                F0, G0 = abb.scale(-Q, v), abb.scale(Q, u)
            with _Stage(abb, att, "S8"):
                if variant == "LAMB-E":                         # no guard: TIESAFE is neither computed nor opened
                    F, G, num = s8_passes(abb, f, g, fs, gs, F0, G0, E, tr)
                    ctil = tiesafe = None
                else:
                    F, G, num, ctil, tiesafe = s8_babai(abb, att, f, g, fs, gs, F0, G0, E, tr, mt_log)
        if variant == "LAMB-E" or not tiesafe:
            if variant == "LAMB":
                raise Fail("TIESAFE", "TIESAFE guard")
            att["s8x"] = True
            with _Stage(abb, att, "S8x"):
                if variant == "LAMB-E":
                    F, G = s8x_real(abb, att, f, g, F, G, num, Bs, E, tr)
                else:
                    F, G = s8x_exact(abb, att, f, g, F, G, num, Bs, B9, tr)
                if "H2" in hooks:
                    # paper/03 3.8 and INTERFACES.md: for H2, [c~] is evaluated again on the final pair after S8x
                    # (reviews/IMPL-audit-1.md, IMPL1-1: the value of S8 was passed on before this fix)
                    num = R.sum_of_products(abb, [(F, fs), (G, gs)], tr)
                    ctil = R.mul(abb, E, num, tr)
        with _Stage(abb, att, "S9"):
            if not s9_range(abb, att, F, G, compact):
                raise Fail("RANGE")
        if not recover:
            s11_certificate(abb, att, f, g, compact, kernel)
        if "H2" in hooks:
            with _Stage(abb, att, "H2"):
                if not _open_bit(abb, att, hooks["H2"](abb, f, g, F, G, D, E, ctil), "H2"):
                    raise Fail("H2")
        with _Stage(abb, att, "S12"):
            h = s12_public_key(abb, att, g, ys, rho)
        out.update(ok=True, h=h, f=f, g=g, F=F, G=G)
    except Fail as e:
        att["failed"] = e.stage
        att["event"] = e.event
        if e.event:
            att["events"].append(e.event)
    return out


def keygen(abb, variant="LAMB-E", hooks=None, mt_log=80, max_attempts=100000, on_attempt=None, kernel=None):
    """returns dict(h, f, g, F, G, log); f, g, F, G are handles (lists of 512), h a list of 512 ints mod q.
    variant: "LAMB-E" (S8x on every candidate reaching S8, no TIESAFE), "LAMB" or "LAMB-X" (TIESAFE opened at
    m_T = 2^-mt_log)"""
    assert variant in ("LAMB", "LAMB-X", "LAMB-E")
    kernel = _kernel(variant == "LAMB-E", kernel)
    log = dict(variant=variant, kernel=kernel, mt_log=mt_log, attempts=[])
    for i in range(max_attempts):
        res = attempt(abb, i, variant, hooks, mt_log, kernel)
        log["attempts"].append(res["att"])
        if on_attempt:
            on_attempt(res["att"])
        if res["ok"]:
            return dict(h=res["h"], f=res["f"], g=res["g"], F=res["F"], G=res["G"], log=log)
    raise RuntimeError("no key after %d attempts" % max_attempts)


class Enrollment:
    """Executable §3 counters for the unhooked T2 profile, at attempt boundaries.

    Each step is called serially. Different sessions may alternate. Persistence,
    authentication, deletion and stops inside a command are security-model
    obligations, not services provided by this local reference interpreter.
    """
    def __init__(self, *, recover=False, count_all=False):
        # False counts early failures only. True stops after 64 total starts
        # in this session, even if some earlier failures consumed grants.
        self._recover = bool(recover)
        self._count_all = bool(count_all)
        self._sessions = []
        self._grants = 0
        self._starts = 0

    @property
    def counts(self):
        return len(self._sessions), self._starts, self._grants

    def begin(self, abb):
        if len(self._sessions) >= 64:
            raise RuntimeError("session limit")
        if any(state.abb is abb for state in self._sessions):
            raise ValueError("use a fresh ideal box for each session")
        session = _Session(self, abb)
        self._sessions.append(session)
        return session

    def _reserve(self):
        if self._grants >= 16:
            return None
        self._grants += 1
        return self._grants


class _Session:
    def __init__(self, enrollment, abb):
        self.enrollment = enrollment
        self.abb = abb
        self.early = 0
        self.log = []
        self.state = "ready"
        self.pending = None

    def step(self):
        """Complete one attempt. Expose h before requiring an irrevocable decision."""
        if self.state != "ready":
            raise RuntimeError("session unavailable")
        self.state = "running"
        self.enrollment._starts += 1
        try:
            profile = {"recover": True} if self.enrollment._recover else {}
            out = attempt(self.abb, len(self.log), reserve=self.enrollment._reserve, **profile)
        except BaseException:
            self.state = "aborted"  # consumed grants are never returned
            raise
        att = out["att"]
        self.log.append(att)
        self.state = "ready"
        if out["ok"]:
            self.pending = out
            self.state = "revealed"
            return list(out["h"])
        if att["failed"] == "REFUSED":
            self.state = "refused"
        elif att["grant"] is None:
            self.early += 1
        if self.state == "ready" and (self.early == 64 or
                                      (self.enrollment._count_all and len(self.log) == 64)):
            self.state = "exhausted"
        return None

    def abort(self):
        if self.state not in ("revealed", "ready"):
            raise RuntimeError("session unavailable")
        self.pending = None
        self.state = "aborted"

    def deliver(self):
        if self.state != "revealed":
            raise RuntimeError("no pending delivery")
        key = {k: self.pending[k] for k in ("h", "f", "g", "F", "G")}
        self.pending = None
        self.state = "delivered"
        return key
