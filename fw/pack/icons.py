"""encodes the icon pictures (icons/*.png) into the game's formats, icons/bin/*. Run again after a picture changed.
names: <Car>-Deploy|HUD|Package|tiny16.png and skins/<texture>.png"""
import sys,glob,os
from pathlib import Path
here=Path(__file__).resolve().parent/'icons'; sys.path.insert(0,str(here.parent.parent.parent/'deps_local'))
import ispc_texcomp as bc
from PIL import Image
out=here/'bin'; out.mkdir(exist_ok=True)
def bc3(im):
    w,h=im.size; W,H=max(4,(w+3)//4*4),max(4,(h+3)//4*4)
    if (W,H)!=(w,h): p=Image.new('RGBA',(W,H)); [p.paste(im,(x,y)) for x in range(0,W,w) for y in range(0,H,h)]; im=p
    return bytes(bc.compress_blocks_bc3(bc.RGBASurface(im.tobytes(),W,H)))
def mips(im):
    b=b''; w,h=im.size
    while True:
        b+=bc3(im.resize((w,h),Image.LANCZOS) if (w,h)!=im.size else im)
        if w==h==1: return b
        w,h=max(1,w//2),max(1,h//2)
size={'Deploy':(128,64),'HUD':(256,64),'Package':(256,64),'tiny16':(16,16)}
for f in sorted(here.glob('*-*.png')):
    k=f.stem.split('-')[-1]
    if k not in size: continue
    im=Image.open(f).convert('RGBA'); assert im.size==size[k],f
    (out/(f.stem+'.bc3')).write_bytes(bc3(im))
    if k=='tiny16': (out/(f.stem+'.rgba')).write_bytes(im.tobytes())
for f in sorted((here/'skins').glob('*.png')):
    im=Image.open(f).convert('RGBA'); assert im.size==(256,64),f; b=mips(im); assert len(b)==21904,(f,len(b)); (out/('skin-'+f.stem+'.bc3')).write_bytes(b)
print(len(list(out.iterdir())),'icon files')
