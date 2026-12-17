"""Build or verify the standalone LAMB-E evidence bundle, using only local inputs.

Run without -O. --fresh performs the expensive replay. It always uses a new
directory and checks deterministic counters and digests, not elapsed times.
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import platform
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
ARCHIVE = HERE / "LAMB-E-artifact.zip"
MANIFEST = "SHA256SUMS"
COMPACT = "impl/validate/run-compact"
TENT = "impl/validate/run-tent"
PORT = "c06502e8c2cb"
REPLAY = "impl/validate/run-replay"
PAIRS = [f"T1-{i}" for i in range(6)] + [f"T2-{i}" for i in (1, 2, 3, 5, 6, 8)]
TRIALS = PAIRS + ["T4-0", "T4X-0", "T5-1"]
FILES = sorted([
    "manuscript/LAMB-E.pdf", "manuscript/LAMB-E.typ",
    "manuscript/REVISION.md", "manuscript/ARTIFACT.md", "manuscript/artifact.py", "manuscript/check_release.py",
    "manuscript/formal/verify.py", "manuscript/formal/check_arithmetic.py",
    *[f"manuscript/formal/{f}.lean" for f in (
        "LambeTent", "Wings/MaskedBezout", "LambeFormal/CanonicalCorrection",
        "LambeFormal/CarryFusion", "LambeFormal/FloorGrid", "LambeFormal/Descent",
        "LambeFormal/NtruCanonical", "LambeFormal/CorrectionCircuit",
        "LambeFormal/Negacyclic", "LambeFormal/NormTower", "LambeFormal/RealNorm",
        "LambeFormal/CanonicalSolution", "LambeFormal/Spectrum", "LambeFormal/Resultants",
        "LambeFormal/ResultantEmbeddings", "LambeFormal/TrapdoorKernel", "LambeFormal/CarryPropagation",
        "LambeFormal/FusedCompletion", "LambeFormal/GramBounds", "LambeFormal/FixedPoint",
        "LambeFormal/NewtonBounds", "LambeFormal/OrthogonalTest", "LambeFormal/ExactCorrection",
        "LambeFormal/ReductionPasses", "LambeFormal/OpeningCompletion",
        "LambeFormal/LimbConvolution", "LambeFormal/FiniteMask",
        "LambeFormal/RingLift", "LambeFormal/TowerBounds",
        "LambeFormal/SplitAdjugate", "LambeFormal/PrimeCertificate",
        "LambeFormal/CorrectionField", "LambeFormal/CorrectionTransforms",
        "LambeFormal/FieldCarries", "LambeFormal/FieldCompletion",
        "LambeFormal/LimbRepresentation", "LambeFormal/SplitCorrection",
        "LambeProbability/Proposal", "LambeProbability/RadialExp",
        "LambeProbability/CellRepresentatives", "LambeProbability/SecurityBudget",
        "LambeProbability/Acceptance", "LambeProbability/Sampling",
        "LambeProbability/Competing", "LambeProbability/Discard",
        "LambeProbability/DeliveryBudget", "LambeProbability/Stopped",
        "LambeNext/Acceptance", "LambeNext/Sampling",
        "LambeNext/Reservation", "LambeNext/Controllers",
        "LambeNext/Residue", "LambeNext/Inverse",
        "LambeNext/FirstBox", "LambeClosure/RingMask",
        "LambeClosure/RingNorm", "LambeClosure/RangeReplay",
        "LambeClosure/DivisorTest", "LambeClosure/CosetCount",
        "LambeClosure/RecoveryLoop", "LambeClosure/CanonicalRecovery",
        "LambeClosure/RingHalf", "LambeClosure/CountableMask",
        "LambeClosure/ScalarMask", "LambeClosure/GramWidth",
        "LambeClosure/RingObservation",
        "LambeFormal/Audit")],
    *[f"experiments/{f}.py" for f in (
        "worker_budget", "fndsa_law", "ring", "e11_exact_ortho", "e12_end_to_end", "params121",
        "e10_costs", "real_check", "public_acceptance", "tent_prereqs", "tent_bounds",
        "recovery_bounds", "stopped_bounds", "grant_budget", "late_law", "residual_rows", "triple_bits", "pad_profile", "proposal_transfer", "availability", "uniform_short", "proposal_mass",
        "exact_public", "parent_denominator", "rate_coins", "rate_audit", "gaussian_pair",
        "discrete_tail", "discrete_pair", "site_pair", "site_nodes", "site_envelope", "site_transform",
        "crossing_witness", "count_pair", "rate_screen", "public_fibres", "discrete_moments", "jacobi_family",
        "spectral_gap", "fibre_round", "two_classes", "second_class", "norm_gap",
        "log_units", "norm_upper", "shifted_sums", "prime_budget",
        "quotient_bias", "cube_comparison", "shifted_family", "two_roots", "public_opening",
        "single_edge")],
    "experiments/inverse_tail.py", "experiments/likelihood_grid.py",
    "reviews/tent-submission/alternative-acceptance/direct_check.py",
    "reviews/tent-submission/range-final/fourier_zero.py",
    "experiments/radial_enclose.cpp",
    *[f"experiments/{f}.py" for f in (
        "range_consequences", "range_verify", "site_clip", "site_excess",
        "diagonal_density", "log_shape",
        "guide_bands", "guide_cdf", "guide_cert", "guide_cycles", "guide_dual",
        "guide_imbalance", "guide_ordered", "guide_projection", "guide_selected",
        "guide_floor", "guide_separations", "guide_split_dual", "guide_switch", "guide_symmetric", "guide_weight",
        "radial_bounds", "radial_cover", "radial_fast", "radial_grid", "radial_hinges",
        "radial_parts", "radial_scale", "radial_score", "radial_table",
        "shape_divisors", "shape_joint", "shape_ordered", "shape_region", "shape_threshold", "shape_tilt",
        "shift_allocate", "shift_atom", "shift_average", "shift_cancel", "shift_cap", "shift_combine",
        "shift_common", "shift_energy", "shift_flat", "shift_hinge", "shift_marker",
        "shift_pivot", "shift_power",
        "width_bands", "width_diagonal", "width_errors", "width_layer", "width_mesh",
        "width_prices", "width_rect", "width_reverse", "width_revisit", "width_shared",
        "width_subbands", "width_total")],
    *[f"experiments/{f}.txt" for f in (
        "guide_cdf", "guide_imbalance", "guide_split_values", "guide_switch", "guide_weights",
        "radial_0", "shape_ordered", "width_120_1375", "width_120_960", "width_120_470",
        "width_bands", "width_covers", "width_diagonal", "width_errors", "width_shared")],
    "experiments/T2-RATE-PLAN.md", "experiments/rate-coins.txt",
    *[f"experiments/{f}.txt" for f in ("kat_kg512", "results-params121", "results-e7")],
    *[f"impl/{f}.py" for f in ("abb", "lamb", "limbs", "ringops", "recovery", "test_lamb", "unit_tests")],
    *[f"impl/validate/{f}.py" for f in ("real_boundary", "s11_paper_check",
                                          "tent_cases", "recovery_cases", "pad_cases")],
    "impl/validate/results-s11-tent.txt", f"{TENT}/results-impl.txt",
    *[f"{TENT}/{t}.json" for t in TRIALS],
    *[f"{COMPACT}/{t}.json" for t in PAIRS],
])
COMMANDS = [
    ["experiments/tent_prereqs.py"],
    ["experiments/tent_bounds.py", "--run", TENT],
    ["experiments/recovery_bounds.py"],
    ["experiments/availability.py"],
    ["experiments/stopped_bounds.py"],
    ["experiments/pad_profile.py"],
    ["experiments/exact_public.py"],
    ["experiments/parent_denominator.py"],
    ["experiments/proposal_transfer.py"],
    ["experiments/uniform_short.py"],
    ["experiments/proposal_mass.py"],
    ["experiments/gaussian_pair.py"],
    ["experiments/discrete_pair.py"],
    ["experiments/site_pair.py"],
    ["experiments/grant_budget.py"],
    ["experiments/late_law.py"],
    ["experiments/residual_rows.py"],
    ["experiments/triple_bits.py"],
    ["experiments/likelihood_grid.py"],
    ["experiments/inverse_tail.py"],
    ["experiments/range_verify.py"],
    ["experiments/range_consequences.py"],
    ["experiments/public_fibres.py"],
    ["experiments/discrete_moments.py"],
    ["experiments/jacobi_family.py"],
    ["experiments/spectral_gap.py"],
    ["experiments/fibre_round.py"],
    ["experiments/two_classes.py"],
    ["experiments/second_class.py"],
    ["experiments/norm_gap.py"],
    ["experiments/log_units.py"],
    ["experiments/norm_upper.py"],
    ["experiments/shifted_sums.py"],
    ["experiments/prime_budget.py"],
    ["experiments/quotient_bias.py"],
    ["experiments/cube_comparison.py"],
    ["experiments/shifted_family.py"],
    ["experiments/two_roots.py"],
    ["experiments/public_opening.py"],
    ["experiments/single_edge.py"],
    ["experiments/rate_audit.py"],
    ["experiments/crossing_witness.py"],
    ["experiments/count_pair.py"],
    ["impl/test_lamb.py", "--seeds", "6", "--kat", "6", "--save-run", REPLAY],
    ["experiments/tent_bounds.py", "--run", REPLAY],
    ["impl/validate/real_boundary.py"],
    ["impl/validate/s11_paper_check.py", "--keys", "6", "--noncoprime", "2",
     "--out", REPLAY+"/s11.txt"],
    ["impl/validate/tent_cases.py"],
    ["impl/validate/recovery_cases.py"],
    ["impl/validate/pad_cases.py"],
]


def payload():
    files = {}
    for name in FILES:
        raw = (ROOT / name).read_bytes()
        if not name.endswith(".pdf"):
            if not (ROOT / MANIFEST).is_file():
                raw = raw.replace(b"\r\n", b"\n")
            raw.decode("utf-8")
        files[name] = raw
    files[MANIFEST] = "".join(
        f"{sha256(data).hexdigest()}  {name}\n" for name, data in files.items()
    ).encode("ascii")
    return files


def build(files):
    # No file ownership, local paths or timestamps from the checkout.
    with ZipFile(ARCHIVE, "w") as z:
        for name, data in files.items():
            info = ZipInfo(name, (2026, 12, 17, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            z.writestr(info, data, compress_type=ZIP_DEFLATED, compresslevel=9)


def validate(files):
    if ARCHIVE.is_file():
        with ZipFile(ARCHIVE) as z:
            if z.namelist() != list(files):
                raise ValueError("unexpected or missing ZIP member")
            for name, data in files.items():
                if z.getinfo(name).file_size != len(data) or z.read(name) != data:
                    raise ValueError(f"archive differs from source: {name}")
        print("ZIP SHA256", sha256(ARCHIVE.read_bytes()).hexdigest())
    elif not (ROOT / MANIFEST).is_file():
        raise ValueError("build the archive first, or run inside its extracted directory")
    if (ROOT / MANIFEST).is_file() and (ROOT / MANIFEST).read_bytes() != files[MANIFEST]:
        raise ValueError("checksum manifest differs from extracted files")
    print("verified", len(FILES), "inputs, manifest", sha256(files[MANIFEST]).hexdigest())


def compare(root):
    total = baseline = 0
    for t in TRIALS:
        def read(folder):
            return json.loads((root / folder / (t + ".json")).read_text(encoding="utf-8"))
        got, old = read(REPLAY), read(TENT)
        assert got["ok"] and old["ok"] and got["code_version"] == PORT, t
        assert old["code_version"] == "278e2022f2cf", t
        # Historical and fresh code IDs are independently pinned. All other
        # fields, including negative cases, byte digests and check counts, agree.
        assert got.keys() == old.keys()
        for field in got:
            if field not in {"code_version", "secs"}:
                assert got[field] == old[field], (t, field)
        if t in PAIRS:
            prior = read(COMPACT)
            assert prior["ok"] and prior["code_version"] == "66e033b6d78f"
            assert got["digest"] == prior["digest"], (t,"uniform")
            if t.startswith("T1-"):
                total += got["summary"]["masked_openings"]
                baseline += prior["summary"]["masked_openings"]
    assert (total, baseline) == (535054,517636)
    def scalar_rows(f):
        lines = (root/f).read_text(encoding="utf8").splitlines()
        return [v.rsplit(", ",1)[0] for v in lines if v.startswith("[PASS] ")]
    rows = scalar_rows("impl/validate/results-s11-tent.txt")
    assert len(rows)==8 and rows==scalar_rows(REPLAY+"/s11.txt")
    print("REPLAY MATCH: 15 T2 records, 12 matching uniform digests, 8 scalar cases;",
          "T1 conversions",total,"vs",baseline)


def fresh(files, numerical, lean):
    # Copy only bytes already compared against the manifest. Never extract
    # arbitrary ZIP paths, reuse a partial evaluation or edit an old result.
    with TemporaryDirectory(prefix="lamb-e-replay-", dir=HERE) as tmp:
        root = Path(tmp)
        for name, data in files.items():
            path = root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        if lean:
            subprocess.run([sys.executable, "-B", "-u", "manuscript/formal/check_arithmetic.py"],
                           cwd=root, check=True)
        if not numerical:
            return
        sys.path.insert(0, str(root / "experiments"))
        try:
            from worker_budget import budget, native_limits
        finally:
            sys.path.pop(0)
        native_limits(processes=1)  # One child at a time. Pool drivers subdivide the budget.
        import numpy as np
        print("Python", platform.python_version(), "NumPy", np.__version__, platform.system(),
              platform.machine(), "worker budget", budget(), flush=True)
        for cmd in COMMANDS:
            print("+ python", *cmd, flush=True)
            subprocess.run([sys.executable, "-B", *cmd], cwd=root, check=True)
        compare(root)


def main():
    if not __debug__:
        raise RuntimeError("enable Python assertions")
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--build", action="store_true", help="write a ZIP and verify it")
    ap.add_argument("--verify", action="store_true", help="verify the ZIP or extracted files (default)")
    ap.add_argument("--fresh", action="store_true", help="also run the full isolated replay")
    ap.add_argument("--lean", action="store_true", help="also compile and audit the Lean proofs")
    args = ap.parse_args()
    files = payload()
    if args.build:
        build(files)
    validate(files)
    if args.fresh or args.lean:
        fresh(files, args.fresh, args.lean)


if __name__ == "__main__":
    main()
