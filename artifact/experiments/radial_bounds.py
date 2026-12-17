"""Driver and final polynomial ceilings for the interval radial grid.
The executable lives in a temporary directory for one invocation only.
"""
from functools import lru_cache
from math import comb
from fractions import Fraction as F
from pathlib import Path
from tempfile import TemporaryDirectory
from subprocess import run
import shutil
from shift_common import E,ceilfrac
from radial_grid import test

if not __debug__:raise RuntimeError("enable assertions")

DEN=10**10
W=1<<48


def launch(sets,panels=False,parts=False):
    assert not parts or panels
    # Parameters are integral, as are all the returned coefficient bounds.
    payload=[str(len(sets))]
    for params,rates,rows in sets:
        assert all(type(x) is int for line in [params,rates,*rows] for x in line)
        assert all(len(row)==6 for row in rows) and len(params)==3
        payload+=[" ".join(map(str,[len(rows),len(rates),*params])),
                  " ".join(map(str,rates)),*[" ".join(map(str,r)) for r in rows]]
    with TemporaryDirectory() as td:
        src=Path(__file__).with_name("radial_enclose.cpp")
        target=Path(td)/"enclose"
        cc=shutil.which('clang++') or shutil.which('g++')
        assert cc
        compiler=run([cc,"--version"],check=True,capture_output=True,text=True).stdout.splitlines()[0]
        flags=["-DPANELS"] if panels else []
        if parts:flags.append("-DWIDTH_PARTS")
        flags+=["-std=c++17","-O3","-Wall","-Wextra","-Werror",
                "-fno-fast-math","-ffp-contract=off"]
        print("radial compiler",compiler,*flags,flush=True)
        run([cc,*flags,str(src),"-o",str(target)],check=True)
        task=run([str(target)],input="\n".join(payload)+"\n",text=True,stdout=-1,check=True)
    data=[list(map(int,s.split())) for s in task.stdout.splitlines()]
    assert len(data)==(3 if parts else 1)*(3 if panels else 1)*sum(len(a)*len(b) for _,a,b in sets)
    assert all(len(v)==14 for v in data)
    it=iter(data)
    if parts:
        return [[[[[next(it) for _ in range(3)] for _ in rates] for _ in range(3)] for _ in rows] for _,rates,rows in sets]
    if panels:
        return [[[[next(it) for _ in range(3)] for _ in rates] for _ in rows] for _,rates,rows in sets]
    return [[[next(it) for _ in rates] for _ in rows] for _,rates,rows in sets]


@lru_cache(None)
def envelope():
    # Bernstein controls of u^j times an upper chord in u^2.
    n=32
    L=[]
    e=[F(ceilfrac(E(-F(i*i,n*n))*W),W) for i in range(3*n//2+1)]
    for i in range(3*n//2):
        a,b=F(i,n),F(i+1,n)
        c=(e[i]-e[i+1])/(b*b-a*a)
        h=e[i]+c*a*a
        def control(j,k):
            def value(l):
                return sum(F(comb(l,r)*comb(6-l,k-r),comb(6,k))*a**(l-r)*b**r
                           for r in range(min(l,k)+1) if k-r<=6-l)
            return ceilfrac(W*(h*value(j)-c*value(j+2)))
        L.extend(tuple(control(j,k) for j in range(5)) for k in range(7))
    return L


def price(a):
    a=[max(0,v) for v in a]
    assert all(type(x) is int for x in a)
    return (max(sum(p*q for p,q in zip(z,a)) for z in envelope())+W-1)//W


def damped(row):
    a,b,c,d,e,*K=row
    assert len(K)==9
    J=max(price([a,0,c,0,e]),price([b,0,d,0,e]))
    def controls(i):
        def interp(j):return ((2-i)*K[j]+i*K[j+1]+1)//2
        return [K[i],interp(3),interp(5),K[7],K[8]]
    V=max(price(controls(i)) for i in range(3))
    assert J>0 and V>0
    return J,V


def common():
    # Exponents used in the strip and the interval exponential.
    test()
    from math import factorial
    assert E(F(5,8))*F(5,8)**21/factorial(21)<F(1,2**74)
    from shift_common import expc,pi
    assert expc(-640)<F(1,2**900) and F(2,pi)<F('.64')
    assert F(3141592653589793,10**15)<pi<pi+F('1e-23')<F(3141592653589794,10**15)
    assert 64/(4*F(134569,8192))<1
    # h/(e^h-1) < 1 for either left tail.

def main():
    common()
    import numpy as np
    from shift_derivative_screen import pick,deriv,plans,v
    # Selection only, and an independent floating sanity test at the midpoint.
    params=(160000,1140000,2160000)
    rates=[-240000,0,180000]
    x=np.array([2**-40,.0001,.002,.011,.041,.13,.25,.4,.7,1.,2.,8.,40.,300.])
    t=.00008+.0024*np.exp(-.75*x)
    p,_=pick(x,.16,2.16,1.14,t,plans[2],.22,.1)
    _,_,L,R=deriv(x,.16,2.16,1.14,p,t)
    def data(z):
        return [(max(1,int(a*(1-z)*2**40)),int(np.ceil(a*(1+z)*2**40)),
                 int(round(b/a*2**30)),int(round(l*2**30)),int(round(r*2**30)),
                 int(u*10**9)) for a,b,l,r,u in zip(x,p,L,R,t)]
    rows=[data(z) for z in [0.,.001,.005,.01]]
    raw=launch([(params,rates,S) for S in rows])
    for index,S in enumerate(raw):
        D=np.array([[damped(row) for row in sub] for sub in S])/DEN
        print("width group",index,flush=True)
        y=D[:,1]
        print("mass ceiling, 4vJ/K lower diagnostic",np.round(np.array([y[:,0],4*v*y[:,0]/y[:,1]]),6),flush=True)
        assert all(a>0 for a in D.flat)
        for j,h in enumerate(rates):
            J,K,_,_=deriv(x,.16,2.16,1.14,p,t,h/1.e6)
            print("slope",h,"min ratios vs sampled gamma endpoint",
                  round(min(D[:,j,0]/J),7),round(min(D[:,j,1]/K[0]),5))
            assert min(D[:,j,0]/J)>.999 and min(D[:,j,1]/K[0])>.999
    print("Finite sample cells only. No full coverage claim.")


if __name__=="__main__":
    main()
