"""Offline IS-2 first-hit regression, in game coordinates, neutral turret."""
from pathlib import Path
import numpy as np
import hkscale as h

base=Path(__file__).resolve().parents[1]/'IS2'/'converted'
parts=[37,38,39,55,57,58,29,31]
def read_faces(raw,a,j):
    b=a['b']
    k,sections=a['mesh'][j]
    assert len(sections)==1
    s=sections[0]
    nv,nf=b[s+60],b[s+64]
    fp=s+((80+(2*nf-1)*4+15)//16*16)
    faces=np.frombuffer(b,'u1',nf*4,fp).reshape(-1,4)
    v=np.frombuffer(b,'<u4',nv,(fp+4*nf+15)//16*16)
    origin=h.fl(b,s+32,3)+np.frombuffer(raw,'<f4',3,80+16*j)
    pts=np.c_[v&2047,(v>>11)&2047,v>>22]*h.fl(b,s+44,3)+origin
    return pts[np.vstack((faces[:,:3],faces[faces[:,2]!=faces[:,3]][:,[0,2,3]]))]
def cast(mesh,axis,sign):
    # Orthographic 2 cm grid, first intersection along each ray.
    X,Y=np.meshgrid(np.arange(-3.997,4,.02),np.arange(.009,3,.02))
    depth=np.full(X.shape,-np.inf)
    labels=np.zeros(X.shape,int)
    for part in parts:
        for tri in mesh[part]:
            a,b,c=tri[:,[2-axis,1,axis]]
            u,v=b-a,c-a
            det=u[0]*v[1]-u[1]*v[0]
            if abs(det)<1e-7:continue
            i=((X-a[0])*v[1]-(Y-a[1])*v[0])/det
            j=((Y-a[1])*u[0]-(X-a[0])*u[1])/det
            z=sign*(a[2]+i*u[2]+j*v[2])
            ok=(i>=0)&(j>=0)&(i+j<=1)&(z>depth)
            depth[ok]=z[ok]
            labels[ok]=part
    return labels
for file in ('collision.hkres','collision-hit.hkres'):
    raw=bytearray((base/file).read_bytes())
    layers=h.read(raw)
    mesh={p:read_faces(raw,layers[0],p) for p in parts}
    updated=file=='collision-hit.hkres'
    if updated:
        for p in parts+[30,40,56,32]:
            assert np.allclose(read_faces(raw,layers[0],p),read_faces(raw,layers[1],p)),p
    for axis,sign,name in [(2,1,'front'),(2,-1,'rear'),(0,1,'left'),(0,-1,'right')]:
        labels=cast(mesh,axis,sign)
        area=lambda p: round(np.count_nonzero(labels==p)*.0004,3)
        print(file,name,round(np.count_nonzero(labels)*.0004,3),{p:area(p) for p in parts if area(p)})
        if not updated:continue
        def hit(x,y,expected):
            found=labels[round((y-.009)/.02),round((x+3.997)/.02)]
            assert found==expected,(name,x,y,found,expected)
        if axis==2:
            for x in (-.6,.0,.6):
                hit(x,.72,37 if sign==1 else 55)
                hit(x,1.4,37 if sign==1 else 55)
                hit(x,2.,29)
            for x in (.95,1.22,1.49):
                hit(x,.58,57);hit(-x,.58,58)
            assert abs(area(57)-area(58))<.04
        else:
            hit(0,.55,57 if sign==1 else 58)
            hit(.4,1.4,38);hit(-2.,1.4,39);hit(.7,2.,29)
            hit(-1.8,1.85,0)
            if sign==1:left=labels
            else:assert np.mean(np.where(left==57,58,left)!=labels)<.002
