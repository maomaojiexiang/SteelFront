import sys,os
sys.dont_write_bytecode=True
R=os.environ['STEEL_ROOT'];sys.path.insert(0,R+r'\fw\pack')
from fbmod import *;from fuse import ORDER
out=R+r'\Tarnopol\v8211.fbmod';assert not os.path.exists(out)
A=Mod(R+r'\Tarnopol\v8210.fbmod');M=Mod(R+r'\Tarnopol\v8210.fbmod');n=[]
for t in M.items:
    if t.type and not t.bundles and t.name!=t.name.lower():n.append(t.name.decode());t.name=t.name.lower()
print('\n'.join(n));assert len(n)==7
M.items.sort(key=lambda t:ORDER[t.type]);d=dict(M.details);d['version']=b'0.8211';write(out,M.items,d,M.profile,M.game);Z=Mod(out)
a={t.key():t for t in A.items if t.type};z={t.key():t for t in Z.items if t.type};assert set(a)==set(z)
for k,t in z.items():
    q=a[k];assert q.meta()[1:]==t.meta()[1:] or q.meta()==t.meta() or k[1] in [x.lower() for x in n],k;assert q.bundles==t.bundles and q.sha1==t.sha1 and q.size==t.size and (q.slot==-1)==(t.slot==-1),k
    if t.slot!=-1:assert A.payload(q)==Z.payload(t),k
assert not [t for t in Z.items if t.type and not t.bundles and t.name!=t.name.lower()];print('names only, contents identical',len(z),digest(out)[:16],'READY')
