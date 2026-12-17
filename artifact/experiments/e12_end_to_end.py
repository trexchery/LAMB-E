"""E12: the whole protocol of paper/03-construction.md (revised), emulated in the clear, attempt by attempt.

Every value the black box would hold is computed exactly (Python integers); every value the protocol OPENS is
recorded; the parties' public decisions are taken only from opened values. Per seed b"falcon-dkg-e12-%d", the
candidate stream of the reference (fndsa_law.candidates) is consumed exactly as the protocol consumes it:

 S2  blinded evaluations y_j = rho_j s_j + q m_j, INV from y_j mod q        S3  NORM
 S4  exact ORTHO by trace descent (Lemma T), then the 27-step reciprocal on ORTHO = 1 only
 S5  masks with half-open boxes, two-pass rounding, public thresholds, caps 16 kept / 8 rejected
 S6  public Bezout on a kept pair with coprime norms, accepted only if ||x||_1 + ||y||_1 <= 2^48
 S7  linear combination; S8 Babai in three passes (the first on the numerator truncated by 64 bits) and one
     evaluation; TIESAFE bit with m_T = 2^-80; S9 RANGE
 S11 resultant certificate: secret shift, 12-step reciprocal, 2^s w2 = (2^s u mod 2^7263) - 2^7262, one threshold
     rounding, 6 kept openings, at most 6 rejected, gcd test
 S12 public key from t_j y_j^-1 + q m'_j

Checks against the mathematics, for every candidate: each opened predicate bit equals the exact predicate; on
acceptance the output (F, G) is the canonical completion (exact certificate with a 400-bit reciprocal) and h is
g / f mod q; every candidate with coprime norms (RES) that reaches the masks and is NOT output is counted when
it was removed by a public event (a mask cap, no admissible pair, or the certificate's false rejection). In the
cap and no-pair branches RANGE is not evaluated, so that count is an upper bound there (review R3-18; neither
branch occurred in results-e12.txt). Docstring corrected 2026-12-04; the code and the results are unchanged.
"""
from __future__ import annotations

import argparse
import math
import multiprocessing as mp
import os
import random
import sys
import time

import fndsa_law as L
import ring
from e11_exact_ortho import trace_tower, reciprocal, THR_NUM

HERE = os.path.dirname(os.path.abspath(__file__))
N, Q = L.N, L.Q
P = 144
KAPPA = 80
W1, W2 = 1 << 26, 1 << 104
BETA = L.BETA_MAX
CAP_KEPT, CAP_REJ = 16, 8
XB = 48
T1 = 64
MT_UNITS = 1 << (P - 80)          # m_T 2^p
KS, PS, TS = 7189, 3776, 12
PP = KS + PS
W1S, BETAS, K2, GRID = 1 << 3600, 1 << 3595, 7262, 192
A_KEPT, MAX_REJ = 6, 6
PBIG = 400


def roots():
    v = L._roots_mod_q()
    return [int(x) for x in v[:, 1]]          # omega_j


OMEGA = None


def eval_int(a, j_pows):
    return sum(c * w for c, w in zip(a, j_pows))


