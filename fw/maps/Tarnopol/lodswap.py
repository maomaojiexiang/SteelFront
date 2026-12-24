# test base: level 5 of both T-34s gets the geometry of a finer level (Galicia only ever shows level 5)
import sys,struct,hashlib,os
sys.path.insert(0,sys.argv[1]);root=sys.argv[2];D=root+'\\Tarnopol\\t34raw\\'
from fbmod import *
m=Mod(root+r'\VehiclePack\v9015.fbmod');done=[]
def pack(b):
    o=[]
    for i in range(0,len(b),0x8000):
        c=b[i:i+0x8000];o.append(struct.pack('>IHH',len(c),0x70,len(c))+c)
    return b''.join(o)
def setblob(t,b):t.blob=pack(b);t.sha1=hashlib.sha1(t.blob).digest()
P=lambda r,o:struct.unpack_from('<Q',r,o)[0]
for car,src in(('t3485',1),('t3457',0)):
    r=bytearray(open(D+car+'_mesh.res','rb').read());g=open(D+'%s_%d.bin'%(car,src),'rb').read()
    a,b=P(r,32+8*src),P(r,32+8*5);sa,sb=P(r,a+12),P(r,b+12);nb=struct.unpack_from('<I',r,b+8)[0]
    assert nb==5 and struct.unpack_from('<I',r,a+84)==struct.unpack_from('<I',r,b+84)
    ib,vb=struct.unpack_from('<2I',r,a+88);assert ib+vb==len(g)
    for j in range(nb):
        x,y=sa+304*j,sb+304*j;assert struct.unpack_from('<I',r,x+24)==struct.unpack_from('<I',r,y+24)   # same material
        keep=bytes(r[y+16:y+24]);r[y:y+304]=r[x:x+304];r[y+16:y+24]=keep                               # keep only the name pointer
        n,st,vo,vc=struct.unpack_from('<4I',r,y+32);assert vo+vc*r[y+140]<=vb and (st+n*3)*(4 if struct.unpack_from('<I',r,b+84)[0]==0x2e else 2)<=ib
    struct.pack_into('<2I',r,b+88,ib,vb)
    guid=bytes(r[b+100:b+116]);import uuid;gs=str(uuid.UUID(bytes_le=guid)).lower()
    for t in m.items:
        k=t.name.decode().lower()
        if t.type==2 and k=='gameplay/vehicles/custom_%s/%s_mesh'%(car,car):setblob(t,bytes(r));assert t.size==len(r);done.append(k)
        if t.type==3 and k==gs:
            q=list(struct.unpack('<4I2i',t.tail));print(car,'level 5 chunk',gs[:8],'logical',q[3],'->',len(g));q[3]=len(g);t.tail=struct.pack('<4I2i',*q);setblob(t,g);done.append(k)
assert len(done)==4,done
out=root+r'\Tarnopol\v9015-t34lod.fbmod';write(out,m.items,m.details,m.profile,m.game)
z=Mod(out);assert len(z.items)==len(m.items) and all(hashlib.sha1(z.payload(t)).digest()==t.sha1 for t in z.items if t.name.decode().lower() in done);print('written',os.path.getsize(out),'items',len(z.items))
