"""SteelFront 1.0.1 -> test build: swap the few machine gun assets written by mgfix.ps1, everything else byte for byte. usage: mgfix.py <root> <in> <folder> <out> <version>"""
import sys,os,hashlib,json
sys.dont_write_bytecode=True
root,src,folder,out,ver=sys.argv[1:6];sys.path.insert(0,os.path.join(root,'fw','pack'))
from fbmod import *
m=Mod(src);rows={}
for l in open(os.path.join(folder,'list.tsv')).read().split('\n'):
    if l.strip():n,i,z=l.strip().split('\t');rows['Ebx',n]=(i,int(z))
def cmp(x,y,p,d):
    if isinstance(x,dict) and isinstance(y,dict) and x.keys()==y.keys():
        for q in x:cmp(x[q],y[q],p+'.'+q,d)
    elif isinstance(x,list) and isinstance(y,list) and len(x)==len(y):
        for i,(u,v) in enumerate(zip(x,y)):cmp(u,v,'%s[%d]'%(p,i),d)
    elif x!=y:d.append((p,x,y))
for (_,n),(i,_z) in rows.items():
    a,b=[json.load(open(os.path.join(folder,i+s),encoding='utf-8')) for s in('.a.json','.b.json')];d=[];cmp(a['objs'],b['objs'],'',d)
    print(n.split('/')[-1],'objects',len(a['objs']),len(b['objs']),'changed fields',len(d),[(p,x,y) if not isinstance(x,(dict,list)) else p for p,x,y in d[:7]])
    k=n.split('/')[-1];want=2 if k in('tiger_e_test','custom_ivf1','custom_ivj','t3457_test','t3485_test') else 1 if k.endswith('_patch') else (2 if k[:4] in('ivf1','t348') else 1) if k.endswith('_spc') else None
    if want:assert len(d)==want,(k,len(d))
    if want==2 and 'mg_1p' not in k:assert all(p.endswith('SoundsEnabledTunguskaHack') and (x,y)==(False,True) for p,x,y in d),k
items=[];done=0
for t in m.items:
    r=rows.get(t.key()) if t.slot!=-1 else None
    if r:t=t.copy();t.blob=open(os.path.join(folder,r[0]+'.bin'),'rb').read();t.sha1=hashlib.sha1(t.blob).digest();t.size=r[1];done+=1
    items.append(t)
assert done==len(rows)==25,done
det=dict(m.details);det['version']=ver.encode();write(out,items,det,m.profile,m.game)
n=Mod(out);bad=0;same=0
assert len(n.items)==len(m.items)
for x,y in zip(m.items,n.items):
    if x.key()!=y.key() or x.bundles!=y.bundles:bad+=1
    elif x.key() in rows and x.slot!=-1:bad+=hashlib.sha1(n.payload(y)).digest()!=y.sha1
    elif x.meta()!=y.meta() or (x.slot==-1)!=(y.slot==-1) or m.payload(x)!=n.payload(y):bad+=1
    else:same+=1
print('replaced',done,'unchanged',same,'bad',bad,'size',os.path.getsize(out));sys.exit(bad>0)
