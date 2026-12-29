"""add the Tiger's own MG34 waves. usage: mg34v.py <root> <in> <folder> <out> <version>"""
import sys,os,hashlib,json,struct
sys.dont_write_bytecode=True
root,src,folder,out,ver=sys.argv[1:6];sys.path.insert(0,os.path.join(root,'fw','pack'))
from fbmod import *
from fuse import ORDER
m=Mod(src);L=[[c.strip() for c in l.split('\t')] for l in open(os.path.join(folder,'list.tsv')).read().split('\n') if l.strip()]
def cmp(x,y,p,d):
    if isinstance(x,dict) and isinstance(y,dict) and x.keys()==y.keys():
        for q in x:cmp(x[q],y[q],p+'.'+q,d)
    elif isinstance(x,list) and isinstance(y,list) and len(x)==len(y):
        for i,(u,v) in enumerate(zip(x,y)):cmp(u,v,'%s[%d]'%(p,i),d)
    elif x!=y:d.append(p)


import collections,sys
sys.setrecursionlimit(9000)
def canon(q):
    c=collections.Counter((o['_t'],o.get('Flags') or 0) for o in q);K=[(o['_t'],o.get('Flags')) if o.get('Flags') and c[(o['_t'],o['Flags'])]==1 else None for o in q];K[0]=('ROOT',)
    I=[i for i,o in enumerate(q) if o['_t']=='InterfaceDescriptorData'];assert len(I)<2
    for i in I:K[i]=('InterfaceDescriptorData',0)
    def body(i,st):
        o=q[i];return {k:val(v,st) for k,v in o.items() if not(k=='__InstanceGuid' and (str(v).startswith('00000000-0000-0000') or i==0)) and not(k=='Name' and i==0)}
    def val(v,st):
        if isinstance(v,dict):
            if 'ref' in v:
                r=v['ref']
                if r<0:return -1
                if K[r]:return list(K[r])
                if r in st:return 'up%d'%(len(st)-st.index(r))
                return {'in':body(r,st+[r])}
            return {k:val(x,st) for k,x in v.items()}
        if isinstance(v,list):return [val(x,st) for x in v]
        return v
    H=lambda x:hashlib.sha1(json.dumps(x,sort_keys=True,default=str).encode()).hexdigest()
    U={K[i]:body(i,[i]) for i in range(len(q)) if K[i]};D=collections.Counter((q[i]['_t'],H(body(i,[i]))) for i in range(len(q)) if not K[i]);return U,D
for l in L:
    f=l[2][:-4];a,b=[json.load(open(os.path.join(folder,f+s),encoding='utf-8'))['objs'] for s in('.a.json','.b.json')]
    def missing(Q):
        need=collections.Counter();NB={1:12,2:4,3:8}
        for c in Q[0]['PropertyConnections']:
            x=c['Target']
            if isinstance(x,dict) and x.get('ref',-1)>0:need[x['ref']]|=NB.get(c['Flags']&7,0)
        for c in Q[0]['EventConnections']:
            x=c['Target'];t=str(c['TargetType'])
            if isinstance(x,dict) and x.get('ref',-1)>0:need[x['ref']]|=(1 if 'Client' in t else 0)|(2 if 'Server' in t else 0)
        for c in Q[0]['LinkConnections']:
            x=c['Source']
            if isinstance(x,dict) and x.get('ref',-1)>0:need[x['ref']]|=48
        miss=[(Q[i]['_t'],Q[i]['Flags']&0x1ffffff,bin(v&~(Q[i]['Flags']>>25))) for i,v in need.items() if Q[i].get('Flags') and v&~(Q[i]['Flags']>>25)]
        lt={}
        for c in Q[0]['LinkConnections']:
            x=c['Target']
            if isinstance(x,dict) and x.get('ref',-1)>0 and Q[x['ref']].get('Flags') and not (Q[x['ref']]['Flags']>>25)&3 and 31000<Q[x['ref']]['Flags']&0x1ffffff<32000:miss.append(('link target',x['ref']))
        return miss
    miss=[x for x in missing(b) if x not in missing(a)];print('   already missing before:',missing(a)) if missing(a) else None
    if (l[1].startswith('gameplay/vehicles/ger_a7v_') or 'fra_char_2c' in l[1]):
        va,vb=[next(o for o in q if o['_t']=='VehicleEntityData') for q in (a,b)];ks=[k for k in va if 'Runtime' in k and k.endswith('Count')]
        nb=sum(o['_t'].endswith('ComponentData') for o in b)-sum(o['_t'].endswith('ComponentData') for o in a);print('   runtime counts',[(k,va[k],vb[k]) for k in ks],'components added',nb)
        assert len(ks)==4 and all(vb[k]-va[k]==nb for k in ks) and {k for k in va if va[k]!=vb[k] and k not in('Components',)}-set(ks)<={k for k in va if 'ref' in str(va[k])}
    print('   receive bits missing:',miss);assert not miss
    if f.startswith('e_circ_'):
        print(l[1],'circle:',[len(o['Elements']) for o in b if 'Elements' in o])
        J=[(b[c['Source']['ref']]['_t'],b[c['Target']['ref']]['_t'],c['Target']['ref'],c['SourceField'],c['TargetField']) for c in b[0]['PropertyConnections']];sh=[i for i,o in enumerate(b) if o['_t']=='BFUIElementShapeEntityData']
        assert len(sh)==2 and all(b[i]['Flags']>>27&1 for i in sh) and all(any(j[0]=='BFUIProfileOptionColorStringToVec4EntityData' and j[2]==i for j in J) and any(j[0]=='BFUIProfileOptionFloatEntityData' and j[2]==i for j in J) for i in sh)
        print('   options',[(o['_t'],o['Option']) for o in b if 'Option' in o],'components',[len(o['Components']) for o in b if o.get('Components')]);continue
    (A,DA),(B,DB)=canon(a),canon(b);nm=l[1].split('/')[-1].lower();new=set(B)-set(A);assert not set(A)-set(B)
    print(nm,len(a),'->',len(b),'new',sorted(new),'| other objects',sum(DA.values()),'gone',list((DA-DB).elements())[:6],'added',list((DB-DA).elements())[:6])
    ch=sorted(k for k in A if k!=('ROOT',) and A[k]!=B[k])
    for k in ch:print('   changed',k,[q for q in A[k] if A[k][q]!=B[k][q]])
    kind='sync' if nm.startswith('vehiclesyncedaim_slow_') else 'aim' if nm.startswith('aimprefab_') else 'cross' if nm.startswith('tank_crosshairs_') else 'car'
    want={'sync':[],'aim':['InterfaceDescriptorData','LogicPrefabReferenceObjectData'],'car':['AimRotationBoneComponentData','AimRotationBoneComponentData','ChassisComponentData','VehicleEntityData'],'cross':['InterfaceDescriptorData']}[kind]
    if nm=='vehiclesyncedaim_slow_is2':want=['InterfaceDescriptorData']
    if nm=='custom_is2':want=['AimRotationBoneComponentData']+want
    assert [k[0] for k in ch]==want,want
    g=[t for t,_ in (DA-DB).elements()];assert g==[] and DA==DB,g
    R0,R1=A[('ROOT',)],B[('ROOT',)]
    for q in R0:
        if R0[q]!=R1[q]:
            assert isinstance(R0[q],list),q;s=lambda v:json.dumps(v,sort_keys=True,default=str);x=collections.Counter(s(v) for v in R0[q]);y=collections.Counter(s(v) for v in R1[q]);gone=sum((x-y).values());plus=sum((y-x).values())
            print('   root',q,len(R0[q]),'->',len(R1[q]),'removed',gone,'added',plus);assert gone==({('sync','PropertyConnections'):2,('car','LinkConnections'):0 if 'maus' in nm else 1}.get((kind,q),0))
