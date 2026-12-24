# screen-error driven LODs: weld what only differs by normal, simplify within an absolute error, give every corner back the original vertex whose normal fits its face
import ctypes as C,numpy as np,meshoptimizer as mo
from meshoptimizer.simplifier import lib as _L
_f=_L.meshopt_simplifyWithAttributes;_z=C.c_size_t;_u=C.POINTER(C.c_uint);_p=C.POINTER(C.c_float);_f.restype=_z
_f.argtypes=[_u,_u,_z,_p,_z,_z,_p,_z,_p,_z,C.POINTER(C.c_ubyte),_z,C.c_float,C.c_uint,_p]   # the wrapper leaves these out: wrong stack layout on Apple silicon
def weld(o,mode):
    k='w'+mode
    if k not in o:
        V=o['V'];key=(V[:,:3]*2e3).round()
        if mode=='uv':key=np.c_[key,(V[:,10:12]*4096).round()]
        _,ia,inv=np.unique(key,axis=0,return_index=True,return_inverse=True);inv=inv.ravel();od=np.argsort(inv,kind='stable');s=inv[od];n=len(ia)
        o[k]=(ia,inv,od,np.searchsorted(s,np.arange(n),'left'),np.searchsorted(s,np.arange(n),'right'))
    return o[k]
def simp1(o,err,mode='uv',attr=True):
    """err in metres; returns corner indices into o['V']"""
    F=o['F']
    if err<=0:return F
    V=o['V'].astype(float);ia,inv,od,lo,hi=weld(o,mode);G=inv[F];G=G[(G[:,0]!=G[:,1])&(G[:,1]!=G[:,2])&(G[:,0]!=G[:,2])]
    if not len(G):return G
    P=np.ascontiguousarray(V[ia,:3],np.float32);ix=G.astype(np.uint32).ravel().copy();d=np.zeros_like(ix);re=np.zeros(1,np.float32)
    A=np.ascontiguousarray(V[ia,10:12],np.float32);w=np.full(2,err*1.5 if attr else 0,np.float32)
    n=mo.simplify_with_attributes(d,ix,P,A,w,target_index_count=3,target_error=C.c_float(float(err)),options=mo.SIMPLIFY_ERROR_ABSOLUTE|mo.SIMPLIFY_PRUNE,result_error=re)
    H=d[:n].reshape(-1,3).astype(int)
    if not len(H):return H
    fn=np.cross(P[H[:,1]]-P[H[:,0]],P[H[:,2]]-P[H[:,0]]).astype(float);fn/=np.linalg.norm(fn,axis=1,keepdims=True)+1e-12;h=H.ravel();ln=hi[h]-lo[h];ow=np.repeat(np.arange(len(h)),ln);st=np.cumsum(ln)-ln;cd=od[np.arange(ln.sum())-np.repeat(st,ln)+np.repeat(lo[h],ln)]
    dt=(V[cd,3:6]*fn[ow//3]).sum(1)
    if mode=='pos':   # keep the three corners on one texture island where one covers them all
        il=islands(o)[cd];f=ow//3;key=f.astype(np.int64)*(il.max()+1)+il;uk,ki=np.unique(key,return_inverse=True)
        best=np.full((len(uk),3),-9.);np.maximum.at(best,(ki,ow%3),dt);full=(best>-9).all(1);sc=np.where(full,best.sum(1),-99.)
        uf=uk//(il.max()+1);q=np.lexsort((-sc,uf));first=np.unique(uf[q],return_index=True)[1];win=np.zeros(len(H),np.int64)-1;w_=q[first];ok=full[w_];win[uf[w_[ok]].astype(int)]=w_[ok]
        dt=dt+np.where(ki==win[f],10,0);STAT[0]+=len(H);STAT[1]+=(win<0).sum()
    q=np.lexsort((-dt,ow));return cd[q][st].reshape(-1,3)
STAT=[0,0]
def simp(o,err,mode='uv'):
    """long thin pieces (aerials, gun barrels) get an error tied to their thickness, everything else the level's error"""
    if err<=0:return o['F']
    if 'thin' not in o:
        from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components as cc
        V=o['V'];inv=weld(o,'pos')[1];F=inv[o['F']];n=inv.max()+1;lab=cc(coo_matrix((np.ones(len(F)*2),(np.r_[F[:,0],F[:,1]],np.r_[F[:,1],F[:,2]])),shape=(n,n)),False)[1][F[:,0]]
        od=np.argsort(lab,kind='stable');cut=np.flatnonzero(np.diff(lab[od]))+1;o['thin']=[];rest=[]
        for g in np.split(od,cut):
            P=V[np.unique(o['F'][g]),:3].astype(float);P=P-P.mean(0)
            if len(g)<8 or np.ptp(P,0).max()<.5:rest.append(g);continue
            e=np.sort(np.ptp(P@np.linalg.svd(P,full_matrices=False)[2].T,0))
            (o['thin'].append((g,e[1])) if e[1]<.45 and e[2]>4*e[1] else rest.append(g))
        o['rest']=np.concatenate(rest) if rest else np.zeros(0,int)
    out=[];F=o['F']
    for g,c in [(o['rest'],None)]+o['thin']:
        if not len(g):continue
        q=dict(V=o['V'],F=F[g])
        for k in('wuv','wpos'):
            if k in o:q[k]=o[k]
        e=err if c is None else min(err,.12*c);H=simp1(q,e,mode if e>.006 else 'uv')
        for k in('wuv','wpos'):
            if k in q:o[k]=q[k]
        if len(H):out.append(H)
    return np.vstack(out) if out else np.zeros((0,3),int)
def islands(o):
    if 'isl' not in o:
        from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components as cc
        inv=weld(o,'uv')[1];F=inv[o['F']];n=inv.max()+1;o['isl']=cc(coo_matrix((np.ones(len(F)*2),(np.r_[F[:,0],F[:,1]],np.r_[F[:,1],F[:,2]])),shape=(n,n)),False)[1][inv]
    return o['isl']
# (error in metres, weld) per level: about one pixel at the distance where the level starts (LodGroups/Vehicle_Generic: 5, 15, 30, 60, 100 m)
LEV=[(0,'uv'),(.0045,'uv'),(.010,'pos'),(.020,'pos'),(.040,'pos'),(.070,'pos')]
