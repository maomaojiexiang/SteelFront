# After a car is built again its model gets new random data ids. If the model bytes are otherwise identical, give the reduced files the new ids (no new reduction needed).
# rekey.py <folder with res payloads and sha.json, 0=old 1=new>  (made by pack/mdiff.py); anything else than new ids stops it
import struct,uuid,json,hashlib,shutil,sys
from getm import dec
W=sys.argv[1];S=json.load(open(W+'/sha.json'))
for res,D in(('is2_mesh','is2'),('is2_wreck_mesh','is2_wreck')):
    p=[open(f'{W}/{res}{i}.p','rb').read() for i in(0,1)];r=[dec(x) for x in p];F=f'idx/{D}';J=json.load(open(F+'/lod.json'))
    assert hashlib.sha1(p[0]).hexdigest()==J['resSha1'] and len(r[0])==len(r[1])
    m=open(F+'/m.res','rb').read();x=bytearray(r[0]);y=bytearray(m);G={}
    for l in range(6):
        o=struct.unpack_from('<I',r[0],32+8*l)[0]+100;a,b=r[0][o:o+16],r[1][o:o+16]
        assert m[o:o+16]==a;x[o:o+16]=b;y[o:o+16]=b;ga,gb=str(uuid.UUID(bytes_le=a)),str(uuid.UUID(bytes_le=b))
        assert S[0][ga]==S[1][gb]==J['source'][ga];G[ga]=gb
    assert bytes(x)==r[1]
    J['resSha1']=hashlib.sha1(p[1]).hexdigest();J['source']={G[k]:v for k,v in J['source'].items()};J['levels']={k:G[v] for k,v in J['levels'].items()}
    shutil.copytree(F,F+'.v4428',dirs_exist_ok=True);open(F+'/m.res','wb').write(y);json.dump(J,open(F+'/lod.json','w'),indent=1);print(D,'rekeyed',len(G))
