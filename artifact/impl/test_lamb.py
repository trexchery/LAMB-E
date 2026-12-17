"""Tests and measurement run of the LAMB prototype at the LAMB-E/121 set (impl/README.md). The T2 tent profile is the default.

    python test_lamb.py --seeds N --workers W [--kat K] [--no-x] [--no-hooks] [--save-run DIR]

T0 unit tests of abb (Rules E9, E9-d), ringops and limbs (unit_tests.py)
T1 LAMB-E end to end against exact mathematics (N seeds); each run's E9 / E9-d schedule checked
T2 reference test vectors under LAMB-E (K seeds)
T3 static checks: scan for forbidden names and check legacy parameter lines (real S8x in real_check.py)
T4 S8x at work: LAMB-E with the pair moved after the three passes (S8x must correct it, H2 must receive [c~] of
   the final pair), and LAMB-X with the guard widened to m_T = 2^-3 (one seed each)
T5 hooks H1 and H2 under LAMB-E (1 seed, both hooks in one run)
T6 sampler realisation by exact enumeration
T7 operation counts: the data-independent counts per occurrence of S3, S4, S5, S8, S8x, S9 and S12 against their
   formulas or regression counts (S4 ORTHO); measured counts per occurrence and per key beside the LAMB-E/121 estimate (results-params121.txt)

Each task's result is written to impl/results-impl.partial/<code version>/<task>.json as it finishes; a later run
of the same code reuses it (the version is a hash of the sources, so a change of code starts afresh; audit
IMPL1-5). `--save-run DIR` copies this run's summary and per-task results into DIR.
"""
from __future__ import annotations

import argparse
import datetime
import hashlib
import json
import math
import multiprocessing as mp
import os
import random
import re
import shutil
import sys
import time
import traceback
from fractions import Fraction

HERE = os.path.dirname(os.path.abspath(__file__))
EXP = os.path.join(HERE, "..", "experiments")
sys.path.insert(0, HERE)
sys.path.insert(0, EXP)

import fndsa_law as L            # noqa: E402
import ring                      # noqa: E402
import abb as ABB                # noqa: E402
import lamb                      # noqa: E402
import limbs as LB               # noqa: E402
import ringops as RO             # noqa: E402
from e11_exact_ortho import trace_tower, THR_NUM   # noqa: E402
from e12_end_to_end import canonical_check         # noqa: E402

SOURCES = [os.path.join(HERE, fn) for fn in ("abb.py", "lamb.py", "limbs.py", "ringops.py", "recovery.py", "test_lamb.py",
                                             "unit_tests.py")] + \
          [os.path.join(EXP, fn) for fn in ("fndsa_law.py", "ring.py", "e11_exact_ortho.py", "e12_end_to_end.py",
                                            "params121.py", "e10_costs.py", "exact_public.py", "worker_budget.py")]


def code_version():
    h = hashlib.sha256()
    for p in SOURCES:
        h.update(open(p, "rb").read().replace(b"\r\n", b"\n"))
    return h.hexdigest()[:12]


VERSION = code_version()
PART = os.path.join(HERE, "results-impl.partial", VERSION)
PUBLIC_EVENTS = ("mask cap", "no admissible pair", "certificate cap", "certificate gcd != 1")
BOUND_CTIL = (1 << (lamb.P_FRAC - 1)) + (1 << (lamb.P_FRAC - 102))      # (1/2 + 2^-102) 2^p, paper/03 3.8


def make_abb(seed_bytes, coins_label, log_schedule=False):
    st = L.Stream(seed_bytes)
    return ABB.Abb(coins=random.Random(coins_label), poly_source=lambda: L.sample_f(st), log_schedule=log_schedule)


def install_audit(a, sink):
    def audit(label, hs, bits):
        vals = a.debug_reveal(hs)
        mx = max(abs(v) for v in vals)
        if mx >= 1 << bits:
            sink.append("%s: top limb %d bits > %d" % (label, mx.bit_length(), bits))
    LB.AUDIT = audit


def digest(f, g, F, G):
    return hashlib.sha256(bytes((x & 0xFF) for x in (f + g + F + G))).hexdigest()


def stage_totals(log):
    tot, calls = {}, {}
    for att in log["attempts"]:
        for st, d in att["meter"].items():
            acc = tot.setdefault(st, {k: 0 for k in d})
            for k, v in d.items():
                acc[k] += v
        for st, c in att["meter_calls"].items():
            calls[st] = calls.get(st, 0) + c
    return tot, calls


def run_keygen(seed_bytes, coins_label, log_schedule=False, **kw):
    a = make_abb(seed_bytes, coins_label, log_schedule=log_schedule)
    audit = []
    install_audit(a, audit)
    t0 = time.time()
    try:
        res = lamb.keygen(a, **kw)
    except ABB.BoundViolation as e:
        return a, None, audit, "BoundViolation: %s" % e, time.time() - t0
    return a, res, audit, None, time.time() - t0


def schedule_check(a):
    """Rules E9 and E9-d on the run's recorded schedule (abb.e9d_violations); frees the record"""
    bad = ABB.e9d_violations(a.schedule)
    kinds = {}
    for kind, _lab, n in a.schedule:
        kinds[kind] = kinds.get(kind, 0) + (1 if kind == "check" else n)
    a.schedule = None
    return bad, kinds


