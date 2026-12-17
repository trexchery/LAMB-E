"""E10: operation counts and statistical quantities of LAMB (formerly FAMB) key generation, and an order-of-magnitude count of the
reference solver evaluated inside generic secure computation (the only known route to the reference program's
law, obstruction N6 of paper/02-obstructions.md).

Counts, not benchmarks; no randomness. Every count is a formula over the public parameters of
paper/03-construction.md and the stage probabilities measured in E1 (results-e1.txt), E7 and E8. The reference
solver is counted from the size tables and loop bounds of ntru.rs at commit 0629bb118ebf (MOD_SMALL_BL,
MOD_LARGE_BL, WORD_WIN, REDUCE_BITS[logn = 9] = 9 bits per round, NTT subtraction at depths 2 to 5, schoolbook
below), read as a specification of work, not run. Unit costs of Boolean operations are stated below and are
the dominant uncertainty of that count.
"""
from __future__ import annotations

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
N = 512
LOGN = 9
KAPPA = 80
P = 144
TN = 27

# ---------------------------------------------------------------- stage probabilities (E1, E7, E8)
P_INV = 0.9578
P_NORM = 0.5064
P_ORTHO = 0.1854
P_RES = 0.99611
P_RANGE = 0.99777
P_CERT = 0.98295            # 1 / zeta(6): scalar certificate passes on coprime norms (E8: 0.9823)
CAND_PER_KEY = 1 / (P_INV * P_NORM * P_ORTHO * P_RES * P_RANGE * P_CERT)
REACH_S4 = CAND_PER_KEY * P_INV * P_NORM
REACH_S5 = CAND_PER_KEY * P_INV * P_NORM * P_ORTHO
REACH_S11 = REACH_S5 * P_RANGE           # S8 TIESAFE passes with probability 1 - 2^-70
KEEP = (1 - 4151 / 2 ** 26) ** N
MASKS_PER_S5 = 2.5 / KEEP                # kept masks until a pair with coprime norms: 2 + 1/4 + 1/8 + ... (parity)
SCALAR_MASKS = 6 / (31 / 32)


def limbs(bits):
    return math.ceil((bits + 1) / 128)


# ---------------------------------------------------------------- FAMB
class Tally:
    def __init__(self):
        self.mul = 0.0          # secret-by-secret multiplications in F_P (P of 384 bits): one triple each
        self.trunc = 0.0        # exact or threshold truncations, incl. 128-bit limb normalisations
        self.trunc_bits = 0.0   # sum over truncations of the number of bits removed (edaBits: about that many ANDs)
        self.cmp = 0.0          # comparisons
        self.cmp_bits = 0.0
        self.bitops = 0.0       # other Boolean work (bit decomposition, prefix-OR): ANDs
        self.bool = 0.0         # Boolean work on shared random bits, nothing opened (sampling in S1): ANDs
        self.opened = 0.0       # values opened by the protocol itself (not inside derived commands)

    def add(self, other, times=1.0):
        for k in vars(self):
            setattr(self, k, getattr(self, k) + times * getattr(other, k))

    def ands(self):
        return self.trunc_bits + self.cmp_bits + self.bitops + self.bool

    def masked(self):
        """masked openings inside derived commands: one per truncation, comparison and bit decomposition word"""
        return self.trunc + self.cmp + self.bitops / 128


def stage(mul=0, trunc=0, trunc_bits=0, cmp=0, cmp_bits=0, bitops=0, opened=0, bool_ands=0):
    t = Tally()
    t.bool = bool_ands
    t.mul, t.trunc, t.trunc_bits, t.cmp, t.cmp_bits, t.bitops, t.opened = (
        mul, trunc, trunc * trunc_bits, cmp, cmp * cmp_bits, bitops, opened)
    return t


RM = N
S1 = stage(bool_ands=N * 17 * 15, mul=2)                           # one polynomial: 17 comparisons of random bits
S2 = stage(mul=N, opened=N)
S3 = stage(mul=2 * N, cmp=1, cmp_bits=19)


