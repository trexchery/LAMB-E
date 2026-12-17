"""Independent rational verification for LAMB-E/121, T2.

No import of the submitted cert_tent.py or its constants. No floating point
test, simulated rate, or transcript count is used in a security inequality.
Python 3.10+. From the DKG root, run python experiments/tent_bounds.py.
"""
import argparse
from fractions import Fraction as F
import json
from math import comb, isqrt, log2
from pathlib import Path

n, q, cap, width, grid, security = 512, 12289, 16822, 104, 192, 147
root = Path(__file__).resolve().parents[1]
STARTS, FIRST, GRANTS = 64*(64+1)+16, 64+16, 16
candidates, scalar, rings = 1024, 12, 24


def tiny(k):
    return F(1, 1 << k)


def up(x, k=320):
    return -((-x) // tiny(k)) * tiny(k)


def sqrt_up(x, k=320):
    a = isqrt(x // tiny(2*k))
    b = (a+1) * tiny(k)
    assert (a*tiny(k))**2 <= x < b*b
    return b


def check(label, x, exponent):
    # The string decimal a/b is exact. Test x^b 2^a < 1 by integer arithmetic.
    a, b = F(exponent).as_integer_ratio()
    assert 0 < x and (x.numerator**b << a) < x.denominator**b, (label, exponent)
    print(f"{label:40} {log2(x):12.7f}    < -{exponent}")


def mask_bounds():
    # Coefficient one-norm of the Gram element, using n/2 conjugate pairs.
    h, d = n//2, 6083256
    assert (d-cap)**2 > 2*((h-1)*cap)**2
    assert 2*n*cap < 4151**2 and n*cap < 2935**2
    t = d*tiny(width)
    # One half is a cube of side 2^104. Exact volume ratios, rounded up AFTER taking powers.
    assert 0 < 1-(1-t)**n <= (1+t)**n-1
    ring = up(((1+t)**n-1)**2)
    # 2^s D_s in [2^7188,2^7189). Half length 2^(7262-s).
    assert 7262-7189 == 73 and (1 << 7262) > 1 << 7187
    sc = F(1, 4*(1 << 73)**2)
    assert sc == tiny(148)
    eta = n*(tiny(308)+tiny(166))*(1+tiny(43))
    a_s = 3*tiny(150)+tiny(grid)
    dr = 2*n*(eta+tiny(187))
    ds = 2*(a_s+tiny(grid))
    assert 4150*(1+eta) < 4151 and 2*cap**256*(1+a_s) < 1 << 3595
    check("ring residue", ring, "144.927")
    print("scalar residue bound exactly 2^-148")
    # Appendix D, the former single uniform kernel at the witness of section 12.
    a,b = 20807314492703920765969199041**32,19871084939178594731558009953**32
    D = a*a+b*b
    R = (1 << (74+D.bit_length())) % D
    assert F("0.317") < F(R,D) < F("0.319")
    assert (min(R,D-R)-1)**2 >= 8*D
    print("uniform scalar witness, remainder fraction",float(F(R,D)))
    check("384 ring roundings", 384*dr, "138.41")
    check("192 scalar roundings", 192*ds, "139.83")
    # §§9-10, redundant digits: product positions are evaluated in the field.
    B = 2**128
    assert 56*128+94 == 7262 and 2*B < 2**130
    assert 3*29 <= 128 and 128*B*B+129*B < 2**264
    assert (128*B*B+129*B+B-1)//B <= 129*B and 264+1+security <= 455
    # Integrated finite-cell likelihood for a minimal public solver.
    def cell(e, coupling):
        # z = 2a + 2/T. Then (2m)*z = 2*coupling.
        t = e + 2*coupling
        assert 0 < t < 1
        return t/(1-t)
    w0 = (16+8*32)*cell(ring, dr)+(6+6*31)*cell(sc, ds)
    assert 0 < w0 < 1 and F(2**26-4151, 2**26)**n < F(32,33)
    check("minimal solver two-way excess", (1-w0)**-2-1, "134.98")
    return dr, ds, ring, sc


def lift_bounds():
    # The multiset of nonconstant coefficients of each column sums to n*q/2.
    assert pow(11, (q-1)//2, q) == q-1
    z = pow(11, (q-1)//(2*n), q)
    roots = [pow(z, 2*i+1, q) for i in range(n)]
    assert len(set(roots)) == n and all(pow(x, n, q) == q-1 for x in roots)
    assert all(sum(pow(x, j, q) for x in roots) == n*q//2 for j in range(1,n))
    # First lift fixes the proposal before blinders. Last lift permits arbitrary selection.
    B = 2935
    a, b = q*tiny(177), (q-1)**2*tiny(189)
    e1, e2 = n*(a*B+tiny(176)), n*(b*B+tiny(188))
    both = n*(B*sqrt_up(a*a+b*b)+tiny(176)+tiny(188))
    lift = (FIRST-GRANTS)*e1 + GRANTS*both
    check("first vector (averaged)", e1, "142.89")
    check("final vector (pointwise)", e2, "141.31")
    check("lifts (joint norm budget)", lift, "136.05")
    return lift, e1, e2


def distance():
    dr, ds, er, es = mask_bounds()
    # Recover the submitted expression before any improvements.
    L0 = 2935*(q-1)
    old1, old2 = n*L0*tiny(175), n*q*L0*tiny(188)
    delta = GRANTS*(rings*dr+scalar*ds)+FIRST*old1+GRANTS*old2
    coarse = rings*(dr+er)+scalar*(ds+es)
    memo = delta+GRANTS*(rings*er+scalar*es)
    assert memo == FIRST*old1+GRANTS*(coarse+old2)
    check("memo rounding + lifts", delta, "134.09")
    check("memo T2 stopped distance", memo, "133.80")
    check("memo T2 per good key", coarse, "139.87")
    check("memo T2 relative error", 2*coarse/(F(982,1000)-coarse), "138.84")
    check("96,000 raw charges only", 96000*(coarse+old1+old2), "122.16")
    # Additional estimates using the exact public solver. See public_acceptance.py.
    lift, e1, e2 = lift_bounds()
    late = 3*(dr+er)+7*(ds+es)
    tight = lift+GRANTS*late
    floor = F(982,1000)
    check("improved stopped T2", tight, "135.79")
    check("per good key absolute", late, "142.39")
    check("relative error either direction", 2*late/(floor-late), "141.36")
    check("honest conditional variation", late/(2*(floor-late)), "143.36")
    record = 64*(2*(late+e1)/floor+e2)
    check("successful records", record, "133.90")
    return memo, tight, record


def counts():
    # Independent word accounting. Limb normalisation to l digits costs l-1.
    def tower(legs):
        return sum((a-1)*(1 << j) for j, a in enumerate(legs))
    trace = 2*tower([57,31,17,9,5,3,2])+56
    scalar_setup = 2*tower([29,16,9,5,3])+112+57+12*(85+115)
    correction = tower([1,1,1,22,25,27,28])+n*27+2*n
    # First mask coordinate, two kernel products, two numerators, two rounded
    # products, threshold extraction, gamma carries and the keep sign.
    per_scalar = 84 + 2*(56+1) + 2*84 + 2*114 + 2*2 + 28 + 1
    s11_products = (57+29-1)+2*(57+57-1)+2*(29+85-1)+2*(29+57-1)
    s11_products += 2*(30+85-1)+2*(29+29-1)+1
    assert (trace, scalar_setup, correction, per_scalar, s11_products) == (928,2877,17960,627,1050)
    per_stage = {"S1": n, "S3": 1, "S4 ORTHO": trace+1,
                 "S4 reciprocal": (3*20+4)*n, "S5": 5*n+1, "S7": 0, "S8": 4*n,
                 "S8x": correction, "S9": 2*n+1, "S11": scalar_setup,
                 "S11 mask": per_scalar, "S12": 0}
    late = sum(per_stage[t] for t in ("S7","S8","S8x","S9","S11","S12"))
    late += rings*per_stage["S5"]+scalar*per_stage["S11 mask"]
    common = STARTS*(2*n+2+trace)+FIRST*per_stage["S4 reciprocal"]+GRANTS*late
    mean = common+STARTS*F(n*4,3)
    limit = common+STARTS*candidates
    assert mean == 15107584+GRANTS*scalar*57 == 15118528
    assert limit == 16532992+GRANTS*scalar*57 == 16543936
    assert 2*limit < 40000000
    # A terminal refusal/stop and the 64th early failure exclude each other.
    sharp = limit-64*(2*n+2+trace+candidates)
    assert sharp == 16353344
    print("combined early + terminal bound", 64*64+16, "sharper strict cap", sharp)
    print("words by stage (S2 at most 1024)", per_stage)
    print("T2 extra private random bits per ring / scalar slot", 103*n, 7261)
    print("per enrolment: mean upper / strict upper / twice strict", mean, limit, 2*limit)
    return per_stage, limit


def budget(memo, tight, record, limit):
    prime = (2**228-31)*2**228+1
    assert 2**308 + 2**454 < prime and prime > 2**256
    check("blinder shortage (common stop)", sum(
        comb(1024,i)*3**(1024-i) for i in range(513,1025))*tiny(2048), "218")
    auth = 64*tiny(256)  # one first nonzero discrepancy per joint serial lifetime
    check("online full pad, memo", memo+auth, "133.80")
    check("online full pad, improved", tight+auth, "135.79")
    check("online interval pad, memo", memo+auth+limit*tiny(security), "123.01")
    check("online interval pad, improved", tight+auth+limit*tiny(security), "123.01")
    check("memo upper test: 80,000 added words", memo+auth+(16532992+192*80000)*tiny(security), "122.07")
    # These are implications, not estimates of the errors of an existing backend.
    for distance, count, bound in ((memo,2*limit,"121.42"), (record,40000000,"121.24")):
        total = distance+count*tiny(security)+tiny(123)
        check("conditional transfer, charges "+str(count), total, bound)
        print("remaining slack (log2)", log2(tiny(121)-total))
        assert total < tiny(121)


def verify_run(path, word):
    # Empirical cross-check only. Do not substitute this sum for an enrolment bound.
    report = (path/"results-impl.txt").read_text(encoding="utf8")
    for marker in ("ALL RUN TESTS PASS", "S8x real and full denominators", "== T3 static checks",
                   "default variant LAMB-E T2", "[PASS] T6", "[PASS] T7", "carry 301"):
        assert marker in report, marker
    rows = [json.loads(p.read_text()) for p in sorted(path.glob("*.json"))]
    assert len(rows) == 15
    for task, count in (("T1",6), ("T2",6), ("T4",1), ("T4X",1), ("T5",1)):
        group = [r for r in rows if r["task"] == task]
        assert len(group) == count and all(r["ok"] and r["code_version"] in report for r in group)
    for r in rows:
        if r["task"] == "T5":
            assert r["h1_zero"] and r["h2_zero"]
        if r["task"] != "T1":
            continue
        m, calls = r["stage_totals"], r["stage_calls"]
        for stage, cnt in word.items():
            assert m[stage]["masked_openings"] == cnt*calls[stage], stage
        assert m["S2"]["masked_openings"] <= 1024*calls["S2"]
        for stage, count in (("S4 reciprocal",72*n), ("S5",13*n), ("S8x",35528),
                             ("S9",2*n), ("S11 mask",1050)):
            assert m[stage]["triples"] == count*calls[stage]
            assert m[stage]["checks_e9d"] > 0
        assert m["S8x"]["opened"] == 0
        assert m["S8x"]["truncations"] == 16936*calls["S8x"]
        assert m["S8x"]["comparisons"] == 1024*calls["S8x"]
        assert m["S11 mask"]["rand_int_bits"] == (3601+2*7262)*calls["S11 mask"]
        assert m["S5"]["rand_int_bits"] == (27+2*104)*n*calls["S5"]
        assert sum(s["masked_openings"] for s in m.values()) == r["summary"]["masked_openings"]
    print("PASS T0-T7 receipt, fixed counts, T2 randomness, E9-d indicators")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    parser = argparse.ArgumentParser()
    parser.add_argument("--run", type=Path, help="also check the 15 T2 validation records")
    args = parser.parse_args()
    stages, strict = counts()
    budget(*distance(), strict)
    if args.run:
        verify_run(args.run, stages)
    print("T2 RATIONAL CERTIFICATES PASS")
