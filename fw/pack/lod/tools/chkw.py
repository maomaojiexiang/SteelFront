# independent read-back: old res vs new res + files
import struct,sys,numpy as np
D,RN,OUT=sys.argv[1:4];a=open(f'{D}/{RN}','rb').read();b=open(f'{D}/{OUT}/{RN}','rb').read();u=lambda r,o:struct.unpack_from('<I',r,o)[0]
assert len(a)==len(b);ok=set();bad=0
for l in range(1,6):
    q=u(b,32+8*l);ok|=set(range(q+84,q+96));s=u(b,q+12);ib,vb=u(b,q+88),u(b,q+92);w=4 if u(b,q+84)==46 else 2;d=open(f'{D}/{OUT}/l{l}.bin','rb').read();assert len(d)==ib+vb and ib%16==0 and vb%16==0
    M={}
    for j in range(u(b,q+8)):
        y=s+304*j;ok|=set(range(y+32,y+48));n,st,vo,vc=struct.unpack_from('<4I',b,y+32);n0=u(a,y+32);assert (n>0)==(n0>0),(l,j)
        if not n:continue
        sd=b[y+48];assert vo+vc*sd<=vb and (st+3*n)*w<=ib;F=np.frombuffer(d,'<u%d'%w,3*n,vb+st*w);V=np.frombuffer(d,'u1',vc*sd,vo).reshape(vc,sd);assert F.max()==vc-1 and F.min()==0
        wk=sd in(8,32);k={32:36,8:12}.get(sd,sd);M[k]=(V[:,:6][F].reshape(-1,18) if wk else np.c_[V[:,:6],V[:,8:9]][F].reshape(-1,21));assert wk or V[:,8].max()<61
    x={t.tobytes() for t in M[36]};z={t.tobytes() for t in M[12]};print('level',l,'visible',len(x),'depth',len(z),'only visible',len(x-z),'only depth',len(z-x));bad+=len(z-x)
df=[i for i in range(len(a)) if a[i]!=b[i] and i not in ok];print('res bytes changed outside the counts:',len(df));assert not df and not bad;print('CHECK ok')
