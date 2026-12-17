"""params121: a LAMB-E parameter set for the key-generation budget of 2^-121 per enrolment (task lamb-params-121).

Budget (annulus part 07, section 5): 2 M (delta_flood + delta_fp) + M delta_ABB <= 2^-121 at M = 64, with
delta_ABB = N_open 2^-kappa and LAMB-E's own count N_open. Every formula is LAMB's: Lemma R, Propositions 3 and 3_s,
Theorem 8 (paper/04); E9's field lines (e9_bound_table.py) re-derived as functions of (p, log2 W2, kappa), plus the
split into limbs of the S11 norm tower, which E9 leaves out (ledger A9); the port's measured counts (impl/). The
multiplicative factor across sessions is rho^M (annulus part 07, Proposition 1C, reviewed in annulus review 08): it
is printed, never added to the budget, except in section P6 (the total-variation reading, for comparison).

Layouts of the Newton product E_j (2^p - D E_j) of S4:
  T   today's: one field element (Lemma R: below 2^(2p - 4.13));
  S2  the residual r_j = 2^p - D E_j carried in two limbs, r_j = 2^k r_hi + r_lo with 0 <= r_lo < 2^k:
      floor(E_j r_j / 2^p) = floor((E_j r_hi + floor(E_j r_lo / 2^k)) / 2^(p - k)) exactly, so every E_j, Lemma R and
      Proposition 3 are unchanged; one more ring multiplication and two more truncations per coordinate per step
      (steps 2 to T_N; step 1 multiplies by the public E_0);
  S3  the same with three limbs (two more ring multiplications, four more truncations per coordinate per step).
The S11 norm tower is split into limbs after level 5 (today, "s11=5") or after level 4 ("s11=4").

    python params121.py [out]   writes results-params121.txt (default) and prints its last line; exit 1 if a check fails
"""
from __future__ import annotations

import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import e10_costs as E10  # noqa: E402  stage probabilities and occurrence model (its main() is not run)

N, Q, TN = 512, 12289, 27
W1, BETA, XB, T1, SQ = 26, 4151, 48, 64, 16822
THR = 72107278641426 / 2 ** 32
M = 64
BUDGET = -121.0                     # log2, per enrolment
LIMB = 128
PS_MAX = 4094                       # Lemma R_s
P_MAX = 190                         # Lemma R (T_N = 27)
lg = math.log2
n = lg(N)
q = lg(Q)
dmax = lg(N * SQ)
demb = lg(N * SQ / 2)
dstar = 2 * Q * Q / (N * THR)
beta = lg(BETA)
A5 = E10.REACH_S5                   # attempts reaching S5 (and S4's reciprocal, S8, S8x) per key: 1.024
A11 = E10.REACH_S11                 # attempts reaching S11 per key
D5 = E10.REACH_S5 * E10.MASKS_PER_S5  # ring mask draws per key
CHECKS = []


def check(name, ok, detail=""):
    CHECKS.append((name, bool(ok), detail))


def add(*xs):
    mx = max(xs)
    return lg(sum(2.0 ** (x - mx) for x in xs)) + mx


def limbs(bits):
    return max(1, math.ceil((bits + 1) / LIMB))


def nt_bits(j):
    """S11 norm tower of f, level j (e10_costs.tower_limb_levels, impl/lamb.py nt_bits)"""
    return 2 ** (j - 1) * (dmax - j)


def needs(val, trunc, kappa):
    return math.floor(val) + 2 + (kappa if trunc else 0)


