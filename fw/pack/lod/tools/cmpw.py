import struct,sys,numpy as np
from multiprocessing import Pool
from PIL import Image,ImageDraw,ImageFont
from embreex import rtcore_scene as rs
from embreex.mesh_construction import TriangleMesh
Image.MAX_IMAGE_PIXELS=None
D,RN,TXF,OUT,NAME,ND=sys.argv[1:7]
TX=np.asarray(Image.open(TXF).convert('RGB').resize((2048,2048),Image.LANCZOS))
def load(d,l):
    r=open(d+'/'+RN,'rb').read();u=lambda o:struct.unpack_from('<I',r,o)[0];q=u(32+8*l);b=open(f'{d}/l{l}.bin','rb').read();w=4 if u(q+84)==46 else 2;vs=u(q+92);nb=u(q+164);M=np.frombuffer(r,'<f4',nb*16,u(q+176)).reshape(nb,4,4) if nb else None
    for j in sorted(range(u(q+8)),key=lambda j:-u(u(q+12)+304*j+32)*(r[u(q+12)+304*j+48]>30)):
        y=u(q+12)+304*j;n,st,vo,vc=struct.unpack_from('<4I',r,y+32)
        if n and r[y+48]==32:
            h=np.frombuffer(b,'<f2',vc*16,vo).reshape(vc,16).astype(float);F=np.frombuffer(b,'<u%d'%w,3*n,vs+st*w).reshape(-1,3).astype(int);return h[:,:3][F],h[:,12:14][F],h[:,4:7][F],F[:,0]*0
        if n and r[y+48]==36:
            a=np.frombuffer(b,'u1',vc*36,vo).reshape(vc,36);h=a.copy().view('<f2').astype(float);bi=a[:,8].astype(int);F=np.frombuffer(b,'<u%d'%w,3*n,vs+st*w).reshape(-1,3).astype(int)
            Pp=np.einsum('ij,ijk->ik',h[:,:3],M[bi][:,:3,:3])+M[bi][:,3,:3];N=np.einsum('ij,ijk->ik',h[:,6:9],M[bi][:,:3,:3]);return Pp[F],h[:,14:16][F],N[F],bi[F[:,0]]
def shot(m,eye,tg,f,W,H,ss):
    T,U,N,_=m;gn=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]);gn*=np.sign((gn*N.sum(1)).sum());q=((eye-T[:,0])*gn).sum(1)>0;T,U,N=T[q],U[q],N[q]   # like the game: only faces turned to the camera
    sc=rs.EmbreeScene();TriangleMesh(sc,T.astype('f4'));fw=tg-eye;fw/=np.linalg.norm(fw);r=np.cross(fw,[0,1,0]);r/=np.linalg.norm(r);u=np.cross(r,fw)
    y,x=np.mgrid[0:H*ss,0:W*ss];x=(x.ravel()+.5)/ss-W/2;y=H/2-(y.ravel()+.5)/ss;d=(fw*f+x[:,None]*r+y[:,None]*u);d/=np.linalg.norm(d,axis=1,keepdims=True)
    R=sc.run(np.repeat(eye[None],len(d),0).astype('f4'),d.astype('f4'),output=1);t=R['primID'];bu,bv=R['u'],R['v']
    ok=t>=0;img=np.full((len(d),3),205.);k=t[ok];b=np.c_[1-bu[ok]-bv[ok],bu[ok],bv[ok]]
    uv=(U[k]*b[...,None]).sum(1);n=(N[k]*b[...,None]).sum(1);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9;px=np.clip(uv%1.0*2048,0,2047).astype(int)
    L=np.array([.45,.75,.5]);L/=np.linalg.norm(L);img[ok]=np.clip(TX[px[:,1],px[:,0]]*(.45+.75*np.clip(n@L,0,1))[:,None]*1.35,0,255);a=ok.astype(float)
    g=lambda z:z.reshape(H,ss,W,ss,-1).mean((1,3));return g(img),g(a)[...,0]
DIST=(0,5,15,30,60,100);F0=720/np.tan(np.radians(27.5))
def row(a):
    l,vi=a;full,new=load(D,0),load(D+'/'+ND,l);tg=(full[0].reshape(-1,3).min(0)+full[0].reshape(-1,3).max(0))/2
    dr=np.array([(.62,.28,.73),(-.7,.35,-.62)][vi%2]);dr/=np.linalg.norm(dr);z=1 if vi<2 else 4;d=max(DIST[l],9.);f=F0*z;W=int(min(1300,11.5*f/d));H=int(min(760,5.6*f/d));eye=tg+dr*d;ss=2 if W>600 else 4
    A,aa=shot(full,eye,tg,f,W,H,ss);B,ab=shot(new,eye,tg,f,W,H,ss);df=abs(A-B).mean(2);c=aa.sum();return a,W,H,A.astype('u1'),B.astype('u1'),(df.sum()/c,100*(df>24).sum()/c,100*abs(aa-ab).sum()/c),len(new[0])
if __name__=='__main__':
    js=[(l,v) for l in range(1,6) for v in((0,1) if l<3 else (0,1,2))]
    with Pool(2) as p:R=p.map(row,js)
    ft=ImageFont.truetype('/System/Library/Fonts/STHeiti Medium.ttc',22);CW=760;S=[]
    for (l,v),W,H,A,B,m,n in R:
        print('level',l,'view',v,'%dx%d'%(W,H),'faces',n,'colour diff %.2f/255, visibly off %.2f%%, outline %.2f%%'%m);h=round(H*CW/W);q=Image.NEAREST if W<CW else Image.LANCZOS
        t='第 %d 级，%d 米起%s'%(l,DIST[l],'，4 倍镜' if v==2 else '（后侧）' if v==1 else '（前侧）');S.append((t,n,[Image.fromarray(x).resize((CW,h),q) for x in(A,B)],h))
    im=Image.new('RGB',(CW*2+20,60+sum(s[3]+40 for s in S)),'white');dd=ImageDraw.Draw(im);dd.text((8,16),NAME+'：左=完整模型，右=减面后',font=ft,fill='black');y=56
    for t,n,p,h in S:
        dd.text((8,y+6),t,font=ft,fill='black');dd.text((CW+28,y+6),'%s 面'%format(n,','),font=ft,fill='black');im.paste(p[0],(0,y+38));im.paste(p[1],(CW+20,y+38));y+=h+40
    im.save(OUT,quality=90);print(im.size)
