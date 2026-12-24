import struct,os,uuid,glob
from PIL import Image,ImageDraw,ImageOps
import numpy as np
import collections; types=collections.Counter()
def lz4(s,n):
    o=bytearray();i=0
    while i<len(s):
        t=s[i];i+=1;l=t>>4
        if l==15:
            while True:
                x=s[i];i+=1;l+=x
                if x!=255: break
        o+=s[i:i+l];i+=l
        if i>=len(s): break
        d=s[i]|s[i+1]<<8;i+=2;m=t&15
        if m==15:
            while True:
                x=s[i];i+=1;m+=x
                if x!=255: break
        m+=4;p=len(o)-d
        if d>=m: o+=o[p:p+m]
        else:
            q=bytes(o[p:]);o+=(q*(m//d+1))[:m]
    assert len(o)==n,(len(o),n); return bytes(o)
def rd(p):
    b=open(p,'rb').read();o=b'';i=0
    while i<len(b):
        n,t,z=struct.unpack('>IHH',b[i:i+8]);i+=8;z|=(t&15)<<16;t>>=8;types[t]+=1;d=b[i:i+z];i+=z
        o+=lz4(d,n) if t==9 else d if t==0 else (_ for _ in ()).throw(Exception('type %x'%t))
    return o
def bc3(b,w,h):
    n=w*h; hd=b'DDS '+struct.pack('<7I',124,0x81007,h,w,n,0,1)+b'\0'*44+struct.pack('<2I4s5I',32,4,b'DXT5',0,0,0,0,0)+struct.pack('<5I',0x1000,0,0,0,0)
    import io; return Image.open(io.BytesIO(hd+b[:n])).convert('RGBA')
def hdr(r):
    for o in range(4,40,2):
        w,h=struct.unpack('<2H',r[o:o+4])
        if w in(64,128,256,512,1024) and h in(32,64,128,256,512): break
    for q in range(0,len(r)-16):
        g=str(uuid.UUID(bytes_le=r[q:q+16]))
        if os.path.exists('chunk/'+g): return w,h,g
    return w,h,'?'
def tex(name):
    r=rd('res/'+name.replace('/','__')); w,h,g=hdr(r)
    p='chunk/'+g
    if not os.path.exists(p): return None,(w,h,g)
    b=rd(p); return (bc3(b,w,h) if len(b)>=w*h else None),(w,h,len(b))
A={'uivehicleicons':bc3(rd('chunk/e9cc2fc0-d631-8693-0fff-b99f15b2fc2b'),512,512)}
b=rd('chunk/a896eabe-917b-c940-6c3b-52a736ef1631'); A['tiny']=bc3(b,256,256 if len(b)>=65536 else len(b)//256)
b=rd('chunk/61e026ba-7c56-120c-326a-c3b9f5014d9b'); print('sizes',len(b)); A['shared']=Image.frombytes('RGBA',(1024,len(b)//4096 if len(b)<4194304*1.2 else 1024),b[:4*1024*1024] if len(b)>=4194304 else b)
print({k:v.size for k,v in A.items()})
def bbox(im):
    a=np.array(im)[...,3]; ys,xs=np.where(a>60)
    return None if len(ys)==0 else (int(xs.min()),int(ys.min()),int(xs.max())+1,int(ys.max())+1)
uv={}
for l in open('rows.out',encoding='utf-8'):
    a=l.rstrip('\n').split('\t')
    if a[0]=='ATLAS': uv[(a[1],a[2].replace('vehicles.',''))]=[float(x) for x in a[3].split(',')]
if __name__=='__main__':
    cars=['TigerE','T3485','T3457','IVF1','IVJ']
    def crop(at,c):
        im=A[at];x0,y0,x1,y1=uv[(at,c)];return im.crop((round(x0*im.width),round(y0*im.height),round(x1*im.width),round(y1*im.height)))
    def rep(k,c,im):
        if im is None: print(k,c,'none');return
        q=bbox(im); print('%-15s %-8s size %s box %s w%d h%d bottom gap %d left %d right %d'%(k,c,im.size,q,q[2]-q[0],q[3]-q[1],im.height-q[3],q[0],im.width-q[2]))
    rows=[]
    for at,extra in (('uivehicleicons',['LightTank']),('tiny',['Renault','MarkV','A7V']),('shared',['Renault','MarkV','A7V'])):
        r=[]
        for c in cars+extra: im=crop(at,c); rep(at,c,im); r.append(im)
        rows.append((at,r))
    for k,fmt in (('hud',lambda c:'ui/textures/icons/hudicons/vehicles/'+c.lower()),('package',lambda c:'ui/textures/icons/hudicons/vehiclepackages/'+('tiger-e' if c=='TigerE' else c.lower())),('deploy',lambda c:'ui/textures/deploy/vehicles/tank-'+c.lower())):
        r=[]
        for c in cars: im,i=tex(fmt(c)); print(k,c,i); im and rep(k,c,im); r.append(im)
        rows.append((k,r))
    W=6*260;H=sum(170 for _ in rows);S=Image.new('RGBA',(W,H),(70,78,88,255));d=ImageDraw.Draw(S);y=0
    for k,r in rows:
        for i,im in enumerate(r[:6]):
            if im is None: continue
            s=min(240/im.width,130/im.height); t=im.resize((int(im.width*s),int(im.height*s)),Image.LANCZOS); S.alpha_composite(t,(i*260+8,y+24)); d.rectangle((i*260+8,y+24,i*260+8+t.width,y+24+t.height),outline=(255,160,0,255))
        d.text((8,y+4),k,fill='white'); y+=170
    S.convert('RGB').save('icons.png')
    sk=[f[4:] for f in sorted(glob.glob('res/ui__textures__persistence__fancy__*'))]
    I=[(n.split('__')[-1],)+tex(n.replace('__','/')) for n in [s.split('/')[-1] for s in sk]]
    S=Image.new('RGBA',(6*260,((len(I)+5)//6)*160),(70,78,88,255));d=ImageDraw.Draw(S)
    for i,(n,im,q) in enumerate(I):
        x,y=i%6*260,i//6*160; d.text((x+8,y+2),n+' '+str(q[:2]),fill='white')
        if im: t=im.copy(); t.thumbnail((244,140)); S.alpha_composite(t,(x+8,y+16))
    S.convert('RGB').save('skins.png')
