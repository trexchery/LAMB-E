"""Recheck the finite LAMB-E lemmas in an isolated Lean 4.36.0 build.

Supply LAMBE_LEAN and LAMBE_LEAN_PATH together for a different installation.
No fetch or library build is attempted. The project source is never loaded
from a previously compiled object.
"""
from hashlib import sha256
import os
from pathlib import Path
import platform
import re
import subprocess
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parent
DECLS = (
    "kept_fiber", "volume_pos", "sum_reflect", "fluctuation_product",
    "fluctuation_square", "tent_error", "collision_of_pointwise", "tent_offsets",
    "censor_bound", "stopped_loss", "likelihood_increment",
    "recovery_factor", "recovery_exact", "discard_bounds", "hellinger_split",
    "linear_majorant", "ring_majorant", "major_power", "memo_power",
    "marked_sites", "product_sandwich", "energy_segment", "energy_lower",
    "hit_sandwich", "site_prices",
    "reject_zero", "reject_step", "prefix_mixture", "prefix_early",
    "entry_price", "triangle_price", "paired_lift", "grid_floor",
    "grid_projection", "guide_square", "guide_progress", "guide_interval",
    "clip_majorant", "supported_loss", "range_floor",
    "selected_mean", "four_prices", "range_sum", "range_thresholds",
    "residual_unique", "triple_fibre", "triple_fixed", "triple_flip",
)


def lean_command(lean):
    threads = int(os.environ.get("ANY_CHECK_JOBS") or "4")
    if threads < 1:
        raise ValueError("ANY_CHECK_JOBS must be positive")
    return [lean, "--threads=" + str(threads)]


def tools():
    if "LAMBE_LEAN" in os.environ or "LAMBE_LEAN_PATH" in os.environ:
        return Path(os.environ["LAMBE_LEAN"]).resolve(),os.environ["LAMBE_LEAN_PATH"]
    cache = Path(os.environ.get("DRILL_DESK_FORMAL_TOOLS",
                                Path.home()/".cache"/"lambe-formal-tools"))
    sysdir = {"Darwin":"darwin_aarch64", "Windows":"windows"}.get(platform.system())
    if not sysdir:
        raise RuntimeError("set LAMBE_LEAN and LAMBE_LEAN_PATH")
    exe = "lean.exe" if sysdir=="windows" else "lean"
    lean = cache/("lean-4.36.0-"+sysdir)/"bin"/exe
    lake = cache/"aeneas"/"backends"/"lean"/".lake"
    manifest = lake.parent / "lake-manifest.json"
    if manifest.is_file():
        print("Reference Lake manifest SHA256", sha256(manifest.read_bytes()).hexdigest(), flush=True)
    packages = ("mathlib","batteries","Qq","aesop","proofwidgets",
                "importGraph","LeanSearchClient","plausible")
    lib = Path("build/lib/lean")
    paths = [lake/lib]+[lake/"packages"/p/".lake"/lib for p in packages]
    return lean,os.pathsep.join(map(str,paths))


def audit(names,result):
    allowed = {"propext","Classical.choice","Quot.sound"}
    lines = result.strip().splitlines()
    if len(lines)!=len(names):
        raise RuntimeError("unexpected axiom audit output")
    for name,line in zip(names,lines):
        if line=="'"+name+"' does not depend on any axioms":
            continue
        prefix = "'"+name+"' depends on axioms: ["
        if not line.startswith(prefix) or not line.endswith("]"):
            raise RuntimeError(line)
        for ax in line[len(prefix):-1].split(", "):
            if ax not in allowed:
                raise RuntimeError("unapproved dependency of "+name+": "+ax)


def negative_tests():
    name = "LambeTent.fixture"
    for value in ("", "'wrong' does not depend on any axioms",
                  "'"+name+"' depends on axioms: [Classical.choice, sorryAx]",
                  "'"+name+"' depends on axioms: [Quot.sound, Lib.unsound]"):
        try:
            audit([name],value)
        except RuntimeError:
            continue
        raise AssertionError("accepted invalid report "+value)
    print("PASS report rejection tests")


def compile_tent(lean,tmp,env):
    source = (ROOT/"LambeTent.lean").read_bytes()
    print("Lean", lean_command(lean)[1], flush=True)
    print("LambeTent.lean",sha256(source).hexdigest(),flush=True)
    found = tuple(re.findall(r"^theorem (\w+)", source.decode("utf8"), re.MULTILINE))
    if found != DECLS:
        raise RuntimeError("unexpected theorem inventory "+str(found))
    (tmp/"LambeTent.lean").write_bytes(source)
    subprocess.run([*lean_command(lean),"-o","LambeTent.olean","LambeTent.lean"],cwd=tmp,env=env,check=True)
    names = ["LambeTent."+x for x in DECLS]
    script = "import LambeTent\n"+"".join("#print axioms "+x+"\n" for x in names)
    (tmp/"Verify.lean").write_text(script,encoding="utf8")
    proc = subprocess.run([*lean_command(lean),"Verify.lean"],cwd=tmp,env=env,
                          stdout=subprocess.PIPE,text=True,encoding="utf8")
    result = proc.stdout
    print(result,flush=True)
    proc.check_returncode()
    audit(names,result)
    print("PASS",len(names),"named statements, ordinary kernel axiom set")


def main():
    negative_tests()
    lean,libs = tools()
    version = subprocess.check_output([lean,"--version"],text=True)
    print(version.strip())
    if "version 4.36.0," not in version:
        raise RuntimeError("require the pinned Lean version")
    with TemporaryDirectory(prefix="lambe-proof-") as d:
        tmp = Path(d)
        env = dict(os.environ, LEAN_PATH=str(tmp)+os.pathsep+libs)
        compile_tent(lean,tmp,env)


if __name__=="__main__":
    main()
