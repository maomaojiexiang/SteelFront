# v0.5706: T-34-57 hit meshes built from the T-34-57 model (planes measured from its GLB hull with the same method as T-34-85 hitcook.py), replaces the Tiger boxes
# usage: hitcook57.py in.hkres out.hkres T34-57_named.glb   (run after hkmap57.py; world = game frame = GLB + (0,0,.386))
import sys,struct,hashlib,pickle,numpy as np; sys.path.insert(0,'.')
import hkscale as h
from glbinfo import load, acc, walk
src,dst,glb=sys.argv[1:4]
raw=bytearray(open(src,'rb').read()); oT=struct.unpack_from('<I',raw,8)[0]; oB=struct.unpack_from('<I',raw,20)[0]
Tj=lambda j: np.frombuffer(raw,'<f4',3,oT+16*j).astype(float)
P=lambda *a: np.array(a,float)
# ---- hull planes (measured, see 流程与经验) ----
BY,SF,DK,XL,ZR=.40,1.094,1.64,.922,-.90            # 57 measured: belly, sponson floor, deck, lower wall, side/rear split
xs=lambda y:(1.682-.6428*y)/.7660                 # 57 upper side plate 40 deg (.766x+.643y=1.682)
YA=(2.258-1.028)/(2*.8660)                        # 57 nose apex (glacis .866y+.5z=2.258, lower nose -.866y+.5z=1.028)
zf=lambda y:(2.258-.8660*y)/.5 if y>=YA else (1.028+.8660*y)/.5   # 57 glacis 60 / lower nose 60
YB=(2.359-.6691*1.676)/(.7431+.6691)              # 57 rear apex
zr=lambda y:(.7431*y-2.359)/.6691 if y>=YB else -1.676-y          # 57 rear upper 48 / rear lower 45
G={}
def hull(s):
    A,B,C,D=(XL,BY),(XL,SF),(xs(SF),SF),(xs(DK),DK)
    at=lambda p,z:P(s*p[0],p[1],z)
    return A,B,C,D,at
F,S,R,TL=[],[],[],[]
for s in(1,-1):
    A,B,C,D,at=hull(s)
    Ef,Er=P(s*XL,YA,zf(YA)),P(s*XL,YB,zr(YB))
    S+=[([at(A,ZR),at(A,zf(BY)),Ef,at(B,zf(SF)),at(B,ZR)],(s,0,0)),([at(B,ZR),at(B,zf(SF)),at(C,zf(SF)),at(C,ZR)],(0,-1,0)),([at(C,ZR),at(C,zf(SF)),at(D,zf(DK)),at(D,ZR)],(s*.766,.643,0))]
    R+=[([at(A,ZR),at(A,zr(BY)),Er,at(B,zr(SF)),at(B,ZR)],(s,0,0)),([at(B,ZR),at(B,zr(SF)),at(C,zr(SF)),at(C,ZR)],(0,-1,0)),([at(C,ZR),at(C,zr(SF)),at(D,zr(DK)),at(D,ZR)],(s*.766,.643,0))]
A,B,C,D,_=hull(1)
for Q,z in((S,zf),(R,zr)):
    e=ZR
    Q+=[([P(-D[0],DK,e),P(D[0],DK,e),P(D[0],DK,z(DK)),P(-D[0],DK,z(DK))],(0,1,0)),([P(-XL,BY,e),P(XL,BY,e),P(XL,BY,z(BY)),P(-XL,BY,z(BY))],(0,-1,0))]
F=[([P(-XL,BY,zf(BY)),P(XL,BY,zf(BY)),P(XL,YA,zf(YA)),P(-XL,YA,zf(YA))],(0,-.866,.5)),
   ([P(-XL,YA,zf(YA)),P(XL,YA,zf(YA)),P(XL,SF,zf(SF)),P(-XL,SF,zf(SF))],(0,.866,.5)),
   ([P(-C[0],SF,zf(SF)),P(C[0],SF,zf(SF)),P(D[0],DK,zf(DK)),P(-D[0],DK,zf(DK))],(0,.866,.5))]
TL=[([P(-XL,BY,zr(BY)),P(XL,BY,zr(BY)),P(XL,YB,zr(YB)),P(-XL,YB,zr(YB))],(0,-.707,-.707)),
    ([P(-XL,YB,zr(YB)),P(XL,YB,zr(YB)),P(XL,SF,zr(SF)),P(-XL,SF,zr(SF))],(0,.743,-.669)),
    ([P(-C[0],SF,zr(SF)),P(C[0],SF,zr(SF)),P(D[0],DK,zr(DK)),P(-D[0],DK,zr(DK))],(0,.743,-.669))]
