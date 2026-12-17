"""Check the arithmetic, probability and security components from source in an isolated directory."""
from hashlib import sha256
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parent
from verify import tools, negative_tests, compile_tent, lean_command

MODULES = (
    "Wings/MaskedBezout",
    "LambeFormal/CanonicalCorrection",
    "LambeFormal/CarryFusion",
    "LambeFormal/FloorGrid",
    "LambeFormal/Descent",
    "LambeFormal/NtruCanonical",
    "LambeFormal/CorrectionCircuit",
    "LambeFormal/Negacyclic",
    "LambeFormal/NormTower",
    "LambeFormal/RealNorm",
    "LambeFormal/CanonicalSolution",
    "LambeFormal/Spectrum",
    "LambeFormal/Resultants",
    "LambeFormal/ResultantEmbeddings",
    "LambeFormal/TrapdoorKernel",
    "LambeFormal/CarryPropagation",
    "LambeFormal/FusedCompletion",
    "LambeFormal/GramBounds",
    "LambeFormal/FixedPoint",
    "LambeFormal/NewtonBounds",
    "LambeFormal/OrthogonalTest",
    "LambeFormal/ExactCorrection",
    "LambeFormal/ReductionPasses",
    "LambeFormal/OpeningCompletion",
    "LambeFormal/LimbConvolution",
    "LambeFormal/FiniteMask",
    "LambeFormal/RingLift",
    "LambeFormal/TowerBounds",
    "LambeFormal/SplitAdjugate",
    "LambeFormal/PrimeCertificate",
    "LambeFormal/CorrectionField",
    "LambeFormal/CorrectionTransforms",
    "LambeFormal/FieldCarries",
    "LambeFormal/FieldCompletion",
    "LambeFormal/LimbRepresentation",
    "LambeFormal/SplitCorrection",
    "LambeProbability/Proposal",
    "LambeProbability/RadialExp",
    "LambeProbability/CellRepresentatives",
    "LambeProbability/SecurityBudget",
    "LambeProbability/Acceptance",
    "LambeProbability/Sampling",
    "LambeProbability/Competing",
    "LambeProbability/Discard",
    "LambeProbability/DeliveryBudget",
    "LambeProbability/Stopped",
    "LambeNext/Acceptance",
    "LambeNext/Sampling",
    "LambeNext/Reservation",
    "LambeNext/Controllers",
    "LambeNext/Residue",
    "LambeNext/Inverse",
    "LambeNext/FirstBox",
    "LambeClosure/RingMask",
    "LambeClosure/RingNorm",
    "LambeClosure/RangeReplay",
    "LambeClosure/DivisorTest",
    "LambeClosure/CosetCount",
    "LambeClosure/RecoveryLoop",
    "LambeClosure/CanonicalRecovery",
    "LambeClosure/RingHalf",
    "LambeClosure/CountableMask",
    "LambeClosure/ScalarMask",
    "LambeClosure/GramWidth",
    "LambeClosure/RingObservation",
    "LambeFormal/Audit",
)


def check_rejections(lean,wd,env):
    # Compile fixtures after all genuine proofs. They are not imported back
    # into those modules, and never leave the temporary directory.
    for i,(body,expected) in enumerate((
        ("axiom forged : False","forbidden custom axiom"),
        ("theorem forged : False := by sorry","sorryAx"),
    )):
        name = "Invalid"+str(i)
        source = wd/(name+".lean")
        source.write_text(body+"\n",encoding="utf8")
        subprocess.run([*lean_command(lean),"-o",name+".olean",source.name],cwd=wd,env=env,
                       stdout=subprocess.PIPE,check=True)
        check = wd/"Reject.lean"
        check.write_text("import LambeFormal.Audit\nimport "+name+"\n"
                         "run_cmd auditLambeModules [`"+name+"]\n",encoding="utf8")
        proc = subprocess.run([*lean_command(lean),check.name],cwd=wd,env=env,text=True,
                              stdout=subprocess.PIPE,stderr=subprocess.STDOUT,encoding="utf8")
        if proc.returncode==0 or "AUDIT FAILURE" not in proc.stdout or expected not in proc.stdout:
            print(proc.stdout)
            raise RuntimeError("negative control did not fail as expected")
        print("PASS rejected",expected)


def run():
    negative_tests()
    lean,libs = tools()
    v = subprocess.check_output([lean, "--version"], text=True)
    print(v.strip(),flush=True)
    if "version 4.36.0," not in v:
        raise RuntimeError("expected Lean 4.36.0")
    expected = {x+".lean" for x in MODULES} | {"LambeTent.lean"}
    if expected != {x.relative_to(ROOT).as_posix() for x in ROOT.rglob("*.lean")}:
        raise RuntimeError("unexpected sources")
    failed = []
    with TemporaryDirectory(prefix="lambe-check-") as d:
        wd = Path(d)
        env = dict(os.environ, LEAN_PATH=str(wd)+os.pathsep+libs)
        compile_tent(lean,wd,env)
        for mod in MODULES:
            f = mod+".lean"
            data = (ROOT/f).read_bytes()
            print(f,sha256(data).hexdigest(),flush=True)
            (wd/f).parent.mkdir(parents=True,exist_ok=True)
            (wd/f).write_bytes(data)
            if failed and mod=="LambeFormal/Audit":
                print("skipping aggregate audit due to earlier errors")
                break
            proc = subprocess.run([*lean_command(lean),"-o",mod+".olean",f],cwd=wd,env=env)
            if proc.returncode:
                failed.append(f)
        if not failed:
            check_rejections(lean,wd,env)
    if failed:
        raise SystemExit("did not compile: "+", ".join(failed))
    print("PASS finite, arithmetic and probability modules and aggregate audit")


if __name__ == "__main__":
    run()