def exact_walk(seed_bytes, log):
    """independent exact mathematics on the candidate stream, compared with the protocol's log"""
    problems, removed = [], []
    attempts = log["attempts"]
    gen = L.candidates(seed_bytes)
    math_first = None
    for att in attempts:
        f, g, stage = next(gen)
        bits = dict()
        for lab, v in att["opened_bits"]:
            bits.setdefault(lab, []).append(v)
        inv = stage != "inv"
        if bits.get("INV") != [int(inv)]:
            problems.append("attempt %d: INV %s, exact %d" % (att["index"], bits.get("INV"), inv))
        if not inv:
            continue
        nrm = L.sqnorm(f, g) <= 16822
        if bits.get("NORM") != [int(nrm)]:
            problems.append("attempt %d: NORM %s, exact %d" % (att["index"], bits.get("NORM"), nrm))
        if not nrm:
            continue
        A9, B9, _ = trace_tower(L.gram(f, g))
        orth = L.Q * L.Q * A9 * (1 << 32) < THR_NUM * B9
        if bits.get("ORTHO") != [int(orth)] or orth != (stage == "solve"):
            problems.append("attempt %d: ORTHO %s, exact %d, stream %s" % (att["index"], bits.get("ORTHO"), orth, stage))
        if not orth:
            continue
        res = math.gcd(L.norm_to_z(f), L.norm_to_z(g)) == 1
        info = dict(index=att["index"], res=res)
        if res:
            F, G, _m = L.complete(f, g)
            rng_ok = max(abs(x) for x in F + G) <= 127
            margin = canonical_check(f, g, F, G)
            info.update(range_ok=rng_ok, margin=margin)
            if "TIESAFE" in bits and margin is not None and margin > 2.0 ** -70 and bits["TIESAFE"] != [1] \
                    and log["mt_log"] == 80:
                problems.append("attempt %d: TIESAFE 0 with canonical tie margin %.3g" % (att["index"], margin))
            if log["variant"] == "LAMB-E" and "TIESAFE" in bits:
                problems.append("attempt %d: TIESAFE opened under LAMB-E" % att["index"])
            if "RANGE" in bits and (bits.get("TIESAFE") == [1] or att.get("s8x")) and bits["RANGE"] != [int(rng_ok)]:
                problems.append("attempt %d: RANGE %s, exact %d" % (att["index"], bits["RANGE"], rng_ok))
            accepted_math = rng_ok
        else:
            accepted_math = False
            if att["failed"] is None:
                problems.append("attempt %d: certificate ACCEPTED although gcd(N f, N g) != 1" % att["index"])
        if log["variant"] == "LAMB-E" and "RANGE" in bits and not att.get("s8x"):
            problems.append("attempt %d: reached RANGE under LAMB-E without S8x" % att["index"])
        if accepted_math and math_first is None:
            math_first = att["index"]
        if accepted_math and att["failed"] is not None:
            ev = att["event"]
            removed.append((att["index"], att["failed"], ev))
            if ev not in PUBLIC_EVENTS:
                problems.append("attempt %d: parent-law key removed by %s (%s), not a public mask event"
                                % (att["index"], att["failed"], ev))
        info["accepted_math"] = accepted_math
    return problems, removed, math_first


def key_checks(seed, a, res, audit, bv, log):
    """the checks of T1 on one finished key generation; returns (checks, problems, removed, math_first, index)"""
    f, g, F, G = (a.debug_reveal(res[k]) for k in "fgFG")
    problems, removed, math_first = exact_walk(seed, log)
    out_index = log["attempts"][-1]["index"]
    cand = None
    for k, c in enumerate(L.candidates(seed)):
        if k == out_index:
            cand = c
            break
    checks = []
    checks.append(("output (f, g) is candidate %d of the stream" % out_index, cand[0] == f and cand[1] == g))
    checks.append(("INV, NORM", L.invertible_mod_q(f) and L.sqnorm(f, g) <= 16822))
    A9, B9, _ = trace_tower(L.gram(f, g))
    checks.append(("ORTHO exact", L.Q * L.Q * A9 * (1 << 32) < THR_NUM * B9))
    checks.append(("gcd(N f, N g) = 1", math.gcd(L.norm_to_z(f), L.norm_to_z(g)) == 1))
    Fc, Gc, _ = L.complete(f, g)
    checks.append(("(F, G) = canonical completion", F == Fc and G == Gc))
    checks.append(("coefficients of F, G in [-127, 127]", max(abs(x) for x in F + G) <= 127))
    hv, fv, gv = L.values_mod_q(res["h"]), L.values_mod_q(f), L.values_mod_q(g)
    checks.append(("h = g / f mod q at all 512 roots", all(int(x) * int(y) % L.Q == int(z) % L.Q
                                                         for x, y, z in zip(hv, fv, gv))))
    hf = ring.mul([int(x) for x in res["h"]], f)
    checks.append(("h f = g mod (q, x^n + 1) by ring multiplication", all((x - y) % L.Q == 0 for x, y in zip(hf, g))))
    checks.append(("every opened predicate bit equals the exact predicate; certificate sound", not problems))
    checks.append(("no BoundViolation; folded top limbs within their public bounds", bv is None and not audit))
    return checks, problems, removed, math_first, out_index, (f, g, F, G)


