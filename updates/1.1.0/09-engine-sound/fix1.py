
import sys,os,hashlib,json,collections
sys.dont_write_bytecode=True
root,src,folder,out,ver=sys.argv[1:6];sys.path.insert(0,os.path.join(root,'fw','pack'))
from fbmod import *
m=Mod(src);L=[[c.strip() for c in l.split('\t')] for l in open(os.path.join(folder,'list.tsv'),encoding='utf-8-sig').read().split('\n') if l.strip()]
OK={}
def compare(A,B):
    m={0:0};q=[0];d=[]
    def walk(x,y,i,p):
        if isinstance(x,dict) and isinstance(y,dict):
            assert set(x)==set(y),(i,p)
            if set(x)=={'ref'}:
                u,v=x['ref'],y['ref']
                if type(u) is not int or type(v) is not int:assert u==v,(i,p,u,v)
                elif u in m:assert m[u]==v,(i,p,u,v)
                else:m[u]=v;q.append(u)
                return
            for k in x:walk(x[k],y[k],i,p+'.'+k)
        elif isinstance(x,list) and isinstance(y,list):
            assert len(x)==len(y),(i,p)
            for j,(u,v) in enumerate(zip(x,y)):walk(u,v,i,p+'[%d]'%j)
        elif x!=y:d.append((i,p,x,y))
    while q:
        i=q.pop(0);walk(A[i],B[m[i]],i,'')
    assert len(A)==len(B)==len(m)==len(set(m.values()))
    out=[]
    for i,p,x,y in d:
        t=A[i]['_t']
        if p=='.__InstanceGuid':
            assert m[i]!=i and int(x[-8:],16)==i and int(y[-8:],16)==m[i],(i,x,y);continue
        assert (t,p,x,y) in {('SoundPatchAsset','.Loudness',108,110),('AndEntityData','.InputCount',2,3),('AimingAngularSpeedConstraintDataProviderEntityData','.AimingAngularSpeedConstraints.YawSpeed',20,14)} or (t=='MathEntityData' and p.endswith('.Param1') and p.startswith('.Assembly.Instructions[') and (x,y) in ((1051900098,1048196573),(-1095583550,-1099287075))),(t,p,x,y);out.append((t,p,x,y))
    return out,[(u,v) for u,v in m.items() if u!=v]

def plain(x,y,p,d):
    if isinstance(x,dict) and isinstance(y,dict) and x.keys()==y.keys():
        for q in x:plain(x[q],y[q],p+'.'+q,d)
    elif isinstance(x,list) and isinstance(y,list) and len(x)==len(y):
        for j,(u,v) in enumerate(zip(x,y)):plain(u,v,p+'[%d]'%j,d)
    elif x!=y:d.append(p)
for l in L:
    if l[0] in('Chunk','Loop'):continue
    a,b=[json.load(open(os.path.join(folder,l[2][:-4]+s),encoding='utf-8'))['objs'] for s in('.a.json','.b.json')]
    if l[0]=='Ebx':
        d=[];plain(a,b,'',d);assert d and all(any(k in q for k in('ChunkId','.Name','InstanceGuid')) for q in d),d;continue
    n=l[1].split('/')[-1]
    if n.startswith('tank_crosshairs_'):
        P=b[0]['PropertyConnections'];x=[c for c in P if c['TargetField']=='0x0b87d371' and b[c['Source']['ref']].get('Flags')==138686490];assert len(x)==1 and len(P)==len(a[0]['PropertyConnections'])+1
        g=x[0]['Target']['ref'];P.remove(x[0]);assert any(c['Source']['ref']==g and c['TargetField']=='0x0028a000' for c in P)
    c,mv=compare(a,b);q=json.dumps(c,default=str);print(n,'renumbered',len(mv),q[:260])
    assert len(c)=={'e':1,'t':1,'v':2,'a':1}['e' if n.endswith('_engine') else n[0]],(n,c)
    assert ('Loudness' if n.endswith('_engine') else {'t':'InputCount','v':'Param1','a':'YawSpeed'}[n[0]]) in q
import struct
from fuse import ORDER
rd=lambda f:open(os.path.join(folder,f),'rb').read()
ed={l[1].lower():l for l in L if l[0]=='Edit'};lo={l[1].lower():l for l in L if l[0]=='Loop'};assert len(ed)==15 and len(lo)==21
E_={t.name.decode().lower():t for t in m.items if t.type==1};C_={t.name.decode().lower():t for t in m.items if t.type==3}
have={t.key() for t in m.items};items=[];done=lp=0;new=[]
for t in m.items:
    n=t.name.decode().lower() if t.type in(1,3) else ''
    if t.type==1 and t.slot!=-1 and n in ed:l=ed[n];t=t.copy();t.blob=rd(l[2]);t.sha1=hashlib.sha1(t.blob).digest();t.size=int(l[3]);done+=1
    elif t.type==3 and t.slot!=-1 and n in lo:l=lo[n];t=t.copy();assert struct.unpack_from('<I',t.tail,12)[0]==int(l[3]);t.blob=rd(l[2]);t.sha1=hashlib.sha1(t.blob).digest();lp+=1
    items.append(t)
assert done==15 and lp==21,(done,lp)
for k,nn,f,z,h,tn,tc in L:
    if k not in('Ebx','Chunk'):continue
    p=E_[tn] if k=='Ebx' else C_[tc.lower()];assert p.flags==(8 if k=='Ebx' else 2) and len(p.bundles)==(1 if k=='Ebx' else 2) and p.bundles[0]==E_[tn].bundles[0],(nn,p.flags,p.bundles)
    t=p.copy();t.name=nn.encode();t.blob=rd(f);t.sha1=hashlib.sha1(t.blob).digest();assert t.key() not in have,nn
    if k=='Ebx':t.size=int(z)
    else:t.size=0;t.tail=struct.pack('<IIIIii',0,0,0,int(z),int(h),-1)
    new.append(t)
items+=new;items.sort(key=lambda t:ORDER[t.type]);det=dict(m.details);det['version']=ver.encode();write(out,items,det,m.profile,m.game)
n=Mod(out);A={t.key():t for t in m.items if t.type};B={t.key():t for t in n.items if t.type};bad=same=0
assert len(n.items)==len(m.items)+len(new) and not set(A)-set(B)
for k,y in B.items():
    if y.slot!=-1 and hashlib.sha1(n.payload(y)).digest()!=y.sha1:bad+=1
    if k not in A or y.name.decode().lower() in ed:continue
    x=A[k]
    if y.type==3 and y.name.decode().lower() in lo:
        if x.bundles!=y.bundles or x.tail!=y.tail or m.payload(x)==n.payload(y):bad+=1
        continue
    if x.meta()!=y.meta() or x.bundles!=y.bundles or m.payload(x)!=n.payload(y):bad+=1
    else:same+=1
print('edited',done,'loops',lp,'new',len(new),'unchanged',same,'bad',bad,'size',os.path.getsize(out));sys.exit(bad>0)
