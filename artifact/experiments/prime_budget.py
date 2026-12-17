"""Appendix T. A log-budget recursion for many prime ideal factors.
All bounds use integers. Printed decimal probabilities are diagnostics.
"""
from math import isqrt
from proposal_mass import primes

S = 1 << 96
T = 335


def ceildiv(a, b):
    assert a >= 0 and b > 0
    return (a+b-1)//b


def reciprocals():
    u = [0]*(T+1)
    # Sieve the progression 1024 j + 1 up to 2^33. For each odd prime
    # start at the first member in its residue class at least p^2.
    n = 1 << 23
    a = bytearray([1])*n
    a[0] = 0
    for p in primes(isqrt(2**33)):
        if p == 2:
            continue
        lo = ceildiv(p*p-1, 1024)
        j = lo+((-pow(1024, -1, p)-lo) % p)
        if j < n:
            a[j::p] = bytes(1+(n-1-j)//p)
    assert sum(a[:1<<16]) == 7765 and a.index(1) == 12
    for j in range(1, n):
        if a[j]:
            p = 1024*j+1
            u[p.bit_length()] += ceildiv(S*512, p)
    # The explicit theta estimate for 1024 applies above 8e9.
    assert 2**33 > 8*10**9
    # log(2)>0.69 by the atanh series.
    assert 200*(27+1) > 69*81
    # For j>=33, end errors and integral error together <= 4/j^2.
    assert 512*(2*100**2*33+100*69*33+100**2) < 4*840*69**2*33
    for b in range(34, T+1):
        j = b-1
        u[b] += ceildiv(S*(j+4), j*j)
    # All residue degrees >1. Over the rational primes above 2^20
    # use integral tails over all integers, for each bin separately.
    ds = [1 << k for k in range(1, 9)]
    for p in primes(2**20):
        if p == 2 or p % 1024 == 1:
            continue
        d = next(t for t in ds if pow(p, t, 1024) == 1)
        q = p**d
        if q.bit_length() <= T:
            u[q.bit_length()] += ceildiv(S*(512//d), q)
    for b in range(41, T+1):
        for d in ds:
            k = max(20, (b-1)//d)
            u[b] += ceildiv(S*(512//d), (d-1) << (k*(d-1)))
    assert not any(u[:14])
    print("diagnostic linear primes", sum(a), "reciprocal bound", sum(u)/S)
    return u


def price(u, r, B=3306):
    # B bounds log2 N(f). The sum of r upper bin endpoints is <= B+r.
    # Node (k,z) has k distinct factors with sum of endpoints z.
    # Stop or extend by one ideal, whichever has lower certified cost.
    last = [S]*(T+1)
    for k in reversed(range(min(T//14, r))):
        curr = [S]*(T+1)
        for z in range(14*k, T+1):
            if k == 0 and z:
                break
            total = val = 0
            for h in range(15, T-z+1):
                total += u[h-1]*last[z+h-1]
                val += total
                den = h*(r-k) - (B+r-z)
                if den > 0:
                    curr[z] = min(curr[z], ceildiv(val, den*S))
        last = curr
    return last[0]


def bound(u, r):
    # Throw away N >= 2^3306 before applying the likelihood bound.
    e = price(u, r)
    # Theorem 29 with odd parity imposed and index <= 2^336.
    assert 33*336 < 32*(360-13)
    return (S >> 26)+(S >> 30)+ceildiv(2*((1 << 13)+1)*e, 1 << 13)


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    u = reciprocals()
    for r, lim in [[24,32254],[28,5935],[32,1062],[34,427],[36,169],[38,67],[40,26],[44,4]]:
        assert bound(u, r)*10**6 < lim*S
        print("PASS", r, "prime ideals or more, upper bound", lim, "millionths")