def trace_tower():
    """exact ORTHO by trace descent (Lemma T): levels 1..3 in single field elements (a level-3 value of 160.3 bits
    can still be split into limbs: 161 + 1 + kappa <= 383; level 4 could not), levels 4..9 in 128-bit limbs"""
    bound = lambda j: 2 ** j * (math.log2(N * 16822) - j)
    mul = norm = 0
    j = 0
    while bound(j + 1) + 2 + KAPPA <= 383:
        mul += 2 * (N >> j)                  # four products of half degree: B_e^2, B_o^2, A_e B_e, A_o B_o
        j += 1
    single = j
    norm += 2 * (N >> j) * (limbs(bound(j)) - 1)
    while j < LOGN:
        m = N >> j
        Lj = limbs(bound(j))
        mul += 4 * (m // 2) * (2 * Lj - 1)
        norm += 2 * (m // 2) * (2 * Lj - 1)
        j += 1
    final_bits = bound(LOGN) + math.log2(72107278641426) + 1
    norm += limbs(final_bits)
    return single, mul, norm, final_bits


TT_SINGLE, TT_MUL, TT_NORM, TT_FINAL = trace_tower()
S4a = stage(mul=2 * RM + TT_MUL, trunc=TT_NORM, trunc_bits=128, cmp=1, cmp_bits=128)    # D, tower, ORTHO bit
S4b = stage(mul=TN * 2 * RM, trunc=TN * N, trunc_bits=P)                                # reciprocal, ORTHO = 1 only
S5 = stage(mul=12 * RM, trunc=4 * N, trunc_bits=P, cmp=2 * N, cmp_bits=27)        # one mask draw: two rounding
#                                             passes, each truncating 2 n coordinates (review R3, finding R3-3)
S8 = Tally()
S8.add(stage(mul=18 * RM))
S8.add(stage(trunc=N, trunc_bits=64))
S8.add(stage(trunc=N, trunc_bits=P - 64))
S8.add(stage(trunc=2 * N, trunc_bits=P))
S8.add(stage(cmp=2 * N, cmp_bits=171))
S9 = stage(cmp=4 * N, cmp_bits=13)
S12 = stage(mul=N, opened=N)


def tower_limb_levels():
    """norm tower N(f): levels 1..5 in single field elements, 6..9 in 128-bit limbs (bivariate transform)"""
    mul = sum(N >> j for j in range(5))                     # level j -> j+1 costs deg_j multiplications
    norm = 0
    bits = lambda j: 2 ** (j - 1) * (math.log2(N * 16822) - j)   # worst-case coefficient bits at level j (AM-GM)
    norm += (N >> 5) * (limbs(bits(5)) - 1)                 # split level-5 coefficients into limbs
    for j in range(5, 9):
        m = N >> j
        L = limbs(bits(j))
        mul += 2 * (m // 2) * (2 * L - 1)
        norm += (m // 2) * (2 * L - 1)
    return mul, norm


def s11():
    t = Tally()
    tm, tn = tower_limb_levels()
    t.add(stage(mul=2 * tm, trunc=2 * tn, trunc_bits=128))
    La, Ld, Le = limbs(3594), limbs(7189), limbs(3778)
    t.add(stage(mul=2 * (2 * La - 1), trunc=2 * La - 1, trunc_bits=128))             # a^2 + b^2
    t.add(stage(bitops=3 * 7189))                                                      # Norm: bit dec., prefix-OR
    t.add(stage(mul=2 * Ld - 1, trunc=2 * Ld - 1, trunc_bits=128))                     # D' = D_s 2^s
    Lr = limbs(7189 + 3776 - 1)
    step = (Ld + Le - 1) + (Lr + Le - 1)
    t.add(stage(mul=12 * step, trunc=12 * (step + 1), trunc_bits=128))                 # reciprocal
    Lw1, Lw2 = limbs(3601), limbs(7263)
    Lsw1 = limbs(3600 + 7188)                                                          # 2^s w1
    Lsy = limbs(10857)                                                                 # 2^s Y
    mask = ((Ld + Lw1 - 1) + (Ld + Lw2 - 1)                                            # 2^s w1, 2^s w2_full
            + 2 * (La + Lsw1 - 1) + 2 * (La + limbs(7263) - 1)                         # a, b times them
            + 2 * (Le + Lsy - 1)                                                       # E_s (2^s Y)
            + 2 * (La + limbs(3669) - 1))                                              # gamma = a r + b lam
    t.add(stage(mul=SCALAR_MASKS * mask, trunc=SCALAR_MASKS * (mask + 6), trunc_bits=128,
                cmp=SCALAR_MASKS * 2, cmp_bits=3601, opened=6 + SCALAR_MASKS))
    return t, tm, mask, step


S11, TOWER_MUL, SCALAR_MASK_MUL, RECIP_STEP_MUL = s11()


def famb_per_key():
    rows = []
    t1 = Tally()
    t1.add(S1, CAND_PER_KEY * (1 + P_INV))
    t1.add(S2, CAND_PER_KEY)
    t1.add(S3, CAND_PER_KEY * P_INV)
    rows.append(("S1 to S3 (%.1f candidates)" % CAND_PER_KEY, t1))
    t4 = Tally()
    t4.add(S4a, REACH_S4)
    rows.append(("S4 exact ORTHO (%.2f candidates)" % REACH_S4, t4))
    t4b = Tally()
    t4b.add(S4b, REACH_S5)
    rows.append(("S4 reciprocal after ORTHO = 1 (%.3f times)" % REACH_S5, t4b))
    t5 = Tally()
    t5.add(S5, REACH_S5 * MASKS_PER_S5)
    t5.add(S8, REACH_S5)
    t5.add(S9, REACH_S5)
    t5.add(S12, 1.0)                         # once per key, after the certificate (R3-18)
    rows.append(("S5 to S9, S12 (%.3f times; %.2f mask draws each)" % (REACH_S5, MASKS_PER_S5), t5))
    t11 = Tally()
    t11.add(S11, REACH_S11)
    rows.append(("S11 (%.3f times; %.2f scalar masks each)" % (REACH_S11, SCALAR_MASKS), t11))
    tot = Tally()
    for _, t in rows:
        tot.add(t)
    rows.append(("total per key", tot))
    return rows


# ---------------------------------------------------------------- reference solver in a Boolean circuit
AND_WORDMUL = 31 * 31         # 31 x 31 bit product, schoolbook
AND_MODMUL = 3 * AND_WORDMUL  # Montgomery multiplication modulo a 31-bit prime
AND_FXMUL = 64 * 64           # 32.32 fixed-point product
AND_WORDADD = 31
SMALL = [1, 1, 2, 3, 4, 8, 14, 27, 53, 104, 207]
LARGE = [1, 2, 3, 6, 11, 21, 40, 78, 155, 308]
WORD_WIN = [1, 1, 2, 2, 2, 3, 3, 4, 5, 7]
REDUCE_BITS = 9


def solver_count():
    rows = []
    # norms of (f, g) down to depth 9, in RNS with NTT: per depth, per polynomial, SMALL[d+1] primes
    norms = 0
    for d in range(LOGN):
        m = N >> d
        lg = int(math.log2(m))
        norms += 2 * SMALL[d + 1] * (m // 2 * lg + m // 2) * AND_MODMUL       # NTT and pointwise products
        norms += 2 * SMALL[d + 1] * SMALL[d] * m * AND_WORDMUL                  # reduction of inputs modulo primes
    rows.append(("norms of f, g at every depth (RNS, NTT)", norms))
    # deepest: extended binary GCD on 31 * SMALL[9] = 3224-bit integers, 31-bit chunks (Bezout coefficients too)
    bits = 31 * SMALL[LOGN]
    outer = math.ceil(2 * bits / 31)
    xgcd = outer * (8 * SMALL[LOGN] * AND_WORDMUL + 31 * 400)
    rows.append(("deepest: extended GCD of two %d-bit resultants (%d outer steps)" % (bits, outer), xgcd))
    lifts = reds = 0
    detail = []
    for d in range(LOGN - 1, 0, -1):
        m = N >> d
        lg = int(math.log2(m))
        slen, llen, tlen = SMALL[d], LARGE[d], SMALL[d + 1]
        # lift F = F'(x^2) g(-x): RNS over llen primes, three transforms and a pointwise product per prime
        lift = llen * (1.5 * m * lg + m) * AND_MODMUL + llen * (tlen + slen) * m * AND_WORDMUL \
            + llen * llen * m * AND_WORDMUL
        lifts += lift
        rlen = WORD_WIN[d]
        scale_fg = 31 * (slen - rlen)
        rounds = math.ceil((31 * llen - scale_fg) / REDUCE_BITS) + 1
        fft = (2 * m * max(1, lg - 1) + 2 * m) * AND_FXMUL
        if d >= 2 and (LOGN - d) >= 4:
            sub = (slen + 1) * (m * lg + m) * AND_MODMUL + (slen + 1) ** 2 * m * AND_WORDMUL
        elif d == 1:
            sub = 2 * (m * lg + m) * AND_MODMUL + 4 * m * AND_WORDMUL
        else:
            sub = m * m * slen * AND_WORDMUL
        sub += llen * m * AND_WORDADD
        red = rounds * (fft + sub)
        reds += red
        detail.append((d, m, slen, llen, rounds, red))
    rows.append(("lifts F'(x^2) g(-x) at depths 8 to 1", lifts))
    rows.append(("reductions at depths 8 to 1", reds))
    m = N
    depth0 = 8 * (m * LOGN + m) * AND_FXMUL + 4 * (1.5 * m * LOGN + m) * AND_MODMUL
    rows.append(("depth 0: lift, recomputation of G, floating Babai", depth0))
    run = norms + xgcd + lifts + reds + depth0
    rows.append(("one solver run", run))
    ortho_fx = 6 * (m * (LOGN - 1)) * AND_FXMUL + 4 * m * AND_FXMUL                  # bit-exact ORTHO_fx
    sampling = 2 * N * 17 * 15
    runs = 1.27                                                                        # E7: 127 solver runs / 100 keys
    cands = 100 * 0 + 6.8                                                              # candidates reaching ORTHO_fx
    per_key = runs * run + cands * ortho_fx + 12.4 * sampling
    rows.append(("per key: %.2f runs, %.1f bit-exact ORTHO_fx, sampling" % (runs, cands), per_key))
    return rows, detail, per_key


# ---------------------------------------------------------------- statistical quantities (Theorems 2, 7, 8)
def stats():
    out = []
    beta, dmax, W1, W2 = 4151, N * 16822, 2.0 ** 26, 2.0 ** 104
    theta = (beta + dmax) / W2
    pi = (1 - beta / W1) ** N
    krej = pi / (1 - pi)
    theta_s = 2.0 ** -72
    krej_s = 31.0
    Ak, Ar, Aks, Ars = 16, 8, 6, 6
    lr0 = (N * Ak * (math.log1p(theta) - math.log1p(-theta)) + Ar * math.log1p(2 * krej * N * theta)
           + Aks * (math.log1p(theta_s) - math.log1p(-theta_s)) + Ars * math.log1p(2 * krej_s * theta_s))
    rho_m1 = math.expm1(2 * lr0)
    eta2 = 2.0 ** (33 - P) * N * (1 + 2.0 ** (40 - P) * W2)
    dmask = 2 * N * (eta2 + 2.0 ** -P)
    dmask_s = 2 * (2.0 ** -106 + 2.0 ** -192)
    # flooding: |rho_j s_j| < q * 17 n q = 2^40.26 against q m_j < 2^(41 + kappa) (S2); |t_j y_j^-1| < 2^53.85
    # against q m'_j < 2^(54 + kappa) (S12); bounds from the proposal alone (|f_i|, |g_i| <= 17), 512 slots each
    s_abs = 17 * N * 12289.0
    flood = N * (12289.0 * s_abs / 2.0 ** (41 + KAPPA)) + N * (12289.0 ** 2 * s_abs / 2.0 ** (54 + KAPPA))
    # fixed point (review R3, finding R3-1): the accepted attempt is a fixed-point attempt conditioned on
    # success, so the per-attempt distance is paid 2 * (attempts reaching S5 per key) times
    fixed = 2 * REACH_S5 * ((Ak + Ar) * dmask + (Aks + Ars) * dmask_s)
    delta = fixed + flood
    out.append(("theta = (beta_max + d_max) / W2", theta))
    out.append(("keep probability pi = (1 - beta_max / W1)^n", pi))
    out.append(("kappa_rej = pi / (1 - pi)", krej))
    out.append(("theta_s (bound)", theta_s))
    out.append(("rho - 1 at the caps (16 + 8 ring, 6 + 6 scalar masks)", rho_m1))
    out.append(("eta_2 = 2^(33-p) n (1 + 2^(40-p) W2)", eta2))
    out.append(("delta_mask = 2 n (eta_2 + 2^-p)", dmask))
    out.append(("delta_mask^s", dmask_s))
    out.append(("flooding, S2 and S12 (512 openings each)", flood))
    out.append(("fixed-point term 2 * %.3f * (24 delta_mask + 12 delta_mask^s)" % REACH_S5, fixed))
    out.append(("delta of Theorem 8", delta))
    return out, theta


def level_set(p, w2log, kappa, ths_log, masked):
    """statistical level of a parameter set (p, W2 = 2^w2log, kappa, theta_s = 2^-ths_log) and the field it needs"""
    beta, dmax, W1, W2 = 4151, N * 16822, 2.0 ** 26, 2.0 ** w2log
    theta = (beta + dmax) / W2
    pi = (1 - beta / W1) ** N
    krej = pi / (1 - pi)
    theta_s = 2.0 ** -ths_log
    lr0 = (N * 16 * (math.log1p(theta) - math.log1p(-theta)) + 8 * math.log1p(2 * krej * N * theta)
           + 6 * (math.log1p(theta_s) - math.log1p(-theta_s)) + 6 * math.log1p(2 * 31.0 * theta_s))
    rho_m1 = math.expm1(2 * lr0)
    eta2 = 2.0 ** (33 - p) * N * (1 + 2.0 ** (40 - p) * W2)
    dmask = 2 * N * (eta2 + 2.0 ** -p)
    s_abs = 17 * N * 12289.0
    flood = N * (12289.0 * s_abs / 2.0 ** (41 + kappa)) + N * (12289.0 ** 2 * s_abs / 2.0 ** (54 + kappa))
    fixed = 2 * REACH_S5 * 24 * dmask
    dabb = masked * 2.0 ** -kappa
    total = rho_m1 + fixed + flood + dabb
    newton = 2 * p - 4.13 + 1 + kappa                       # Lemma R: truncated product below 2^(2p - 4.13)
    ey = (p - math.log2(35.1)) + 9 + (w2log + 12.02) + 1 + kappa   # |E|_s n |Y|_inf: 138.87 + 9 + 116.02 at the base set
    return theta, rho_m1, dmask, flood, fixed, dabb, total, newton, ey


def main():
    out_path = os.path.join(HERE, sys.argv[1] if len(sys.argv) > 1 else "results-e10.txt")
    L = []
    L.append("# E10: command: python e10_costs.py   (counts from formulas; no randomness)")
    L.append("# stage probabilities: INV %.4f NORM %.4f ORTHO %.4f RES %.5f RANGE %.5f certificate %.5f"
             % (P_INV, P_NORM, P_ORTHO, P_RES, P_RANGE, P_CERT))
    L.append("candidates per key %.2f; reaching S4 %.2f; reaching S5 %.3f; mask draws per S5 %.2f; scalar masks %.2f"
             % (CAND_PER_KEY, REACH_S4, REACH_S5, MASKS_PER_S5, SCALAR_MASKS))
    L.append("")
    L.append("== LAMB, per occurrence of a stage")
    for name, t in (("S1 one polynomial", S1), ("S2", S2), ("S3", S3), ("S4 exact ORTHO", S4a), ("S4 reciprocal", S4b), ("S5 one mask draw", S5),
                    ("S8", S8), ("S9", S9), ("S11", S11), ("S12", S12)):
        L.append("  %-22s mult %9.0f  trunc %8.0f  cmp %7.0f  AND-equiv %11.0f" % (name, t.mul, t.trunc, t.cmp, t.ands()))
    L.append("  S4 trace tower: levels 1 to %d in single field elements; %d multiplications, %d limb normalisations, "
             "final difference of %.0f bits" % (TT_SINGLE, TT_MUL, TT_NORM, TT_FINAL))
    L.append("  S11 parts: norm tower %d mult per polynomial; reciprocal step %d mult; one scalar mask %d mult"
             % (TOWER_MUL, RECIP_STEP_MUL, SCALAR_MASK_MUL))
    L.append("== LAMB, expected per key")
    rows = famb_per_key()
    for name, t in rows:
        L.append("  %-52s mult %9.0f  trunc %8.0f  cmp %7.0f  AND-equiv %11.0f  masked openings %8.0f"
                 % (name, t.mul, t.trunc, t.cmp, t.ands(), t.masked()))
    tot = rows[-1][1]
    L.append("")
    L.append("== reference solver in a Boolean circuit (AND gates; word mult %d, modular mult %d, fixed-point mult %d)"
             % (AND_WORDMUL, AND_MODMUL, AND_FXMUL))
    srows, detail, per_key = solver_count()
    for d, m, slen, llen, rounds, red in detail:
        L.append("  depth %d: degree %3d, f %3d words, unreduced F %3d words, %3d reduction rounds: %.2e"
                 % (d, m, slen, llen, rounds, red))
    for name, v in srows:
        L.append("  %-62s %.2e" % (name, v))
    L.append("")
    L.append("== ratio (reference solver route) / (LAMB) = %.2e / (%.3e c + %.3e), c = AND gates per 384-bit triple"
             % (per_key, tot.mul, tot.ands()))
    for c in (10, 25, 100, 250, 1000, 2500, 5000):
        L.append("  c = %5d: LAMB %.2e AND-equivalents, ratio %.1f" % (c, tot.mul * c + tot.ands(),
                                                                     per_key / (tot.mul * c + tot.ands())))
    L.append("")
    L.append("== statistical quantities")
    st, _ = stats()
    for name, v in st:
        L.append("  %-58s %.6g  (2^%.2f)" % (name, v, math.log2(v)))
    L.append("  delta_ABB = (masked openings per key) * 2^-kappa: %.3g  (2^%.2f)"
             % (tot.masked() * 2.0 ** -KAPPA, math.log2(tot.masked() * 2.0 ** -KAPPA)))
    L.append("")
    L.append("== statistical level of a parameter set, and the field it needs (section 5.8)")
    for name, (pp, w2l, kap, thsl) in (("base set", (144, 104, 80, 72)), ("80-bit set", (155, 124, 97, 92))):
        th, rm1, dm, fl, fx, da, tt, nw, ey = level_set(pp, w2l, kap, thsl, tot.masked())
        L.append("  %-10s p = %d, W2 = 2^%d, kappa = %d, theta_s = 2^-%d: theta 2^%.2f, rho - 1 2^%.2f, delta_mask 2^%.2f, "
                 "flooding 2^%.2f, fixed point 2^%.2f, delta_ABB 2^%.2f, total 2^%.2f; needs bits: Newton product %.2f, "
                 "E Y %.2f" % (name, pp, w2l, kap, thsl, math.log2(th), math.log2(rm1), math.log2(dm), math.log2(fl),
                              math.log2(fx), math.log2(da), math.log2(tt), nw, ey))
    open(out_path, "w", encoding="utf-8").write("\n".join(L) + "\n")
    print("wrote", out_path)


if __name__ == "__main__":
    main()
