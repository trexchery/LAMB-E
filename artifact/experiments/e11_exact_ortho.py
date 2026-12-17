"""E11: exact ORTHO by trace descent, then the reciprocal only on keys that pass (step S4 after review).

For D = f f* + g g*: coeff_0(D^-1) = A_9 / B_9, where B_0 = D, A_0 = 1 and at each of the nine levels of the
tower x -> x^2 (all exact integers, polynomials in y = x^2):

    B <- B(x) B(-x) = B_e^2 - y B_o^2,        A <- (A(x) B(-x) + A(-x) B(x)) / 2 = A_e B_e - y A_o B_o.

(A_j / B_j is the average of sigma(1/D) over the automorphisms fixing level j; at level 9 it is
(1/n) Tr(1/D) = coeff_0(D^-1).) The exact predicate ORTHO is  q^2 A_9 2^32 < 72107278641426 B_9  (B_9 = N(D) > 0).

Checks, on every candidate of the E1 seeds that passes NORM (the same candidate stream as results-e1.txt):
 1. the exact decision equals the float64 decision of the candidate stream, and A_9 / B_9 equals the float value;
 2. the coefficient sizes of A_j and B_j stay below 2^j (log2(n 16822) - j) bits, the worst-case bound behind
    the limb counts of paper/05-costs.md;
 3. on candidates with ORTHO = 1 only: the 27-step fixed-point reciprocal (p = 144, E_0 = 2^(p-23)) satisfies
    Lemma R, ||2^p - D E||_1 <= 2^33, and q^2 coeff_0(E) / 2^p is within relative 2^(33-p) of the exact value.
The black-box cost of the tower is counted in e10_costs.py.
"""
from __future__ import annotations

import argparse
import math
import multiprocessing as mp
import os
import sys
import time
from fractions import Fraction

import fndsa_law as L
import ring

HERE = os.path.dirname(os.path.abspath(__file__))
N = L.N
Q = L.Q
THR_NUM = 72107278641426          # threshold = THR_NUM / 2^32
P = 144
TN = 27
LOGS = math.log2(N * 16822)


def shift_sub(s0, s1):
    """s0 - y * s1 modulo y^h + 1."""
    h = len(s0)
    res = list(s0)
    for i in range(h):
        if i + 1 < h:
            res[i + 1] -= s1[i]
        else:
            res[0] += s1[i]
    return res


def trace_tower(D):
    A = [1] + [0] * (len(D) - 1)
    B = list(D)
    sizes = []
    while len(B) > 1:
        Ae, Ao, Be, Bo = A[0::2], A[1::2], B[0::2], B[1::2]
        if len(Be) > 1:
            B, A = shift_sub(ring.mul(Be, Be), ring.mul(Bo, Bo)), shift_sub(ring.mul(Ae, Be), ring.mul(Ao, Bo))
        else:
            B, A = [Be[0] * Be[0] + Bo[0] * Bo[0]], [Ae[0] * Be[0] + Ao[0] * Bo[0]]
        sizes.append((max(abs(x) for x in A).bit_length(), max(abs(x) for x in B).bit_length()))
    return A[0], B[0], sizes


def reciprocal(D):
    E = [1 << (P - 23)] + [0] * (N - 1)
    for _ in range(TN):
        R = ring.neg(ring.mul(D, E))
        R[0] += 1 << P
        C = ring.mul(E, R)
        E = [e + (c >> P) for e, c in zip(E, C)]
    R = ring.neg(ring.mul(D, E))
    R[0] += 1 << P
    return E, R


