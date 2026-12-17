"""Principal ideal heat-trace tail by radial-score transfers.
T2-PIVOT. The comparison does not assume a distribution of the axes.
"""
from fractions import Fraction as F
from functools import lru_cache
from radial_score import d,S,mesh,logi,ls,interval,expo,ceilfrac,moments,joint
from shift_common import E,expc,up

if not __debug__:raise RuntimeError("enable assertions")

r=F(1,64)
delta=F('.16')
prices=[22,24,26,28,30,32,34,36,38,40]


def heat(h):
    # h<=9, x=delta*d/h, 512 log coth(x/2)
    if not h:return F(0)
    p=E(-delta*d/h)
    assert p<F(1,80)
    return F(ceilfrac(1024*10**8*p/(1-p*p)),10**8)


def trace(x):
    # The clipped law has d=256 identical pencils of width one per conjugate pair.
    return [(max(F(0),F(logi(r/y)[1],S)),1/max(y,r)) for y in x]


def bound(a,b,tests,Y):
    m,s,err=moments(a,b,32,Y)
    out=[]
    for y in tests:
        u,k=joint.upper(m,s,ls.lo(y))
        out.append(ceilfrac(10**10*u))
    return out


def compute(a,b):
    assert delta*d/9>2 and r in mesh(32)
    cuts=[0,5,6,7,8,9]
    u=trace(mesh(32))
    c=F('4.5')
    total=bound(a,b,[F(d*(9-c),160)],tuple(ls.hi((v-c)/160) for _,v in u))[0]
    print("heat ceilings x1e8",*[int(heat(x)*10**8) for x in cuts])
    print("V at least 9, x1e10",total,flush=True)
    extra=joint.outside()+F(1,10**14) if b else ls.tiny(F(1))
    result=[total+ceilfrac(extra*10**10)]*len(prices)
    for i,j in zip(cuts,cuts[1:]):
        t=(heat(j)-heat(i))/(j-i)
        g=heat(i)-t*i
        anchor=F('.016')+t*c/d
        Y=tuple(ls.hi((h+t*v/d-anchor)/16) for h,v in u)
        tests=[(k-g-d*anchor)/16 for k in prices]
        y=bound(a,b,tests,Y)
        print('chord',i,j,'ceiling x1e10',*y,flush=True)
        result=[m+n for m,n in zip(result,y,strict=True)]
    print('gate rates',a,b,'full price x1e10 at',prices)
    print('ceilings',*result,flush=True)


def consequences():
    # e^(j+1+k-(u-delta)*d*G/e^((j+1)/d)); G>=.48
    assert 2*F(31415,10000)**2*F(134569,8192)>324
    for k in [28,32,36,40]:
        for u in map(F,['.45','.5','.55','.6']):
            row=[]
            for j in [0,10,20,30,40,60,90]:
                e=j+1+k-(u-delta)*d*F('.48')/E(F(j+1,d))
                t=1+expc(e)
                assert e<120
                w=max(1,ceilfrac(e*10))
                while t*expc(-F(w,10))>=1:w+=1
                row.append(w)
            print("log trace upper x10 k u j=0/10/20/30/40/60/90",k,u,*row)


def main():
    ls.constants()
    joint.check_partner()
    assert (39*7)**32>4*(32*8)**32
    for a,b in [(F(1),F(0)),(F('1.025'),F('.08'))]:compute(a,b)
    consequences()
    print("Principal lattice and shifted cosets; no upper bound on row losses.")


if __name__=="__main__":main()
