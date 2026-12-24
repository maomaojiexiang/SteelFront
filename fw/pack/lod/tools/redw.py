# reduce levels 1-5 of a car mesh. usage: red.py <dir with tiger.res + l0..5.bin> <res name>. writes <dir>/new/
import struct,sys,os,json,time,numpy as np
from multiprocessing import Pool
import simp2,fix
TOL=(0,.015,.025,.04,.07,.11)   # texture slide allowed, metres
D,RN=sys.argv[1],sys.argv[2];OUT=sys.argv[3] if len(sys.argv)>3 else 'new';FREE=int(sys.argv[4]) if len(sys.argv)>4 else 9   # FREE: from this level on texture seams may be crossed
ERR=(0,.0045,.010,.020,.040,.070);R=open(f'{D}/{RN}','rb').read()
I=lambda o,r=R:struct.unpack_from('<I',r,o)[0];P=lambda o:struct.unpack_from('<Q',R,o)[0]
A=[P(32+8*l) for l in range(6)]
def secs(l):
    s=P(A[l]+12);return [s+304*j for j in range(I(A[l]+8))]
def geo(l,y):
    b=open(f'{D}/l{l}.bin','rb').read();ib,vb=I(A[l]+88),I(A[l]+92);w=4 if I(A[l]+84)==46 else 2;assert ib+vb==len(b)
    n,st,vo,vc=struct.unpack_from('<4I',R,y+32);sd=R[y+48]
    return np.frombuffer(b,'u1',vc*sd,vo).reshape(vc,sd),np.frombuffer(b,'<u%d'%w,n*3,vb+st*w).reshape(-1,3).astype(int)
def dec(a):
    h=a.copy().view('<f2').astype(np.float32)
    if a.shape[1]==32:return np.c_[h[:,0:3],h[:,4:7],h[:,8:11],h[:,3],h[:,12:14]],np.zeros(len(a),int)   # wreck: no parts
    assert not a[:,9:12].any(),"more than one bone"
    return np.c_[h[:,0:3],h[:,6:9],h[:,10:13],h[:,3],h[:,14:16]],a[:,8].astype(int)
def seen(l):return sorted((y for y in secs(l) if I(y+32) and R[y+48] in(32,36)),key=lambda y:-I(y+32))
def main_secs(l):return seen(l)[:1]
def extra(l):return sorted(seen(l)[1:],key=lambda y:I(y+40))   # other materials (IS-2 screens): kept as they are, not in the depth pass
def thin(V,F):
    """connected pieces that are long and thin (aerial, barrels, rails) and their thickness"""
    from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components as cc
    g=np.unique((V[:,:3]*2e3).round(),axis=0,return_inverse=True)[1].ravel()[F];n=g.max()+1;lab=cc(coo_matrix((np.ones(len(F)*2),(np.r_[g[:,0],g[:,1]],np.r_[g[:,1],g[:,2]])),shape=(n,n)),False)[1][g[:,0]]
    od=np.argsort(lab,kind='stable');out=[];rest=[]
    for q in np.split(od,np.flatnonzero(np.diff(lab[od]))+1):
        X=V[np.unique(F[q]),:3].astype(float);X=X-X.mean(0)
        if len(q)<8 or np.ptp(X,0).max()<.5:rest.append(q);continue
        e=np.sort(np.ptp(X@np.linalg.svd(X,full_matrices=False)[2].T,0))
        (out.append((q,e[1])) if e[1]<.45 and e[2]>4*e[1] else rest.append(q))
    return (np.concatenate(rest) if rest else np.zeros(0,int)),out
def work(a):
    l,k,ids,V,F,es=a;rest,th=thin(V,F);o=[];ref=fix.Ref(V,F[rest]) if len(rest) else None
    for q,c in [(rest,None)]+th:
        if not len(q):continue
        e=es if c is None else min(es,.12*c);H=fix.reduce(V,F[q],e,TOL[l]*max(1,es/ERR[l]*.8),ref,protect=l<FREE)[0] if c is None and ref else simp2.run(V,F[q],e,protect=l<FREE)
        if c is not None and not len(H):H=F[q]
        if len(H):o.append(H)
    return l,k,ids[np.vstack(o)] if o else np.zeros((0,3),int)
def mats(l):
    n=I(A[l]+164);return np.frombuffer(R,'<f4',n*16,I(A[l]+176)).reshape(n,4,4).astype(float)
def world(raw,M):
    b=raw[:,8].astype(int);return np.einsum('ij,ijk->ik',raw[:,:6].copy().view('<f2').astype(float),M[b][:,:3,:3])+M[b][:,3,:3]
def move(raw,l):
    """levels may hang the same geometry on other part numbers (Tiger hull: 44 near, 37 far): follow the old file of the level"""
    from scipy.spatial import cKDTree
    M0,M=mats(0),mats(l);old=geo(l,main_secs(l)[0])[0];have=set(old[:,8].tolist());out=raw.copy();b=raw[:,8].astype(int);W=world(raw,M0);say={}
    # corners of the old level are corners of the full mesh: look every one up and note which part it hangs on now
    ob=old[:,8].astype(int);ow=world(old,M)
    for k in np.unique(b):
        q=b==k;n=k
        if k not in have or abs(M[k]-M0[k]).max()>1e-4:
            t=cKDTree(W[q]);d=t.query(ow)[0]<.004;c=np.bincount(ob[d],minlength=61);tot=np.bincount(ob,minlength=61);sh=np.where(tot>0,c/np.maximum(tot,1),0)*(c>20);n=int(sh.argmax())
            assert sh[n]>.7,(l,k,n,sh[n],int(c[n]),int(q.sum()));say[int(k)]=n
        if n!=k or abs(M[n]-M0[k]).max()>1e-6:
            assert abs(M[n][:3,:3]-np.eye(3)).max()<1e-4 and abs(M0[k][:3,:3]-np.eye(3)).max()<1e-4,'turned part'
            x=(W[q]-M[n][3,:3]).astype('<f2');out[q,:6]=x.view('u1').reshape(-1,6);out[q,8]=n
    assert abs(world(out,M)-W).max()<.003;return out,say
