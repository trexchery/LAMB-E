"""Tables of homogeneous radial bounds. A common quadrature for
several widths and angular prices, with a polynomial in each ratio.
"""
from pathlib import Path
import radial_table as rt
from radial_bounds import launch,common
import numpy as np
from time import perf_counter
import sys

if not __debug__:raise RuntimeError("enable assertions")
tau0=10**6


def plan(kappa,gamma):
    # Use the already stored phase adjustments in the first profile.
    _,rows,_=rt.load(rt.table(0))
    rows=[(l,h,min(64*rt.P,2*rt.X*rt.P//h,4*phi),L,R,tau0)
          for l,h,phi,L,R,_ in rows]
    trial=(kappa,gamma,100,0,75,0,0)
    return rt.verify(trial,rows)


def path(kappa,gamma):
    return Path(__file__).with_name(f'width_{kappa}_{gamma}.txt')


def serialize(params,rates,rows,M):
    head=' '.join(map(str,[*params,len(rows),*rates]))+'\n'
    return head+''.join(' '.join(map(str,[*r,*v.flat]))+'\n'
                       for r,v in zip(rows,M,strict=True))


def load(k,g):
    params,rates,rows=plan(k,g)
    p=path(k,g)
    lines=p.read_text(encoding='ascii').splitlines()
    assert list(map(int,lines[0].split()))==[*params,len(rows),*rates]
    q=np.array([list(map(int,x.split())) for x in lines[1:]],dtype=np.int64)
    assert np.array_equal(q[:,:6],np.array(rows))
    return rows,q[:,6:].reshape(len(rows),3,len(rates),3,14)


def main():
    common()
    kg=[tuple(map(int,s.split('/'))) for s in sys.argv[1:] if s!='--emit']
    assert kg and all(len(v)==2 for v in kg)
    jobs=[plan(*s) for s in kg]
    then=perf_counter()
    raw=launch(jobs,panels=True,parts=True)
    short=[(p,r,v[::43]) for p,r,v in jobs]
    cross=launch(short,panels=True)
    for i,(k,g) in enumerate(kg):
        M=np.array(raw[i],dtype=np.int64)
        assert M.min()>-2**54 and M.max()<2**54
        C=np.array(cross[i],dtype=np.int64)
        print('k, g',k,g,'shape',M.shape,'extrema',M.min(),M.max(),
              'minimum difference to unsplit upper',np.min(M[::43].sum(axis=1)-C),
              'elapsed',round(perf_counter()-then,2),flush=True)
        # Outward evaluations can differ in either direction. This
        # diagnostic comparison is for transcription errors only.
        p,r,rows=jobs[i]
        if '--emit' in sys.argv:
            path(k,g).write_text(serialize(p,r,rows,M),encoding='ascii',newline='\n')
        v,z=load(k,g)
        assert v==rows and (z>=M).all()
    print('PASS width parts. No claim regarding assembled bounds.')


if __name__=='__main__':main()