# ---- turret: three homothetic rings (planar side faces), roof; cupola on 31/32 ----
M=np.array([(.32,-.25),(.73,-.18),(.88,.30),(.88,1.05),(.73,1.68),(.41,1.98)])   # 57 turret plan (measured: x +-.90, z -.25..1.98)
CZ57=.86
ring=lambda k,y:[P(x*k,y,CZ57+k*(z-CZ57)) for x,z in M]+[P(-x*k,y,CZ57+k*(z-CZ57)) for x,z in M[::-1]]
R0,R1,R2=ring(1.0,DK),ring(.82,2.00),ring(.57,2.34)
TU=[]
for a,b in((R0,R1),(R1,R2)):
    for i in range(12):
        j=(i+1)%12;q=[a[i],a[j],b[j],b[i]];c=sum(q)/4;o=c-P(0,c[1],.85);TU.append((q,tuple(o)))
TU.append((R2,(0,1,0)))
# cupola from the model points (left rear of the roof)
glbd=load(glb);TUR=[]
def cb(n,t,p):
    if 'mesh' in n and n.get('name') in('bone_turret','track_l','track_r'):
        for pr in glbd[2]['meshes'][n['mesh']]['primitives']:
            TUR.append((n['name'],acc(*glbd,pr['attributes']['POSITION']).astype(float)@t[:3,:3].T+t[:3,3]+P(0,0,.386)))
walk(glbd[2],cb)
tp=np.vstack([x for k,x in TUR if k=='bone_turret']);cu=tp[(tp[:,1]>2.28)&(tp[:,0]>0.05)];lo,hi=cu.min(0),cu.max(0)
CU=[];cb_=[P(lo[0],2.20,lo[2]),P(hi[0],2.20,lo[2]),P(hi[0],2.20,hi[2]),P(lo[0],2.20,hi[2])];ct=[P(v[0],hi[1],v[2]) for v in cb_]
for i in range(4):
    j=(i+1)%4;q=[cb_[i],cb_[j],ct[j],ct[i]];o=(sum(q)/4-(lo+hi)/2);o[1]=0;CU.append((q,tuple(o)))
CU.append((ct,(0,1,0)))
print('cupola x %.2f..%.2f z %.2f..%.2f top %.2f'%(lo[0],hi[0],lo[2],hi[2],hi[1]))
# ---- tracks: side profile from the model, 12 support points ----
def track(name):
    x=np.vstack([v for k,v in TUR if k==name]);x0,x1=x[:,0].min(),x[:,0].max();yz=x[:,[2,1]]
    # v0.5707: true 2D convex hull of the track silhouette (the old 12-direction support sample
    # cut the flat bottom down to one vertex and left a big unhittable band under the track).
    # part 57/58 capacity is 36 verts / 25 prims -> at most 13 outline points.
    def cr(a,b,c): return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    P2=sorted(set(map(tuple,np.round(yz,5))))
    lo=[]
    for p in P2:
        while len(lo)>=2 and cr(lo[-2],lo[-1],p)<=0: lo.pop()
        lo.append(p)
    up=[]
    for p in reversed(P2):
        while len(up)>=2 and cr(up[-2],up[-1],p)<=0: up.pop()
        up.append(p)
    hull=np.array(lo[:-1]+up[:-1],float)
    while len(hull)>13:
        n=len(hull);bi=None
        for i in range(n):
            a=hull[(i-1)%n];b=hull[i];c=hull[(i+1)%n]
            d=abs((b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]))/(np.linalg.norm(c-a)+1e-12)
            if bi is None or d<bi[0]:bi=(d,i)
        hull=np.delete(hull,bi[1],axis=0)
    pts=[np.array(p) for p in hull]
    out=[([P(x1,y,z) for z,y in pts][::-1],(1,0,0)),([P(x0,y,z) for z,y in pts],(-1,0,0))]
    for i in range(len(pts)):
        j=(i+1)%len(pts);(z0,y0),(z1,y1)=pts[i],pts[j];out.append(([P(x0,y0,z0),P(x0,y1,z1),P(x1,y1,z1),P(x1,y0,z0)],(0,z1-z0,-(y1-y0))))
    print(name,'profile',len(pts),'x %.2f..%.2f'%(x0,x1),'z %.2f..%.2f y %.2f..%.2f'%(yz[:,0].min(),yz[:,0].max(),yz[:,1].min(),yz[:,1].max()));return out
TRL,TRR=track('track_l'),track('track_r')
GEOM={37:F,38:S,30:S,39:R,40:R,55:TL,56:TL,29:TU,31:CU,32:CU,57:TRL if Tj(57)[0]>0 else TRR,58:TRR if Tj(57)[0]>0 else TRL}
TINY=[6,7,11,12,27,28,8,41,42,44]      # tiger leftovers floating over the engine deck / behind the rear plate
# ---- polygons -> planar quads (a triangle becomes a quad with an extra point on one edge) ----
def quads(polys):
    V=[];Q=[]
    def vi(x):
        x=tuple(np.round(x,5))
        if x not in V:V.append(x)
        return V.index(x)
    for p,o in polys:
        p=[np.asarray(x,float) for x in p];nn=np.cross(p[1]-p[0],p[2]-p[0])
        if np.linalg.norm(nn)<1e-9:nn=np.cross(p[2]-p[0],p[3]-p[0])
        if nn@np.array(o,float)<0:p=p[::-1]
        k=1
        while k+2<len(p):Q.append([vi(p[0]),vi(p[k]),vi(p[k+1]),vi(p[k+2])]);k+=2
        if k+1==len(p)-1:a,b,c=p[0],p[k],p[k+1];Q.append([vi(a),vi(b),vi((b+c)/2),vi(c)])
    return np.array(V),Q