def task_t1(i, kw=None, label="T1"):
    kw = kw or {}
    seed = b"falcon-dkg-impl-%d" % i
    a, res, audit, bv, secs = run_keygen(seed, "impl-%d" % i, log_schedule=True, **kw)
    out = dict(task=label, seed=i, secs=secs, audit=audit, bound_violation=bv)
    if res is None:
        out["ok"] = False
        return out
    log = res["log"]
    checks, problems, removed, math_first, out_index, (f, g, F, G) = key_checks(seed, a, res, audit, bv, log)
    bad, kinds = schedule_check(a)
    checks.append(("Rules E9 and E9-d hold on the run's schedule (%d checks)" % kinds.get("check", 0), not bad))
    tot, calls = stage_totals(log)
    out.update(ok=all(c[1] for c in checks), checks=checks, problems=problems[:20], removed=removed,
               math_first=math_first, output_index=out_index, attempts=len(log["attempts"]),
               stage_totals=tot, stage_calls=calls, summary=a.meter.summary(), schedule_kinds=kinds,
               schedule_violations=[list(map(str, b)) for b in bad[:10]], checks_by_reason=dict(a.meter.checks),
               masks=sum(at["masks"] for at in log["attempts"]),
               s11_masks=sum(at.get("s11_masks", 0) for at in log["attempts"]),
               s11_masks_by_attempt=[at.get("s11_masks", 0) for at in log["attempts"] if "S11" in at["meter"]],
               xbits=[x for at in log["attempts"] for x in at["xbits"]],
               events=[(at["index"], at["failed"], at["event"]) for at in log["attempts"] if at["event"]],
               s8x=[at["index"] for at in log["attempts"] if at["s8x"]],
               reach_s8=[at["index"] for at in log["attempts"] if "S8" in at["meter"]],
               opened_bits=[(at["index"], at["opened_bits"]) for at in log["attempts"]],
               variant=log["variant"], digest=digest(f, g, F, G))
    return out


def task_t2(k):
    seed = b"test%d" % k
    a, res, audit, bv, secs = run_keygen(seed, "kat-%d" % k)
    out = dict(task="T2", seed=k, secs=secs, bound_violation=bv, audit=audit)
    if res is None:
        out["ok"] = False
        return out
    f, g, F, G = (a.debug_reveal(res[x]) for x in "fgFG")
    want = open(os.path.join(EXP, "kat_kg512.txt")).read().split()
    want = [w for w in want if re.fullmatch(r"[0-9a-f]{64}", w)]
    got = digest(f, g, F, G)
    events = [(at["index"], at["failed"], at["event"]) for at in res["log"]["attempts"] if at["event"]]
    out.update(ok=(got == want[k] and bv is None and not audit), digest=got, expected=want[k], events=events,
               attempts=len(res["log"]["attempts"]), variant=res["log"]["variant"],
               s8x=[at["index"] for at in res["log"]["attempts"] if at["s8x"]])
    return out


def task_t4(i, nz=64):
    """LAMB-E with a simulated off-canonical pair. After the three passes (lamb.s8_passes) the pair is moved by
    k (f, g), k in {-1, 0, 1}^n with nz non-zero entries (public test randomness), and num is recomputed for the
    moved pair, which is what S8 hands to S8x when its passes end there. S8x must move the pair back to the
    canonical completion; H2 = [c~_0 >= 0] must receive [c~] = E (F f* + G g*) of the final pair, within
    (1/2 + 2^-102) 2^p (paper/03 3.8, INTERFACES.md). The move keeps f G - g F = q."""
    seed = b"falcon-dkg-impl-t4e-%d" % i
    trng = random.Random("t4e-move-%d" % i)
    orig = lamb.s8_passes
    moves, h2s = [], []

    def moved(abb_, f, g, fs, gs, F, G, E, tr):
        F2, G2, num = orig(abb_, f, g, fs, gs, F, G, E, tr)
        k = [0] * lamb.N
        for j in trng.sample(range(lamb.N), nz):
            k[j] = trng.choice((-1, 1))
        kh = abb_.const(k)
        kf, kg = RO.products(abb_, [(kh, f), (kh, g)], tr)
        F3, G3 = abb_.add(F2, kf), abb_.add(G2, kg)
        moves.append(sum(1 for x in k if x))
        return F3, G3, RO.sum_of_products(abb_, [(F3, fs), (G3, gs)], tr)

    def h2(abb_, f, g, F, G, D, E, ctil):
        fv, gv, Fv, Gv, Ev, cv = (abb_.debug_reveal(x) for x in (f, g, F, G, E, ctil))
        ref = ring.mul(Ev, ring.add(ring.mul(Fv, ring.adj(fv)), ring.mul(Gv, ring.adj(gv))))
        mx = max(abs(x) for x in ref)
        h2s.append(dict(eq=(cv == ref), within=(mx <= BOUND_CTIL), bit=int(ref[0] >= 0),
                        ratio=mx / 2.0 ** lamb.P_FRAC, canonical=(Fv, Gv) == tuple(L.complete(fv, gv)[:2])))
        return abb_.lin([(-1, abb_.ltz([ctil[0]], lamb.P_FRAC + 1)[0])], 1)

    lamb.s8_passes = moved
    try:
        a, res, audit, bv, secs = run_keygen(seed, "impl-t4e-%d" % i, log_schedule=True, hooks={"H2": h2})
    finally:
        lamb.s8_passes = orig
    out = dict(task="T4", seed=i, secs=secs, audit=audit, bound_violation=bv)
    if res is None:
        out["ok"] = False
        return out
    log = res["log"]
    checks, problems, removed, math_first, out_index, _ = key_checks(seed, a, res, audit, bv, log)
    bad, kinds = schedule_check(a)
    checks.append(("Rules E9 and E9-d hold on the run's schedule", not bad))
    reach = [at["index"] for at in log["attempts"] if "S8" in at["meter"]]
    s8x = [at["index"] for at in log["attempts"] if at["s8x"]]
    checks.append(("S8x ran on every attempt that reached S8 (%d), each after a move" % len(reach),
                   s8x == reach and len(moves) == len(reach) and len(reach) > 0))
    opened = [dict(at["opened_bits"]).get("H2") for at in log["attempts"] if "H2" in dict(at["opened_bits"])]
    checks.append(("H2 received [c~] of the final pair, within (1/2 + 2^-102) 2^p, on the canonical pair (%d calls)"
                   % len(h2s), len(h2s) > 0 and all(h["eq"] and h["within"] and h["canonical"] for h in h2s)))
    checks.append(("every opened H2 bit equals [c~_0 >= 0] of the final pair in the clear",
                   len(opened) == len(h2s) and all(b == h["bit"] for b, h in zip(opened, h2s))))
    tot, calls = stage_totals(log)
    out.update(ok=all(c[1] for c in checks), checks=checks, problems=problems[:20], attempts=len(log["attempts"]),
               s8x=s8x, moves=moves, ratios=[round(h["ratio"], 6) for h in h2s], stage_totals=tot, stage_calls=calls,
               s8x_meter=tot.get("S8x"), s8x_runs=calls.get("S8x", 0))
    return out


