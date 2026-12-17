"""One complete set of radial J,K bounds. This script supplies no
logarithmic score comparison and no acceptance probability.
"""
from fractions import Fraction as F
from radial_bounds import DEN, W, launch, common, damped, envelope as controls
from shift_common import E
from pathlib import Path
from time import perf_counter
import numpy as np
import sys
if not __debug__:raise RuntimeError('enable assertions')

X=2**40
P=2**30
T=10**9
N=10**6
knots=[-12,-8,-5,-3,-1,1,3,5,8,12]
sigma=32
rates=[(x+y)*N//(2*sigma) for x,y in zip(knots,knots[1:])]
assert all(2*sigma*r==(x+y)*N for x,y,r in zip(knots,knots[1:],rates))

# kappa, gamma, t, c, alpha, diagonal and marked design multipliers.
trials=[
    (120,1375,8,200,75,35,12),
    (120,1375,12,295,125,35,14),
    (114,1375,8,175,75,59,15),
    (130,1375,7,145,100,13,9),
    (120,982,8,200,75,35,12),
]


def bounds(i):
    return 32 if -8<=i<4 else 8 if -13<=i<7 else 2


def mesh():
    a=[1]
    for i in range(-19,9):
        b=1<<(i+40)
        r=bounds(i)
        a.extend([b+j*b//r for j in range(r)])
    assert all(x<y for x,y in zip(a,a[1:]))
    return a+[512*X]


def design(trial):
    # Heuristic only. The choices are checked independently.
    from shift_uniform_screen import update,plans,prices2,spectral,quad,envelope
    update()
    rate,g,t,c,alpha,q0,q1=trial
    rate/=100.
    g/=1000.
    a=np.array(mesh())/X
    x=(a[1:]+a[:-1])/2
    use=np.maximum(x,1.e-6)
    tau=(t+c*np.exp(-alpha*a[1:]/100.))*1e-5
    p=2*np.exp(-np.r_[np.arange(0,6,.012),np.arange(6,26,.028)])
    A=spectral(use,.16,g,rate,np.array([0]))
    b,f,u,r,j,h=A[:,0,:,None]
    H=np.array([b+p*(f+p*u),p*(r+p*j),h*p*p])
    J=np.log(envelope(H,tau[:,None]))
    U=prices2(use,p,*plans[17])[1]
    score=J-q0*.01*np.log(p)+q1*.01*U
    idx=score.argmin(axis=1)
    ratio=np.minimum(2/a[1:],np.minimum(p[idx]/use,64))
    y,w=quad(152,72)
    s=x[:,None]+y
    w=w*np.exp(-rate*y-.32/s)
    L=(x[:,None]/s**2*w).sum(axis=1)/w.sum(axis=1)
    R=(y/s**2*w).sum(axis=1)/(y*w).sum(axis=1)
    rows=[(l,h,int(u*P),round(float(v*P)),round(float(r*P)),int(z*T)-1)
          for l,h,u,v,r,z in zip(mesh(),mesh()[1:],ratio,L,R,tau)]
    return rows


def verify(trial,rows):
    k,g,t,c,a,_,_=trial
    assert rows[0][0]==1 and rows[-1][1]==512*X
    assert all(u[1]==v[0] for u,v in zip(rows,rows[1:]))
    for l,h,p,L,R,tau in rows:
        assert 1<=l<h and 0<h*p<=2*X*P
        z=F(a*h,100*X)
        assert F(tau,T)<=F(t,100000)+F(c,100000)/E(z)
    return (160000,k*10000,g*1000),rates,rows


def damp(raw):
    # Exact integer products with outward rounding on two grids.
    # Fold the five polynomials into one matrix of nonnegative rows.
    v=np.array(raw,dtype=np.int64)
    assert all(-2**58<k<2**58 for group in raw for row in group for a in row for k in a)
    v=np.maximum(v,0)
    a,b,c,d,e,*K=np.moveaxis(v,-1,0)
    z=a*0
    H=[[a,z,c,z,e],[b,z,d,z,e]]
    for i in range(3):
        def f(j):return ((2-i)*K[j]+i*K[j+1]+1)//2
        H.append([K[i],f(3),f(5),K[7],K[8]])
    M=np.asarray(H).transpose(2,3,4,0,1)
    A=10**9
    B=10**8
    L=np.array([[(p*A+W-1)//W for p in row] for row in controls()],dtype=np.int64)
    assert 0<=L.min() and L.max()<=2*A
    G=(np.max(M,axis=-1)//B)+1
    R=(M+G[...,None]-1)//G[...,None]
    assert 0<=R.min() and R.max()<=B and 5*B*2*A<2**61
    Z=np.max(R@L.T,axis=-1)
    # Round the quotient before rescaling.
    Y=((Z+A-1)//A)*G
    D=np.stack((Y[...,:2].max(axis=-1),Y[...,2:].max(axis=-1)),axis=-1)
    assert D.min()>0
    for i in range(0,len(raw),51):
        for j in [0,len(rates)//2,len(rates)-1]:
            for m in range(3):
                assert all(r>=h for r,h in zip(D[i,j,m],damped(raw[i][j][m]),strict=True))
    return D


def serialize(trial,rows,D):
    h=' '.join(map(str,(*trial,sigma,len(rows),*rates)))+'\n'
    return h+''.join(' '.join(map(str,(*row,*q.flatten())))+'\n' for row,q in zip(rows,D,strict=True))

def load(path):
    lines=path.read_text().splitlines()
    *q,=map(int,lines[0].split())
    assert q[7:]==[sigma,len(lines)-1,*rates]
    h=[list(map(int,v.split())) for v in lines[1:]]
    assert all(len(v)==6+len(rates)*6 for v in h)
    return tuple(q[:7]),[tuple(v[:6]) for v in h],np.array([v[6:] for v in h],dtype=np.int64).reshape(len(h),len(rates),3,2)


def table(i):
    return Path(__file__).with_name('radial_'+str(i)+'.txt')


def main():
    common()
    args=[x for x in sys.argv[1:] if x!='--emit'] or ['0']
    I=list(map(int,args))
    jobs=[]
    for i in I:
        if '--emit' in sys.argv:
            rows=design(trials[i])
        else:
            t,rows,_=load(table(i))
            assert t==trials[i]
        params=verify(trials[i],rows)
        jobs.append(params)
        print("trial",i,"panels",len(rows),"rates",rates,"p/x and L,R ranges 2^-30",
            [(min(u[j] for u in rows),max(u[j] for u in rows)) for j in [2,3,4]],flush=True)
    start=perf_counter()
    raw=launch(jobs,panels=True)
    mid=perf_counter()
    print("integration seconds",round(mid-start,3),flush=True)
    for i,b,(_,_,rows) in zip(I,raw,jobs,strict=True):
        v=damp(b)
        report=serialize(trials[i],rows,v)
        if '--emit' in sys.argv:table(i).write_text(report,encoding='ascii',newline='\n')
        else:
            t,r,ref=load(table(i))
            # Support replay with a tighter enclosure on another CPU.
            assert t==trials[i] and r==rows and (ref>=v).all()
        print('table',i,'J,K ranges x1e10',[(int(v[...,j].min()),int(v[...,j].max())) for j in [0,1]],flush=True)
    print("pricing seconds",round(perf_counter()-mid,3),flush=True)
    print("PASS radial bounds for the indicated profiles. No probability comparison.")


if __name__=="__main__":main()
