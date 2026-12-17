"""Appendix L. Exact arithmetic for part of the proposal mass.
No floating-point probability comparisons, FFT, empirical rates or outside packages.
"""
from fractions import Fraction as F
from hashlib import sha256
from math import comb, factorial, isqrt

n, q, C = 512, 12289, 16822
weights = [6450,6257,5712,4905,3963,3014,2157,1452,919,549,307,162,81,37,17,7,3,1]
counts = [weights[0]]+[2*w for w in weights[1:]]
eta = F(1,10000)
small, uniform = F(2,10**16), F(21,10**13)


def shortness():
    # P^n = V, P V' = n P' V. Every retained coefficient is exact.
    assert sum(counts) == 65536 and sum(counts[1::2]) == 32768
    V = [counts[0]**n]
    for k in range(1,C+1):
        a = sum(((n+1)*j*j-k)*counts[j]*V[k-j*j] for j in range(1,min(17,isqrt(k))+1))
        c,r = divmod(a,counts[0]*k)
        assert not r and c >= 0
        V.append(c)
    prefix = num = 0
    for i in range(1,C,2):
        prefix += V[i]
        num += prefix*V[C-i]
    total = F(num,2**(2*(16*n-1)))
    assert F("0.506844920") < total < F("0.506844921")
    assert sha256(num.to_bytes(2048,"big")).hexdigest() == "bb7bc525e5231d229ecd628e7cfc96b591a0f5a7e5a761b97d94ab6779f2a564"
    print("Pr[Short]",float(total),"SHA-256 of numerator / 2^16382 (2048 bytes, big endian)",
          sha256(num.to_bytes(2048,"big")).hexdigest())
    return total


def trig():
    # Phi(t) = P(cos(2 pi t))/2^16 using the Chebyshev recurrence.
    m, den = 26, 32
    T0, T1 = [1]+[0]*m,[0,1]+[0]*(m-1)
    P = [0]*(m+1)
    for c in counts:
        P = [a+c*b for a,b in zip(P,T0)]
        T0,T1 = T1,[2*b-a for a,b in zip(T0,[0]+T1[:-1])]
    assert sum(P) == 65536
    # All monomial and Bernstein coefficients computed with integers.
    # Map x=(i+u)/den. Multiply by den^m and m! to clear denominators.
    def nonnegative(A,i):
        L = [sum(A[k]*comb(k,j)*i**(k-j)*den**(m-k) for k in range(j,m+1)) for j in range(m+1)]
        for h in range(m+1):
            assert sum(L[j]*comb(h,j)*factorial(j)*factorial(m-j) for j in range(h+1)) >= 0,(i,h)
    for i in range(-den,den):
        for sign in (-1,1):
            if i < den//2:
                A = [sign*10000*x for x in P]
                A[0] += 65536
            else:
                A = [65536*comb(m,j)+sign*(2**m)*x for j,x in enumerate(P)]
            nonnegative(A,i)
        if i >= den//2:
            # Appendix U also needs the global lower bound -eta.
            A = [10000*x for x in P]
            A[0] += 65536
            nonnegative(A,i)
    assert m*F("3.14")**2 > 256
    print("PASS 144 exact Bernstein certificates for the signed table")


def ideal():
    trig()
    # pi > 3.14 and pi > 3 in consecutive-dimensional ball ratios.
    def atan(u,k):
        return sum(F((-1)**i,(2*i+1)*u**(2*i+1)) for i in range(k+1))
    assert 16*atan(5,7)-4*atan(239,2) > F("3.14")
    def exp_lower(x):
        return sum(F(x)**j/factorial(j) for j in range(90))
    # Fewer than three spikes and L^2 >= 9/16.
    for j in range(3):
        assert eta**j < eta**3*exp_lower(256*(F(9,16)-F(j,4)))
    # A<=2^43 implies L^2=(2A)^(-1/256) > 7/8.
    assert F(7,8)**256*2**44 < 1
    for j in range(4):
        assert eta**j < eta**4*exp_lower(256*(F(7,8)-F(j,4)))
    assert 2*eta**4 == small
    # Short dual vectors: translate in a ball and keep half by inner-product sign.
    rho2 = F(7,64)
    assert 1 < eta**3*exp_lower(256*rho2)
    # All spike sets of size <=2 are covered by the two-coordinate cylinders.
    # Vol(B_510)/Vol(B_512) = 256/pi < 256/3.
    pack = 4*(n+1)*comb(n,2)*F(256,3)*(2*rho2+F(9,16))**256/rho2
    assert 2*eta**3+pack < uniform
    print("PASS odd ideal residues, small and uniform additive ceilings",float(small),float(uniform),
          "sparse dual term",float(pack))


