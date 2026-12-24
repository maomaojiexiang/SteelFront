import pickle,re; from ren import *; from dec import *
M=pickle.load(open('m.pkl','rb')); JT=M['ivj'][2][1]-M['ivj'][2][0]
N={'tiger':'TigerE','t3485':'T3485','t3457':'T3457'}
def ringed(m,w,h,ppm,gap,right,ring,hub):
    T,W,tr,g0=m; road={k:v for k,v in W.items() if not re.search('drive|back|front|idler',k)}
    xm=max(v[3] for v in road.values()); road={k:v for k,v in road.items() if v[3]>xm-.5}; print(sorted((round(v[0],2),round(v[3],2)) for v in road.values()))
    im=draw((T,{},tr,g0),w,h,ppm,gap,right); S=8; a=Image.new('L',(w*S,h*S),255); d=ImageDraw.Draw(a)
    z=T[...,2]; mid=(z.min()+z.max())/2; s=1 if right else -1
    for zz,y,r,x in sorted(road.values(),key=lambda v:round(v[3],2)):
        u,v=(w/2+s*(zz-mid)*ppm)*S,(h-gap-(y-g0)*ppm)*S; k=r*ppm*S*.97
        d.ellipse([u-k,v-k,u+k,v+k],fill=255,outline=0,width=round(ring*S)); k=hub*S; d.ellipse([u-k,v-k,u+k,v+k],fill=0)
    from PIL import ImageChops; im.putalpha(ImageChops.multiply(im.getchannel('A'),a.resize((w,h),Image.LANCZOS))); return im
out={}
for c,n in N.items():
    m=M[c]; k=JT/(m[2][1]-m[2][0]); T=m[0]; L=T[...,2].max()-T[...,2].min()
    out[n,'Deploy']=ringed(m,128,64,15.07*k,6,True,.8,.6)
    out[n,'HUD']=ringed(m,256,64,18.9*k,0,False,.9,.8)
    out[n,'Package']=ringed(m,256,64,18.9*k,0,True,.9,.8)
    out[n,'tiny16']=draw((T,{},m[2],m[3]),16,16,16/L,2,True)
for (n,k),im in out.items(): im.save('new/%s-%s.png'%(n,k)); print(n,k,im.size,bbox(im),'gap',im.height-bbox(im)[3])
C=['TigerE','T3485','T3457','IVF1','IVJ']; low={'Deploy':'ui/textures/deploy/vehicles/tank-%s','HUD':'ui/textures/icons/hudicons/vehicles/%s','Package':'ui/textures/icons/hudicons/vehiclepackages/%s'}
S=Image.new('RGBA',(5*300+10,760),(70,78,88,255)); d=ImageDraw.Draw(S); y=6
for title,new in (('BEFORE',0),('AFTER',1)):
    for k in ('Deploy','HUD','Package'):
        d.text((8,y),title+' '+k,fill='white'); y+=14
        for i,n in enumerate(C):
            im=out[n,k] if new and (n,k) in out else tex(low[k]%('tiger-e' if n=='TigerE' and k=='Package' else n.lower()))[0]
            t=im.resize((256,128),Image.LANCZOS) if k=='Deploy' else im
            d.rectangle((8+i*300,y,8+i*300+t.width,y+t.height),fill=(58,65,74,255)); S.alpha_composite(t,(8+i*300,y))
        y+=(128 if k=='Deploy' else 64)+8
    y+=20
S.convert('RGB').save('compare.png')