def s2_inv(f, rng, pows):
    """returns (opened y_j, rho_j) ; INV holds iff every y_j != 0 mod q"""
    ys, rhos = [], []
    for pw in pows:
        s = eval_int(f, pw)
        rho = rng.randrange(1, Q)
        m = rng.randrange((1 << (41 + KAPPA)) // Q)
        ys.append(rho * s + Q * m)
        rhos.append(rho)
    return ys, rhos


def s12_public_key(g, ys, rhos, rng, pows):
    out = []
    for pw, y, rho in zip(pows, ys, rhos):
        t = rho * eval_int(g, pw)
        m = rng.randrange((1 << (54 + KAPPA)) // Q)
        opened = t * pow(y % Q, -1, Q) + Q * m
        out.append(opened % Q)
    return out


def ring_mask(f, g, fs, gs, D, E, rng):
    w1 = [rng.randrange(-W1, W1) for _ in range(N)]
    w2 = [rng.randrange(-W2, W2) for _ in range(N)]
    res = []
    for Y in (ring.sub(ring.mul(fs, w1), ring.mul(g, w2)), ring.add(ring.mul(gs, w1), ring.mul(f, w2))):
        x1 = [c >> P for c in ring.mul(E, Y)]
        ER = ring.mul(E, ring.sub(Y, ring.mul(D, x1)))
        x2 = [(c + rng.randrange(1 << P)) >> P for c in ER]
        res.append([a + b for a, b in zip(x1, x2)])
    r, lam = res
    gamma = ring.add(ring.mul(f, r), ring.mul(g, lam))
    keep = all(-(W1 - BETA) <= c <= W1 - 1 - BETA for c in gamma)
    return r, lam, gamma, keep


def babai(f, g, F, G, E):
    fs, gs = ring.adj(f), ring.adj(g)
    for ps in range(3):
        num = ring.add(ring.mul(F, fs), ring.mul(G, gs))
        if ps == 0:
            c = ring.mul(E, [x >> T1 for x in num])
            k = [(x + (1 << (P - T1 - 1))) >> (P - T1) for x in c]
        else:
            k = [(x + (1 << (P - 1))) >> P for x in ring.mul(E, num)]
        F = ring.sub(F, ring.mul(k, f))
        G = ring.sub(G, ring.mul(k, g))
    c = ring.mul(E, ring.add(ring.mul(F, fs), ring.mul(G, gs)))
    worst = max(abs(x) for x in c)
    tiesafe = worst <= (1 << (P - 1)) - MT_UNITS
    return F, G, tiesafe, ((1 << (P - 1)) - worst) / (1 << P)


def canonical_check(f, g, F, G):
    """exact: f G - g F = q and every coefficient of (F f* + G g*) / D strictly inside (-1/2, 1/2),
    certified with a 400-bit reciprocal; returns the distance to the nearest tie (lower bound)"""
    if not ring.ntru_check(f, g, F, G, Q):
        return None
    D = L.gram(f, g)
    EB, _ = L.reciprocal(D, PBIG)
    dxb = ring.mul(D, EB)
    dxb[0] -= 1 << PBIG
    err_l1 = sum(abs(c) for c in dxb)
    num = ring.add(ring.mul(F, ring.adj(f)), ring.mul(G, ring.adj(g)))
    c = ring.mul(EB, num)
    err = err_l1 * N * (max(abs(x) for x in num) + 1)          # |c_exact 2^PBIG - c| bound, in 2^-PBIG units
    worst = max(abs(x) for x in c) + err
    half = 1 << (PBIG - 1)
    return (half - worst) / (1 << PBIG) if worst < half else -1.0


def certificate(a, b, rng):
    """S11; returns (decision, rejected, kept openings' gcd) or (None, rejected, None) on the cap"""
    Ds = a * a + b * b
    s = KS - Ds.bit_length()
    Dp = Ds << s
    E = 1 << PS
    for _ in range(TS):
        E += (E * ((1 << PP) - Dp * E)) >> PP
    kept, rej = [], 0
    while len(kept) < A_KEPT:
        sw1 = rng.randrange(-W1S, W1S) << s
        sw2 = ((rng.getrandbits(K2 + 1) << s) & ((1 << (K2 + 1)) - 1)) - (1 << K2)
        out = []
        for sy in (a * sw1 - b * sw2, b * sw1 + a * sw2):
            z = (E * sy) >> (PP - GRID)
            out.append((z + rng.randrange(1 << GRID)) >> GRID)
        gamma = a * out[0] + b * out[1]
        if -(W1S - BETAS) <= gamma <= W1S - 1 - BETAS:
            kept.append(gamma)
        else:
            rej += 1
            if rej > MAX_REJ:
                return None, rej, None
    gg = 0
    for v in kept:
        gg = math.gcd(gg, v)
    return gg == 1, rej, gg


def run_seed(i):
    t0 = time.time()
    rng = random.Random("e12-%d" % i)
    pows_all = L._roots_mod_q()
    pows = [[int(x) for x in pows_all[j]] for j in range(N)]
    log = dict(cands=0, ortho_disagree=0, inv_disagree=0, s5=0, masks=0, kept=0, rejected=0, cap=0, nopair=0,
               bezout=0, xbits=[], tiesafe_fail=0, cert_unsound=0, cert_false_reject=0,
               cert_cap=0, res_fail=0, math_skipped_public=0, not_canonical=0,
               h_wrong=0, tie_margins=[], accepted=0)
    for f, g, stage in L.candidates(b"falcon-dkg-e12-%d" % i):
        log["cands"] += 1
        # S2: INV from the opened blinded evaluations
        ys, rhos = s2_inv(f, rng, pows)
        inv = all(y % Q != 0 for y in ys)
        if inv != (stage != "inv"):
            log["inv_disagree"] += 1
        if not inv or stage == "inv":
            continue
        # S3: NORM
        if L.sqnorm(f, g) > 16822:
            continue
        # S4: exact ORTHO, then the reciprocal
        D = L.gram(f, g)
        A9, B9, _ = trace_tower(D)
        ortho = Q * Q * A9 * (1 << 32) < THR_NUM * B9
        if ortho != (stage == "solve"):
            log["ortho_disagree"] += 1
        if not ortho:
            continue
        # mathematics of this candidate (for the checks only)
        a, b = L.norm_to_z(f), L.norm_to_z(g)
        res_math = math.gcd(a, b) == 1
        E, _ = reciprocal(D)
        fs, gs = ring.adj(f), ring.adj(g)
        log["s5"] += 1
        # S5, S6: masks and a public Bezout pair
        kept, rej, pair, Xb = [], 0, None, None
        while pair is None:
            if len(kept) >= CAP_KEPT:
                log["nopair"] += 1
                break
            r, lam, gamma, keep = ring_mask(f, g, fs, gs, D, E, rng)
            log["masks"] += 1
            if not keep:
                rej += 1
                log["rejected"] += 1
                if rej > CAP_REJ:
                    log["cap"] += 1
                    break
                continue
            log["kept"] += 1
            kept.append((r, lam, gamma, L.norm_to_z(gamma)))
            j = len(kept) - 1
            for k in range(j):
                if math.gcd(kept[k][3], kept[j][3]) != 1:
                    continue
                Fp, Gp = ring.ntru_solve(kept[k][2], kept[j][2], 1)
                log["bezout"] += 1
                X = sum(abs(t) for t in Gp) + sum(abs(t) for t in Fp)
                if X <= (1 << XB):
                    pair, Xb = (k, j, Gp, ring.neg(Fp)), math.log2(X)
                    break
        if pair is None:
            if res_math:
                log["math_skipped_public"] += 1
            continue
        log["xbits"].append(Xb)
        k, j, x, y = pair
        u = ring.add(ring.mul(x, kept[k][0]), ring.mul(y, kept[j][0]))
        v = ring.add(ring.mul(x, kept[k][1]), ring.mul(y, kept[j][1]))
        # S7, S8
        F, G, tiesafe, margin = babai(f, g, ring.scal(-Q, v), ring.scal(Q, u), E)
        cmargin = canonical_check(f, g, F, G)
        if cmargin is None or cmargin < 0:
            log["not_canonical"] += 1
        else:
            log["tie_margins"].append(cmargin)
        if not tiesafe:
            log["tiesafe_fail"] += 1
            continue
        # S9
        rng_ok = max(max(abs(t) for t in F), max(abs(t) for t in G)) <= 127
        if not rng_ok:
            continue
        # S11
        dec, crej, cg = certificate(a, b, rng)
        if dec is None:
            log["cert_cap"] += 1
            if res_math:
                log["math_skipped_public"] += 1
            continue
        if dec and not res_math:
            log["cert_unsound"] += 1
        if not dec:
            if res_math:
                log["cert_false_reject"] += 1
                log["math_skipped_public"] += 1
            else:
                log["res_fail"] += 1
            continue
        # S12
        hv = s12_public_key(g, ys, rhos, rng, pows)
        fv, gv = L.values_mod_q(f), L.values_mod_q(g)
        if any(int(hh) * int(ff) % Q != int(gg) % Q for hh, ff, gg in zip(hv, fv, gv)):
            log["h_wrong"] += 1
        log["accepted"] = 1
        return i, log, time.time() - t0
    return i, log, time.time() - t0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seeds", type=int, default=24)
    ap.add_argument("--workers", type=int, help="worker count, bounded by ANY_CHECK_JOBS")
    ap.add_argument("--out", default="results-e12.txt")
    args = ap.parse_args()
    from worker_budget import workers, native_limits
    args.workers = workers(args.workers)
    native_limits(args.workers)
    print("Process pool", args.workers, flush=True)
    t0 = time.time()
    with mp.Pool(args.workers) as pool:
        results = sorted(pool.imap_unordered(run_seed, range(args.seeds)))
    lines = ["# E12: command: python e12_end_to_end.py %s   (python %s)" % (" ".join(sys.argv[1:]), sys.version.split()[0]),
             "# seeds b'falcon-dkg-e12-%%d', i = 0 .. %d; protocol RNG random.Random('e12-<i>')" % (args.seeds - 1)]
    tot = {}
    for i, log, secs in results:
        lines.append("seed %2d: %3d candidates, %d reached the masks, masks %d (kept %d, rejected %d), Bezout %d, "
                     "log2 X %s, tie margin %s, certificate false rejections %d, %.0f s"
                     % (i, log["cands"], log["s5"], log["masks"], log["kept"], log["rejected"], log["bezout"],
                        ",".join("%.1f" % t for t in log["xbits"]),
                        ",".join("%.2e" % t for t in log["tie_margins"]), log["cert_false_reject"], secs))
        for k, v in log.items():
            if isinstance(v, list):
                tot.setdefault(k, []).extend(v)
            else:
                tot[k] = tot.get(k, 0) + v
    checks = [
        ("INV from the opened blinded evaluations equals the exact predicate", tot["inv_disagree"] == 0,
         "%d disagreements" % tot["inv_disagree"]),
        ("exact ORTHO (trace descent) equals the candidate stream's decision", tot["ortho_disagree"] == 0,
         "%d disagreements" % tot["ortho_disagree"]),
        ("every completion after S8 is the canonical one (exact, 400-bit certified)", tot["not_canonical"] == 0,
         "%d not canonical; smallest certified tie margin %.3g" % (tot["not_canonical"], min(tot["tie_margins"]))),
        ("TIESAFE opened 1 on every completion", tot["tiesafe_fail"] == 0, "%d zeros" % tot["tiesafe_fail"]),
        ("certificate never accepts gcd(N f, N g) != 1", tot["cert_unsound"] == 0,
         "%d unsound acceptances; %d correct rejections" % (tot["cert_unsound"], tot["res_fail"])),
        ("public key h = g / f mod q at all 512 roots", tot["h_wrong"] == 0, "%d wrong" % tot["h_wrong"]),
        ("a key was output for every seed", tot["accepted"] == args.seeds,
         "%d of %d" % (tot["accepted"], args.seeds)),
    ]
    lines.append("--- checks ---")
    allok = True
    for name, ok, detail in checks:
        allok &= ok
        lines.append("[%s] %s: %s" % ("PASS" if ok else "FAIL", name, detail))
    lines.append("public events: mask cap %d, no admissible pair %d, certificate cap %d, certificate false rejections "
                 "%d; parent-law keys skipped by a public event %d"
                 % (tot["cap"], tot["nopair"], tot["cert_cap"], tot["cert_false_reject"], tot["math_skipped_public"]))
    lines.append("totals: %d candidates, %d reached the masks, %d masks drawn (%d kept, %d rejected; keep rate %.4f, "
                 "predicted 0.96883), %d public Bezout solves, log2 X between %.1f and %.1f"
                 % (tot["cands"], tot["s5"], tot["masks"], tot["kept"], tot["rejected"],
                    tot["kept"] / max(1, tot["masks"]), tot["bezout"], min(tot["xbits"]), max(tot["xbits"])))
    lines.append("=== E12 overall: %s ===" % ("ALL CHECKS PASS" if allok else "SOME CHECK FAILED"))
    lines.append("# wall time %.0f s" % (time.time() - t0))
    open(os.path.join(HERE, args.out), "w", encoding="utf-8").write("\n".join(lines) + "\n")
    print(lines[-2])


if __name__ == "__main__":
    main()
