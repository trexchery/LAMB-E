"""A two-root upper bound, using the discrete spectral checks and log units.

Integer complex boxes from the Appendix O generator are used directly.
Run with assertions and alongside discrete_pair, discrete_moments, log_units.
"""
from fractions import Fraction as F
from math import comb, factorial
import gaussian_pair as g
import discrete_pair as dp
from tent_bounds import tiny

q,n,v = 12289,512,dp.v


def norm_squared(z,upper):
    def sq(u):
        if upper:
            return max(a*a for a in u)
        if u[0]<=0<=u[1]:
            return 0
        return min(a*a for a in u)
    return sum(map(sq,z))


def compare():
    # Common phase and new phase both have modulus 1. Check signed
    # indices on the second axis, simultaneous reflection on both.
    ds = [dp.axis(j,dp.LB,dp.J,dp.t,dp.B,False) for j in range(1-dp.J,dp.J)]
    bound = F("0.86130821")
    a,b = 0,1
    for i in range(dp.I):
        _,l,w,_ = dp.axis(i,dp.LA,dp.I,dp.s,dp.A,True)
        for _,m,t,_ in ds:
            u = g.times(l,m)
            v = g.scale(g.times(w,t),g.div(g.ONE,4))
            neg = g.sub(u[0],v[0]),g.sub(u[1],v[1])
            pos = g.times(g.plus(l,w),g.plus(m,t))
            nn = norm_squared(neg,True)
            dd = norm_squared(pos,False)
            assert dd>0
            if nn*b>a*dd:
                a,b = nn,dd
    assert a < bound**2*b
    print("minorant-to-majorant squared ratio upper",float(F(a,b)))
    return bound


def double_root():
    # Periodised majorant for shortness. Direct integer gamma integrals
    # use exponentials on the positive axis to avoid interval underflow.
    p,m,s = 640,195,F(1,40)
    T = F(16822,2)/v
    lam = p*s/m
    assert T<p
    cdf = 1-sum(T**j/factorial(j) for j in range(512))/dp.exhi(T)
    peak = F(511**511,factorial(511))/dp.exlo(511)
    alias = 1/(dp.exlo(p*s)-1)
    # Excess of L+W over E. W has integral 1 in row coordinates.
    excess = 1+1/(dp.exlo(lam)-1)-1/lam
    tilted = dp.exhi(s*T)/(1+s)**512
    continuous = cdf+alias+tilted*((1+s)*peak+F(1,p))*excess*F(p,m)
    assert (1+s)**2+(2*F(g.PI[1],g.S)*(m-1)/p)**2 < F(24,5)
    assert 2*q*q < 2**32 and 2*F(g.PI[0],g.S)**2*v>324
    A,B = 4*q*q*tiny(360),4*tiny(360)
    U = F(24,5)
    row = (1+1/(dp.exlo(lam)-1))/m
    assert row < 2
    error = (2*m-1)*2*dp.exhi(s*T)*((A+B)*U**8+A*B*U**272)
    val = continuous+error
    assert error<F(1,10**10) and val<F(".544628374")
    print("gamma CDF, dual error, pair price scaled by q^2",
          float(cdf),float(error),float(val))
    return val


def main():
    if not __debug__:
        raise RuntimeError("enable assertions")
    per = F(".000000646")*compare()*dp.exhi(dp.s/v)
    single = F(".0825177")/q-F(q-1,q)*per-F(2,10**17)
    drop = n*single-comb(n,2)*double_root()/q**2
    assert drop>F(".002680117513")
    total = F("1.03")*(F(".110602646")-drop)+F(".006205")
    assert total < F(".117365204341")
    print("root exclusion lower /10^-12",int(drop*10**12))
    print("PASS joint table upper /10^-12",-((-total*10**12)//1))


if __name__=="__main__":
    main()