def task_t4x(i):
    out = task_t1(i, kw=dict(variant="LAMB-X", mt_log=3), label="T4X")
    if out.get("stage_totals"):
        out["s8x_meter"] = out["stage_totals"].get("S8x")
        out["s8x_runs"] = out["stage_calls"].get("S8x", 0)
    return out


def h1_pred(abb, f, g, D):
    """H1: [D_0 >= 16300] (D_0 = ||f||^2 + ||g||^2 <= 16822 after NORM)"""
    return abb.lin([(-1, abb.ltz(abb.add_const([D[0]], [-16300]), lamb.NORM_CMP_BITS)[0])], 1)


def h2_pred(abb, f, g, F, G, D, E, ctil):
    """H2: [F_0 >= 0]"""
    return abb.lin([(-1, abb.ltz([F[0]], lamb.RANGE_CMP_BITS)[0])], 1)


def task_t5(i):
    seed = b"lamb-hooks-reject-%d" % i
    a, res, audit, bv, secs = run_keygen(seed, "impl-hooks-%d" % i, hooks={"H1": h1_pred, "H2": h2_pred})
    out = dict(task="T5", seed=i, secs=secs, bound_violation=bv, audit=audit)
    if res is None:
        out["ok"] = False
        return out
    probs = []
    n1 = n2 = z1 = z2 = 0
    gen = L.candidates(seed)
    for att in res["log"]["attempts"]:
        f, g, stage = next(gen)
        bits = dict(att["opened_bits"])
        if "H1" in bits:
            n1 += 1
            exp = int(L.sqnorm(f, g) >= 16300)
            if bits["H1"] != exp:
                probs.append("attempt %d: H1 %d, clear %d" % (att["index"], bits["H1"], exp))
            if bits["H1"] == 0:
                z1 += 1
                if att["failed"] != "H1":
                    probs.append("attempt %d: H1 = 0 did not discard" % att["index"])
        if "H2" in bits:
            n2 += 1
            F, G, _ = L.complete(f, g)
            exp = int(F[0] >= 0)
            if bits["H2"] != exp:
                probs.append("attempt %d: H2 %d, clear %d" % (att["index"], bits["H2"], exp))
            if bits["H2"] == 0:
                z2 += 1
                if att["failed"] != "H2":
                    probs.append("attempt %d: H2 = 0 did not discard" % att["index"])
    F = a.debug_reveal(res["F"])
    f, g = a.debug_reveal(res["f"]), a.debug_reveal(res["g"])
    if not (L.sqnorm(f, g) >= 16300 and F[0] >= 0):
        probs.append("output does not satisfy both hooks")
    if audit:
        probs += ["audit: " + x for x in audit[:5]]
    if not z1 or not z2:
        probs.append("T5 requires at least one rejection by each hook")
    out.update(ok=not probs and bv is None, problems=probs, h1_opened=n1, h1_zero=z1, h2_opened=n2, h2_zero=z2,
               attempts=len(res["log"]["attempts"]), variant=res["log"]["variant"])
    return out


TASKS = {"T1": task_t1, "T2": task_t2, "T4": task_t4, "T4X": task_t4x, "T5": task_t5}


def run_task(spec):
    name, arg = spec
    path = os.path.join(PART, "%s-%s.json" % (name, arg))
    if os.path.exists(path):
        return json.load(open(path, encoding="utf-8"))
    try:
        out = TASKS[name](arg)
    except Exception:
        out = dict(task=name, seed=arg, ok=False, error=traceback.format_exc()[-2000:])
    out["code_version"] = VERSION
    json.dump(out, open(path, "w", encoding="utf-8"), default=str)
    return out


# ---------------------------------------------------------------- T3, T6
def t3_sources():
    bad = []
    for fn in ("lamb.py", "limbs.py", "ringops.py"):
        src = open(os.path.join(HERE, fn), encoding="utf-8").read()
        for pat in ("debug_reveal", "_raw", "_val(", "_Shared__v", "_coins", "_checked", "_window", "_check(",
                    "schedule"):
            if pat in src:
                bad.append("%s contains %s" % (fn, pat))
    return bad


