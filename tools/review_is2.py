from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
from glbinfo import load,acc,walk
import hkscale as h
base=Path('IS2/converted')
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

source=load('IS2/source/Native01.glb')
tri=[]
def collect(n,t,path):
 if 'mesh' not in n:return
 for p in source[2]['meshes'][n['mesh']]['primitives']:

  v=acc(*source,p['attributes']['POSITION'])@t[:3,:3].T+t[:3,3]+[0,0,.34]
  tri.append(v[acc(*source,p['indices']).reshape(-1,3)])
walk(source[2],collect)
body=np.vstack(tri)
raw=bytearray((base/'collision-screens.hkres').read_bytes())
layer=h.read(raw)[0]
colors={37:'#64c6a1',38:'#57a5df',39:'#efac59',55:'#dd7861',29:'#b196e7',31:'#d4b7ff',57:'#429696',58:'#429696',0:'#a5b7c7'}
colors.update({13:'#f5da69',15:'#f5da69',17:'#e6a93c',19:'#e6a93c',21:'#ffe59b',23:'#ffe59b'})
mesh={p:read_faces(raw,layer,p) for p in colors}
out=Path('IS2/audit')
im=Image.new('RGB',(1800,2000),'#0d1621')
d=ImageDraw.Draw(im)
def text(x,y,t,s=26,c='#eaf1fa',bold=False):
 d.text((x,y),t,font=ImageFont.truetype('C:/Windows/Fonts/msyh'+('bd' if bold else '')+'.ttc',s),fill=c)
text(55,28,'IS-2  1944    /    受击模型审查',46,bold=True)
text(58,103,'炮塔朝前   ·   完整状态   ·   主要受击面正交投影   ·   白线为 Native01 外轮廓，黄色为独立防护网',25,'#abbdd0')
for i,(p,label) in enumerate([(37,'正面'),(38,'侧面'),(39,'发动机区'),(55,'尾板'),(29,'炮塔'),(13,'防护网'),(57,'履带'),(0,'炮管参考'),('a','模型外'),('b','仅模型')]):
 x=58+i*171
 d.rounded_rectangle((x,168,x+27,195),4,fill=colors.get(p,'#ff4877' if p=='a' else '#485565'))
 text(x+37,164,label,23)
def view(x,y,w,H,label,axes,sign,scale,center):
 d.rounded_rectangle((x,y,x+w,y+H),18,fill='#152233')
 text(x+28,y+18,label,28,bold=True)
 W=w-40;B=H-80
 name_is_rear=sign<0 and axes[2]==2
 def transform(v):
  return (v[...,axes[:2]]-center)*[(-scale if name_is_rear else scale),-scale]+[W/2,B/2]
 mask=Image.new('L',(W,B))
 pen=ImageDraw.Draw(mask)
 for a in transform(body).round().astype('i').reshape(-1,6).tolist():pen.polygon(a,255)
 inside=np.array(mask)>0
 pix=np.full((B,W,3),[21,34,51],dtype='uint8')
 pix[inside]=[72,85,101]
 z=np.full((B,W),-np.inf)
 ids=np.full((B,W),-1)
 for p,faces in mesh.items():
  col=np.array(list(bytes.fromhex(colors[p][1:])))
  for f in faces:
   pts=transform(f)
   x0,y0=np.maximum(np.floor(pts.min(0)).astype(int),0)
   x1,y1=np.minimum(np.ceil(pts.max(0)).astype(int)+1,[W,B])
   if x1<=x0 or y1<=y0:continue
   a,b,c=pts
   u,v=b-a,c-a
   det=u[0]*v[1]-u[1]*v[0]
   if abs(det)<1e-7:continue
   Y,X=np.ogrid[y0:y1,x0:x1]
   i=((X-a[0])*v[1]-(Y-a[1])*v[0])/det
   j=((Y-a[1])*u[0]-(X-a[0])*u[1])/det
   e,g,k=f[:,axes[2]]*sign
   dep=e+i*(g-e)+j*(k-e)
   sub=z[y0:y1,x0:x1]
   ok=(i>=-1e-7)&(j>=-1e-7)&(i+j<=1.0000001)&(dep>sub)
   sub[ok]=dep[ok]
   ids[y0:y1,x0:x1][ok]=p
   normal=np.cross(f[1]-f[0],f[2]-f[0]);normal/=np.linalg.norm(normal)
   pix[y0:y1,x0:x1][ok]=col*(.72+.28*abs(normal[axes[2]]))
 hit=np.isfinite(z)
 extra=hit&~inside
 print({p:float(round((extra&(ids==p)).sum()/scale**2,4)) for p in mesh})
 pix[extra]=[255,72,119]
 pix[inside & ~(np.array(mask.filter(ImageFilter.MinFilter(3)))>0)]=[235,242,249]
 if axes[2]==2 and sign==1:
  for side in (-1,1):
   for xx,yy in [(1.42,1.19),(1.33,1.4),(1.47,1.25)]:
    xx,yy=np.rint(transform(np.array([side*xx,yy,0]))).astype(int)
    assert ids[yy,xx]==37,(xx,yy,ids[yy,xx])
 if axes[2]==1:
  for panel in (13,15,17,19,21,23):assert (ids==panel).sum()>100,panel
 im.paste(Image.fromarray(pix),(x+20,y+62))
 text(x+w-263,y+22,'轮廓外约 %.2f m²'%(extra.sum()/scale**2),21,'#ff91af')
 print(label, 'extra', extra.sum()/scale**2,'only visual',(inside&~hit).sum()/scale**2)
view(48,228,840,560,'01    正面',(0,1,2),1,136,[0,1.68])
view(912,228,840,560,'02    背面',(0,1,2),-1,136,[0,1.68])
view(48,810,1704,590,'03    侧面    /    车头向右',(2,1,0),1,143,[1.72,1.68])
view(48,1422,1704,555,'04    俯视    /    车头向右',(2,0,1),1,140,[1.72,0])
im.save(out/'IS2-screens-review.png')
im.resize((900,1000)).save(out/'IS2-screens-thumb.png')
