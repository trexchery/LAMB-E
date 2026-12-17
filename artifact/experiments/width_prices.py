"""Upper functions of one plane for many simultaneous width options.
Mode --emit produces the proof inputs. With no --emit the checks are
independent of scipy optimisation. No estimation of actual acceptance.
"""
from fractions import Fraction as F
from pathlib import Path
from functools import lru_cache
from math import isqrt
from time import perf_counter
import radial_cover as c
from radial_cover import h,rs,X,P,loghi,loglo,ceilfrac,divup,rt,B,S
from radial_scale import values,parts
import numpy as np
import sys,json

if not __debug__:raise RuntimeError("enable assertions")
policies=[(7,150,75),(9,182,75),(9,211,75),(10,275,110),
          (9,330,125),(11,400,125),(12,505,125)]
dirs=[(.015,.015),(.06,.04),(.13,.08),(.25,.13),(.45,.18),(.73,.08)]
options=[(0,1),(0,3),(0,4),(1,2),(1,4),(2,2),(2,4),(3,1),(3,2),
    (3,3),(3,4),(4,1),(4,3),(4,4),(5,2),(5,4),(6,2),(6,4)]
L=10**7
AA=[0,20,30]
names=('plain','marked','D0','D20','D30')
target=Path(__file__).with_name("width_covers.txt")


def order():
    return [(i,j) for i,j in options]


@lru_cache(None)
def data():
    return parts.load(120,1375)


def design(ix):
    import width_lattice_screen as w
    i,j=options[ix]
    phi,tau=w.choice(policies[i],[dirs[j]])
    rows,_=data()
    A,D,r,s,z=map(float,c.plan)
    x=np.array([(l+u)/(2*X) for l,u,*_ in rows])
    p=np.array([u for l,u,*_ in rows])/X*phi[0]/P
    # Select a valid weight in (52). Both the original and this option
    # are evaluated exactly afterwards, with a panel-wide decision.
    f=np.log((1-r)*s)+(1-s)*x
    g=np.log(r*z*(A/D)**1.25)+(1-z)*x
    k=np.sqrt(A/D)-1
    bound=(np.sqrt(A/p)-1)/k
    t=np.minimum(bound,np.exp(g-np.logaddexp(f,g)))
    for _ in range(8):
        y=g-.5*k/(1+k*t)
        t=np.minimum(bound,np.exp(y-np.logaddexp(f,y)))
    return [[int(b),int(u),max(0,int(L*a)-2)] for b,u,a in zip(phi[0],tau,t,strict=True)]


