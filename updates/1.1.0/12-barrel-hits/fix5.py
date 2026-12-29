
import sys,os,hashlib,json,collections
sys.dont_write_bytecode=True
root,src,folder,out,ver=sys.argv[1:6];sys.path.insert(0,os.path.join(root,'fw','pack'))
from fbmod import *
m=Mod(src);L=[[c.strip() for c in l.split('\t')] for l in open(os.path.join(folder,'list.tsv'),encoding='utf-8-sig').read().split('\n') if l.strip()]
assert len(L)==7

OK={'AngleDamageEntityData':('.DamageModifierCurveVehicle.ext','.MaxHealth')}
def compare(A,B):
    m={0:0};q=[0];d=[];ex=[]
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
            if A[i]['_t']=='GearboxConfigData' and p in('.ForwardGearRatios','.ForwardGearSpeeds') and len(x)==2 and len(y)==4:d.append((i,p,tuple(x),tuple(y)));return
            if p=='.LinkConnections' and len(y)==len(x)+1:ex.append((x,y[-1]))
            else:assert len(x)==len(y),(i,p)
            for j,(u,v) in enumerate(zip(x,y)):walk(u,v,i,p+'[%d]'%j)
        elif x!=y:d.append((i,p,x,y))
    while q:
        i=q.pop(0);walk(A[i],B[m[i]],i,'')
    assert len(A)==len(B)==len(m)==len(set(m.values()))
    assert len(ex)==1;x,e=ex[0];inv={v:k for k,v in m.items()};S,T=inv[e['Source']['ref']],inv[e['Target']['ref']]
    pi=lambda k:A[A[k]['HealthStates'][0]['ref']]['PartIndex']
    like=[c for c in x if c['Source'] and c['Source'].get('ref')==S and c['Target'].get('ref') is not None and A[c['Target']['ref']]['_t']=='PartComponentData' and pi(c['Target']['ref'])==3]
    assert len(like)==1 and pi(T)==0 and A[S]['_t']=='AngleDamageEntityData' and {k:v for k,v in like[0].items() if k!='Target'}=={**{k:v for k,v in e.items() if k!='Target'},'Source':{'ref':S}}
    print('   barrel -> zone',S,'curve',A[S]['DamageModifierCurveVehicle']['ext'],'health',A[S]['MaxHealth'],e['SourceField'])
    out=[]
    for i,p,x,y in d:
        t=A[i]['_t']
        if p=='.__InstanceGuid':
            assert m[i]!=i and int(x[-8:],16)==i and int(y[-8:],16)==m[i],(i,x,y);continue
        assert p.split('[')[0] in OK.get(t,()),(t,p,x,y);out.append((t,p,x,y))
    return out,[(u,v) for u,v in m.items() if u!=v]
for l in [q for q in L if q[0]=='Edit']:
    a,b=[json.load(open(os.path.join(folder,l[2][:-4]+s),encoding='utf-8'))['objs'] for s in('.a.json','.b.json')]
    c,mv=compare(a,b);C=collections.Counter(c);print(l[1],'renumbered',len(mv));assert len(c)==0,c
    for (t,p,x,y),n in C.items():print('   %s%s %s -> %s x%d'%(t,p,x,y,n))
ed={l[1].lower():l for l in L};items=[];done=0;pan=0
for t in m.items:
    n=t.name.decode().lower() if t.type in(1,2) else ''
    if t.slot!=-1 and n in ed and (t.type==1)==(ed[n][0]=='Edit'):
        l=ed[n];t=t.copy();t.blob=open(os.path.join(folder,l[2]),'rb').read();t.sha1=hashlib.sha1(t.blob).digest();t.size=int(l[3]);done+=1
    items.append(t)
assert done==7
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
