# error driven reduction that keeps the picture in place: position error in metres, texture shift and normals count too.
# hard edges may be crossed, texture seams move only as a pair
import ctypes as C,numpy as np
import os
L=C.CDLL(os.path.join(os.path.dirname(os.path.abspath(__file__)),"libmo.dylib"))
_f=L.meshopt_simplifyWithAttributes;z=C.c_size_t;U=C.POINTER(C.c_uint);P=C.POINTER(C.c_float);_f.restype=z
_f.argtypes=[U,U,z,P,z,z,P,z,P,z,C.POINTER(C.c_ubyte),z,C.c_float,C.c_uint,P]
ABS,PRUNE,PERM=4,8,32
def dens(V,F):
    """texture units per metre (median by area)"""
    a=V[F];p=np.linalg.norm(np.cross(a[:,1,:3]-a[:,0,:3],a[:,2,:3]-a[:,0,:3]),axis=1);e=a[:,:,10:12];q=abs((e[:,1,0]-e[:,0,0])*(e[:,2,1]-e[:,0,1])-(e[:,1,1]-e[:,0,1])*(e[:,2,0]-e[:,0,0]));k=p>1e-9
    if not k.any():return .15
    d=np.sqrt(q[k]/p[k]);o=np.argsort(d);c=np.cumsum(p[k][o]);return max(float(d[o][np.searchsorted(c,c[-1]/2)]),1e-3)
def run(V,F,err,opt=ABS|PRUNE|PERM,uvk=3.,nk=1.,protect=True,hard=None):
    V=np.asarray(V);F=np.asarray(F)
    u,inv=np.unique(F,return_inverse=True);v=V[u];i=inv.astype(np.uint32).ravel()
    X=np.ascontiguousarray(v[:,:3],np.float32);A=np.ascontiguousarray(np.c_[v[:,3:6],v[:,10:12]],np.float32);w=np.array([err*nk]*3+[1/(dens(V,F)*uvk)]*2,np.float32)
    lock=np.zeros(len(v),np.ubyte)
    if protect:   # places with more than one texture coordinate
        g=np.unique(X.round(5),axis=0,return_inverse=True)[1].ravel();lo=np.full((g.max()+1,2),9e9);hi=-lo;np.minimum.at(lo,g,v[:,10:12]);np.maximum.at(hi,g,v[:,10:12]);lock[((hi-lo).max(1)>2e-4)[g]]=2
    if hard is not None:lock[hard[u]]|=1
    d=np.zeros_like(i);re=C.c_float();n=_f(d.ctypes.data_as(U),i.ctypes.data_as(U),len(i),X.ctypes.data_as(P),len(v),12,A.ctypes.data_as(P),20,w.ctypes.data_as(P),5,lock.ctypes.data_as(C.POINTER(C.c_ubyte)),0,float(err),opt,C.byref(re))
    return u[d[:n].reshape(-1,3).astype(int)]
