import numpy as np, sys
from PIL import Image
P='Xpack2__UI__Textures__Thumbnails__FrontendPoster__Operation7'
src,out=sys.argv[1],sys.argv[2]
for n in ('mood','filler','poster'):
  b=Image.open(f'{src}/{P}{n}.png').convert('RGBA').tobytes();open(f'{out}/Operation7{n}.raw','wb').write(b);print(n,len(b))
def to565(v):  # v: gray 0..255 array -> rgb565
  r=(v*31+127)//255; g=(v*63+127)//255; return (r<<11)|(g<<5)|r
def from565(c):
  r=(c>>11)&31; g=(c>>5)&63; return ((r*255+15)//31 + (g*255+31)//63 + (r*255+15)//31)/3.0
m=np.asarray(Image.open(f'{src}/{P}mask.png').convert('RGB')).astype(np.int64)
g=(m[...,0]*0.299+m[...,1]*0.587+m[...,2]*0.114).round().astype(np.int64)
H,W=g.shape;assert H%4==0 and W%4==0
blk=g.reshape(H//4,4,W//4,4).transpose(0,2,1,3).reshape(-1,16)
hi=blk.max(1);lo=blk.min(1)
c0=to565(hi);c1=to565(lo)
same=c0==c1
c0=np.where(same&(c0<0xFFFF),c0+1,c0)   # keep 4-colour mode (c0>c1); nudges flat blocks by one step
c1=np.where(same&(c0==c1),c1-1,c1)
v0=np.array([from565(x) for x in c0]);v1=np.array([from565(x) for x in c1])
pal=np.stack([v0,v1,(2*v0+v1)/3,(v0+2*v1)/3],1)
idx=np.abs(blk[:,:,None]-pal[:,None,:]).argmin(2)
bits=np.zeros(len(blk),dtype=np.uint64)
for i in range(16): bits|=(idx[:,i].astype(np.uint64)<<np.uint64(2*i))
outb=bytearray()
for a,b,c in zip(c0,c1,bits): outb+=int(a).to_bytes(2,'little')+int(b).to_bytes(2,'little')+int(c).to_bytes(4,'little')
open(f'{out}/Operation7mask.raw','wb').write(outb);print('mask',len(outb))
# self-check: decode and compare
dec=np.take_along_axis(pal,idx,1).reshape(H//4,W//4,4,4).transpose(0,2,1,3).reshape(H,W)
print('mask max err',np.abs(dec-g).max(),'mean',np.abs(dec-g).mean().round(2))
