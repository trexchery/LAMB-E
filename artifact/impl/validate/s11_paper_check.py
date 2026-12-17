"""Check of the S11 realisation of the port (impl/README.md, item 3) against the T2 variant in the standalone manuscript.

Adapted from the uniform-law validator (task lamb-validate-port, baseline at 7207fd3).

At p_s = 3776 (the set of paper/03) the port computed S11 with a shift: Norm returned 2^(s+43), it worked with
D'' = 2^43 D', P'' = P' + 43 = 86 * 128, 2^(s+43) w2 = (2^(s+43) u mod 2^7306) - 2^7305. At the LAMB-E/121 set
(paper/05 5.11, p_s = 3819; task lamb-port-121, 2026-12-05) P' = K_s + p_s = 11008 = 86 * 128 is a limb boundary
and the shift is 1 (lamb.ALIGN = 0). In both, the port realises the final rounding as a threshold truncation of a
192-bit window. This script runs the port's own s11_certificate (lamb.py) on candidate keys (f, g) of the
reference stream that pass INV and NORM, through an instrumented reference back end, and recomputes T2
S11 in plain Python integers (no shift), at the p_s of the set (PS below), from the same random draws
(the limbs of u1, U and V) and the same public thresholds tau (the coins the back end makes public):

    a = N(f), b = N(g) (experiments/ring.py field norm, independent of the port's ringops/limbs);
    D_s = a^2 + b^2; s with 2^7188 <= 2^s D_s < 2^7189; D' = 2^s D_s; P' = K_s + p_s (11008 at p_s = 3819);
    E_s = 2^(p_s), then 12 times E_s <- E_s + floor(E_s (2^P' - D' E_s) / 2^P');
    per scalar mask: w1 = u1 - 2^3600; 2^s w2 = (2^s U mod 2^7262) + (2^s V mod 2^7262) - 2^7262;
    2^s Y = (a 2^s w1 - b 2^s w2, b 2^s w1 + a 2^s w2);
    (r, lambda) = floor(floor(E_s 2^s Y / 2^(P' - 192)) / 2^192 + tau), tau = t / 2^192;
    gamma^s = a r + b lambda; keep = [-(W1s - beta_s) <= gamma^s <= W1s - 1 - beta_s];
    the certificate accepts iff gcd of the 6 kept gamma^s is 1.

Compared with the port: E_s after every Newton step (the port's E'' iterates), r and lambda of every mask,
every opened keep bit, every opened gamma^s, the number of masks, and the certificate's outcome. Also counts
BoundViolation and folded-top-limb audit failures (limbs.AUDIT).

    python s11_paper_check.py --keys 6 --out results-s11-paper.txt
"""
from __future__ import annotations

import argparse
import datetime
import math
import os
import platform
import random
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
IMPL = os.path.dirname(HERE)
EXP = os.path.join(IMPL, "..", "experiments")
sys.path.insert(0, IMPL)
sys.path.insert(0, EXP)

import fndsa_law as L    # noqa: E402  reference candidate stream; norm_to_z uses experiments/ring.py
import abb as ABB        # noqa: E402
import lamb              # noqa: E402
import limbs as LB       # noqa: E402

KS, PS, TS = 7189, 3819, 12          # K_s, p_s, T_s: paper/05 5.11 (the LAMB-E/121 set; paper/03 3.2 has p_s 3776)
assert lamb.PS == PS, "the port's p_s %d is not the set's %d" % (lamb.PS, PS)
W1S, BETAS = 1 << 3600, 1 << 3595    # W1s, beta_s
K2 = 7262                            # kernel half-width 2^(7262 - s)
GRID = 192                           # tau on the 2^-192 grid
S_KEPT, S_MAXREJ = 6, 6              # 6 kept, the attempt fails at the seventh rejected mask


def paper_s11(a, b, masks):
    """T2 in plain integers. masks: list of (u1, U, V, t_r, t_l). Returns (s, E iterates, per-mask dicts)."""
    Ds = a * a + b * b
    s = KS - Ds.bit_length()
    Dp = Ds << s
    assert (1 << (KS - 1)) <= Dp < (1 << KS)
    Pp = KS + PS
    E = 1 << PS
    iters = []
    for _ in range(TS):
        E = E + ((E * ((1 << Pp) - Dp * E)) >> Pp)
        iters.append(E)
    out = []
    for (u1, U, V, t_r, t_l) in masks:
        w1 = u1 - W1S
        sw1 = w1 << s
        length = 1 << (K2 - s)
        sw2 = ((U % length) + (V % length) - length) << s
        Y1 = a * sw1 - b * sw2
        Y2 = b * sw1 + a * sw2
        r = (((E * Y1) >> (Pp - GRID)) + t_r) >> GRID
        lam = (((E * Y2) >> (Pp - GRID)) + t_l) >> GRID
        gs = a * r + b * lam
        keep = (-(W1S - BETAS) <= gs <= W1S - 1 - BETAS)
        out.append(dict(r=r, lam=lam, gs=gs, keep=int(keep)))
    return s, iters, out


