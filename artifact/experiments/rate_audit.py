"""Check a single table-law sample under T2-RATE-PLAN.md.

The inference is a uniform-randomness test, not a deterministic bound.
All accepted row verdicts are certified by integer arithmetic. BLAS,
floating point and NTRUSolve can supply hints but not acceptances.
"""
from collections import Counter
from fractions import Fraction as F
from hashlib import sha256
from math import gcd, log2
import numpy as np

import ring
from fndsa_law import norm_to_z
from rate_coins import P, ROWS, COLS, K, read

N, Q = 512, 12289
A, B = Q**2 * 2**32, 72107278641426
T = 1 << 40
MASS = [6450,6257,5712,4905,3963,3014,2157,1452,919,549,307,162,81,37,17,7,3,1]
TABLE = np.repeat(np.arange(-17,18,dtype=np.int64), MASS[:0:-1]+MASS)
PARITY = np.stack([TABLE[TABLE % 2 == i] for i in (0,1)])
assert TABLE.shape == (65536,) and PARITY.shape == (2,32768)


def central(a,b,t):
    """Exact Markov bound at p=a/b by expansion in falling factorials."""
    # Multiply by b X - a ROWS using X (X)_j = (X)_{j+1} + j (X)_j.
    c = [1]
    for d in range(K):
        c = [(b*j-a*ROWS)*(c[j] if j<=d else 0)+(b*c[j-1] if j else 0)
             for j in range(d+2)]
    acc, m = 0, 1
    for j,x in enumerate(c):
        assert x % b**j == 0
        acc += m*(x//b**j)
        m *= a*(ROWS-j)
    assert K % 2 == 0 and acc > 0
    return F(acc,(b*t-a*ROWS)**K)


def tail_check():
    assert ROWS*3 < 50*2650 and ROWS > 50*128
    lower, upper = central(3,50,2650),central(1,50,128)
    for label, x in (("good",lower), ("late bad",upper), ("sum",lower+upper)):
        assert 0 < x < F(1,2**150)
        print("uniform-coin error log2",label,log2(x.numerator)-log2(x.denominator))
    for label, a in (("T2",F(982,1000)), ("recovery",F(1))):
        g,bad = F(3,50),F(1,50)
        u = (1-F(1,2**218))*g*a
        # Failure requires 64 starts without success, or 16 spent
        # reservations without success. Analyse each uncapped IID stream.
        fail = (1-u)**64+(1-a*g/(g+bad))**16
        print(label,"fresh honest delivery lower under rate thresholds",float(1-fail))
        assert 1-fail > F(980 if a==1 else 979,1000)


def points(coeff):
    """Evaluate 1025 polynomials by a radix-two transform modulo 65537."""
    assert (P, ROWS, K, COLS) == (65537,32768,160,1025)
    assert pow(3, (P-1)//2, P) == P-1  # order P-1, hence P prime
    assert pow(9, ROWS//2, P) == P-1
    br = [int(format(i,"015b")[::-1],2) for i in range(K)]
    tw = np.array([pow(9,j,P) for j in range(ROWS//2)],dtype=np.int64)
    out = np.empty((ROWS,COLS),dtype=np.int32)
    for start in range(0,COLS,25):
        a = np.zeros((ROWS,25),dtype=np.int64)
        a[br] = coeff[:,start:start+25]
        for j in range(15):
            h = 1<<j
            block = a.reshape(-1,2*h,25)
            even = block[:,:h,:].copy()
            odd = block[:,h:,:]*tw[::ROWS//(2*h),None]
            block[:,:h,:] = (even+odd) % P
            block[:,h:,:] = (even-odd) % P
        out[:,start:start+25] = a
    for i in (0,1,2,343,512,11009,ROWS-1):
        direct = np.zeros(COLS,dtype=np.int64)
        for row in coeff[::-1]:
            direct = (direct*pow(9,i,P)+row) % P
        assert np.array_equal(out[i],direct)
    assert out.min() >= 0 and out.max() <= P-1
    print("evaluation SHA256 int32-le",sha256(out.astype("<i4",copy=False).tobytes()).hexdigest())
    return out


def proposal(row):
    words = row[row < 65536]
    if len(words)<1024:
        return None
    words = words[:1024].reshape(2,N)
    v = TABLE[words]
    odd = 1-v[:,:-1].sum(axis=1)%2
    v[:,-1] = PARITY[odd,words[:,-1]%32768]
    assert (v.sum(axis=1)%2 == 1).all()
    return v


def adj(a):
    return np.r_[a[0],-a[:0:-1]]


def mul(x,y):
    """An int64 accumulation is exact even before negacyclic folding."""
    assert x.dtype == y.dtype == np.int64 and len(x)==len(y)==N
    assert N*int(abs(x).max())*int(abs(y).max()) < (1<<63)
    v = np.convolve(x,y)
    v[:N-1] -= v[N:]
    return v[:N]


def verdict(row):
    fg = proposal(row)
    if fg is None:
        return "U short row"
    if (fg*fg).sum()>16822:
        return "E norm"
    f,g = fg
    fs,gs = adj(f),adj(g)
    D = mul(f,fs)+mul(g,gs)
    # Hint only. Certify D*u = T + r. At every embedding,
    # (T-||r||_1)/D(z) <= Re(u(z)) <= (T+||r||_1)/D(z).
    guess = np.rint(ring.ifft(T/ring.fft(D)))
    if not np.all(np.isfinite(guess)) or max(abs(guess)) >= (1<<32):
        return "U inverse"
    u = guess.astype(np.int64)
    r = mul(D,u).tolist()
    r[0] -= T
    e = sum(map(abs,r))
    if e >= T:
        return "U residual"
    if A*int(u[0]) >= B*(T+e):
        return "E ortho"
    f,g = f.tolist(),g.tolist()
    a = norm_to_z(f)
    if a % Q == 0:
        return "E inv"
    if A*int(u[0]) >= B*(T-e):
        return "U ortho"
    if gcd(a,norm_to_z(g))!=1:
        return "U resultants"
    # The equation and canonical cell are both checked independently of
    # how the solver obtained its proposal for the completion.
    x,y = ring.ntru_solve(f,g,Q)
    if max(map(abs,x+y))>127:
        return "U range hint"
    x,y = np.array([x,y],dtype=np.int64)
    if (mul(fg[0],y)-mul(fg[1],x)).tolist() != [Q]+[0]*(N-1):
        return "U equation"
    num = mul(x,fs)+mul(y,gs)
    # num*u = c*(T+r), so ||c||_inf <= ||num*u||_inf/(T-e).
    if 2*int(abs(mul(num,u)).max()) >= T-e:
        return "U boundary"
    return "G certified"


def range_check(unknowns,miss):
    # Exactly refine the 10 complete unresolved cells, with no change to
    # the original G,E,U verdicts. Missing rows remain excluded.
    from exact_public import determinant_adjugate
    from rate_screen import range_tail
    counts=Counter()
    outside=[]
    for i,fg in unknowns:
        f,g=fg.tolist()
        fs,gs=ring.adj(f),ring.adj(g)
        D=ring.add(ring.mul(f,fs),ring.mul(g,gs))
        n,j=determinant_adjugate(D)
        assert n>0 and ring.mul(D,j)==ring.const(n,N)
        if A*j[0]>=B*n:
            counts["early"]+=1
            continue
        a,Jf=determinant_adjugate(f)
        b,Jg=determinant_adjugate(g)
        if a%Q==0 or gcd(a,b)!=1 or sum(x*x for x in f+g)>16822:
            counts["other"]+=1
            continue
        u=pow(a,-1,b)
        v=(1-u*a)//b
        assert u*a+v*b==1
        x,y=ring.scal(-Q*v,Jg),ring.scal(Q*u,Jf)
        def num(x,y):
            return ring.mul(ring.add(ring.mul(x,fs),ring.mul(y,gs)),j)
        l=[(2*t+n)//(2*n) for t in num(x,y)]
        x=ring.sub(x,ring.mul(l,f))
        y=ring.sub(y,ring.mul(l,g))
        assert ring.sub(ring.mul(f,y),ring.mul(g,x))==ring.const(Q,N)
        assert all(-n<=2*t<n for t in num(x,y))
        high=max(map(abs,x+y))
        if high>127:outside.append(i)
        counts["range" if high>127 else "good"]+=1
        print("refined row (one-based)",i,"maximum",high)
    print("additional classifications",sorted(counts.items()),"incomplete rows",miss)
    assert sum(counts.values())==len(unknowns)==10 and miss==9
    assert counts["range"]==5
    assert outside==[286,14222,14565,27939,29445]
    range_tail(counts["range"])

def main():
    tail_check()
    coeff = np.array(read(),dtype=np.int64).reshape(COLS,K).T
    unknowns=[]
    totals = Counter()
    digest = sha256()
    for i,row in enumerate(points(coeff),1):
        result = verdict(row)
        if result.startswith('U') and result not in ('U short row','U resultants'):
            unknowns.append((i,proposal(row)))
        digest.update((result+"\n").encode("ascii"))
        totals[result] += 1
        if not i%4096:
            print(i,"rows checked",flush=True)
    out = {c:sum(x for k,x in totals.items() if k.startswith(c)) for c in "GEU"}
    assert sum(out.values()) == ROWS
    print("all verdicts",sorted(totals.items()))
    print("ordered verdicts SHA256",digest.hexdigest())
    print("fixed sample",out)
    passed = out["G"]>=2650 and out["U"]<=128
    print("prespecified rate test", "PASS" if passed else "FAIL")
    print("The inference requires a fresh uniform draw, not certified by the public data.")
    # Exact comparison for replay of the prespecified public draw, 5c31bb9.
    # Even a mismatch that still passes both thresholds must be investigated.
    assert passed and out=={"G":3044,"E":29689,"U":35}
    assert digest.hexdigest()=="6adabf9231622a2827187ee79ec170158758f7cf60fe963a0ddc344420e3ed2b"
    range_check(unknowns,totals['U short row'])
    from rate_screen import run as post_test
    post_test(out['G'],out['E'],out['U'])
    return out


if __name__=="__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    main()
