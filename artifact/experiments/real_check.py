"""Exact certificates for LAMB-E. Run in normal Python, with the archived port outputs present."""
from fractions import Fraction as Q
from pathlib import Path
from math import gcd, log2
import json
import argparse
import ring
import fndsa_law as law
import e10_costs as rates

ROOT = Path(__file__).resolve().parents[1]
n, q, S = 512, 12289, 256*16822
P = (2**228-31)*2**228+1
assert __debug__ and pow(7, (P-1)//2, P) == P-1
assert 2*q*q*2**32*10 > 351*n*72107278641426
assert 1024*16822 < 4151**2
# Check the interval recurrence by rounding every upper bound UP to the dyadic grid.
def up(x, k=256):
    return Q(-(-x*2**k//1), 2**k)


def analytic():
    # The other 255 conjugate pairs have reciprocal sum at least 255^2/S.
    assert 0 < Q(256*72107278641426, q*q*2**32)-Q(255**2, S) < Q(1, 70)
    assert S-Q(255**2*q*q*2**32, 256*72107278641426) < 2**21
    assert 2935**2 > 512*16822
    assert 187-2*23 == 141 and 2*141-187 == 95 and 2*95 >= 187
    e = 1-Q(70, 2**23)
    for j in range(27):
        if j >= 23:
            assert e < Q(1, 2**99)
            assert Q(2**(2*187+1), 70)*e < 2**270
        e = up(e*e+Q(n*S, 2**187))
        assert e < 1
    assert e <= Q(1, 2**154)
    es = Q(1, 2)
    for _ in range(12):
        es = up(es*es+Q(1, 2**3819), 3900)
    assert es <= Q(3, 2**3819)
    for j, b in zip(range(3, 8), (3493, 3392, 3188, 2775, 1925)):
        t = 256-2**j
        assert S**t < t**t * 2**b
    assert 16822**256 < 2**3594
    assert S**8 < 8**8 * 2**153
    # |c|_s < 768. Signed raw digit, double, signed H digit and induced carry.
    v = 768*2**153
    assert 2*n*v*2**128+2**128+2**173 < 2**301
    assert 301+1+147 <= 455 and 3594+2-27*128+1 == 141
    print("Proth, reciprocal, real norm, fused carry and sign bounds PASS")


def eta_bound():
    # Final floor perturbation in l2, not a product of two l1 estimates.
    return n*(Q(1,2**308)+Q(2**21,2**187))*(1+Q(1,2**43))


def honest_law():
    # Relative perturbation of a complete cell, integrated over the public threshold grid.
    eta = eta_bound()
    a_s = Q(3,2**150)+Q(1,2**192)
    assert 1024*16822 < 4151**2 and 4150*(1+eta) < 4151
    assert 2*16822**256*(1+a_s) < 2**3595
    def dev(m, theta, a, T):
        v = m*theta+2*m*(2*a+Q(2,T))
        assert 0 < v < 1
        return v/(1-v)
    ur = dev(n,Q(n*16822+4152,2**104),eta,2**187)
    us = dev(1,Q(1,2**71),a_s,2**192)
    w = (16+8*32)*ur+(6+6*31)*us
    assert 0 < w < 1 and 1/(1-w)**2-1 < Q(1,2**60)
    print("honest log2 excess",log2(1/(1-w)**2-1))


def witness():
    # Work in Z[y]/(y^16+1), then substitute y=x^32. Norms are raised to power 32.
    a, b = [1], [1]
    for _ in range(4):
        a, b = a+b, a+[-x for x in b]
    for i in range(16):
        for j in range(16):
            f, g = [[x*(17-(k == idx)) for k, x in enumerate(h)] for idx, h in ((i, a), (j, b))]
            nf, ng = law.norm_to_z(f), law.norm_to_z(g)
            if gcd(nf, ng) != 1 or gcd(nf, q) != 1:
                continue
            d = law.gram(f, g)
            adj = ring.const(1, 16)
            c = d
            while len(c) > 1:
                part = ring.galois_conjugate(c)
                while len(part) < 16:
                    part = ring.lift(part)
                adj = ring.mul(adj, part)
                c = ring.field_norm(c)
            h = c[0]
            assert ring.mul(d, adj) == ring.const(h, 16)
            if q*q*2**32*adj[0] >= 72107278641426*h:
                continue
            F, G, _ = law.complete(f, g)
            if max(map(abs, F+G)) > 127:
                continue
            assert ring.ntru_check(f, g, F, G, q) and law.sqnorm(f, g) <= 16822
            assert sum(f)%2 and sum(g)%2
            z = ring.mul(ring.add(ring.mul(F, ring.adj(f)), ring.mul(G, ring.adj(g))), adj)
            assert all(-h <= 2*x < h for x in z)
            print("parent support certificate i,j", i, j, "norms", nf, ng)
            print("F", F, "G", G)
            return
    raise AssertionError("no witness")


def counts(run):
    # Stages with fixed counts. Each normalisation to L digits costs L-1.
    levels = [(8,9,17,22), (16,5,22,25), (32,3,25,27), (64,2,27,28)]
    mul = sum(m*(a+b-1) for m,a,b,_ in levels) + n*(3+28+1+29+2)
    tr = sum(m*(d-1) for m,_,_,d in levels) + n*27
    corr = tr+2*n
    ortho = 2*sum(m*(d-1) for m,d in zip((64,32,16,8,4,2,1),(2,3,5,9,17,31,57)))+56+1
    scalar = 2*sum(m*(d-1) for m,d in zip((16,8,4,2,1),(3,5,9,16,29)))+112+57+12*(85+115)
    smask = 84+57+168+228+4+28+1
    fixed = {"S1": n, "S3": 1, "S4 ORTHO": ortho, "S4 reciprocal": (20*3+4)*n,
             "S5": 5*n+1, "S7": 0, "S8": 4*n, "S8x": corr, "S9": 2*n+1,
             "S11": scalar, "S11 mask": smask, "S12": 0}
    old_run = ROOT/"impl"/"validate"/"run-d03858f"
    report = (run/"results-impl.txt").read_text(encoding="utf8")
    for marker in ("ALL RUN TESTS PASS", "S8x real and full denominators", "== T3 static checks",
                   "[PASS] T6", "[PASS] T7", "unsplit E_27", "single-product intervals", "carry 301"):
        assert marker in report, marker
    rows = [json.loads(p.read_text()) for p in sorted(run.glob("*.json"))]
    assert len(rows) == 15
    for task, num in (("T1",6), ("T2",6), ("T4",1), ("T4X",1), ("T5",1)):
        group = [r for r in rows if r["task"] == task]
        assert len(group) == num and all(r["ok"] and r["code_version"] in report for r in group)
        for r in group:
            if task == "T5":
                assert r["h1_zero"] and r["h2_zero"]
            if task in ("T1","T2"):
                old = json.loads((old_run/("%s-%d.json"%(task,r["seed"]))).read_text())
                assert old["digest"] == r["digest"]
            if task == "T1":
                for stage, val in fixed.items():
                    assert r["stage_totals"][stage]["masked_openings"] == val*r["stage_calls"][stage], stage
                for stage, opr in (("S4 reciprocal",72*n), ("S5",13*n), ("S9",2*n), ("S11 mask",937)):
                    info = r["stage_totals"][stage]
                    assert info["triples"] == opr * r["stage_calls"][stage]
                    assert info["checks_e9d"] > 0
                c = r["stage_totals"]["S8x"]
                assert c["opened"] == 0 and c["checks_e9d"] > 0
                assert [c[k] for k in ("triples","truncations","comparisons")] == [
                    x*r["stage_calls"]["S8x"] for x in (mul,tr,2*n)]
    print("T0-T7 receipt and 12 archived digests PASS", fixed)
    print("S8x products, truncations, comparisons, conversions:", mul, tr, 2*n, corr)
    model = (rates.CAND_PER_KEY*((1+rates.P_INV)*n+n/0.75+rates.P_INV)
             +rates.REACH_S4*ortho+rates.REACH_S5*(fixed["S4 reciprocal"]+rates.MASKS_PER_S5*fixed["S5"]+2048+corr+fixed["S9"])
             +rates.REACH_S11*(scalar+rates.SCALAR_MASKS*smask))
    old_model = (model+(143476-corr+7168+512*rates.MASKS_PER_S5+1024)*rates.REACH_S5
                 +rates.SCALAR_MASKS*rates.REACH_S11)
    assert abs(old_model-230922.364)<0.001
    products = (206291-(87196-mul+6*n-n*rates.MASKS_PER_S5-2*n)*rates.REACH_S5
                +rates.SCALAR_MASKS*rates.REACH_S11)
    print("E10 estimates old, new, products:", old_model, model, products)
    print("est. decimal TB (18.2 MB per command, scaled triples + 6.5 GB):",
          (18.2*model+87000*products/206841+6500)/1e6)
    return fixed


def budget(c):
    draws, entries, late = 64*65+16, 64+16, 16
    def total(s8x):
        old = (s8x == 143476)
        cost = (24*(c["S5"]+n*old)+c["S8"]+s8x+c["S9"]+2*n*old+c["S11"]
                +12*(c["S11 mask"]+old))
        return (draws*(2*n+Q(4*n,3)+1+c["S4 ORTHO"])
                +entries*(c["S4 reciprocal"]+7168*old)+late*cost)
    theta = Q(4151+n*16822, 2**104)
    assert Q(2**26-4151,2**26)**n < Q(32,33)
    # (1+t)^n <= 1/(1-nt). Union of relative factors via product(1-z) >= 1-sum z.
    u = n*theta/(1-n*theta)
    # At most nine ring and seven scalar rejections (including terminal failures).
    w = late*((16+9*32)*u+Q(6+7*31,2**72))
    assert 0 < w < 1 and w/(1-w) < Q(1,2**58)
    ring_error = 24*late*2*n*(eta_bound()+Q(1,2**187))
    scalar_error = 12*late*2*(Q(3,2**150)+Q(2,2**192))
    s = 2935*(q-1)
    flood = n*(entries*Q(s,2**175)+late*Q(q*s,2**188))
    hybrid = ring_error+scalar_error+flood
    assert hybrid < Q(1,2**134)
    print("log2 factors and errors (display only)")
    for name, v in (("rho-1",w/(1-w)),("ring",ring_error),("scalar",scalar_error),
                    ("flood",flood),("hybrid",hybrid)):
        print(name, log2(v))
    for x in (143476,c["S8x"]):
        calls = total(x)
        print("S8x",x,"expected upper count",calls)
        for masks in (1,2):
            charge = masks*calls/2**147
            print("masks",masks,"log2 charge, total, slack",log2(charge),log2(hybrid+charge),
                  log2(Q(1,2**121)-hybrid-charge))
            assert hybrid+charge < Q(1,2**121)
            if x == c["S8x"]:
                assert calls == 15107584 and hybrid+charge+Q(1,2**123) < Q(1,2**121)


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    analytic()
    honest_law()
    witness()
    parser = argparse.ArgumentParser()
    parser.add_argument("--run", type=Path, default=ROOT/"impl"/"validate"/"run-compact")
    budget(counts(parser.parse_args().run))
    print("ALL CERTIFICATES PASS")