if __name__=='__main__':
    t0=time.time();ys=main_secs(0);assert len(ys)==1,'one material expected';raw,F=geo(0,ys[0]);V,B=dec(raw)
    assert (B[F]==B[F][:,:1]).all(),'a face spans two parts'
    parts=np.unique(B);js=[]
    for k in parts:
        f=F[B[F[:,0]]==k]
        if not len(f):continue
        u,inv=np.unique(f,return_inverse=True)
        js.append((k,u,V[u],inv.reshape(-1,3)))
    js.sort(key=lambda j:-len(j[3]));LVS=[int(x) for x in os.environ.get('LV','1,2,3,4,5').split(',')]
    pool=Pool(int(os.environ.get('NP','2')))
    os.makedirs(f'{D}/{OUT}',exist_ok=True);r=bytearray(R);tot=0;rep={}
    MUL=[float(x) for x in os.environ.get('MUL','1').split(',')]
    for l,mul in [(l,x) for l in LVS for x in MUL]:
        if l in rep and not rep[l].get('kept'):continue
        res=[(k,h) for _,k,h in pool.imap_unordered(work,[(l,*x,ERR[l]*mul) for x in js])]
        H=np.vstack([h for k,h in sorted(res,key=lambda x:x[0])]);H=H[(H[:,0]!=H[:,1])&(H[:,1]!=H[:,2])&(H[:,0]!=H[:,2])]
        _,pk=np.unique(raw[:,:6],axis=0,return_inverse=True);pk=pk.ravel()[H];H=H[(pk[:,0]!=pk[:,1])&(pk[:,1]!=pk[:,2])&(pk[:,0]!=pk[:,2])]   # faces without area
        u,inv=np.unique(H,return_inverse=True);rl,say=move(raw,l) if raw.shape[1]==36 else (raw,{});m=rl[u];f=inv.reshape(-1,3)
        # depth pass: the very same faces, corners joined where position and part agree, so it can never disagree with the visible mesh
        dy=[y for y in secs(l) if I(y+32) and R[y+48] in(8,12)];dw=8 if m.shape[1]==32 else 12;d0=np.zeros((len(m),dw),'u1');d0[:,:6]=m[:,:6];d0[:,6:8]=np.frombuffer(np.float16(1).tobytes(),'u1');
        if dw==12:d0[:,8:12]=m[:,8:12]
        du,di=np.unique(d0,axis=0,return_inverse=True);g=di.ravel()[f];g=g[(g[:,0]!=g[:,1])&(g[:,1]!=g[:,2])&(g[:,0]!=g[:,2])]
        w=2 if max(len(m),len(du))<65536 else 4;ex=[(y,*geo(l,y)) for y in extra(l)];vb=b''.join(x[1].tobytes() for x in ex);v0=len(vb);assert v0%16==0;vb+=m.tobytes()+du.tobytes();vb+=bytes(-len(vb)%16);ib=b''.join(x[2].astype('<u%d'%w).tobytes() for x in ex);n0=len(ib)//w;ib+=f.astype('<u%d'%w).tobytes()+g.astype('<u%d'%w).tobytes();ib+=bytes(-len(ib)%16);old=os.path.getsize(f'{D}/l{l}.bin')
        if len(vb)+len(ib)>.95*old:
            open(f'{D}/{OUT}/l{l}.bin','wb').write(open(f'{D}/l{l}.bin','rb').read());y=main_secs(l)[0];rep[l]=dict(faces=I(y+32),verts=I(y+44),bytes=old,old=old,kept=True);print(l,rep[l],'new would be',len(f),'at',mul);continue
        q=A[l];struct.pack_into('<I',r,q+84,33 if w==2 else 46);struct.pack_into('<2I',r,q+88,len(ib),len(vb));my=main_secs(l);assert len(my)==1
        struct.pack_into('<4I',r,my[0]+32,len(f),n0,v0,len(m));a0=b0=0
        for y,v,t in ex:struct.pack_into('<4I',r,y+32,len(t),a0,b0,len(v));a0+=3*len(t);b0+=v.nbytes
        for y in dy:struct.pack_into('<4I',r,y+32,len(g),n0+len(f)*3,v0+m.nbytes,len(du))
        open(f'{D}/{OUT}/l{l}.bin','wb').write(vb+ib);rep[l]=dict(faces=len(f),verts=len(m),depth=len(du),bytes=len(vb)+len(ib),old=os.path.getsize(f'{D}/l{l}.bin'),w=w,moved=say,mul=mul);print(l,rep[l],flush=True)
    open(f'{D}/{OUT}/{RN}','wb').write(r);pool.close();z=os.path.getsize(D+'/l0.bin');json.dump(rep,open(f'{D}/{OUT}/rep.json','w'))
    print('faces 0',len(F),'parts',len(parts),'total MB %.1f -> %.1f'%((z+sum(x['old'] for x in rep.values()))/1048576,(z+sum(x['bytes'] for x in rep.values()))/1048576),'sec %.0f'%(time.time()-t0))
