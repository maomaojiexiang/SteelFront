import sys,os,json,hashlib
sys.dont_write_bytecode=True
R=os.environ['STEEL_ROOT'];sys.path.insert(0,R+r'\fw\pack')
from fbmod import *;from fuse import ORDER
W=R+r'\Merge110';D=W+r'\work8212';out=R+r'\Tarnopol\v8212.fbmod';assert not os.path.exists(out)
A=Mod(R+r'\Tarnopol\v8211.fbmod');M=Mod(R+r'\Tarnopol\v8211.fbmod');C=json.load(open(D+r'\changes.json',encoding='utf-8-sig'))
if isinstance(C,dict):C=C['value']
E={t.key():t for t in M.items if t.type};tpl=E['Ebx','xpack2/levels/mp/mp_valley/mp_valley/description'];print('template bundles',tpl.bundles,'flags',tpl.flags,'slot',tpl.slot);assert not tpl.bundles
n=[0,0];ch=set()
for c in C:
    k=(c['type'],c['name'].lower());ch.add(k)
    if c['new']:assert k not in E and c['type']=='Ebx';t=tpl.copy();t.name=c['name'].encode();M.items.append(t);E[k]=t;n[0]+=1
    else:t=E[k];n[1]+=1
    t.blob=open(D+'\\'+c['file'],'rb').read();t.sha1=bytes.fromhex(c['sha1']);t.slot=0
    if c['type']=='Ebx':t.size=c['size']
    assert hashlib.sha1(t.blob).digest()==t.sha1
M.items.sort(key=lambda t:ORDER[t.type]);d=dict(M.details);d['version']=b'0.8212';write(out,M.items,d,M.profile,M.game);Z=Mod(out)
a={t.key():t for t in A.items if t.type};z={t.key():t for t in Z.items if t.type};assert set(z)-set(a)=={k for k in ch if k not in a} and set(a)<=set(z)
for k,t in z.items():
    if k in ch:continue
    q=a[k];assert q.meta()==t.meta() and q.bundles==t.bundles and (q.slot==-1)==(t.slot==-1),k
    if t.slot!=-1:assert A.payload(q)==Z.payload(t),k
assert ('Ebx','gameplay/vehicles/custom_il2m/rofs132_projectile') not in ch;assert ('Ebx','gameplay/vehicles/custom_stukad5/sc1800_projectile') not in ch;assert n==[0,2],n;assert not [t for t in Z.items if t.type and not t.bundles and t.name!=t.name.lower()];print('new',n[0],'changed',n[1],'untouched',len(z)-len(ch),digest(out)[:16],'READY')
