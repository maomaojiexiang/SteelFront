# scale a Havok physics resource (both platform copies) by a per axis factor, keeping every index and quantised value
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
                ns=struct.unpack_from('<I',b,k+80+(8 if n else 0))[0];assert 0<ns<9,ns;ss=[k+256+d+96*i for i in range(ns)]
                for s in ss[:1]:assert np.allclose(fl(b,s+32,3),fl(b,s,3),atol=1e-5),(k,s-k)
                A['mesh'].append((k,ss));assert np.allclose(np.min([fl(b,s,3) for s in ss],0),fl(b,k+32,3),atol=1e-4)
            if t=='StaticCompoundShape':A['box'].append(k+112+d);A['inst'].append((k+176+2*d,k,n))
            if t=='StaticCompoundShapeData':A['box'].append(k+32)
        R[n]['b']=b
    return R
def scale(raw,S):
    raw=bytearray(raw);S=np.array(S,float);nT=struct.unpack_from('<I',raw,0)[0];oT,oB=struct.unpack_from('<I',raw,8)[0],struct.unpack_from('<I',raw,20)[0]
    for j in range(nT):
        t=fl(raw,oT+16*j,3);t[:]=t*S
        x=np.frombuffer(raw,'<f4',8,oB+32*j).reshape(2,4)[:,:3];x[:]=x*S
    for n,A in read(raw).items():
        b=A['b']
        for k in A['box']:
            x=fl(b,k,8).reshape(2,4)[:,:3];x[:]=x*S
        for v,nv,p,c in A['cv']:
            x=fl(b,v,4*nv).reshape(-1,4)[:,:3];x[:]=x*S;pl=fl(b,p,4*c).reshape(-1,4)
            for q in pl:
                if not q[:3].any():continue
                m=q[:3]/S;L=np.linalg.norm(m);q[:]=[*(m/L),q[3]/L]
            g=[q for q in pl if q[:3].any()];e=max(max(x@q[:3]+q[3]) for q in g);f=min(abs(x@q[:3]+q[3]).min() for q in g);assert e<2e-3,e
        for k,s in A['mesh']:
            for p in[k+32]+s:
                x=fl(b,p,8).reshape(2,4)[:,:3];x[:]=x*S
            for p in s:
                x=fl(b,p+32,3);x[:]=x*S;x=fl(b,p+44,3);x[:]=x*S
    return bytes(raw)
def show(raw):
    nT=struct.unpack_from('<I',raw,0)[0];print('parts',nT)
    for n,A in read(bytearray(raw)).items():
        b=A['b']
        for k in A['box']:print(' compound',fl(b,k,8).reshape(2,4)[:,:3].round(3).tolist())
        for v,nv,p,c in A['cv']:
            x=fl(b,v,4*nv).reshape(-1,4)[:,:3];print(' convex',nv,c,x.min(0).round(3),x.max(0).round(3))
        if n==0:
            for k,s in A['mesh'][:3]+A['mesh'][-2:]:print(' mesh',fl(b,k+32,8).reshape(2,4)[:,:3].round(3).tolist(),'inst')
