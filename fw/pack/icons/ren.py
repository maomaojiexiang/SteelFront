import sys,re,os; sys.path.insert(0,'src')
from glbinfo import load,acc,walk
import numpy as np
from PIL import Image,ImageDraw
SKIP=re.compile(r'antenna|flag|shadow',re.I)
def model(f):
    b,L,g=load('src/%s.glb'%f); T=[];W={};H=[]
    def cb(n,t,p):
        nm=n.get('name','').split('#')[-1]
        if 'mesh' not in n or SKIP.search(nm) or any(SKIP.search(x or '') for x in p): return
        X=[]
        for pr in g['meshes'][n['mesh']]['primitives']:
            x=acc(b,L,g,pr['attributes']['POSITION']).astype(float)@t[:3,:3].T+t[:3,3]; X.append(x[acc(b,L,g,pr['indices']).reshape(-1,3)])
        X=np.vstack(X); T.append(X)
        if nm.startswith('track_l'): H.append(X.reshape(-1,3))
        if re.match(r'wheel_l',nm) and 'top' not in nm: v=X.reshape(-1,3);a,c=v.min(0),v.max(0);W[nm]=((a[2]+c[2])/2,(a[1]+c[1])/2,(c[2]-a[2])/2,c[0])
    walk(g,cb); T=np.vstack(T); h=np.vstack(H); return T,W,(h[:,2].min(),h[:,2].max()),T[...,1].min()
def draw(m,w,h,ppm,gap,right=True,rings=True,cx=None):
    """same scale rule for every car: ppm pixels per metre, lowest point 'gap' px above the edge, whole outline centred"""
    T,W,tr,g0=m; S=8; z=T[...,2]; z0,z1=z.min(),z.max(); mid=(z0+z1)/2; s=1 if right else -1
    P=lambda a,b:((w/2+s*(a-mid)*ppm)*S,(h-gap-(b-g0)*ppm)*S)
    im=Image.new('L',(w*S,h*S),0); d=ImageDraw.Draw(im)
    for t in T: d.polygon([P(q[2],q[1]) for q in t],fill=255)
    if rings:
        for z,y,r,x in W.values():
            u,v=P(z,y); k=r*ppm*S
            for f,wd in rings: d.ellipse([u-k*f,v-k*f,u+k*f,v+k*f],outline=0,width=max(1,round(wd*S)))
    a=im.resize((w,h),Image.LANCZOS); o=Image.new('RGBA',(w,h),(255,255,255,0)); o.putalpha(a); return o
