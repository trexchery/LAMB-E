"""First-hit small-prime cover with variable responsibility.
Only the earlier Appendix T census and the stated ideal bound are used.
"""
from shape_divisors import (T,d,lo,F,cut,ceildiv,ceilfrac,census,S,terminals,E,
                            constant_checks,pi,v)
from functools import lru_cache

if not __debug__:raise RuntimeError("enable assertions")


def threshold(u,M,amount,degree=64,limit=None):
    """degree-log-excess >= amount. Contributions only count distinct primes."""
    assert degree>0 and amount>0
    hi=int(F(degree)/lo)+1
    assert hi<=T
    # Scale charges uniformly using the rational lower log 2.
    w=lo.denominator
    U=lo.numerator
    def weight(b):return w*degree-(b-1)*U
    assert weight(hi)>0 and weight(hi+1)<=0
    @lru_cache(None)
    def solve(k,z):
        need=amount*w-((degree*w+U)*k-z*U)
        if need<=0:return M[z]
        left=limit-k if limit else None
        if left is not None and need>left*weight(14):return 0
        best=M[z]
        if z+hi>T and left is None:return best
        # w'=max(w_i-c,0), total >= need - c*left.
        v=h=0
        for b in range(14,1+min(hi,T-z)):
            item=u[b]*solve(k+1,z+b)
            v+=item*weight(b)
            h+=item
            if left is not None:
                c=max(0,weight(b+1))
                d0=need-c*left
                if d0>0:
                    best=min(best,ceildiv(v-c*h,d0*S))
        if z+hi<=T:
            best=min(best,ceildiv(v,need*S))
        return best
    return solve(0,0)


def main():
    constant_checks()
    assert E(lo)<2
    u=census()
    M=terminals()
    for degree in [64,48,80]:
        for a in [220,250,275,300,325,350,375,400,425,450]:
            rows=[]
            for limit in [None,29]:
                v0=threshold(u,M,a,degree,limit)
                rows.append(ceildiv(v0*10**9,S))
            print("degree s, unrestricted and omega<=29 x1e9",degree,a,*rows,flush=True)
    print("Odd one-slot measure at rate one only. No fifth-test claim.")


if __name__=="__main__":main()
