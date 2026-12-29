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
for l in L:
    if l[0]=='Chunk':continue
    f=l[2][:-4];a,b=[json.load(open(os.path.join(folder,f+s),encoding='utf-8')) for s in('.a.json','.b.json')];d=[];cmp(a['objs'],b['objs'],'',d);n=l[1].split('/')[-1]
    if l[0]=='Ebx':assert len(d)==(6 if n.startswith('tiger') else 7),(n,len(d),d);print(n,d);continue
    print(n,len(a['objs']),len(b['objs']),'changed',len(d),d[:4])
    if 'firing' in n or 'tier' in n:assert len(d)==1 and d[0].endswith('Sound.ext'),d
    elif 'sound/' not in l[1]:assert 1<=len(d)<=3 and all(q.endswith('SoundsEnabledTunguskaHack') for q in d),d[:9]
E_={t.name.decode().lower():t for t in m.items if t.type==1};C_={t.name.decode().lower():t for t in m.items if t.type==3}
rd=lambda n:open(os.path.join(folder,n),'rb').read()
have={t.key() for t in m.items};items=[];ed={l[1]:l for l in L if l[0]=='Edit'};done=0
for t in m.items:
    if t.type==1 and t.slot!=-1 and t.name.decode().lower() in ed:
        l=ed[t.name.decode().lower()];t=t.copy();t.blob=rd(l[2]);t.sha1=hashlib.sha1(t.blob).digest();t.size=int(l[3]);done+=1
    items.append(t)
assert done==len(ed)==23,done;new=[]
for k,n,f,z,h,tn,tc in L:
    if k=='Edit':continue
    p=E_[tn] if k=='Ebx' else C_[tc.lower()];assert p.flags==(8 if k=='Ebx' else 2) and len(p.bundles)==(1 if k=='Ebx' else 2) and p.bundles[0]==E_[tn].bundles[0],(n,p.flags,p.bundles);t=p.copy();t.name=n.encode();t.blob=rd(f);t.sha1=hashlib.sha1(t.blob).digest();assert t.key() not in have,n
    if k=='Ebx':t.size=int(z)
    else:t.size=0;t.tail=struct.pack('<IIIIii',0,0,0,int(z),int(h),-1)
    new.append(t)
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