E_={t.name.decode().lower():t for t in m.items if t.type==1};C_={t.name.decode().lower():t for t in m.items if t.type==3}
rd=lambda n:open(os.path.join(folder,n),'rb').read()
have={t.key() for t in m.items};items=[];ed={l[1]:l for l in L if l[0]=='Edit'};done=0
for t in m.items:
    if t.type==1 and t.slot!=-1 and t.name.decode().lower() in ed:
        l=ed[t.name.decode().lower()];t=t.copy();t.blob=rd(l[2]);t.sha1=hashlib.sha1(t.blob).digest();t.size=int(l[3]);done+=1
    items.append(t)
assert done==len(ed)==6,done;new=[]
for k,n,f,z,h,tn,tc in L:
    if k=='Edit':continue
    p=E_[tn] if k=='Ebx' else C_[tc.lower()];assert p.flags==(8 if k=='Ebx' else 2) and (len(p.bundles)==1 or 'maus' in n and len(p.bundles)==2),(n,p.flags,p.bundles);t=p.copy();t.name=n.encode();t.blob=rd(f);t.sha1=hashlib.sha1(t.blob).digest();assert t.key() not in have,n
    if k=='Ebx':t.size=int(z)
    else:t.size=0;t.tail=struct.pack('<IIIIii',0,0,0,int(z),int(h),-1)
    new.append(t)
for q in ed:
    if 'maus' in q or 'is2' in q:print('   bundles',q,[list(t.bundles) for t in items if t.type==1 and t.slot!=-1 and t.name.decode().lower()==q])
print('   new bundles',[(t.name.decode(),list(t.bundles)) for t in new])
items+=new;items.sort(key=lambda t:ORDER[t.type]);det=dict(m.details);det['version']=ver.encode();write(out,items,det,m.profile,m.game)
n=Mod(out);A={t.key():t for t in m.items if t.type};B={t.key():t for t in n.items if t.type};bad=0;same=0
assert len(n.items)==len(m.items)+len(new) and not set(A)-set(B)
for k,y in B.items():
    if y.slot!=-1 and hashlib.sha1(n.payload(y)).digest()!=y.sha1:bad+=1
    if k not in A or k[1] in ed:continue
    x=A[k]
    if x.meta()!=y.meta() or x.bundles!=y.bundles or m.payload(x)!=n.payload(y):bad+=1
    else:same+=1
print('new',len(new),'edited',done,'unchanged',same,'bad',bad,'size',os.path.getsize(out));sys.exit(bad>0)