# the port's declared bounds and their lines in experiments/params121.py (task lamb-params-121)
BOUND_LINES = (("NORM_CMP_BITS", "||f||^2 + ||g||^2"), ("TT3_BITS", "trace tower, level 3 (then split into limbs)"),
               ("LIMB_CONV_BITS", "one coefficient of a limb convolution"),
               ("RJ_BITS", "r_j, split off its top limb"), ("ERLO_BITS", "E_j r_0, truncated by k"),
               ("ERHI_BITS", "E_j r_top + carry, truncated by p - k"), ("EY_BITS", "E Y"),
               ("EYDX_BITS", "E (Y - D x1)"), ("GAMMA_CMP_BITS", "gamma"), ("NUM1_BITS", "numerator, pass 1"),
               ("ENUM1_BITS", "E num', pass 1"), ("ENUM2_BITS", "E num, pass 2"),
               ("ENUM3_BITS", "E num, pass 3 and final"), ("RANGE_CMP_BITS", "F, G before RANGE"),
               ("NT_SPLIT_BITS", "S11 norm tower, level 5 (then split)"))


def t3_bounds():
    """each original parameter-table bound equals floor(log2 B) + 1 for its line B of params121.lines at the set, and
    fits the field with kappa; returns (problems, lines of the table)"""
    import params121 as P121
    rows, k = P121.lines(lamb.P_FRAC, lamb.W2_LOG, ABB.KAPPA, "S2", lamb.NT_SINGLE)
    byname = {name: (val, tr) for name, _st, val, tr in rows}
    probs, table = [], []
    for const, line in BOUND_LINES:
        have = getattr(lamb, const)
        val, tr = byname[line]
        want = math.floor(val) + 1
        need = have + 1 + ABB.KAPPA
        table.append("  %-16s %4d   line %-46s 2^%7.2f -> %4d; needs %d of %d" % (const, have, '"%s"' % line, val,
                                                                                want, need, ABB.FIELD_BITS))
        if have != want or need > ABB.FIELD_BITS:
            probs.append("%s = %d, line %r gives %d (needs %d)" % (const, have, line, want, need))
    if k != lamb.K_SPLIT:
        probs.append("K_SPLIT %d, params121 gives k = %d" % (lamb.K_SPLIT, k))
    if lamb.TIESAFE_CMP_BITS != lamb.ENUM3_BITS + 1:
        probs.append("TIESAFE_CMP_BITS is not ENUM3_BITS + 1")
    if lamb.ES_BITS != lamb.PS + 2 or lamb.ALIGN != 0:
        probs.append("S11 constants: ES_BITS %d, ALIGN %d" % (lamb.ES_BITS, lamb.ALIGN))
    # Real-subfield bounds use integer comparisons rather than log2 near a power of two.
    S = 256 * 16822
    for j in range(3, 7):
        t = 256 - 2**j
        bits = lamb.REAL_BITS[j]
        if not 2**(bits-1)*t**t <= S**t < 2**bits*t**t:
            probs.append("REAL_BITS[%d] = %d" % (j, bits))
    max_pos = 2*512*768*2**153*2**128 + 2**128 + 2**173
    if lamb.REAL_CARRY_BITS != max_pos.bit_length() or lamb.REAL_CARRY_BITS+1+ABB.KAPPA > ABB.FIELD_BITS:
        probs.append("real S8x carry width")
    if lamb.REAL_SIGN_BITS != 3594+2-27*128+1 or 16822**256 >= 2**3594:
        probs.append("real S8x sign width")
    if (lamb.NEWTON_DIRECT, lamb.DIRECT_BITS) != (23, 270) or lamb.DIRECT_BITS + 1 + ABB.KAPPA > ABB.FIELD_BITS:
        probs.append("last four Newton products")
    table.append("  Newton: two integral, twenty split and four direct steps after local E_1")
    table.append("  real S8x: tail %s, carry %d, sign %d" %
                 (lamb.REAL_BITS, lamb.REAL_CARRY_BITS, lamb.REAL_SIGN_BITS))
    return probs, table


def t6_sampler():
    K = L.KGDIST_512
    law = {}
    for u in range(1 << 16):
        v = L.table_value(u)
        law[v] = law.get(v, 0) + 1
    even = sum(c for v, c in law.items() if v % 2 == 0)
    lines = ["even mass of T: %d / 65536" % even]
    ok = even == 1 << 15

    def table(par):
        # magnitudes of parity `par`; #{v : mag(v) = a} = 2 (K[a-1] - K[a]) for a >= 1, 2 (32768 - K[0]) for a = 0
        cnt = {}
        for a_ in range(par, len(K) + 1, 2):
            hi = 32768 if a_ == 0 else K[a_ - 1]
            lo = K[a_] if a_ < len(K) else 0
            cnt[a_] = 2 * (hi - lo)
        assert sum(cnt.values()) == 32768, (par, sum(cnt.values()))
        # comparison table: tbl[k] = #{v : mag >= magnitude k-th of the list}, realised as #{j : v < tbl[j]}
        mags = sorted(cnt)
        tbl = []
        for m_ in mags[1:]:
            tbl.append(sum(c for a_, c in cnt.items() if a_ >= m_))
        return mags, tbl

    for par, name in ((0, "even"), (1, "odd")):
        mags, tbl = table(par)
        sub = {}
        for u in range(1 << 16):
            v = u >> 1
            idx = sum(1 for t in tbl if v < t)
            a_ = mags[idx]
            a_ = -a_ if (u & 1) else a_
            sub[a_] = sub.get(a_, 0) + 1
        # reference: the last coefficient given that the other coefficients have parity p is T | (p + a odd)
        need = 1 - par          # T | even is selected when the others' parity is 1
        ref_tot = sum(c for v, c in law.items() if v % 2 == par)
        ref = {v: Fraction(c, ref_tot) for v, c in law.items() if v % 2 == par}
        got = {v: Fraction(c, 1 << 16) for v, c in sub.items()}
        good = ref == got
        ok &= good
        lines.append("T | %s by a 15-bit comparison table %s and a sign bit: law %s the reference's T conditioned on "
                     "%s (selected when the other coefficients' parity is %d)"
                     % (name, tbl, "EQUALS" if good else "DIFFERS FROM", name, need))
    return ok, lines