def run_port(f, g, coins_label):
    abb = ABB.Abb(coins=random.Random(coins_label))
    draws = []
    orig_rand = abb.rand_ints

    def rand_rec(k, n, purpose="ints"):
        hs = orig_rand(k, n, purpose=purpose)
        if purpose in ("S11 w1", "S11 U", "S11 V"):
            draws.append((purpose, k, abb.debug_reveal(hs)))
        return hs
    abb.rand_ints = rand_rec

    caught = {"S11 E": [], "S11 r": []}
    orig_norm = LB.normalise

    def norm_rec(abb_, pos, L_out, bits, label="norm", inject=None, top_bits=127):
        res = orig_norm(abb_, pos, L_out, bits, label=label, inject=inject, top_bits=top_bits)
        if label in caught:
            caught[label].append([abb_.debug_reveal(p) for p in res])
        return res

    audit = []

    def audit_fn(label, hs, bits):
        mx = max(abs(v) for v in abb.debug_reveal(hs))
        if mx >= 1 << bits:
            audit.append("%s: top limb %d bits > %d" % (label, mx.bit_length(), bits))

    LB.normalise = norm_rec
    old_audit = LB.AUDIT
    LB.AUDIT = audit_fn
    att = dict(index=0, failed=None, event=None, opened_bits=[], events=[], meter={}, meter_calls={})
    outcome, bv = "accepted", None
    try:
        lamb.s11_certificate(abb, att, abb.const(f), abb.const(g))
    except lamb.Fail as e:
        outcome = e.event
    except ABB.BoundViolation as e:
        bv = str(e)
        outcome = "BoundViolation"
    finally:
        LB.normalise = orig_norm
        LB.AUDIT = old_audit
    return abb, att, draws, caught, outcome, bv, audit


def masks_from_draws(draws, taus):
    w1s = [d for d in draws if d[0] == "S11 w1"]
    us = [d for d in draws if d[0] == "S11 U"]
    vs = [d for d in draws if d[0] == "S11 V"]
    assert len(w1s) == len(us) == len(vs) == 2 * len(taus)
    masks = []

    def number(rows, i, n, high):
        lo, hi = rows[2*i:2*i+2]
        assert lo[1] == 128 and len(lo[2]) == n and hi[1] == high and len(hi[2]) == 1
        return sum(v << (128*j) for j, v in enumerate(lo[2] + hi[2]))

    for i, (t_r, t_l) in enumerate(taus):
        masks.append((number(w1s, i, 28, 17), number(us, i, 56, 94),
                      number(vs, i, 56, 94), t_r, t_l))
    return masks