def primes(k):
    a = bytearray([1])*(k+1)
    for i in range(2,isqrt(k)+1):
        if a[i]:
            a[i*i:k+1:i] = bytes((k-i*i)//i+1)
    return [j for j in range(2,k+1) if a[j]]


def up(x):
    return F(-(-x*2**100//1),2**100)


def main():
    ideal()
    short = shortness()
    S = up(short)
    # Simple Bonferroni bounds. Three primes above q have product norm < 2^43.
    assert q**3 < 2**43
    U = lambda a:F(1,a)+small
    L = lambda a:F(1,a)-small
    lo = n*L(q)-comb(n,2)*U(q*q)
    hi = n*U(q)-comb(n,2)*L(q*q)+comb(n,3)*U(q**3)
    assert F(".040797") < lo < hi < F(".040811")
    print("Pr[not Inv] between",float(lo),float(hi))
    # Averaging over the full subgroup (the missing negative half is redundant).
    assert F(weights[0],65536) < F(1,10)
    def bias(h):
        return 2*((1+F("0.1")+F("0.9")*h)/2)**256
    assert q < 128**2 and 2**19 < 768**2
    eq = bias(F(1,8))
    es = bias(F(3,4))
    assert eq*2**183 < 1 and es*2**43 < 1
    invshort = n*(S/q+eq)
    assert invshort < F(".02112")
    print("Pr[Short, not Inv] upper",float(invshort))
    # Small ideals. Enumerate degree one separately, with a progression tail.
    B = 2**39
    plist = primes(2**20)
    trial = [p for p in plist if p <= 8192]
    one = [1024*k+1 for k in range(1,2**16) if all((1024*k+1)%p for p in trial)]
    assert len(one)==7765 and one[0] == q
    t1 = sum(up(n*n*U(p)**2) for p in one)
    no_q = sum(up(n*n*U(p)**2) for p in one if p!=q)
    def joint(p):
        # Apply the sign average twice, allowing the second polynomial to be fixed.
        if p > 2**19:
            return U(p)**2
        return S/p**2+2*es/p+es**2
    j1 = sum(up(n*n*joint(p)) for p in one if p!=q)
    # k from 2^16 to below 2^29. Dyadic blocks contribute <=1 each to the harmonic sum.
    tail = n*n*(F(1,1024**2*65535)+2*small*13/1024+(B//1024)*small**2)
    t2 = F(0)
    for p in plist[1:]:
        d=1
        while pow(p,d,1024) != 1:
            d*=2
        if d>1 and p**d <= B:
            t2 += up((n//d)**2*U(p**d)**2)
    # At most 113 distinct ideals of norm >B divide the principal ideal of any table polynomial.
    assert (n*17**2)**256 < B**114
    big = n*113*(F(1,B)+uniform)
    common = tail+t2+big
    nonunit = (t1+tail+big)/n+t2
    res = t1+common
    invres = no_q+common
    invshortres = j1+common
    loss = invshort+invshortres
    print("small linear, linear tail, higher degree and large",*[float(v) for v in (t1,tail,t2,big)])
    print("Pr[not Res], Pr[Inv, not Res], Pr[not unit ideal] upper",*[float(v) for v in (res,invres,nonunit)])
    print("Pr[Inv, Short, not Res] <=",float(invshortres))
    print("SOR loss <=",float(loss),"; Inv, Short, Res mass >=",float(short-loss))
    assert res < F(".007859") and invres < F(".006123") and nonunit < F(".0000154")
    assert t1 < F(".00781551") and tail < F(".000003815") and t2 < F(6,10**10)
    assert big < F("0.000000227") and res < F(".00782") and invres < F(".006084")
    assert invshort < F(".02111683") and invshortres < F(".00311926")
    assert loss < F(".024237") and short-loss > F(".482608")
    print("PASS arithmetic predicates only; joint Ortho and Range still unresolved")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    main()