# ---------------------------------------------------------------- the Newton product, by layout
def split_rows(p, nl):
    """rows of the exact limb split of r_j = 2^p - D E_j into nl limbs of k bits (top limb p - (nl-1) k bits), for
    the k that minimises the largest truncated value. |E_j|_s < 2^(p+1)/D* (Lemma R); a low limb has |.|_s <= n 2^k,
    the top limb |.|_s <= 2^(p - (nl-1) k) + n; a coefficient of a ring product is at most the product of the two
    embedding norms."""
    e_it = p + 1 - lg(dstar)
    best = None
    for k in range(1, p // nl + 1):
        hi = e_it + add(p - (nl - 1) * k, n)          # E_j times the top limb
        lo = e_it + n + k                             # E_j times a low limb
        rows = [("E_1 = 2^(p-22) - 2^(p-46) D (step 1, local)", "S4", add(p - 22, p - 46 + dmax), False),
                ("r_j, split off its top limb", "S4", float(p), True)]
        if nl == 3:
            rows.append(("r_j mod 2^(2k), split", "S4", 2.0 * k, True))
        rows.append(("E_j r_0, truncated by k", "S4", lo, True))
        if nl == 3:
            rows.append(("E_j r_1 + floor(E_j r_0 / 2^k), truncated by k", "S4", add(lo, e_it + n), True))
        rows.append(("E_j r_top + carry, truncated by p - %s" % ("k" if nl == 2 else "2k"), "S4", add(hi, e_it + n), True))
        rows.append(("E_j r_top (summed, then truncated)", "S4", hi, False))
        worst = max(v for _, _, v, t in rows if t)
        if best is None or worst < best[0]:
            best = (worst, k, rows)
    return best[1], best[2]


def lines(p, w2, kappa, layout="T", s11=5):
    """E9's rows (formulas of e9_bound_table.py, with |e|_s <= 2^(33-p) in c_1), the S11 split (A9), and the rows
    of the Newton layout. Returns ([(name, step, log2 bound, truncated or compared?)], k of the split or None)."""
    R = []

    def row(name, step, val, trunc):
        R.append((name, step, val, trunc))

    row("s_j = f(omega_j)", "S2", lg(N * 17 * (Q - 1)), False)
    row("opened y_j", "S2", add(lg(N * 17 * (Q - 1)) + q, 41 + kappa), False)
    row("||f||^2 + ||g||^2", "S3", lg(2 * N * 17 * 17), True)
    row("trace tower, level 3 (then split into limbs)", "S4", 2 ** 3 * (dmax - 3), True)
    e_it = p + 1 - lg(dstar)
    row("E_j during the iteration", "S4", e_it, False)
    row("2^p - D E_j", "S4", float(p), False)
    k = None
    if layout == "T":
        row("E_j (2^p - D E_j)", "S4", e_it + p, True)
    else:
        k, rows = split_rows(p, 2 if layout == "S2" else 3)
        R.extend(rows)
    e_post = p - lg(dstar) + lg(1 + 2.0 ** -100)       # |e|_s <= 2^(33-p) <= 2^-100 for p >= 133
    row("E (ORTHO = 1)", "S5..S8", e_post, False)
    mw = n + w2 + 0.5 * (1 - lg(dstar))
    row("M w", "S5", mw, False)
    y = beta + w2
    row("Y", "S5", y, False)
    row("E Y", "S5", e_post + n + y, True)
    x1 = add(mw, 1)
    row("x1, r, lambda", "S5", x1, False)
    row("D x1", "S5", dmax + x1, False)
    ydx = dmax + add(0, 40 - p + w2)                   # ||D||_1 (1 + eta_1), eta_1 = 2^(40-p) W2 (PARAMS-121 P5)
    row("Y - D x1", "S5", ydx, False)
    row("E (Y - D x1)", "S5", e_post + n + ydx, True)
    row("gamma", "S5", add(W1, beta), True)
    uv = XB + x1
    row("u, v", "S7", uv, False)
    row("F0, G0", "S7", q + uv, False)
    num0 = q + XB + add(w2, beta)
    row("numerator, pass 1", "S8", num0, True)
    c0 = q + n + XB + add(w2, beta) - lg(dstar)
    row("c_0 (sup over embeddings)", "S8", c0, False)
    en0 = e_post + n + num0 - T1
    row("E num', pass 1", "S8", en0, True)
    k1 = en0 - (p - T1)
    row("k_1", "S8", k1, False)
    row("k_1 f", "S8", k1 + beta, False)
    c1 = add(c0 + 33 - p, lg(1.01 * N) + T1 - lg(dstar), n - 1)
    row("c_1 (sup over embeddings)", "S8", c1, False)
    num1 = demb + c1
    row("numerator, pass 2", "S8", num1, False)
    row("E num, pass 2", "S8", e_post + num1, True)
    num2 = dmax - 1 + lg(1 + 2.0 ** -40)
    row("numerator, pass 3 and final", "S8", num2, False)
    row("E num, pass 3 and final", "S8", e_post + n + num2, True)
    row("F, G before RANGE", "S9", add(beta - 1, q - 0.5 * lg(dstar)), True)
    row("opened t_j y_j^-1 + q m'_j", "S12", add(lg(N * 17 * (Q - 1)) + 2 * q, 54 + kappa), False)
    terms = max([(N >> j) * limbs(2 ** j * (dmax - j)) for j in range(3, 9)]
                + [(N >> j) * limbs(nt_bits(j)) for j in range(s11, 9)] + [57])
    row("one coefficient of a limb convolution", "S4, S8x, S11", 256 + lg(terms), True)
    row("S11 norm tower, level %d (then split)" % s11, "S11", nt_bits(s11), True)
    return R, k


def prime_bits(p, w2, kappa, layout, s11):
    R, k = lines(p, w2, kappa, layout, s11)
    need, name = max((needs(v, t, kappa), nm) for nm, _, v, t in R)
    return need + 1, need, name, k


# ---------------------------------------------------------------- statistical terms (Theorems 2, 7, 8; Props 3, 3_s)
def rho_parts(w2, ths):
    th = (BETA + N * SQ) / 2.0 ** w2
    thts = 2.0 ** -ths
    pi = (1 - BETA / 2.0 ** W1) ** N
    krej = pi / (1 - pi)
    lr = N * 16 * (math.log1p(th) - math.log1p(-th)) + 8 * math.log1p(2 * krej * N * th)
    ls = 6 * (math.log1p(thts) - math.log1p(-thts)) + 6 * math.log1p(2 * 31.0 * thts)
    return th, math.expm1(2 * (lr + ls)), math.expm1(2 * lr), math.expm1(2 * ls), 2 * (lr + ls)


def dmask(p, w2):
    eta2 = 2.0 ** (33 - p) * N * (1 + 2.0 ** (40 - p) * 2.0 ** w2)
    return 2 * N * (eta2 + 2.0 ** -p), eta2


def dmask_s(ps):
    xi = 3 * 2.0 ** (3668.01 - ps) + 2.0 ** -192      # Proposition 3_s with Lemma R_s, 192 kept fractional bits
    return 2 * (xi + 2.0 ** -192)


def dflood(kappa):
    s_abs = 17 * N * float(Q)
    return N * (Q * s_abs / 2.0 ** (41 + kappa)) + N * (Q ** 2 * s_abs / 2.0 ** (54 + kappa))


def terms(p, w2, kappa, ps, nopen, factor=2):
    """the additive key-generation terms per enrolment: factor * M * (delta_flood + delta_fp) + M * delta_ABB"""
    fr = 2 * A5 * 24 * dmask(p, w2)[0]
    fs = 2 * A5 * 12 * dmask_s(ps)
    fl = dflood(kappa)
    ab = nopen * 2.0 ** -kappa
    t = dict(ring=factor * M * fr, scalar=factor * M * fs, flood=factor * M * fl, abb=M * ab)
    t["total"] = sum(t.values())
    return t


# ---------------------------------------------------------------- counts per key (the port's measurements, E10's model)
_PC = None


def port_counts():
    global _PC
    if _PC is not None:
        return _PC
    cv = open(os.path.join(ROOT, "impl", "validate", "results-counts-vs-e10.txt"), encoding="utf-8").read()
    m = re.search(r"total per key\s+(\d+)\s+\d+ \|\s+(\d+)\s+\d+ \|\s+(\d+)\s+\d+ \|\s+(\d+)\s+\d+ \|\s+(\d+)\s+\d+", cv)
    lamb = dict(zip(("mult", "trunc", "cmp", "ands", "nopen"), map(int, m.groups())))
    # the port's run at the set of 03 (6529bb6), archived beside its per-task outputs when task lamb-port-121 moved
    # the port to this set (2026-12-05); impl/results-impl.txt is now the port's run at LAMB-E/121
    ri = open(os.path.join(ROOT, "impl", "validate", "run-6529bb6", "results-impl.txt"), encoding="utf-8").read()
    m = re.search(r"S8x per run \(\d+ runs?\): (\d+) multiplications, (\d+) truncations, (\d+) comparisons, "
                  r"(\d+) AND-equivalents", ri)
    s8x = dict(zip(("mult", "trunc", "cmp", "ands"), map(int, m.groups())))
    s8x["nopen"] = s8x["trunc"] + s8x["cmp"]
    _PC = (lamb, s8x)
    return _PC


def tower(single):
    """S11 norm tower of one polynomial with levels 1..single in single elements (e10_costs.tower_limb_levels)"""
    mul = sum(N >> j for j in range(single))
    norm = (N >> single) * (limbs(nt_bits(single)) - 1)
    for j in range(single, 9):
        m_, L = N >> j, limbs(nt_bits(j))
        mul += 2 * (m_ // 2) * (2 * L - 1)
        norm += (m_ // 2) * (2 * L - 1)
    return mul, norm


def lambe_counts(p, layout, s11, k):
    """LAMB-E per key: the port's LAMB counts (E10's occurrence model, measured per occurrence) + S8x on every
    attempt that reaches S8 (A5 times, measured per run in T4) + the layout's extra work + the S11 split option.
    AND-equivalents in E10's model: truncations of S4's reciprocal, S5 and S8 that remove p bits get longer."""
    lamb, s8x = port_counts()
    c = {key: lamb[key] + A5 * s8x[key] for key in ("mult", "trunc", "cmp", "ands", "nopen")}
    dp = p - 144
    c["ands"] += dp * (A5 * TN * N + D5 * 4 * N + A5 * 3 * N)
    extra_mul = {"T": 0, "S2": 1, "S3": 2}[layout] * (TN - 1) * N
    extra_tr = {"T": 0, "S2": 2, "S3": 4}[layout] * (TN - 1) * N
    extra_bits = {"T": 0, "S2": 1, "S3": 3}[layout] * (k or 0) * (TN - 1) * N
    c["mult"] += A5 * extra_mul
    c["trunc"] += A5 * extra_tr
    c["nopen"] += A5 * extra_tr
    c["ands"] += A5 * extra_bits
    if s11 != 5:
        (m4, n4), (m5, n5) = tower(s11), tower(5)
        c["mult"] += A11 * 2 * (m4 - m5)
        c["trunc"] += A11 * 2 * (n4 - n5)
        c["nopen"] += A11 * 2 * (n4 - n5)
        c["ands"] += A11 * 2 * (n4 - n5) * LIMB
    return c


# ---------------------------------------------------------------- MPC prices
FIELD_MUL = {384: 241689, 456: 319653, 520: 395608}   # AND gates per F_P multiplication, mpc-security (measured)


def field_mul_ands(L):
    """measured at 384 / 456 / 520 bits; elsewhere the quadratic through the three points (estimate)"""
    if L in FIELD_MUL:
        return FIELD_MUL[L], "measured"
    (x0, y0), (x1, y1), (x2, y2) = sorted(FIELD_MUL.items())
    val = (y0 * (L - x1) * (L - x2) / ((x0 - x1) * (x0 - x2)) + y1 * (L - x0) * (L - x2) / ((x1 - x0) * (x1 - x2))
           + y2 * (L - x0) * (L - x1) / ((x2 - x0) * (x2 - x1)))
    return val, "interpolated"


def mascot_bits(k):
    """05 section 5.10: communication per triple, two parties, lambda = 128, tau = 3 [KOS16]"""
    return 2 * (3 * 128 * k + 8 * k * k)


def engine_L(prime):
    """mpc-security's primes P = H^2 - c H + 1, H = 2^(L/2), have exactly L bits, L even"""
    return prime + (prime % 2)


# ---------------------------------------------------------------- search
PS = 3819          # largest p_s with the S11 limb counts of today (P' = 7189 + p_s = 86 * 128: a limb boundary)


def best_set(w2, layout, s11, factor=2, ths=72, p_lo=144, p_hi=P_MAX, tv=False):
    """smallest prime over (p, kappa) meeting the budget; ties broken by the larger margin"""
    best = None
    for p in range(p_lo, p_hi + 1):
        k_ = lines(p, w2, 80, layout, s11)[1]
        c = lambe_counts(p, layout, s11, k_)
        for kappa in range(80, 200):
            t = terms(p, w2, kappa, PS, c["nopen"], factor)
            tot = t["total"]
            if tv:
                tot += M * rho_parts(w2, ths)[1]
            if lg(tot) > BUDGET:
                continue
            pb, need, name, k = prime_bits(p, w2, kappa, layout, s11)
            key = (pb, lg(tot))
            if best is None or key < best[0]:
                best = (key, p, kappa, pb, need, name, k, t, c, tot)
            break                                   # a larger kappa only lengthens the lines
    return best


def main():
    out_path = os.path.join(HERE, sys.argv[1] if len(sys.argv) > 1 else "results-params121.txt")
    L = []
    L.append("# params121: command: python params121.py   (formulas and the port's measured counts; no randomness)")
    L.append("# budget: 2 M (delta_flood + delta_fp) + M delta_ABB <= 2^%.0f at M = %d (annulus part 07 section 5); "
             "p_s = %d unless stated; mask caps 16 + 8 ring, 6 + 6 scalar (03 3.2)" % (BUDGET, M, PS))

    # P1: self-checks against E9 and E10 at the base set (144, 2^104, 80)
    L.append("")
    L.append("== P1 self-check: E9's needs and E10's statistical quantities at p = 144, W2 = 2^104, kappa = 80")
    e9 = open(os.path.join(HERE, "results-e9.txt"), encoding="utf-8").read().splitlines()
    ref = {}
    for ln in e9:
        m = re.match(r"^(.{44}) (.+?)\s+(-?\d+\.\d+)\s+(\d+)\s+(\d+)", ln)
        if m:
            ref[m.group(1).strip()] = (float(m.group(3)), int(m.group(5)))
    R, _ = lines(144, 104, 80, "T", 5)
    hit = 0
    for nm, _, v, t in R:
        if nm in ref:
            hit += 1
            ok = abs(ref[nm][0] - v) < 0.006 and ref[nm][1] == needs(v, t, 80)
            check("E9 row " + nm, ok, "%.2f/%d against %.2f/%d" % (v, needs(v, t, 80), ref[nm][0], ref[nm][1]))
    check("E9 rows matched (31 rows and the S11 split)", hit == len(ref) == 32, "%d of %d" % (hit, len(ref)))
    s11_80 = needs(nt_bits(5), True, 80)
    check("S11 split at kappa 80 needs 370 (paper/05 5.2, A9)", s11_80 == 370, str(s11_80))
    L.append("  E9: %d of %d rows reproduce (bound to 0.006 bit, needs exactly), the S11 split among them: "
             "2^%.2f, needs %d of 383" % (hit, len(ref), nt_bits(5), s11_80))
    th, rm1, rr, rs, _ = rho_parts(104, 72)
    dm, eta2 = dmask(144, 104)
    t0 = terms(144, 104, 80, 3776, 1.0)
    dfp0 = 2 * A5 * (24 * dm + 12 * dmask_s(3776))
    e10 = open(os.path.join(HERE, "results-e10.txt"), encoding="utf-8").read()

    def e10v(label):
        return float(re.search(re.escape(label) + r".*?\(2\^(-?[\d.]+)\)", e10).group(1))

    for label, mine in (("theta = (beta_max + d_max) / W2", th), ("rho - 1 at the caps", rm1),
                        ("eta_2 = 2^(33-p)", eta2), ("delta_mask = 2 n", dm), ("flooding, S2 and S12", dflood(80)),
                        ("fixed-point term", dfp0)):
        check("E10 " + label, abs(lg(mine) - e10v(label)) < 0.006, "2^%.3f against 2^%.2f" % (lg(mine), e10v(label)))
    check("delta_mask^s(3776) within E10's rounded 2^-105", dmask_s(3776) <= 2.0 ** -105, "2^%.2f" % lg(dmask_s(3776)))
    L.append("  E10: theta 2^%.2f, rho - 1 2^%.2f (ring 2^%.2f, scalar 2^%.2f), eta_2 2^%.2f, delta_mask 2^%.2f, "
             "delta_mask^s 2^%.2f (E10 rounds it to 2^-105), delta_fp 2^%.2f, delta_flood 2^%.2f"
             % (lg(th), lg(rm1), lg(rr), lg(rs), lg(eta2), lg(dm), lg(dmask_s(3776)), lg(dfp0), lg(dflood(80))))
    del t0

    # P2: counts and N_open of LAMB-E per layout
    lamb, s8x = port_counts()
    L.append("")
    L.append("== P2 LAMB-E per key: the port's LAMB counts (E10's occurrence model) + S8x on each of the %.4f attempts "
             "that reach S8 (T4) + the layout" % A5)
    L.append("  LAMB (port): mult %d, trunc %d, cmp %d, AND-equiv %d, masked openings %d"
             % (lamb["mult"], lamb["trunc"], lamb["cmp"], lamb["ands"], lamb["nopen"]))
    L.append("  S8x per run (port, T4): mult %d, trunc %d, cmp %d, masked openings %d"
             % (s8x["mult"], s8x["trunc"], s8x["cmp"], s8x["nopen"]))
    check("LAMB-E N_open, layout T, equals review 08 D6's 2^17.647", abs(lg(lambe_counts(187, "T", 5, None)["nopen"])
                                                                        - 17.647) < 0.0015)
    for lay, s11 in (("T", 5), ("S2", 5), ("S3", 5), ("S2", 4), ("S3", 4)):
        k_ = lines(187, 104, 146, lay, s11)[1]
        c = lambe_counts(187, lay, s11, k_)
        L.append("  layout %-2s s11=%d (p = 187%s): mult %7.0f  trunc %7.0f  cmp %6.0f  masked openings %7.0f (2^%.3f)  "
                 "AND-equiv %.3g" % (lay, s11, "" if k_ is None else ", k = %d" % k_, c["mult"], c["trunc"], c["cmp"],
                                     c["nopen"], lg(c["nopen"]), c["ands"]))

    # P3: best set per configuration
    L.append("")
    L.append("== P3 smallest prime per configuration (p <= %d, Lemma R); charge 2 M delta (part 07) and, for comparison, "
             "M delta (Proposition 1C)" % P_MAX)
    L.append("  %-6s %-6s %-5s | %-50s | %s" % ("W2", "layout", "s11", "2 M delta: p, kappa, prime, budget, binding line",
                                               "M delta: p, kappa, prime"))
    results = {}
    for w2 in (104, 88, 72, 64):
        for lay in ("T", "S2", "S3"):
            for s11 in (5, 4):
                if lay == "T" and s11 == 4:
                    continue
                b2 = best_set(w2, lay, s11, 2)
                b1 = best_set(w2, lay, s11, 1)
                results[(w2, lay, s11)] = b2
                L.append("  2^%-4d %-6s %-5d | p %d, kappa %d, prime %d, 2^%.2f, %-24s | p %d, kappa %d, prime %d"
                         % (w2, lay, s11, b2[1], b2[2], b2[3], lg(b2[9]), b2[5][:24], b1[1], b1[2], b1[3]))

    # P4: the recommended set: the smallest prime of the configuration, then the best (p, kappa) inside the MPC
    # stream's prime of that size (L even), which is the field that would be built
    mini = results[(104, "S2", 5)]
    Lrec = engine_L(mini[3])
    H = 2 ** (Lrec // 2)
    Prec = H * H - 31 * H + 1
    proth = pow(7, (Prec - 1) // 2, Prec) == Prec - 1          # Proth's theorem: P - 1 = (H - 31) H, H - 31 < H
    smaller = all(pow(2, H * H - c_ * H, H * H - c_ * H + 1) != 1 for c_ in range(1, 31, 2))
    check("P = (2^%d - 31) 2^%d + 1 is prime (Proth, witness 7)" % (Lrec // 2, Lrec // 2), proth)
    check("every smaller odd c gives a composite (Fermat, base 2)", smaller)
    check("P has %d bits and 2n | P - 1" % Lrec, Prec.bit_length() == Lrec and (Prec - 1) % (2 * N) == 0)
    best = None
    for p_ in range(144, P_MAX + 1):
        k_ = lines(p_, 104, 80, "S2", 5)[1]
        c_ = lambe_counts(p_, "S2", 5, k_)
        for ka in range(80, 200):
            if prime_bits(p_, 104, ka, "S2", 5)[1] > Lrec - 1:
                break
            t_ = terms(p_, 104, ka, PS, c_["nopen"])
            if lg(t_["total"]) <= BUDGET and (best is None or t_["total"] < best[0]):
                best = (t_["total"], p_, ka)
    p, kappa = best[1], best[2]
    pb, need, name, k = prime_bits(p, 104, kappa, "S2", 5)
    c = lambe_counts(p, "S2", 5, k)
    t = terms(p, 104, kappa, PS, c["nopen"])
    tot = t["total"]
    L.append("")
    L.append("== P4 smallest prime at W2 = 2^104, layout S2: %d bits (p %d, kappa %d, total 2^%.2f). The MPC stream's prime "
             "family P = H^2 - c H + 1, H = 2^(L/2), has L even: L = %d, P = (2^%d - 31) 2^%d + 1 (Proth, witness 7), "
             "%d usable bits" % (mini[3], mini[1], mini[2], lg(mini[9]), Lrec, Lrec // 2, Lrec // 2, Lrec - 1))
    L.append("== P4 recommended set: LAMB-E, W2 = 2^104, layout S2 (Newton residual in two limbs), S11 split after level 5, "
             "the (p, kappa) with the largest margin inside L = %d" % Lrec)
    L.append("  p %d, T_N %d, k %d, kappa %d, W1 2^%d, W2 2^104, beta_max %d, X_max 2^%d, t_1 %d, mask caps 16 + 8 ring, "
             "6 + 6 scalar, p_s %d, T_s 12, grid 2^-192, flooding m_j < 2^(41 + kappa)/q (%d bits), m'_j < 2^(54 + kappa)/q "
             "(%d bits)" % (p, TN, k, kappa, W1, BETA, XB, T1, PS, math.ceil(41 + kappa - q), math.ceil(54 + kappa - q)))
    L.append("  field: largest need %d usable bits (%s), inside the %d usable bits of P" % (need, name, Lrec - 1))
    R, _ = lines(p, 104, kappa, "S2", 5)
    for nm, st, v, tr in sorted(R, key=lambda r: -needs(r[2], r[3], kappa))[:8]:
        L.append("    %-52s %-12s 2^%7.2f  needs %d%s" % (nm, st, v, needs(v, tr, kappa), "" if tr else " (no trunc.)"))
    th, rm1, rr, rs, lr2 = rho_parts(104, 72)
    dm, eta2 = dmask(p, 104)
    L.append("  terms per enrolment: ring masks 2^%.2f, scalar masks 2^%.2f, flooding 2^%.2f, delta_ABB 2^%.2f; "
             "total 2^%.2f (budget 2^-121, margin %.2f bit)" % (lg(t["ring"]), lg(t["scalar"]), lg(t["flood"]),
                                                                 lg(t["abb"]), lg(tot), BUDGET - lg(tot)))
    L.append("  per session: eta_2 2^%.2f, delta_mask 2^%.2f, delta_mask^s 2^%.2f, delta_fp 2^%.2f, delta_flood 2^%.2f, "
             "N_open %.0f (2^%.3f), delta_ABB 2^%.2f" % (lg(eta2), lg(dm), lg(dmask_s(PS)), lg(2 * A5 * (24 * dm + 12 * dmask_s(PS))),
                                                     lg(dflood(kappa)), c["nopen"], lg(c["nopen"]), lg(c["nopen"] * 2.0 ** -kappa)))
    L.append("  multiplicative (Proposition 1C): rho - 1 2^%.2f, rho^%d - 1 2^%.2f, cost %d log2 rho = %.2g bit"
             % (lg(rm1), M, lg(math.expm1(M * lr2)), M, M * lr2 / math.log(2)))
    t1c = terms(p, 104, kappa, PS, c["nopen"], 1)
    L.append("  with Proposition 1C's M delta instead of 2 M delta: total 2^%.2f" % lg(t1c["total"]))
    room = (2.0 ** BUDGET - t["ring"] - t["scalar"] - t["flood"]) / (M * 2.0 ** -kappa)
    L.append("  the total is an estimate through N_open: the budget holds for N_open <= %.0f, %.2f times the estimate"
             % (room, room / c["nopen"]))
    check("recommended set meets the budget", lg(tot) <= BUDGET)
    check("recommended set inside Lemma R and Lemma R_s", 64 <= p <= P_MAX and PS <= PS_MAX)
    check("S11 limb counts unchanged at p_s %d" % PS, limbs(7189 + PS - 1) == limbs(7189 + 3776 - 1)
          and limbs(PS + 2) == limbs(3778) and (7189 + PS) % LIMB == 0)
    check("T_N = 27 suffices (p <= 190)", p <= 190)
    fm, how = field_mul_ands(Lrec)
    L.append("  cost per key: mult %.0f, trunc %.0f, cmp %.0f, masked openings %.0f, AND-equivalents (E10 model) %.3g; "
             "field multiplications on mpc-security's Boolean engine %.3g AND gates (%d per multiplication at L = %d, %s); "
             "MASCOT %.0f GB" % (c["mult"], c["trunc"], c["cmp"], c["nopen"], c["ands"], c["mult"] * fm, fm, Lrec,
                                 how, c["mult"] * mascot_bits(Lrec) / 8e9))

    # P5: W2 = 2^104 against W2 = 2^72 and 2^88, and today's layout; MPC cost
    L.append("")
    L.append("== P5 the alternatives, with the MPC cost per key (field multiplications x AND gates per multiplication; "
             "MASCOT communication)")
    L.append("  %-22s %-6s %-6s %-6s %-5s %-30s %-10s %-9s %-12s %-12s %-8s %s"
             % ("configuration", "p", "kappa", "prime", "L", "binding line", "mult/key", "N_open", "AND/mult",
                "AND/key", "MASCOT", "rho - 1 per session (total variation)"))
    base_cost = None
    for label, key in (("W2 2^104, S2, s11=5", (104, "S2", 5)), ("W2 2^104, T (today)", (104, "T", 5)),
                       ("W2 2^88, S2, s11=5", (88, "S2", 5)), ("W2 2^72, S2, s11=5", (72, "S2", 5)),
                       ("W2 2^72, S2, s11=4", (72, "S2", 4)), ("W2 2^72, S3, s11=4", (72, "S3", 4))):
        b = results[key]
        _, p_, ka_, pb_, need_, name_, k_, t_, c_, tot_ = b
        Lb = engine_L(pb_)
        fm_, how_ = field_mul_ands(Lb)
        cost = c_["mult"] * fm_
        base_cost = base_cost or cost
        L.append("  %-22s %-6d %-6d %-6d %-5d %-30s %-10.0f 2^%-7.2f %-12s %-12.3g %-8s 2^%.1f   (%+.1f%% AND)"
                 % (label, p_, ka_, pb_, Lb, name_[:30], c_["mult"], lg(c_["nopen"]),
                    "%.0f%s" % (fm_, "" if how_ == "measured" else "*"), cost,
                    "%.0f GB" % (c_["mult"] * mascot_bits(Lb) / 8e9), lg(rho_parts(key[0], 72)[1]),
                    100 * (cost / base_cost - 1)))
    L.append("  (* interpolated through mpc-security's three measured points: an estimate)")
    r72 = results[(72, "S3", 4)]
    check("W2 2^72 reaches the E Y line only with S3 and s11=4", r72[5] == "E Y" and r72[3] < results[(72, "S2", 4)][3]
          < results[(72, "S2", 5)][3])

    # P6: the total-variation reading (no density form across sessions), for comparison
    L.append("")
    L.append("== P6 total-variation reading (Theorems 13 and 15 per session, no Proposition 1C): M((rho - 1) + delta) + "
             "M delta_ABB, scalar kernel box theta_s = 2^-160")
    for w2 in (104, 150, 171, 172):
        rr_ = rho_parts(w2, 160)
        L.append("  W2 2^%d: M (rho - 1) = 2^%.2f (ring 2^%.2f, scalar 2^%.2f)" % (w2, lg(M * rr_[1]), lg(M * rr_[2]),
                                                                                  lg(M * rr_[3])))
    for lay in ("S2", "T"):
        for w2 in (170, 171):
            for fac, chg in ((1, "M delta"), (2, "2 M delta")):
                inside = best_set(w2, lay, 5, fac, ths=160, p_hi=P_MAX, tv=True)
                outside = best_set(w2, lay, 5, fac, ths=160, p_hi=260, tv=True)
                L.append("  W2 2^%d, layout %-2s, charge %-9s: inside Lemma R (p <= %d): %s; past it: p %d, kappa %d, "
                         "prime %d (%s)" % (w2, lay, chg, P_MAX, "none" if inside is None else "p %d" % inside[1],
                                            outside[1], outside[2], outside[3], outside[5]))
                check("TV reading: nothing inside Lemma R's range, W2 2^%d, %s, %s" % (w2, lay, chg), inside is None)

    # P7: comparison with annulus part 07 and review 08 (their figures, typed in from their text)
    L.append("")
    L.append("== P7 comparison with annulus part 07 section 5 (3e700ae) and annulus review 08 (23e474b)")
    t_best = best_set(104, "T", 5)
    s_ey = None
    for p_ in range(144, P_MAX + 1):          # the E Y line alone, as part 07 and review 08 count the split layout
        for ka in range(80, 200):
            c_ = lambe_counts(p_, "T", 5, None)
            if lg(terms(p_, 104, ka, PS, c_["nopen"])["total"]) <= BUDGET:
                R_, _ = lines(p_, 104, ka, "T", 5)
                ey = [needs(v, t, ka) for nm, _, v, t in R_ if nm == "E Y"][0]
                if s_ey is None or ey + 1 < s_ey[0]:
                    s_ey = (ey + 1, p_, ka)
                break
    L.append("  today's layout, W2 2^104, best split, LAMB-E count: this script p %d, kappa %d, prime %d; part 07 and "
             "review 08: 517" % (t_best[1], t_best[2], t_best[3]))
    L.append("  E Y line alone with T's count (as part 07 counts the split): prime %d (p %d, kappa %d); part 07 and review "
             "08: 455" % s_ey)
    L.append("  S2 with its own lines and openings counted: prime %d (p %d, kappa %d)" % (mini[3], mini[1], mini[2]))
    L.append("  W2 2^72, split layout: review 08 O1 gives 423 (E Y); with the S11 split line counted, S2 gives %d and "
             "needs s11=4 for %d; S3 with s11=4 gives %d" % (results[(72, "S2", 5)][3], results[(72, "S2", 4)][3],
                                                             results[(72, "S3", 4)][3]))
    check("today's layout reproduces 517", t_best[3] == 517)
    check("the E Y line alone reproduces 455", s_ey[0] == 455)

    # P8: mpc-security's remark (conditional on its rows 6-8): on its Boolean engine the derived commands open nothing,
    # so delta_ABB and the kappa headroom of the field lines do not arise. Recorded, not relied on.
    L.append("")
    L.append("== P8 conditional (mpc-security rows 6-8, not relied on): no kappa headroom in the field lines")
    for lay in ("T", "S2"):
        R_, _ = lines(p, 104, kappa, lay, 5)
        nk = max((needs(v, False, 0), nm) for nm, _, v, t in R_)
        c_ = lambe_counts(p, lay, 5, lines(p, 104, kappa, lay, 5)[1])
        fm_, how_ = field_mul_ands(384)
        L.append("  layout %-2s at p = %d: largest need without kappa %d (%s): %s today's 383 usable bits; field "
                 "multiplications %.0f x %d (L = 384, %s) = %.3g AND gates per key"
                 % (lay, p, nk[0], nk[1], "inside" if nk[0] <= 383 else "outside", c_["mult"], fm_, how_,
                    c_["mult"] * fm_))
    L.append("  the flooding of S2 and S12 still needs kappa (it opens values): delta_flood(%d) = 2^%.2f per session"
             % (kappa, lg(dflood(kappa))))

    L.append("")
    bad = [c_ for c_ in CHECKS if not c_[1]]
    for nm, ok, det in CHECKS:
        if not ok:
            L.append("  [FAIL] %s %s" % (nm, det))
    L.append("checks: %d, failed %d" % (len(CHECKS), len(bad)))
    L.append("=== params121: %s ===" % ("ALL CHECKS PASS" if not bad else "%d CHECKS FAILED" % len(bad)))
    open(out_path, "w", encoding="utf-8").write("\n".join(L) + "\n")
    print(L[-1])
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
