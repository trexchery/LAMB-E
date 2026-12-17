"""A one-coordinate spectral correction for four tests of the LAMB-E table.
Use python experiments/site_pair.py from the DKG directory. Integer and
rational comparisons only. The printed decimals are diagnostics.
"""
from fractions import Fraction as F
from math import factorial as fac
from proposal_mass import weights, primes, small, up
from gaussian_pair import S,PI,add,sub,mul,div,pad,interval,inv,plus,times,scale
from gaussian_pair import ZERO,ONE,CZ,expc,log_real,recip
import discrete_pair as dp
from site_transform import (a,s,t,v,d,M,I,J,LA,LB,A,B,Z,C,NU,NORM,axis,
    bounds,major,block,moments,core,exhi,exlo,box_map,by)
import site_envelope as env
import site_nodes as nodes
from gaussian_pair import clog

# The site functions are extended evenly modulo 52.
def likelihood():
    lt=div(log_real(mul(PI,interval(2*v))),2)
    logs=[]
    for j,w in enumerate(weights):
        h=add(add(log_real(interval(F(w,65536))),lt),interval(F(j*j,2*v)))
        logs.append(F(h[0]*10**10//S,10**10))
    assert len(logs)==18 and min(logs)>F("-.018") and max(logs)<F(".12")
    assert M==52 and 1+1024*max(logs)<125 and 1+1024*min(logs)>-20
    return logs

def law(logs):
    # Upper/lower estimates for full coefficient masses on both signs.
    norm=div(log_real(mul(PI,interval(2*v))),2)
    def density(j):
        z=expc((sub(interval(-F(j*j,2*v)),norm),ZERO))[0]
        return z if not j else add(z,z)
    m=[density(j) for j in range(35)]
    L=F(density(35)[1],S)/(1-exhi(-F(71,2*v)))
    assert L<F(2,10**17)
    unit=1+F(1,10**15)
    assert sum(F(x[1],S) for x in m)+L<unit
    al=sum((-1)**j*F(x[(j+1)%2],S) for j,x in enumerate(m))
    bl=sum((-1)**j*F(x[j%2],S) for j,x in enumerate(m))
    assert -F(1,10**15)<bl-L<al+L<F(1,10**15)
    tail=sum(F(x[1],S) for x in m[18:])+L
    assert 1024*tail<F(".0155")
    # Residue wrap outside the table, for the positive part only.
    assert 4*1024*125*L*unit**1023 < F(1,10**10)
    def total(fn):
        return sum(F(m[j][int(fn(h)>0)],S)*fn(h) for j,h in enumerate(logs))
    # Each active log at |x|>=35 has magnitude below .12.
    ml=-total(lambda h: -h)-L
    mh=total(lambda h: h)+L
    sq=total(lambda h: h*h)+L
    assert 0<ml<=mh and 1024*mh<F(".0143") and 1024*sq<F(".00221")
    # With >=509 other coordinates, nonconstant parity terms are negligible.
    # One exceptional and two ordinary factors all have absolute mass <2.
    assert 3*2**3*unit**1024*F(1,10**15)**509 < F(1,10**100)
    e=F(1,10**100)
    second=1024*(1023*(tail*sq*unit**1022+e)+1023*1022*(tail*mh**2*unit**1021+e))
    correction=second/F(".4")+F(1,10**10)
    assert correction<F(".000094")
    # L=1+sum log. Its negative part is negligible even after the tilt.
    y=sum(F(m[j][1],S)*exhi(-160*z) for j,z in enumerate(logs))
    y+=sum(F(x[1],S) for x in m[18:])+L*exhi(160*F(".018"))
    assert y**1024 < exlo(18)
    assert s*A+t*B-2*d*F(".28")<63 and s*t==F(".28")**2
    assert 4*20*exhi(-80)**2*exhi(18)*(1+ANGLE*exhi(63)) < F(1,10**29)
    alias=1/((1-exhi(-s*LA))*(1-exhi(-t*LB)))-1
    assert 125*4*unit**1024*alias < F(1,10**28)
    print("missing partial correction",float(correction),"log mean upper",float(mh*1024),
          "square upper",float(sq*1024))

    # Upper comparison: extend the table by adding the Gaussian masses
    # outside its support, covering wraparound by an extra exponential.
    unit0=1-F(1,10**15)
    assert unit0<sum(F(x[0],S) for x in m)
    assert 1024*ml>F(".01423")
    assert unit0**1024+1024*ml*unit0**1023-1025*e > LLOW
    assert unit**1024+1024*mh*unit**1023+1025*e < LHIGH
    assert tail+L*exhi(F(".12")) < EXTRA
    assert (1+EXTRA)**1024 < BMAX
    assert 1024*1023//2*(tail**2*unit**1022+e) < F(".000120")
    assert 4*exhi(-32)*exhi(18)<F(".000004")
    assert exlo(F("-.2"))>F(".8")
    return F(".000094")

def site_series(logs):
    # Real DFT. Include both signs except at residues 0 and 26.
    series=[]
    for k in range(M//2+1):
        h,r=ZERO,ONE
        for j,l in enumerate(logs):
            w=expc((ZERO,mul(PI,interval(F(2*((j*k)%M),M)))))[0]
            if j:
                w=add(w,w)
                r=add(r,w)
            h=add(h,mul(w,interval(l)))
        # indicator of distance>=18 via the complement
        h=div(mul(h,interval(1024)),M)
        r=mul(sub(ONE if k==0 else ZERO,div(r,M)),interval(1024))
        series.append((h,r))
    def norm(i):
        return F(sum((1 if k in (0,M//2) else 2)*max(map(abs,x[i]))
                    for k,x in enumerate(series)),S)
    nh,nr=norm(0),norm(1)
    assert 1+nh<200 and nr<4000
    print("Fourier absolute sums of L and N at most",float(1+nh),float(nr))
    return series

def axis_list(n,L,u,target,is_first):
    supp=() if is_first else (-12,-30,-46,-73,-103,-130,-154,-169,-186)
    cols=nodes.row(n,L,target,u,supp)
    arr=[]
    for i in range(n):
        b,r=cols[i]
        p=interval(u+int(is_first)),mul(PI,interval(F(2*i,L)))
        lp=clog(p)
        arr.append(((p,lp,recip(p)),b,r))
    norm=lambda j:F(sum((1 if i==0 else 2)*major(x[j]) for i,x in enumerate(arr)),S)
    return arr,norm(1),norm(2)

def angular():
    x,l0,r0=axis_list(I,LA,s,A,True)
    y,l1,r1=axis_list(J,LB,t,B,False)
    absb=max(l0*l1+r0*r1,(l0+r0)*(l1+r1))
    print("angle L1",float(l0),float(r0),float(l1),float(r1),"joint",float(absb))
    assert absb<ANGLE
    return x,y

def conjug(z):
    return z[0],(-z[1][1],-z[1][0])

def power(z):
    for _ in range(8):
        z=times(z,z)
    return z

def project(pa,za,series,ys,rr):
    # Normalised by Z throughout, step in y not in the original variables.
    raw=moments(pa,za,23)[1:]
    invz=inv(Z)
    scale_z=[scale(by(x,2**r*fac(r)*fac(r+1)),invz) for r,x in enumerate(raw)]
    base=power(scale_z[0])
    h=scale(base,add(ONE,series[0][0]))
    r=scale(base,series[0][1])
    for k in range(1,M//2):
        val=scale_z[-1]
        for xi in reversed(scale_z[:-1]):
            val=plus(xi,scale(val,ys[k]))
        val=power((pad(val[0],rr),pad(val[1],rr)))
        h=plus(h,scale(val,add(series[k][0],series[k][0])))
        r=plus(r,scale(val,add(series[k][1],series[k][1])))
    return base,h,r

def projected_main(series):
    aa,bb=angular()
    assert core(F(1),F(3),F(1)) and core(F(".8"),F(10),F(1))
    outside=box_map()
    assert max(q for (i,j),q in outside.items() if i>=8 or j>=16)<F(".8")
    # Truncate |k| at M/2. This checks *both* adjacent lattice points.
    rem=(2*F(".8")**256+2*exhi(-F(648,12)))*160000000*4000*ANGLE
    assert rem<F(1,10**7)
    fourth=F(649,4*d)
    assert F(649,d)<3
    ys=[mul(C,interval(-F(k*k,d*M*M))) for k in range(M//2)]
    rr=interval(bounds(NU[25])[1]*(fourth/2)**24/(fac(24)*fac(25)))[1]
    assert rr<F(S,10**30)
    # The shift of the included A boundary is -1/v.
    step=expc((interval(-s/v),ZERO))[0]
    sums=[ZERO]*6
    kept=0
    for i,(pa,la,wa) in enumerate(aa):
        if 2*i*PI[0]>LA*S:
            break
        phase=expc((ZERO,mul(PI,interval((-F(2*i,LA)/v)%2))))
        ma=times(plus(la,wa),phase)
        for j,(za,lb,wb) in enumerate(bb):
            if 2*j*PI[0]>4*LB*S:
                break
            for minus in range(1+(i!=0 and j!=0)):
                p,u,w=za,lb,wb
                if minus:
                    p=tuple(map(conjug,za))
                    u,w=conjug(lb),conjug(wb)
                if 5*major(block(pa,p))<4*Z[0]:
                    continue
                # Include the joint conjugate frequency.
                mult=interval(2 if (i or j) else 1)
                z0,z1,z2=project(pa,p,series,ys,rr)
                kept+=1
                lit=times(la,u)
                bump=times(wa,w)
                c=sub(lit[0],bump[0]),sub(lit[1],bump[1])
                cp=scale(times(ma,plus(u,w)),step)
                for m,(b,r) in enumerate(((c,z0),(cp,z0),(c,z1),(cp,z1),(cp,z2),(c,z2))):
                    sums[m]=add(sums[m],mul(times(b,r)[0],mult))
        if i%20==0:
            print("projected rows",i+1,"kept",kept,flush=True)
    out=[bounds(pad(mul(z,NORM),interval(rem)[1])) for z in sums]
    for name,(l,r) in zip(("minor","major","L minor","L major","N major","N minor"),out):
        print(name,float(l),float(r))
    return out


def union():
    # 512 linear roots per split prime. The q-prime is covered by
    # invertibility. Deal with the other small primes simultaneously.
    smalls=primes(8192)
    assert 1024*(2**16-1)+1 < 8192**2
    assert not any(p%1024==1 for p in smalls)
    allp=[1024*k+1 for k in range(1,2**16) if
          all((1024*k+1)%p for p in smalls)]
    assert len(allp)==7765 and allp[0]==12289
    limit=2**21
    plist=[p for p in allp if p!=12289 and p<=limit]
    two=sum(up(F(512**2,p*p)) for p in plist)
    one=sum(up(F(2*512**2,p)) for p in plist)
    total=len(plist)*512**2
    # Remaining split primes under Appendix L. Higher degree and
    # the large ideals use that appendix directly.
    other=sum(up(512**2*(F(1,p)+small)**2) for p in allp if p>limit)
    other+=F(".000003815")+F(6,10**10)+F(".000000227")
    print("split primes",len(plist),"pairs",total,"two, one, rest",
          *[float(x) for x in (two,one,other)])
    assert total<10**8
    return one,two,total,other


EXTRA=F(".0000151")
LLOW=F("1.01423")
LHIGH=F("1.01431")
BMAX=F("1.01559")
ANGLE=1500

def unbiased():
    # Product-law residue upper bound with table tails. Put X=e^(-128*t^2).
    import proposal_mass as pm
    pm.trig()
    cap=F(".0002")
    r=F("1.001")
    assert F(".0001")+EXTRA<cap
    assert cap**2+EXTRA<cap and 1+EXTRA<r
    assert all(cap**k*exhi(-128*(F(".94")-F(k,4)))<cap**4
               for k in range(4))
    assert 2*r**512*cap**4<F(6,10**15)
    # At one or two distinct roots in a *single* polynomial, q^2 or less.
    # For D at unmarked sites sum the one-dimensional dual Gaussian.
    assert F(".92")**256*2*12289**2<1
    assert 4*exhi(-F(24,16))<1 and 1+3*exhi(-81)**2<r
    # D and the one marked site. The 1/4 loss removes its entire norm.
    assert (4*1025*r**1024*exhi(-F(300,2)*F(".67"))**2 <
            F(1,10**75))
    assert F(6,10**15)*3<F(2,10**14)
    # The large-prime and higher-degree charges are from Appendix L.
    print("PASS completion and residue constants")

def combine(out,correction,charges):
    one,two,total,other=charges
    angle=F(ANGLE)
    eps=F(1,10**25)
    loss=angle*200*env.ONE_GAP+eps
    loss2=angle*200*env.TWO_GAPS+eps
    loss_m=angle*4000*env.ONE_GAP+eps
    missing=out[4][1]+loss_m
    sup=out[3][1]
    low=out[2][0]
    so=low-loss-F("1.1")*missing-correction
    soi=so-512*(sup/12289+loss)
    pairs=two*sup+one*loss+total*loss2
    four=soi-pairs-other
    print("one error, two errors, missing",float(loss),float(loss2),float(missing))
    print("lower enclosures S,O / S,O,I / S,O,I,C",*[float(x) for x in (so,soi,four)])
    # B dominates both T and D*exp(sum h). The excess over D*L is nonnegative.
    residual=BMAX-LLOW
    upper_so=sup+loss+residual
    upper_missing=512*(out[4][1]/12289+loss_m)
    n_hit=out[5][0]-loss_m-upper_missing-F(".000120")-F(".000004")
    assert n_hit>0
    single=512*(low/12289-loss)
    q2=512*511//2*(LHIGH/12289**2+eps)
    upper_soi=upper_so-single+q2-F(".8")*n_hit
    # Joint common-root losses plus the residual at each vanishing pair.
    extra=two*residual+one*F(2,10**14)+total*F(1,10**27)
    bad=pairs+extra+other
    print("upper S,O and S,O,I and S,O,I,not C",
          *[float(x) for x in (upper_so,upper_soi,bad)])
    assert F(".09162")<so and upper_so<F(".10278")
    assert F(".08739")<soi and upper_soi<F(".09912")
    assert four>F(".08675") and bad<F(".000647")

def run():
    dp.basic()
    logs=likelihood()
    cor=law(logs)
    unbiased()
    env.certificate()
    main=projected_main(site_series(logs))
    # Unmarked upper estimate, including the angular error on the dual
    # and a conservative allowance for the normalization of both slots.
    assert main[1][1]+ANGLE*env.ONE_GAP+F(1,10**23)<F(".10036")
    actual=union()
    combine(main,cor,actual)
    # Separate check with the less precise endpoints given in print.
    paper=[*main[:2],
           (F(".09296760"),F(".09296762")),
           (F(".10141688"),F(".10141691")),
           (F(".00113837"),F(".00113839")),
           (F(".00104059"),F(".00104062"))]
    for (a,b),(x,y) in zip(paper[2:],main[2:]):
        assert a<x<=y<b
    charges=F("513.062"),F(".00606420"),79167488,F(".000019528")
    assert actual[2]==charges[2] and all(x<=y for x,y in zip(actual,charges))
    print("coarsened to manuscript endpoints")
    combine(paper,cor,charges)
    print("PASS Theorem 43 for four predicates. Fifth predicate not estimated.")


if __name__=="__main__":
    if not __debug__: raise RuntimeError("enable assertions")
    run()
