"""Reads the Havok physics resource of a car: both platform copies, one triangle mesh per part number (index = part)."""
import numpy as np,struct
fl=lambda b,k,n:np.frombuffer(b,'<f4',n,k)
def objs(raw,off):
    b=memoryview(raw)[off+608:];ob={}
    for i in range(*struct.unpack_from('<2I',raw,off+228+12),12):
        k,s,t=struct.unpack_from('<iii',b,i)
        if k<0:break
        ob[k]=bytes(raw[off+272+t:off+272+t+60]).split(b'\0')[0].decode().replace('hknp','')
    return b,ob
def packs(raw):
    r=[];i=bytes(raw).find(b'\x57\xe0\xe0\x57')
    while i>=0:r.append(i);i=bytes(raw).find(b'\x57\xe0\xe0\x57',i+4)
    return r
def read(raw):
    R={}
    for n,off in enumerate(packs(raw)):
        b,ob=objs(raw,off);A=R[n]={'cv':[],'mesh':[],'box':[],'inst':[]};d=0 if n==0 else 16
        for k in sorted(ob):
            t=ob[k]
            if t=='ConvexPolytopeShape':
                nv=b[k+48];c,o=struct.unpack_from('<HH',b,k+64)
                A['cv'].append((k+80,nv,k+64+o,c))
            if t=='CompressedMeshShapeData':
                ns=struct.unpack_from('<I',b,k+80+(8 if n else 0))[0];assert 0<ns<9,ns;hf=lambda q:abs(fl(b,q+12,1)[0]-.5)<1e-6 and abs(fl(b,q+28,1)[0]-.5)<1e-6
                ok=[q for q in range(k+224+d,k+400+d,16) if all(hf(q+96*i) for i in range(ns)) and np.allclose(np.min([fl(b,q+96*i,3) for i in range(ns)],0),fl(b,k+32,3),atol=3e-3) and np.allclose(np.max([fl(b,q+96*i+16,3) for i in range(ns)],0),fl(b,k+48,3),atol=3e-3) and all(np.all(fl(b,q+96*i+44,3)>=0) and np.all(fl(b,q+96*i+44,3)<.1) for i in range(ns))]
                assert len(ok)==1,(k,ns,ok);ss=[ok[0]+96*i for i in range(ns)]
                A['mesh'].append((k,ss));assert np.allclose(np.min([fl(b,s,3) for s in ss],0),fl(b,k+32,3),atol=2e-3)
            if t=='StaticCompoundShape':A['box'].append(k+112+d);A['inst'].append((k+176+2*d,k,n))
            if t=='StaticCompoundShapeData':A['box'].append(k+32)
        R[n]['b']=b
    return R
