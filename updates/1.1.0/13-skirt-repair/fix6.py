
import sys,os,hashlib,json,collections
sys.dont_write_bytecode=True
root,src,folder,out,ver=sys.argv[1:6];sys.path.insert(0,os.path.join(root,'fw','pack'))
from fbmod import *
m=Mod(src);L=[[c.strip() for c in l.split('\t')] for l in open(os.path.join(folder,'list.tsv'),encoding='utf-8-sig').read().split('\n') if l.strip()]
assert len(L)==4


IN=['0x0b87d373','0x0b87d370','0x0b87d371','0x0b87d376','0x0b87d377','0x0b87d374','0x0b87d375','0x0b87d37a']
def compare(A,B,reg):
    m={0:0};q=[0];d=[];ex={}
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
            if len(x)!=len(y):assert len(y)>len(x);ex[A[i]['_t']+p]=y[len(x):]
            for j,(u,v) in enumerate(zip(x,y)):walk(u,v,i,p+'[%d]'%j)
        elif x!=y:d.append((i,p,x,y))
    while q:
        i=q.pop(0);walk(A[i],B[m[i]],i,'')
    assert len(A)==len(m)==len(set(m.values()))
    for i,p,x,y in d:assert p=='.__InstanceGuid' and int(x[-8:],16)==i and int(y[-8:],16)==m[i],(i,p,x,y)
    new=[k for k in range(len(B)) if k not in set(m.values())]
    if reg:assert not new and list(ex)==['NetworkRegistryAsset.Objects'] and len(ex['NetworkRegistryAsset.Objects'])==1;print('   registry +1',ex);return
    assert set(ex)=={'VehicleEntityData.Components','VehicleBlueprint.PropertyConnections'} and len(new)==2,(ex.keys(),new)
    O=next(k for k in new if B[k]['_t']=='OrEntityData');S=next(k for k in new if B[k]['_t']=='SyncedBoolEntityData')
    assert [c['ref'] for c in ex['VehicleEntityData.Components']]==[O,S]
    W=ex['VehicleBlueprint.PropertyConnections'];Z=W[:-2]
    assert B[O]['InputCount']==len(Z) and B[O]['Realm']=='Realm_Server' and B[O]['Flags']>>25==8 and B[S]['Flags']>>25==8
    skirts={k for k,o in enumerate(B) if o['_t']=='AngleDamageEntityData' and o['MaxHealth']==40}
    assert {c['Source']['ref'] for c in Z}==skirts and [c['TargetField'] for c in Z]==IN[:len(Z)]
    assert all(c['Target']['ref']==O and c['SourceField']=='0xa07d3cba' and c['Flags']==3 for c in Z)
    a,b=W[-2:];assert (a['Source']['ref'],a['Target']['ref'],a['SourceField'],a['TargetField'],a['Flags'])==(O,S,'0x0b87df4b','0x00597302',3)
    assert (b['Source']['ref'],b['SourceField'],b['TargetField'],b['Flags'])==(S,'0x0b87df4b','0xfde176c2',17) and 'VehicleSelfRepair' in str(B[b['Target']['ref']]['Blueprint'])
    fl=[o['Flags']&0x1ffffff for o in B if o.get('Flags')];assert all(fl.count(B[k]['Flags']&0x1ffffff)==1 for k in new)
    print('   skirts',len(Z),'-> or',O,'-> synced',S,'-> self repair; everything else identical, renumbered',sum(u!=v for u,v in m.items()))
for l in [q for q in L if q[0]=='Edit']:
    a,b=[json.load(open(os.path.join(folder,l[2][:-4]+s),encoding='utf-8'))['objs'] for s in('.a.json','.b.json')]
    print(l[1]);compare(a,b,'registry' in l[1])
ed={l[1].lower():l for l in L};items=[];done=0;pan=0
for t in m.items:
    n=t.name.decode().lower() if t.type in(1,2) else ''
    if t.slot!=-1 and n in ed and (t.type==1)==(ed[n][0]=='Edit'):
        l=ed[n];t=t.copy();t.blob=open(os.path.join(folder,l[2]),'rb').read();t.sha1=hashlib.sha1(t.blob).digest();t.size=int(l[3]);done+=1
    items.append(t)
assert done==4
det=dict(m.details);det['version']=ver.encode();write(out,items,det,m.profile,m.game)
n=Mod(out);A={t.key():t for t in m.items if t.type};B={t.key():t for t in n.items if t.type};bad=same=0
assert len(n.items)==len(m.items) and set(A)==set(B)
for k,y in B.items():
    if y.slot!=-1 and hashlib.sha1(n.payload(y)).digest()!=y.sha1:bad+=1
    x=A[k];nm=str(k[1]).split('/')[-1]
    if k[1] in ed and k[0]==('Ebx' if ed[k[1]][0]=='Edit' else 'Res'):assert x.tail==y.tail and x.bundles==y.bundles and x.flags==y.flags;continue
    if x.meta()!=y.meta() or x.bundles!=y.bundles or m.payload(x)!=n.payload(y):bad+=1
    else:same+=1
print('edited',done,'panels',pan,'unchanged',same,'bad',bad,'size',os.path.getsize(out));sys.exit(bad>0)
