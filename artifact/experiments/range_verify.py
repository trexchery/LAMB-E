"""Replay the analytic certificate inputs for the canonical range test.

Use from the root of the extracted artifact, after the AA and AF checks.
Each stage is a fresh Python process. No optimization is requested for
any of the stored polynomial, interval or plane designs.
"""
from hashlib import sha256
from pathlib import Path
from time import perf_counter
import sys,subprocess
if not __debug__:raise RuntimeError("enable assertions")
root=Path(__file__).resolve().parents[1]

# No unchecked input tables. In addition to recomputing the tables,
# require the exact integer outputs transferred between stages.
steps=[
    ("site_clip", "upper integral of 16 mark times 1e10 67852721", "75 28 20 341469 957314"),
    ("site_excess","mark upper x1e10 r x100 h 88408930 125 3",
        "224 80 1083287068 772378 367276 23088132"),
    ("shift_common",), ("shift_flat",), ("shift_energy",), ("shift_cap",),
    ("shift_atom",), ("shift_hinge",), ("shift_marker",), ("shift_cancel",),
    ("shift_power",), ("log_shape",),
    ("shape_joint","outside x1e10 691",
        "joint transfer c a beta k cost contacts 1 26/25 2/25 46 892249 9",
        "joint transfer c a beta k cost contacts 0 1 7/100 41 302547 10",
        "joint transfer c a beta k cost contacts 1/2 1 7/100 44 269020 10"),
    ("shape_region","caps 27 425 (1, 1, 0) both slots total x1e10 6881854"),
    ("shift_pivot","ceilings 7146657 2502110 814055 243703 73778 24547"),
    ("shift_allocate","mean weight upper x1e10, log x1e6 2979228 -8118676"),
    ("diagonal_density","4444 9360 14791 20785 27398 34694"),
    ("shape_ordered",),
    ("guide_weight","PASS height 57 L1 ceiling times 1e6 1102751",
        "mass 57 dual ratio 2 origin and total in 1e9 115954440 116005732"),
    ("guide_cdf",),("guide_imbalance","[39592785, 43484355]"),
    ("guide_split_dual 0 3 4 5 1","18790814 1395916 984250 32764 21203742",
        # Lemma 61, D then C by ascending degree in units of 10^-15.
        "D,C in 1e-15 224952505523083 50931358754310 10731927616995 2000156897100 774268536465 300378316067 "
        "39734742497 49528577632176 19877105575522 8579302538832 4423801956927 859689795808",
        "D,C in 1e-15 226899218361814 51788769936734 10995510123745 2108646592516 824721289311 312260189737 "
        "40685069782 50312223776706 20359743125802 8928205852365 4611378174902 892873462657",
        "D,C in 1e-15 231964879270446 54039726769559 11685241890674 2392509258309 961664946105 345694011113 "
        "43444341266 52413494174380 21738733717945 9961842664092 5130976084857 978665697991",
        "D,C in 1e-15 225099555006443 49927200541642 10027160619863 2872510335095 1135842693968 179612430156 "
        "49801403072373 25704142606662 9880407839758 1904818052288 179612430156"),
    ("guide_switch",),
    ("guide_floor","lower cost x1e9 7484836"),
    ("radial_parts 120/1375 120/960 120/470","PASS width parts."),
    ("width_prices",), ("radial_fast",), ("width_bands",),
    ("width_errors",), ("width_diagonal",),
    ("width_total", "5 5 10 19579996 1307767 620311 21508073 25760428 62671508"),
    ("width_reverse","PASS second grid summation"),
    ("width_shared","18 plain rest one-slot x1e12 700 550 182688930"),
    ("width_subbands","weight upper x1e9 781262782 242781518 78706055",
       "18481408 1209491 570031 20260928 24301269 64012188",
       "AN cells, thresholds, switches, exclusions and six ceilings verified 47066 178908 320622 5769 9982 7686"),
    ("width_revisit","PASS second three-band traversal on shared inputs.")
]


def replay(name,*need):
    prog,*args=name.split()
    path=Path('experiments',prog+'.py')
    proc=subprocess.run([sys.executable,'-B','-Werror','-u',str(path),*args],
            cwd=root,stderr=subprocess.STDOUT,stdout=subprocess.PIPE)
    output=proc.stdout.decode('utf8',errors='replace')
    if proc.returncode or any(s not in output for s in need):
        print(output,flush=True)
        raise RuntimeError('failure in '+name+' or transferred bounds differ')
    print('ok',name,sha256((root/path).read_bytes()).hexdigest(),flush=True)
    if prog=="radial_parts":
        versions=[line for line in output.splitlines() if line.startswith("radial compiler ")]
        assert versions
        print("  radial_enclose.cpp",sha256((root/'experiments/radial_enclose.cpp').read_bytes()).hexdigest())
        for line in sorted(set(versions)):print(" ",line,flush=True)
    for pattern in need:print('  verified',pattern,flush=True)


def main():
    from worker_budget import budget, native_limits
    native_limits(processes=1)  # The stages below are serial.
    print("range worker budget",budget(),flush=True)
    now=perf_counter()
    if len(sys.argv)>1:raise RuntimeError('usage: python experiments/range_verify.py')
    for n,line in enumerate(steps,1):
        print('step',n,'of',len(steps),'elapsed',round(perf_counter()-now,2),'s',line[0],flush=True)
        replay(*line)
    print('PASS range inputs, comparisons and separate grid. Seconds',round(perf_counter()-now,1))


if __name__=='__main__':main()