def check_one(f, g, coins_label):
    t0 = time.time()
    abb, att, draws, caught, outcome, bv, audit = run_port(f, g, coins_label)
    secs = time.time() - t0
    probs = []
    if bv:
        return dict(ok=False, problems=["BoundViolation: " + bv], secs=secs, masks=0, kept=0, outcome=outcome)
    taus = [vals for kind, lab, vals in abb.transcript if kind == "coins" and lab == "S11 tau"]
    keeps = [vals[0] for kind, lab, vals in abb.transcript if kind == "open" and lab == "keep_s"]
    gams = [LB.limbs_to_int(vals) for kind, lab, vals in abb.transcript if kind == "open" and lab == "S11 gamma"]
    masks = masks_from_draws(draws, taus)
    a, b = L.norm_to_z(list(f)), L.norm_to_z(list(g))
    if not (1 <= a < 1 << 3594 and 1 <= b < 1 << 3594):
        probs.append("a or b outside [1, 2^3594)")
    s, iters, ref = paper_s11(a, b, masks)
    # Newton iterates: the port's normalised 'S11 E' output is E_old 2^P'' + E_old R''; E_new = its limbs 86..
    Lr = (KS + PS + lamb.ALIGN) // LB.LIMB
    port_E = [LB.limbs_to_int([p[0] for p in full[Lr:]]) for full in caught["S11 E"]]
    if port_E != iters:
        bad = [i for i, (x, y) in enumerate(zip(port_E, iters)) if x != y]
        probs.append("E_s iterates differ (port %d iterates, paper %d; first differing step %s)"
                     % (len(port_E), len(iters), bad[:1]))
    port_rl = [(LB.limbs_to_int([p[0] for p in full[Lr:]]), LB.limbs_to_int([p[1] for p in full[Lr:]]))
               for full in caught["S11 r"]]
    if len(port_rl) != len(ref) or len(keeps) != len(ref):
        probs.append("mask counts differ: port r %d, keep bits %d, paper %d" % (len(port_rl), len(keeps), len(ref)))
    gi = 0
    for i, (m, (r, lam), kb) in enumerate(zip(ref, port_rl, keeps)):
        if (r, lam) != (m["r"], m["lam"]):
            probs.append("mask %d: (r, lambda) differ" % i)
        if kb != m["keep"]:
            probs.append("mask %d: keep bit %d, paper %d" % (i, kb, m["keep"]))
        if kb:
            if gi >= len(gams) or gams[gi] != m["gs"]:
                probs.append("mask %d: opened gamma^s differs from the paper's" % i)
            gi += 1
    if gi != len(gams):
        probs.append("opened gamma^s count %d, kept bits %d" % (len(gams), gi))
    # outcome as paper/03 S11.5 decides it
    kept = [m["gs"] for m in ref if m["keep"]]
    rej = sum(1 for m in ref if not m["keep"])
    if rej > S_MAXREJ:
        want = "certificate cap"
    elif len(kept) < S_KEPT:
        want = "incomplete"
    else:
        gg = 0
        for v in kept[:S_KEPT]:
            gg = math.gcd(gg, v)
        want = "accepted" if gg == 1 else "certificate gcd != 1"
    if want != outcome:
        probs.append("outcome %s, paper %s" % (outcome, want))
    # A good candidate may fail this probabilistic certificate. The reverse is forbidden.
    for counter, value in {"triples": 1050, "truncations": 626, "comparisons": 1,
                           "masked_openings": 627, "rand_int_bits": 3601 + 2*7262}.items():
        got = att["meter"]["S11 mask"][counter]
        if got != value*len(ref):
            probs.append("wrong %s: %d for %d masks" % (counter, got, len(ref)))
    if math.gcd(a, b) != 1 and outcome == "accepted":
        probs.append("outcome %s but gcd(N f, N g) = %d" % (outcome, math.gcd(a, b)))
    probs += ["audit: " + x for x in audit]
    return dict(ok=not probs, problems=probs, secs=secs, masks=len(ref), kept=len(kept), outcome=outcome, s=s,
                gcd_ab=math.gcd(a, b), taus=len(taus))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--keys", type=int, default=6)
    ap.add_argument("--noncoprime", type=int, default=2, help="keys with gcd(N f, N g) != 1 to run as well")
    ap.add_argument("--scan", type=int, default=3000, help="at most this many NORM-passing candidates scanned")
    ap.add_argument("--out", default=os.path.join(HERE, "results-s11-tent.txt"))
    args = ap.parse_args()
    t0 = time.time()
    lines = ["# command: python s11_paper_check.py %s" % " ".join(sys.argv[1:]),
             "# python %s; host %s (%s); %s" % (sys.version.split()[0], platform.node(), platform.system(),
                                                datetime.datetime.now().isoformat(timespec="seconds")),
             "# candidates: the first candidate passing INV and NORM of the reference stream b'lamb-s11-check-<i>'; "
             "coins Random('s11-<i>'). Then the first NORM-passing candidates with gcd(N f, N g) != 1 of the "
             "streams b'lamb-s11-noncoprime-<j>' (scanned in the clear); coins Random('s11-nc-<j>')"]
    allok = True

    def report(name, stage, r):
        lines.append("[%s] %s (stage %s): s = %s, %d scalar masks (%d kept), outcome %s, gcd(N f, N g) = %s, "
                     "%.1f s" % ("PASS" if r["ok"] else "FAIL", name, stage, r.get("s"), r["masks"], r["kept"],
                                 r["outcome"], r.get("gcd_ab"), r["secs"]))
        for p in r["problems"][:20]:
            lines.append("    " + p)

    for i in range(args.keys):
        seed = b"lamb-s11-check-%d" % i
        for f, g, stage in L.candidates(seed):
            if stage in ("ortho", "solve"):
                break
        r = check_one(f, g, "s11-%d" % i)
        allok &= r["ok"]
        report("key %d" % i, stage, r)
    found, scanned, j = 0, 0, 0
    while found < args.noncoprime and scanned < args.scan:
        hit = None
        for f, g, stage in L.candidates(b"lamb-s11-noncoprime-%d" % j):
            if stage not in ("ortho", "solve"):
                continue
            scanned += 1
            if math.gcd(L.norm_to_z(list(f)), L.norm_to_z(list(g))) != 1:
                hit = (f, g, stage)
                break
            if scanned >= args.scan:
                break
        if hit is not None:
            f, g, stage = hit
            r = check_one(f, g, "s11-nc-%d" % j)
            if r["outcome"] != "certificate gcd != 1":
                r["problems"].append("a key with gcd(N f, N g) != 1 was not refused")
                r["ok"] = False
            allok &= r["ok"]
            report("non-coprime key %d (stream %d)" % (found, j), stage, r)
            found += 1
        j += 1
    lines.append("# non-coprime keys: %d found among %d NORM-passing candidates scanned" % (found, scanned))
    if found < args.noncoprime:
        allok = False
        lines.append("[FAIL] fewer non-coprime keys found than requested")
    lines.append("=== overall: %s ===" % ("ALL S11 VALUES EQUAL THE PAPER'S" if allok else "SOME CHECK FAILED"))
    lines.append("# wall time %.0f s" % (time.time() - t0))
    open(args.out, "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
    print("\n".join(lines))
    if not allok:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
