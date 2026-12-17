"""Standalone public-solver certificate for Appendix A. Never called on a secret handle."""
from hashlib import shake_256, sha256
from math import gcd
import ring

N = 512
M = 2**26 - 4151


def determinant_adjugate(a):
    """a * J(a) = N(a), with all polynomial products reduced modulo X^n+1."""
    if len(a) == 1:
        return a[0], [1]
    det, upper = determinant_adjugate(ring.field_norm(a))
    return det, ring.mul(ring.galois_conjugate(a), ring.lift(upper))


def public_solution(a, b):
    if len(a) != len(b) or len(a) != N or any(not -M <= t < M for t in a+b):
        raise ValueError("outside the public inner box")
    da, ja = determinant_adjugate(a)
    db, jb = determinant_adjugate(b)
    if gcd(da, db) != 1:
        return None
    if db == 0:
        u, v = 1, 0
    else:
        u = pow(da, -1, db)
        v = (1-u*da)//db
    assert u*da + v*db == 1
    x0, y0 = ring.scal(u, ja), ring.scal(v, jb)
    gram = ring.add(ring.mul(a, ring.adj(a)), ring.mul(b, ring.adj(b)))
    d, j = determinant_adjugate(gram)
    assert d > 0 and ring.mul(gram, j) == ring.const(d, N)
    raw = ring.sub(ring.mul(x0, ring.adj(b)), ring.mul(y0, ring.adj(a)))
    num = ring.mul(raw, j)
    k = [(2*t+d)//(2*d) for t in num]
    assert all(-d <= 2*(t-c*d) < d for t, c in zip(num, k))
    x = ring.sub(x0, ring.mul(k, b))
    y = ring.add(y0, ring.mul(k, a))
    if not ring.is_one(ring.add(ring.mul(a, x), ring.mul(b, y))):
        raise ArithmeticError("public identity failed")
    if sum(map(abs, x+y)) > 2**48:
        return None
    # Sufficient, exact certificate for H(z) >= 1 on the test fixtures.
    return x, y, sum(map(abs, j)) <= d


def schoolbook(a, x):
    answer = [0]*N
    for i, u in enumerate(a):
        for j, v in enumerate(x):
            answer[(i+j) % N] += (-1 if i+j >= N else 1)*u*v
    return answer


def fixture(index):
    # Public deterministic inputs, not a claim of random draws or a frequency estimate.
    stream = shake_256(b"LAMB-E / Appendix A / " + index.to_bytes(2, "big")).digest(4*N)
    return [(int.from_bytes(stream[i:i+4], "big") % 2**27)-2**26 for i in range(0, 4*N, 4)]


def run():
    one, zero = ring.const(1, N), ring.const(0, N)
    assert public_solution(one, one) == (zero, one, True)
    assert public_solution(zero, one) == (zero, one, True)
    assert public_solution(one, zero) == (one, zero, True)
    assert public_solution([1, 1]+[0]*(N-2), [1, -1]+[0]*(N-2)) is None
    print("PASS units, zero on either side and a common prime")
    prior = []
    for i in range(24):
        b = fixture(i)
        if any(t < -M or t >= M for t in b):
            continue
        for index, a in prior:
            sol = public_solution(a, b)
            if sol is None:
                continue
            x, y, certified = sol
            assert certified and sum(map(abs, x+y)) < 2**44
            assert ring.add(schoolbook(a, x), schoolbook(b, y)) == one
            digest = sha256(",".join(map(str, a+b+x+y)).encode("ascii")).hexdigest()
            print("PASS dense pair", index, i, "size", sum(map(abs, x+y)), "SHA-256", digest)
            return
        prior.append((i, b))
        if len(prior) == 16:
            break
    raise AssertionError("fixture gave no eligible pair")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    run()