# ---------------------------------------------------------------- T7
def structural():
    """per occurrence of a stage, the data-independent counts (triples, truncations, comparisons) of the code at
    the set, from its structure: S4 reciprocal (local, two integral, twenty split, four direct),
    S5 (twelve ring products, two truncation passes, n interval products and n + 1 comparisons), S8
    under LAMB-E (three passes and the final numerator; no [c~], no TIESAFE), S8x (real denominator with a fused comparison), and S3, S4 ORTHO, S9, S12 as at the set of 03."""
    n = lamb.N
    # (degree, left limbs, right limbs, output limbs) for levels 6 down to 3.
    levels = [(8, 9, 17, 22), (16, 5, 22, 25), (32, 3, 25, 27), (64, 2, 27, 28)]
    products = sum(m * (a + b - 1) for m, a, b, _ in levels) + n * (3 + 28 + 1 + 29 + 2)
    truncs = sum(m * (c - 1) for m, _, _, c in levels) + n * 27
    return {"S3": (2 * n, 0, 1), "S4 ORTHO": (4076, 928, 1),
            "S4 reciprocal": ((2*2 + 20*3 + 4*2) * n, (20*3 + 4) * n, 0),
            "S5": (13 * n, 4 * n, n + 1), "S8": (17 * n, 4 * n, 0), "S8x": (products, truncs, 2 * n),
            "S9": (2 * n, 0, 2 * n + 1), "S11 mask": (937 + 2 * 57 - 1, 569 + 57, 1), "S12": (n, 0, 0)}


def params121_estimate():
    txt = open(os.path.join(EXP, "results-params121.txt"), encoding="utf-8").read()
    m = re.search(r"layout S2 s11=5 \(p = 187, k = 89\): mult\s+(\d+)\s+trunc\s+(\d+)\s+cmp\s+(\d+)\s+masked openings"
                  r"\s+(\d+)", txt)
    return dict(zip(("triples", "truncations", "comparisons", "masked_openings"), map(int, m.groups())))


def t7_lines(t1):
    lines = []
    good = [r for r in t1 if r.get("stage_totals")]
    if not good:
        return False, ["(no T1 result to measure)"]
    keys = ("triples", "truncations", "comparisons", "and_equiv", "masked_openings", "rand_bits", "rand_int_bits",
            "opened", "checks", "layers")
    stages = ["S1", "S2", "S3", "S4 ORTHO", "H1", "S4 reciprocal", "S5", "S7", "S8", "S8x", "S9", "S11", "S11 mask",
              "H2", "S12"]
    st = structural()
    ok = True
    lines.append("per occurrence of a stage (sum over the %d T1 keys / number of occurrences); 'formula' gives the "
                 "data-independent (mult / trunc / cmp) of the code at the set" % len(good))
    lines.append("  %-14s %6s %9s %9s %8s %10s %8s %9s %10s %7s %7s %7s   %s"
                 % ("stage", "occ.", "mult", "trunc", "cmp", "AND-eq", "masked", "rnd bits", "rnd-int b",
                    "opened", "checks", "layers", "formula"))
    for name in stages:
        occ = sum(r["stage_calls"].get(name, 0) for r in good)
        if not occ:
            continue
        sums = {k: sum(r["stage_totals"].get(name, {}).get(k, 0) for r in good) for k in keys}
        e = st.get(name)
        flag = ""
        if e is not None:
            got = tuple(Fraction(sums[k], occ) for k in ("triples", "truncations", "comparisons"))
            flag = "%d / %d / %d %s" % (e + ("PASS" if got == tuple(e) else "FAIL",))
            ok &= got == tuple(e)
        lines.append("  %-14s %6d %9.0f %9.0f %8.0f %10.0f %8.0f %9.0f %10.0f %7.0f %7.0f %7.0f   %s"
                     % ((name, occ) + tuple(sums[k] / occ for k in keys) + (flag or "-",)))
    est = params121_estimate()
    lines.append("per key (average over the %d T1 keys; these keys' own numbers of attempts and masks), beside the "
                 "historical pre-optimisation estimate of results-params121.txt (expected per key; impl/validate/lambe121_counts.py "
                 "puts the measured counts in the same occurrence model)" % len(good))
    for k in keys + ("rounds_const", "rounds_log"):
        if k.startswith("rounds"):
            v = sum(r["summary"][k] for r in good) / len(good)
        elif k == "layers":
            v = sum(r["summary"]["layers"] for r in good) / len(good)
        else:
            v = sum(sum(d.get(k, 0) for d in r["stage_totals"].values()) for r in good) / len(good)
        lines.append("  %-16s %12.0f   estimate %s" % (k, v, est.get(k, "-")))
    lines.append("  attempts per key %.2f, attempts reaching S8 per key %.2f, ring mask draws per key %.2f, scalar "
                 "masks per key %.2f, wall time per key %.0f s"
                 % (sum(r["attempts"] for r in good) / len(good), sum(len(r["reach_s8"]) for r in good) / len(good),
                    sum(r["masks"] for r in good) / len(good), sum(r["s11_masks"] for r in good) / len(good),
                    sum(r["secs"] for r in good) / len(good)))
    reasons = {}
    for r in good:
        for k, v in r.get("checks_by_reason", {}).items():
            reasons[k] = reasons.get(k, 0) + v
    lines.append("  MAC checks per key by reason (in the order the commands are issued): %s"
                 % ", ".join("%s %.0f" % (k, v / len(good)) for k, v in sorted(reasons.items())))
    m = {k: sum(r["stage_totals"].get("S8x", {}).get(k, 0) for r in good) for k in keys + ("rounds_const", "rounds_log")}
    runs = sum(r["stage_calls"].get("S8x", 0) for r in good)
    if runs:
        lines.append("S8x per run (%d runs): %d multiplications, %d truncations, %d comparisons, %d AND-equivalents, "
                     "rounds %d / %d, %d masked openings, %d MAC checks, %d layers; E13: 87 196 multiplications, "
                     "87 704 limb normalisations, 1 024 comparisons of 57-limb integers, 18.7 M AND-equivalents"
                     % (runs, m["triples"] / runs, m["truncations"] / runs, m["comparisons"] / runs,
                        m["and_equiv"] / runs, m["rounds_const"] / runs, m["rounds_log"] / runs,
                        m["masked_openings"] / runs, m["checks"] / runs, m["layers"] / runs))
    lines.append("[%s] T7 data-independent counts per occurrence equal their formulas or regression counts (S4 ORTHO)" % ("PASS" if ok else "FAIL"))
    return ok, lines


