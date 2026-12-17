"""Ideal divisibility, Appendix R. Purely rational finite comparisons."""
from fractions import Fraction as F
from math import factorial, log2
from gaussian_pair import PI, S, ZERO, interval, expc

def ex(x):
    return F(expc((interval(x),ZERO))[0][1],S)

def gaps():
    assert ex(F(57,10))<300 and ex(F(19,10))<7
    for j in range(1400):
        a,b=F(j,200),F(j+1,200)
        lo=12*a/(12+a)
        w=5*(lo+lo**3/(240+20*a))
        assert sum(w**i/factorial(i) for i in range(21))>300*b**4*max(abs(a-1),abs(b-1))
    assert 2*145<256*F(57,50)

def zeta():
    # Odd residue field sizes are 1 mod 1024. Sieve by 3,5,7,11.
    assert sum(F(1,i) for i in range(1,1156))<9
    assert 3*5*7*11==1155 and 2*4*6*10==480
    assert 4*F(3,2)*F(1025,1024*1155)<F(1,100)
    logz=F(512,1024)*F(1025,1024)*(9+F(480*33,1155)+F(1,100))
    assert 2*ex(logz)<2**18

def run():
    gaps()
    zeta()
    volume=(F(145*PI[0],S))**128/factorial(128)
    scale=F(256,324)*ex(F(145,516))
    B=F(1024*257*2**18,1)*scale**264/volume
    print('diagnostic log2 B',log2(B))
    assert B*2**360<1
    assert 256*33==264*32 and 336*33<347*32
    print("PASS log separation, sieve and Gaussian mass at ideal index through 2^336")

if __name__=="__main__":
    if not __debug__:
        raise RuntimeError("enable assertions")
    run()
