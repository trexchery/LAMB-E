"""Checks common to both kernels and the joint-law lower bound in Appendix F.
The historical checks for a single mask kernel are intentionally not imported as T2 checks.
"""
from fractions import Fraction as F
from math import log2
import public_acceptance
import real_check


def joint_floor():
    # Condition on all first residues. The two blinder values are r and q-r.
    n, q = 512, 12289
    z = pow(11,12,q)
    H = {pow(z,i,q) for i in range(2*n)}
    assert len(H)==2*n and pow(z,n,q)==q-1
    remaining, sums = set(range(1,q)),[]
    while remaining:
        x = min(remaining)
        coset = {x*h % q for h in H}
        assert coset <= remaining and len(coset)==1024
        sums.append(sum(min(y,q-y) for y in coset))
        remaining -= coset
    assert len(sums)==12 and min(sums)==2982866
    assert q**(2*265)>16822**n and n-264 == 248
    bound = n*2935*(q-1)*(F(1,2**175)+F(q,2**188))
    assert bound < F(1,2**139)
    delta = (1-F(1,2**140))*F(min(sums),2048)*(F(n,2**175)+F(248*q,2**189))
    assert delta**20 * 2**3101 > 1
    print("coset sums",sums)
    print("joint hidden-key and integer openings log2 lower", log2(delta), "> -155.05")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    real_check.analytic()
    real_check.witness()
    public_acceptance.acceptance()
    joint_floor()
    print("PASS shared inequalities and joint-law lower bound")