def kat_seeds(k):
    seeds = []
    for line in open(os.path.join(EXP, "results-e7.txt"), encoding="utf-8"):
        m = re.match(r"seed test(\d+)\s+MATCH first accepted key", line)
        if m:
            seeds.append(int(m.group(1)))
    return seeds[:k]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seeds", type=int, default=4)
    ap.add_argument("--workers", type=int, help="worker count, bounded by ANY_CHECK_JOBS")
    ap.add_argument("--kat", type=int, default=6)
    ap.add_argument("--no-x", action="store_true")
    ap.add_argument("--no-hooks", action="store_true")
    ap.add_argument("--save-run", default="", help="save the summary and per-task results in this folder")
    args = ap.parse_args()
    from worker_budget import workers, native_limits
    args.workers = workers(args.workers)
    native_limits(args.workers)
    print("Process pool", args.workers, flush=True)
    os.makedirs(PART, exist_ok=True)
    t0 = time.time()
    lines = ["# command: python test_lamb.py %s" % " ".join(sys.argv[1:]),
             "# python %s; %s; code version %s" % (sys.version.split()[0],
                                                   datetime.datetime.now().isoformat(timespec="seconds"), VERSION),
             "# field P = %d (%d bits)" % (ABB.P, ABB.P.bit_length()),
             "# set LAMB-E/121: kappa %d, %d usable bits, p %d, layout S2 (k = %d), p_s %d, flooding %d and %d bits; "
             "default variant LAMB-E T2, exact public solver, E9-d in the reference back end"
             % (ABB.KAPPA, ABB.FIELD_BITS, lamb.P_FRAC, lamb.K_SPLIT, lamb.PS, lamb.FLOOD_M_BITS, lamb.FLOOD_M2_BITS)]
    allok = True
    import unit_tests
    try:
        lines += ["== T0 unit tests"] + unit_tests.run_units()
    except AssertionError as e:
        allok = False
        lines += ["== T0 unit tests", "[FAIL] %s" % e]
    bad = t3_sources()
    bprob, btable = t3_bounds()
    allok &= not bad and not bprob
    lines += ["== T3 static checks",
              "[%s] lamb.py, limbs.py, ringops.py contain none of debug_reveal, _raw, _val(, _Shared__v, _coins, "
              "_checked, _window, _check(, schedule %s" % ("PASS" if not bad else "FAIL", bad),
              "[%s] each original parameter-table bound equals floor(log2 B) + 1 for its line B of params121.lines(%d, %d, "
              "%d, 'S2') and fits the field %s" % ("PASS" if not bprob else "FAIL", lamb.P_FRAC, lamb.W2_LOG, ABB.KAPPA,
                                                  bprob)] + btable
    ok6, l6 = t6_sampler()
    allok &= ok6
    lines += ["== T6 sampler realisation (exact enumeration of the 2^16 draws)"] + ["  " + x for x in l6] + \
             ["[%s] T6" % ("PASS" if ok6 else "FAIL")]
    specs = [("T1", i) for i in range(args.seeds)] + [("T2", k) for k in kat_seeds(args.kat)]
    if not args.no_x:
        specs += [("T4", 0), ("T4X", 0)]
    if not args.no_hooks:
        specs.append(("T5", 1))
    with mp.Pool(args.workers) as pool:
        results = list(pool.imap_unordered(run_task, specs))
    if args.save_run:
        os.makedirs(args.save_run, exist_ok=True)
        for name, arg in specs:
            shutil.copy(os.path.join(PART, "%s-%s.json" % (name, arg)), args.save_run)
    by = {}
    for r in results:
        by.setdefault(r["task"], []).append(r)
    for v in by.values():
        v.sort(key=lambda r: r["seed"])
    t1 = by.get("T1", [])
    lines.append("== T1 LAMB-E end to end against exact mathematics, seeds b'falcon-dkg-impl-<i>', coins "
                 "Random('impl-<i>')")
    for r in t1:
        allok &= bool(r.get("ok"))
        if "checks" not in r:
            lines.append("[FAIL] seed %d: %s %s" % (r["seed"], r.get("bound_violation"), r.get("error", "")))
            continue
        lines.append("[%s] seed %d: output = attempt %d (first parent-law key: attempt %s), S8x on attempts %s, %d "
                     "masks, scalar masks %d, log2 X %s, public events %s, %d MAC checks (%d E9-d), %d layers, %.0f s"
                     % ("PASS" if r["ok"] else "FAIL", r["seed"], r["output_index"], r["math_first"], r["s8x"],
                        r["masks"], r["s11_masks"], ",".join("%.1f" % x for x in r["xbits"]), r["events"],
                        r["summary"]["checks"], r["summary"]["checks_e9d"], r["summary"]["layers"], r["secs"]))
        for name, ok in r["checks"]:
            if not ok:
                lines.append("    FAILED: %s" % name)
        for p in r["problems"]:
            lines.append("    %s" % p)
        for p in r["audit"]:
            lines.append("    audit: %s" % p)
        for p in r.get("schedule_violations", []):
            lines.append("    E9-d: %s" % p)
        if r["removed"]:
            lines.append("    parent-law keys removed before the output: %s" % r["removed"])
    lines.append("== T2 reference test vectors under LAMB-E (seeds whose reference key is the stream's first accepted "
                 "key, E7)")
    for r in by.get("T2", []):
        allok &= bool(r.get("ok"))
        lines.append("[%s] test%d: %s %s, %s attempts, S8x on attempts %s, public events %s, %.0f s"
                     % ("PASS" if r.get("ok") else "FAIL", r["seed"], r.get("digest", "")[:16],
                        "= KAT" if r.get("ok") else "!= KAT %s" % r.get("expected", "")[:16], r.get("attempts"),
                        r.get("s8x"), r.get("events"), r["secs"] if "secs" in r else 0)
                     + (" %s" % r.get("error", "")[-300:] if "error" in r else ""))
    lines.append("== T4 S8x at work (seed b'falcon-dkg-impl-t4e-0' for LAMB-E with a moved pair, 64 non-zero entries "
                 "of k; seed b'falcon-dkg-impl-0' for LAMB-X with m_T = 2^-3)")
    for r in by.get("T4", []) + by.get("T4X", []):
        allok &= bool(r.get("ok"))
        name = "LAMB-E, moved pair" if r["task"] == "T4" else "LAMB-X, m_T = 2^-3"
        if "checks" not in r:
            lines.append("[FAIL] %s: %s %s" % (name, r.get("bound_violation"), r.get("error", "")[-500:]))
            continue
        lines.append("[%s] %s: output canonical and all T1 checks; S8x on attempts %s%s; %.0f s"
                     % ("PASS" if r["ok"] else "FAIL", name, r["s8x"],
                        (", moved %s coefficients, H2's max |c~| / 2^p %s" % (r.get("moves"), r.get("ratios")))
                        if r["task"] == "T4" else "", r["secs"]))
        for cname, ok in r["checks"]:
            if not ok:
                lines.append("    FAILED: %s" % cname)
        for p in r["problems"]:
            lines.append("    %s" % p)
        m = r.get("s8x_meter") or {}
        runs = max(1, r.get("s8x_runs", 0))
        lines.append("  S8x per run (%d runs): %d multiplications, %d truncations, %d comparisons, %d AND-equivalents"
                     % (r.get("s8x_runs", 0), m.get("triples", 0) / runs, m.get("truncations", 0) / runs,
                        m.get("comparisons", 0) / runs, m.get("and_equiv", 0) / runs))
    lines.append("== T5 hooks under LAMB-E (H1: [D_0 >= 16300]; H2: [F_0 >= 0]; both in one run, seed "
                 "b'lamb-hooks-reject-1')")
    for r in by.get("T5", []):
        allok &= bool(r.get("ok"))
        lines.append("[%s] H1 opened %s times (%s zeros), H2 opened %s times (%s zeros), %s attempts; problems %s %s"
                     % ("PASS" if r.get("ok") else "FAIL", r.get("h1_opened"), r.get("h1_zero"), r.get("h2_opened"),
                        r.get("h2_zero"), r.get("attempts"), r.get("problems"), r.get("error", "")[-500:]))
    lines.append("== T7 operation counts (T1 keys)")
    ok7, l7 = t7_lines(t1)
    allok &= ok7
    lines += l7
    lines.append("=== overall: %s ===" % ("ALL RUN TESTS PASS" if allok else "SOME TEST FAILED"))
    lines.append("# wall time %.0f s" % (time.time() - t0))
    report = (os.path.join(args.save_run, "results-impl.txt") if args.save_run
              else os.path.join(HERE, "results-tent.txt"))
    with open(report, "w", encoding="utf-8", newline="\n") as out:
        out.write("\n".join(lines) + "\n")
    print(lines[-2])
    if not allok:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