def work(seed_index):
    out = []
    for f, g, stage in L.candidates(b"falcon-dkg-e1-%d" % seed_index):
        if stage in ("inv", "norm"):
            continue
        D = L.gram(f, g)
        A9, B9, sizes = trace_tower(D)
        exact_pass = Q * Q * A9 * (1 << 32) < THR_NUM * B9
        V = Fraction(Q * Q * A9, B9)
        margin = float(V - Fraction(THR_NUM, 1 << 32))
        fl = L.ortho_value(f, g)
        rec = None
        if exact_pass:
            E, R = reciprocal(D)
            r1 = sum(abs(x) for x in R)
            VE = Fraction(Q * Q * E[0], 1 << P)
            rel = abs(float((VE - V) / V))
            rec = (math.log2(r1) if r1 else float("-inf"), rel, max(abs(x) for x in E).bit_length())
        out.append((stage == "solve", exact_pass, margin, abs(fl - float(V)) / float(V), sizes, rec, B9 > 0))
        if stage == "solve":
            break
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seeds", type=int, default=1788)
    ap.add_argument("--workers", type=int, help="worker count, bounded by ANY_CHECK_JOBS")
    ap.add_argument("--out", default="results-e11.txt")
    args = ap.parse_args()
    from worker_budget import workers, native_limits
    args.workers = workers(args.workers)
    native_limits(args.workers)
    print("Process pool", args.workers, flush=True)
    t0 = time.time()
    with mp.Pool(args.workers) as pool:
        res = [r for chunk in pool.imap(work, range(args.seeds), chunksize=8) for r in chunk]
    lines = ["# E11: command: python e11_exact_ortho.py %s   (python %s)" % (" ".join(sys.argv[1:]), sys.version.split()[0]),
             "# candidates of seeds b'falcon-dkg-e1-%%d', i = 0 .. %d, that pass INV and NORM" % (args.seeds - 1)]
    ok = True
    agree = sum(1 for fp, ep, *_ in res if fp == ep)
    passed = sum(1 for _, ep, *_ in res if ep)
    ok &= agree == len(res) and all(r[6] for r in res)
    lines.append("[%s] exact trace-descent decision equals the float64 decision on %d of %d candidates; ORTHO = 1 on %d; "
                 "N(D) > 0 on all: %s" % ("PASS" if agree == len(res) else "FAIL", agree, len(res), passed,
                                          all(r[6] for r in res)))
    margins = sorted(abs(r[2]) for r in res)
    relf = max(r[3] for r in res)
    ok &= relf < 1e-9
    lines.append("[%s] largest relative difference between A_9 / B_9 and the float64 value: %.2e; closest exact value to "
                 "the threshold: %.4f (next %.4f, %.4f)" % ("PASS" if relf < 1e-9 else "FAIL", relf, *margins[:3]))
    lines.append("--- coefficient sizes of the tower (bits, largest over all candidates) against the worst-case bound ---")
    for j in range(9):
        a = max(r[4][j][0] for r in res)
        b = max(r[4][j][1] for r in res)
        bd = 2 ** (j + 1) * (LOGS - (j + 1))
        good = a <= bd + 1 and b <= bd + 1
        ok &= good
        lines.append("[%s] level %d (degree %3d): A %5d bits, B %5d bits, bound %8.1f"
                     % ("PASS" if good else "FAIL", j + 1, N >> (j + 1), a, b, bd))
    recs = [r[5] for r in res if r[5] is not None]
    worst_r = max(x[0] for x in recs)
    worst_rel = max(x[1] for x in recs)
    ebits = max(x[2] for x in recs)
    good = worst_r <= 33 and worst_rel <= 2.0 ** (33 - P)
    ok &= good
    lines.append("[%s] reciprocal after ORTHO = 1 (%d candidates): log2 ||2^p - D E||_1 at most %.2f (Lemma R: 33); "
                 "relative error of q^2 coeff_0(E) / 2^p at most 2^%.1f (bound 2^%d); E %d bits (bound 139)"
                 % ("PASS" if good else "FAIL", len(recs), worst_r, math.log2(worst_rel) if worst_rel else -999,
                    33 - P, ebits))
    lines.append("=== E11 overall: %s ===" % ("ALL CHECKS PASS" if ok else "SOME CHECK FAILED"))
    lines.append("# wall time %.0f s" % (time.time() - t0))
    open(os.path.join(HERE, args.out), "w", encoding="utf-8").write("\n".join(lines) + "\n")
    print(lines[-2])


if __name__ == "__main__":
    main()
