
import sys,os,hashlib,json,collections
sys.dont_write_bytecode=True
root,src,folder,out,ver=sys.argv[1:6];sys.path.insert(0,os.path.join(root,'fw','pack'))
from fbmod import *
m=Mod(src);L=[[c.strip() for c in l.split('\t')] for l in open(os.path.join(folder,'list.tsv'),encoding='utf-8-sig').read().split('\n') if l.strip()]
assert len(L)==2



def compare(A,B,want):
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
    assert len(A)==len(B)==len(m)==len(set(m.values()));got=[]
    for i,p,x,y in d:
        if p=='.__InstanceGuid':assert int(x[-8:],16)==i and int(y[-8:],16)==m[i],(i,x,y)
        else:assert A[i]['_t']=='HealthStateData' and p=='.Health' and x==100 and 9e17<y<1.1e18,(i,p,x,y);got.append(A[i]['PartIndex'])
    assert sorted(got)==want,got;print('   parts',sorted(got),'health 100 ->',y if p=='.Health' else 'stock 1e18','; everything else identical')
W={'custom_ivf1':[5,9,13,14,15,16,25,26],'custom_is2':[13,15,17,19,21,23]}
for l in [q for q in L if q[0]=='Edit']:
    a,b=[json.load(open(os.path.join(folder,l[2][:-4]+s),encoding='utf-8'))['objs'] for s in('.a.json','.b.json')]
    print(l[1]);compare(a,b,W[l[1].split('/')[-1]])
ed={l[1].lower():l for l in L};items=[];done=0;pan=0
for t in m.items:
    n=t.name.decode().lower() if t.type in(1,2) else ''
    if t.slot!=-1 and n in ed and (t.type==1)==(ed[n][0]=='Edit'):
        l=ed[n];t=t.copy();t.blob=open(os.path.join(folder,l[2]),'rb').read();t.sha1=hashlib.sha1(t.blob).digest();t.size=int(l[3]);done+=1
    items.append(t)
assert done==2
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
