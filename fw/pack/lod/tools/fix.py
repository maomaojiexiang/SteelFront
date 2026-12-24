# reduce, measure how far the texture slid on every new face, lock the original corners there, reduce again
import numpy as np,simp2
from scipy.spatial import cKDTree
def nrm(t):
    n=np.cross(t[:,1,:3]-t[:,0,:3],t[:,2,:3]-t[:,0,:3]).astype(float);a=np.linalg.norm(n,axis=1);return n/np.maximum(a,1e-15)[:,None],a/2
def sample(t,a,step,mx=400):
    c=np.clip(np.ceil(a/step**2),1,mx).astype(int);i=np.repeat(np.arange(len(t)),c);r=np.random.default_rng(1);u=r.random((len(i),2));q=u.sum(1)>1;u[q]=1-u[q];w=np.c_[1-u.sum(1),u];return i,(t[i]*w[...,None]).sum(1)
class Ref:
    def __init__(s,V,F):
        t=V[F].astype(float);n,a=nrm(t);k=a>1e-8;t,n,a=t[k],n[k],a[k];e1,e2=t[:,1]-t[:,0],t[:,2]-t[:,0];A=np.stack([e1[:,:3],e2[:,:3],n],1);D=np.stack([e1[:,10:12],e2[:,10:12],0*e1[:,10:12]],1)
        s.J=np.linalg.solve(A,D);s.n=n;s.step=max(.008,np.sqrt(a.sum()/500000));s.i,p=sample(t,a,s.step);s.F=F[k];s.w=(a/np.bincount(s.i,minlength=len(a)))[s.i];s.p=p[:,:3];s.uv=p[:,10:12];s.sn=p[:,3:6]/np.maximum(np.linalg.norm(p[:,3:6],axis=1),1e-9)[:,None];s.t=cKDTree(np.c_[s.p,n[s.i]*.15]);s.d=simp2.dens(V,F)
    def slide(s,V,H,step=.02,tol=None):
        t=V[H].astype(float);n,a=nrm(t);i,p=sample(t,a,step);d,j=s.t.query(np.c_[p[:,:3],n[i]*.15],k=8,workers=2);q=p[:,None,:3]-s.p[j];u=s.uv[j]+np.einsum('abc,abcd->abd',q,s.J[s.i[j]]);du=np.linalg.norm(u-p[:,None,10:12],axis=2).min(1)/s.d
        if tol:   # shading: more than about 37 degrees off counts as a slide too
            sn=p[:,3:6]/np.maximum(np.linalg.norm(p[:,3:6],axis=1),1e-9)[:,None];du=np.where(np.einsum('abc,ac->ab',s.sn[j],sn).max(1)<.8,np.maximum(du,2*tol),du)
        m=np.zeros(len(H));np.maximum.at(m,i,du);w=a[i]/np.bincount(i,minlength=len(H))[i];return m,a,p[:,:3],i,du,w
def missing(s,V,H,err):
    """samples of the full surface that have no new surface of the same facing nearby, only where a visible patch is gone"""
    st=max(.015,err/2);t=V[H].astype(float);n,a=nrm(t);i,p=sample(t,a,st,4000);D=1.25*err+1.5*st
    d=cKDTree(np.c_[p[:,:3],n[i]*D]).query(np.c_[s.p,s.n[s.i]*D],distance_upper_bound=D,workers=2)[0];x=np.flatnonzero(~np.isfinite(d))
    if not len(x):return x
    q=cKDTree(s.p[x]);R=3*err+.02;N=s.n[s.i[x]]
    ar=np.array([s.w[x[k]][(N[k]@N[j])>.5].sum() for j,k in enumerate(q.query_ball_point(s.p[x],R,workers=2))])
    return x[ar>(3*err)**2+4e-4]
def reduce(V,F,err,tol,ref,rounds=3,**kw):
    lock=np.zeros(len(V),bool);log=[];tot=ref.w.sum();tv=cKDTree(V[:,:3].astype(float))
    for r in range(rounds+1):
        H=simp2.run(V,F,err,hard=lock,**kw)
        if not len(H):return H,log
        m,a,p,i,du,w=ref.slide(V,H,tol=tol);g=np.bincount(i,w*(du>tol),minlength=len(H));bad=g>(3*err)**2;mi=missing(ref,V,H,err);log.append((len(H),round(float(100*g[bad].sum()/w.sum()),2),round(float(100*ref.w[mi].sum()/tot),2)))
        if r==rounds or (log[-1][1]<.05 and log[-1][2]<.03):break
        if len(mi):lock[np.unique(ref.F[np.unique(ref.i[mi])])]=True
        if bad.any():lock[np.unique(H[bad])]=True
        x=p[(du>tol)&bad[i]]
        if len(x):
            for q in tv.query_ball_point(x,.01+.02*r,workers=2):lock[q]=True
    return H,log