def mark(row,num):
    l,u,phi,*_=row
    p=F(u*phi,X*P)
    A,D,r,s,z=c.plan
    H=A/D
    q=F(num,L)
    top=F(1+isqrt((H.numerator<<160)//H.denominator),2**80)
    k=1+q*(top-1)
    assert 0<=q<=1 and p*k*k<=A
    u0=loghi(P*A.numerator,phi*A.denominator)+divup(c.upperlog(k),2)
    if q!=1:u0+=ceilfrac((1-q)*c.upperlog((1-q)/((1-r)*s)))
    if q:u0+=ceilfrac(q*(c.upperlog(q/(r*z*H))+F(c.upperlog(1/H),4)))
    v0=(1-q)*(s-1)+q*(z-1)
    x=F(l+u,2*X)
    return min([(u0,v0),c.mark(row)],key=lambda g:g[0]+g[1]*B*x)


def radial(ix,choices,table=None,gamma=1375):
    if table is None:
        assert gamma==1375
        table=data()
    rows,H=table
    schedule=[]
    out=[]
    marks=[]
    for (l,u,p,f,g,t),(phi,tau,j) in zip(rows,choices,strict=True):
        assert all(type(x) is int for x in [phi,tau,j])
        out.append((l,u,phi,f,g,tau))
        marks.append(mark(out[-1],j))
        schedule.append((phi,tau,parts.tau0))
    t0,c0,a0=policies[options[ix][0]]
    rt.verify((120,gamma,t0,c0,a0,0,0),out)
    Z=values(rows,H,schedule)
    M=[h.panel(row,J) for row,J in zip(out,Z,strict=True)]
    # In (60) only the width going into the periodisation changes.
    M1=[h.panel((*row[:2],F(row[2]*25,81),*row[3:]),J)
        for row,J in zip(out,Z,strict=True)]
    return out,marks,M,M1


@lru_cache(None)
def feature():
    grid=rs.mesh(c.n)
    Z=[]
    for z in grid:
        l=loglo(z.numerator,z.denominator)
        assert loghi(z.numerator,z.denominator)-l<=2
        Z.append((z,(B*z.numerator)//z.denominator-B,l))
    return Z,{x:i for i,x in enumerate(grid)}


def plane(row):
    rows,marks,M,M1,V,V1=row
    assert all(len(u)==3 and all(type(x) is int for x in u) for u in [*V,*V1])
    assert len(V)==len(V1)==len(c.transfer())
    Z,idx=feature()
    out=[[] for _ in names]
    ix=[]
    for (l,u,phi,*_),(y,v),A,D in zip(rows,marks,M,M1,strict=True):
        d0=loghi(P,phi)
        for k in range(idx[F(l,X)],idx[F(u,X)]+1):
            x,xl,z=Z[k]
            def calc(m,g):
                return max(r-price(b,xl,z) for r,b in zip(m,g,strict=True))
            base=calc(A,V)
            shadow=calc(D,V1)
            out[0].append(base)
            out[1].append(base+y+ceilfrac(x*v*B)-z)
            for j,a in enumerate(AA):
                out[2+j].append(divup((100-a)*(base+d0-z)+a*shadow,100))
            ix.append(k)
    return ix,out


def price(p,xl,z):
    a,b,f=p
    gap=divup(B,8*c.n*c.n)
    return (a*B+b*xl+f*(z+c.C)+min(0,b)+min(0,f)*(gap+2))//S


def fit(ix,out):
    # Weighted least squares at all end points, with the more expensive
    # panel at each boundary. Rounding here is a free design choice.
    grid=feature()[0]
    x=np.array([float(z[0]) for z in grid])
    Y=np.full((len(out),len(x)),-1.e12)
    for j,h0 in enumerate(out):np.maximum.at(Y[j],ix,np.array(h0)/B)
    l=np.r_[0,(x[1:]+x[:-1])/2]
    u=np.r_[l[1:],1.e4]
    v=np.sqrt(np.exp(-l)-np.exp(-u))
    A=np.c_[np.ones(len(x)),x-1,np.log(x)+.577]
    R=np.linalg.lstsq(A*v[:,None],(Y*v).T,rcond=None)[0].T
    return [[int(round(g*S)) for g in v] for v in R]


def form(ix,out,U):
    Z=feature()[0]
    assert len(out)==len(U)==len(names)
    A=[[None]*len(Z) for i in U]
    for j,row in enumerate(U):
        assert len(row)==3 and all(type(y) is int for y in row)
        for k,y in zip(ix,out[j],strict=True):
            t=y-price(row,*Z[k][1:])
            if A[j][k] is None or t>A[j][k]:A[j][k]=t
    assert all(None not in y for y in A)
    return A


def build(i,config=None):
    w=config or {}
    q=design(i) if config is None else w['settings']
    rows,marks,M,M1=radial(i,q)
    start=perf_counter()
    if config is None:
        W=c.transfer()
        V=[list(x) for x in c.design(M,W,rows)[:-3]]
        V1=[list(x) for x in c.design(M1,W,rows)[:-3]]
    else:
        V,V1=w['main'],w['aux']
    ids,Y=plane((rows,marks,M,M1,V,V1))
    A=fit(ids,Y) if config is None else w['u']
    R=form(ids,Y,A)
    result=dict(id=i,settings=q,main=V,aux=V1,u=A,errors=R)
    if config is not None:assert config==result
    print('price',i,'options',*options[i],'rows',len(rows),'envelope seconds',
          round(perf_counter()-start,2),flush=True)
    return result


def inputs():
    if not target.exists():return {}
    return {e['id']:e for e in [json.loads(s) for s in target.read_text().splitlines()]}


def main():
    start=perf_counter()
    h.check()
    rt.common()
    data()
    q=inputs()
    for i in map(int,[u for u in sys.argv[1:] if u!='--emit'] or range(len(options))):
        if '--emit' in sys.argv:
            q[i]=build(i)
            target.write_text(''.join(json.dumps(q[k],separators=(',',':'))+'\n' for k in sorted(q)),
                              encoding='ascii',newline='\n')
        else:
            assert q[i]['id']==i
            build(i,q[i])
        print('total s',round(perf_counter()-start,2),flush=True)
    print("PASS plane upper bounds. No proof yet that these are small in sum.")


if __name__=='__main__':main()
