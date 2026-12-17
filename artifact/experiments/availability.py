"""Delivery given the parent mass. Exact implications, no claim of a rate.

The 32,768-row test, its two nulls and its original coins are untouched.
Use the established ring inequality from Appendix A and Theorem 23's
upper bound. All statements are for fresh uninterrupted honest sessions.
"""
from fractions import Fraction as F
from math import comb, isqrt


def late():
    L = 31*2**3596
    small = [p for p in range(3, 100, 2)
             if all(p%d for d in range(2, isqrt(p)+1))]
    assert len(small) == 24
    bad = F(1, 64)+sum((F(1, p)+F(1, L))**6 for p in small)+F(64, 5*100**5)
    wait = F(sum(comb(12, j)*31**(12-j) for j in range(7, 13)), 32**12)
    # Theorem 5's two-way bound in tent_bounds gives w0 < 2^-134.
    a = (1-bad)*(1-wait)*F("0.999980")*(1-F(1, 2**134))
    print("uniform ring bound, scalar union and waiting, finite late minimum x10^9",
          a*10**9//1)
    assert a > F("0.98290")


def check():
    accepted = F("0.059619")
    early_ceiling = F("0.12013")
    for a, goal in ((F("0.98290"), F("0.979009")), (F(1), F("0.980419"))):
        u = (1-F(1, 2**218))*a*accepted
        v = a*accepted/early_ceiling
        lower = 1-(1-u)**64-(1-v)**16
        assert lower > goal
        print("late", a, "delivery lower x10^9", lower*10**9//1)
    # For each lower endpoint give distinct sufficient budgets for the
    # full mass and the separate upper bound on late-bad starts.
    assert F(".064619")-F(".005") == accepted
    assert F(".064619")-F(".046963") == F(".017656")
    assert F(".00311926")+F(".01688074") == F(".020")
    for label, x in (("Theorem 23 baseline", F(".064619")),
                     ("Theorem 43", F(".08675"))):
        cuts = [x-y for y in (accepted, F(".06"), F(1, 16))]
        print(label, "sufficient range losses x10^6", [int(u*10**6) for u in cuts])
    # Only arithmetic implications. No assumption about the fifth test.
    now=F(".08675")
    assert [now-y for y in (accepted,F(".06"),F(1,16))]==[
        F(".027131"),F(".02675"),F(".02425")]
    assert F(".000647")+F(".019353")==F(".02")
    for j,x in ((18,F(".012123875")),(17,F(".02267075"))):
        assert F(".001577")+F("2764.8")/2**j==x
        assert x <= (F(".019353") if j==18 else F(".02425"))
    print("PASS implications only. No measured or asserted full rate.")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    late()
    check()