fl=h.fl;rep={}
for n,Aa in h.read(raw).items():
    b=Aa['b']
    for j,(k,ss) in enumerate(Aa['mesh']):
        if j not in GEOM and j not in TINY:continue
        s=ss[0];nv,nf=b[s+60],b[s+64];org=fl(b,s+32,3);sc=fl(b,s+44,3);T=Tj(j)
        if j in TINY:
            rel=P(0,1.2,.5)-T;arr=np.array([rel-.03,rel+.03])
        else:
            V,Q=quads(GEOM[j]);arr=np.array([V.min(0)-.01,V.max(0)+.01])-T
        for p in(k+32,s):fl(b,p,8).reshape(2,4)[:,:3][:]=arr
        np.frombuffer(raw,'<f4',8,oB+32*j).reshape(2,4)[:,:3][:]=arr
        org[:]=arr[0];sc[:]=(arr[1]-arr[0])/[2047,2047,1023]
        if j in TINY:rep[j]='tiny';continue
        fp=s+((80+(2*nf-1)*4+15)//16*16);pr=np.frombuffer(b,'u1',4*nf,fp).reshape(-1,4);ts=pr[:,2]==pr[:,3];t=int(ts.sum())
        assert len(V)<=nv,(j,len(V),nv);assert t%2==0 and len(Q)>t//2 and len(Q)-t//2<=nf-t,(j,len(Q),t,nf)
        tr=[];[tr.extend([[a,b_,c,c],[a,c,d,d]]) for a,b_,c,d in Q[:t//2]];body=Q[t//2:];m=len(body)
        while len(body)<nf-t:body.append(body[len(body)%m])
        pr[~ts]=body
        if t:pr[ts]=tr
        d=s+(((80+(2*nf-1)*4+15)//16*16+4*nf+15)//16)*16;u=np.frombuffer(b,'<u4',nv,d)
        VV=np.vstack([V,np.repeat(V[:1],nv-len(V),0)]);g=np.rint((VV-org-T)/sc).astype('i8')
        assert(g>=0).all() and (g<=[2047,2047,1023]).all(),j
        u[:]=g[:,0]|(g[:,1]<<11)|(g[:,2]<<22)
        nodes=np.frombuffer(b,'u1',(2*nf-1)*4,s+80).reshape(-1,4);assert sorted(int(a)//2 for a in nodes[:,3] if a%2==0)==list(range(nf));nodes[:,:3]=0
        W=np.c_[u&2047,(u>>11)&2047,u>>22]*sc+org+T;assert abs(W-VV).max()<5e-3,(j,abs(W-VV).max())
        for f in pr.tolist():
            for tt in([f[0],f[1],f[2]],)+(([f[0],f[2],f[3]],) if f[2]!=f[3] else ()):
                assert np.linalg.norm(np.cross(W[tt[1]]-W[tt[0]],W[tt[2]]-W[tt[0]]))/2>1e-4,(j,f)
        rep[j]='%d/%d verts, %d/%d prims (%d tri)'%(len(V),nv,len(Q),nf,t)
for j in sorted(rep):print(' part',j,rep[j])
open(dst,'wb').write(raw);print('sha',hashlib.sha256(raw).hexdigest().upper()[:8],'size',len(raw))
# decode every part (pack 0) for the review pictures
D={};b=h.read(raw)[0]['b']
for j,(k,ss) in enumerate(h.read(raw)[0]['mesh']):
    s=ss[0];nv,nf=b[s+60],b[s+64];org=fl(b,s+32,3);sc=fl(b,s+44,3);T=Tj(j)
    fp=s+((80+(2*nf-1)*4+15)//16*16);pr=np.frombuffer(b,'u1',4*nf,fp).reshape(-1,4)
    d=s+(((80+(2*nf-1)*4+15)//16*16+4*nf+15)//16)*16;u=np.frombuffer(b,'<u4',nv,d).astype('i8')
    W=np.c_[u&2047,(u>>11)&2047,u>>22]*sc+org+T;f=[]
    for q in pr.tolist():f+=[[q[0],q[1],q[2]]]+([[q[0],q[2],q[3]]] if q[2]!=q[3] else [])
    D[j]=(W,np.array(f),T)
pickle.dump(D,open(dst+'.pkl','wb'))
