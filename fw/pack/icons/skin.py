import glob,io,pickle; from dec import *; from ren import model
import sys; sys.path.insert(0,'src')
from glbinfo import load,acc,walk
import re
P=13.89 # px per metre of the shipped Panzer IV J thumbnails (95 px / 6.84 m)
JT=5.52; TL={'tigere':5.83,'t3485':5.83,'t3457':5.87,'ivf1':5.52,'ivj':5.52}; LEN={'tigere':8.45,'t3485':8.33,'t3457':7.60,'ivf1':5.80,'ivj':6.84}
def place(im,ppm_target,length):
    q=bbox(im); c=im.crop(q); s=ppm_target*length/c.width
    a=np.array(c).astype(np.float32); al=a[...,3:]/255; a[...,:3]*=al
    ch=[Image.fromarray(a[...,i]) for i in range(4)]; w,h=round(c.width*s),round(c.height*s); w,h=max(1,w),max(1,h)
    r=np.stack([np.array(x.resize((w,h),Image.LANCZOS)) for x in ch],-1); A=np.clip(r[...,3:],0,255); rgb=np.where(A>0,r[...,:3]/np.maximum(A/255,1e-3),0)
    c=Image.fromarray(np.concatenate([np.clip(rgb,0,255),A],-1).round().astype(np.uint8),'RGBA')
    o=Image.new('RGBA',(256,64),(0,0,0,0)); o.paste(c,((256-w)//2,64-2-h)); return o
def side(f,ppm,length):
    b,L,g=load('src/%s.glb'%f); S=4*ppm; W,H=int(length*S)+80,int(3.2*S)+40; Z=np.full(H*W,-1e9); C=np.zeros((H*W,3)); im={}; rng=np.random.default_rng(1)
    def img(i):
        if i not in im:
            v=g['bufferViews'][g['images'][g['textures'][i]['source']]['bufferView']]; o=L+28+v.get('byteOffset',0); im[i]=np.array(Image.open(io.BytesIO(b[o:o+v['byteLength']])).convert('RGBA').resize((1024,1024),Image.BOX)).astype(float)
        return im[i]
    def cb(n,t,p):
        if 'mesh' not in n or re.search('antenna|flag',n.get('name','')): return
        for pr in g['meshes'][n['mesh']]['primitives']:
            x=acc(b,L,g,pr['attributes']['POSITION']).astype(float)@t[:3,:3].T+t[:3,3]; uv=acc(b,L,g,pr['attributes']['TEXCOORD_0']).astype(float); ix=acc(b,L,g,pr['indices']).reshape(-1,3)
            m=g['materials'][pr['material']]; T=img(m['pbrMetallicRoughness']['baseColorTexture']['index']); q=x[ix]; uq=uv[ix]
            nr=np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0]); ar=np.linalg.norm(nr,axis=1)/2; nr/=(2*ar[:,None]+1e-12); lit=.62+.5*np.abs(nr@np.array([.6,.72,.35]))
            k=np.maximum(3,np.ceil(ar*S*S*2.5)).astype(int); I=np.repeat(np.arange(len(q)),k); r=rng.random((len(I),2)); s=np.sqrt(r[:,0]); w=np.stack([1-s,s*(1-r[:,1]),s*r[:,1]],1)
            pt=(q[I]*w[...,None]).sum(1); u=(uq[I]*w[...,None]).sum(1)%1; tx=T[(u[:,1]*1023).astype(int),(u[:,0]*1023).astype(int)]
            ok=tx[:,3]>100 if m.get('alphaMode')=='MASK' else np.ones(len(I),bool); pt,tx,l=pt[ok],tx[ok],lit[I][ok]
            c=np.clip(tx[:,:3]*l[:,None],0,255); X=(W/2-(pt[:,2]-(4.58-3.02)/2)*S).astype(int); Y=(H-10-pt[:,1]*S).astype(int); g2=(X>=0)&(X<W)&(Y>=0)&(Y<H); id=(Y*W+X)[g2]; d=pt[:,0][g2]; c=c[g2]
            o=np.argsort(d); id,d,c=id[o],d[o],c[o]; up=d>Z[id]; id,d,c=id[up],d[up],c[up]; Z[id]=d; C[id]=c
    walk(g,cb); a=(Z>-1e8)*255; return Image.fromarray(np.concatenate([C,a[:,None]],1).reshape(H,W,4).astype(np.uint8),'RGBA')
if __name__=='__main__':
    os.makedirs('newskin',exist_ok=True); S=Image.new('RGBA',(6*262,5*76+10),(70,78,88,255)); i=0
    big=side('t3457',P*2,7.6); big.save('green-big.png'); print('green',bbox(big),big.size)
    for f in sorted(glob.glob('res/ui__textures__persistence__fancy__*')):
        n=f.split('__')[-1]; c=n.split('_')[0]; im=tex('ui/textures/persistence/fancy/'+n)[0]
        if c!='ivj':
            im=place(big if n=='t3457_green' else im,P*JT/TL[c],LEN[c])
            if n=='t3457_green': im=Image.merge('RGBA',[x.point(lambda v:min(255,int(v*1.35))) for x in im.split()[:3]]+[im.getchannel('A')])
            im.save('newskin/%s.png'%n)
        q=bbox(im); print(n,q,q[2]-q[0],q[3]-q[1])
        S.alpha_composite(im,(4+i%6*262,4+i//6*76)); i+=1
    S.convert('RGB').save('newskins.png')
