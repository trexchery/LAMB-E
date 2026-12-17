"""Upper dual with signed asymmetry and coefficient-dependent moment errors.
All sums in the proof use exact integers or rationals. Only zero characters.
"""
from guide_dual import (V,dc,fz,F,offset_moments,profiles,design,joint,terms,
    histogram,value,pair_factor,absolute_price,data,grid,bisect_left,
    defaultdict,sys,dual,B,UNIT as DUALUNIT)
if not __debug__:raise RuntimeError('enable assertions')
UNIT=10**12


def imbalance():
    T=1536
    for i in range(126,710):
        a=2*(i+1)*dc.E(-F(T,i+1-126)-F(max(0,i-260),60))
        assert a<1
    assert 2*710*dc.E(-F(710-260,60))<1
    assert (4*256*2*F(21,10)*dc.sqrt(T))**4<2**100
    assert 256*F(8,3)+F(1,2**240)<27**2
    return 28


def coefficients(stats,step,L,rot):
    H=[]
    delta=F(29,100)*26*(dc.pi+dc.eps)/1024
    for a,b,w in histogram(step):
        t,u,v,*z=[value(q,a,b) for q,*_ in stats[:7]]
        for j,g in enumerate(z,3):
            t+=g*pair_factor(j)*rot[(j+1)//2][0]
        def unit(t):return dc.upper(UNIT*t)
        # In (54) the same rounded U enters the mean and the difference.
        # Rounding t+U only once can be one tick too small for that use.
        U=unit(L*(v+delta*u))
        H.append((a,unit(t)+U,U,w,tuple(map(unit,z))))
    return H


def bucket(H,r):
    cut=[h*(2*dc.v) for h in grid[:-1]]
    idx={a:bisect_left(cut,a) for a,*_ in H}
    out=[defaultdict(int) for _ in grid]
    for i,(a,x,y,t,m) in enumerate(H):
        if a*2>16822:break
        for j in range(i,len(H)):
            b,u,v,w,n=H[j]
            if a+b>16822:break
            if r==0:key=(x+u+1)//2
            elif r==2:key=(abs(y-v)**2+UNIT-1)//UNIT
            else:key=(m[r-3]**2+n[r-3]**2+2*UNIT-1)//(2*UNIT)
            out[idx[a+b]][key]+=(1 if i==j else 2)*t*w
    return [sorted(x.items(),reverse=True) for x in out]


def price(stats,step,L,rot,curves):
    H=coefficients(stats,step,L,rot)
    X={n:{} for n,c in curves}
    for r in [0,2,3,4,5,6]:
        row=bucket(H,r)
        for n,c in curves:
            X[n][r]=dual(row,c)*F(DUALUNIT,UNIT)
        del row
    return X


def total(H,p,L,m,rot,X,err):
    delta=F(29,100)*26*(dc.pi+dc.eps)/1024
    s=dc.sqrt((B+p)*p/2)
    diff=F(err,520)
    x=X[0]+diff*dc.sqrt(B*X[2])
    e=s*H[0][1]
    e+=L*(s+B*diff*dc.sqrt(F(2)))*(H[2][1]+delta*H[1][1])
    h=F(0)
    for r,(_,res,mu,sd) in enumerate(H[3:7],3):
        u,w=rot[(r+1)//2]
        h+=pair_factor(r)*(u*dc.sqrt(p*B)*res+
              w*min(dc.sqrt(p*B)*mu+B*sd,dc.sqrt(B*X[r])+B*res))
    high=F(0)
    for r,(mu,sd) in enumerate(H[7:],7):
        j=(r+1)//2
        high+=pair_factor(r)*(mu*min(B*m[j],dc.sqrt(L*p*B*m[2*j-1]))
            +sd*B*dc.sqrt(min(m[2*j],2*L*m[2*j-1])))
    return [x,e,h,high,x+e+h+high]


def run(i,pr,d,m,rot,curves,err):
    N,R,K,k,s=pr
    print("profile",i,*pr,flush=True)
    mu,mom,norm=joint(N,R,K,F(s),2*k)
    P=design(mu,mom,k)
    absolute_price(P,mu,norm,F(s),2*k)
    H=terms(P,mu,mom,d,2*k)
    L=F(12289**2,1024*256*26**2)*260/V
    X=price(H,12,L,rot,curves)
    for n,c in curves:
        z=total(H,c[-1][1],L,m,rot,X[n],err)
        print("zero",i,n,"main small rotation high total 2560 x 1e-9",
              *[dc.upper(x*2560*10**9) for x in z],flush=True)


def main():
    err=imbalance()
    d=fz.proposal()
    m,rot=offset_moments()
    curves=list(data())
    for i in map(int,sys.argv[1:] or range(len(profiles))):
        run(i,profiles[i],d,m,rot,curves,err)
    print("PASS zero comparison only.")


if __name__=='__main__':main()
