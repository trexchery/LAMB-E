"""Exact constants for the signed / absolute log-radius grid (T2-GRID).
No interval sample of a polynomial or acceptance estimate is used here.
"""
from fractions import Fraction as F
from math import factorial
from shift_common import pi,d,v,E,expc,constant_checks

if not __debug__:raise RuntimeError('enable assertions')


def test():
    constant_checks()
    p=pi+F('1e-23')
    a=F("1.15")
    assert sum((-1)**j*a**(2*j)/factorial(2*j) for j in range(4))>F(".4")
    assert F(2,64)+F(1,4096)<F(1,30)
    assert F('.36')/F('1.04')**2>F('.33')
    assert F('.96')/F('1.04')**2>F('.88')
    assert F(65,64)**2<F('1.04') and 1+F(1,30)<F('1.04')
    assert F('.4')**2+F('2.2')**2<9
    assert (2*p*12289/(512*v*d))**2*d/(2*F('.00004'))<80**2
    assert 8/(4*v)<F(1,8)
    assert 27+F(3,4)+F('2.2')*4<40
    assert 1+F(1,2)*(40+F('1.04')*(162+1600))<1000
    assert (80*F('1.02')*(216+4*40*27))**2 < 8*150000**2
    assert 80**2*(49+4*10*17)<4700000
    assert (1000+150000+4700000)**2<3*10**13
    assert E(F(1,12))<F('1.1')
    q=F('.099')
    assert E(q-9)*(9/q)**9<10**14
    assert 4*4096*F('1.1')*3*10**13*10**14 < 10**32
    y=1/F('.12')
    assert 10**32*(y+2*y**2+2*y**3)<10**36
    assert 2*10**36*E(-2*pi*a*16)/(1-E(-2*pi*a/128))<F(3,10**13)
    assert p*p/(32-p*p)<F('.45')
    assert E(-8)*2900<1 and 2900*2901**2*E(-58)<1
    assert 2*10**32*E(-120)<F(1,10**18)
    for h in (F(1,16),F(1,64)):
        assert 10**32*expc(-290)*(h/(1-E(-290*h))+F(1,290))<F(1,10**18)
    assert (1+4*F('.45')+1)*(F(3,10**13)+F(2,10**18))<F(1,10**10)


if __name__=="__main__":
    test()
    print("PASS log-radius strip, sampling multipliers and both infinite tails.")
    print("No assertion of a full continuum or fifth-test estimate.")
