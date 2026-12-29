import sys,os,json
sys.dont_write_bytecode=True
R=os.environ['STEEL_ROOT'];sys.path.insert(0,R+r'\fw\pack')
from fbmod import *;from fuse import ORDER
W=R+r'\Merge110';D=W+r'\work8203';out=W+r'\m5.fbmod';assert not os.path.exists(out)
A=Mod(W+r'\m2.fbmod');M=Mod(W+r'\m2.fbmod');C=json.load(open(D+r'\changes.json',encoding='utf-8-sig'))
if isinstance(C,dict):C=C['value']
E={t.name.decode('latin1').lower():t for t in M.items if t.type==1}
tpl=E['gameplay/vehiclespawnerprefabs/tarnopol/spawnerprefab_tanker_ger_medium'];n=[0,0];ch=set()
for c in C:
    k=c['name'].lower();ch.add(k)
    if c['new']:assert k not in E;t=tpl.copy();t.name=c['name'].encode();M.items.append(t);E[k]=t;n[0]+=1
    else:t=E[k];n[1]+=1
    t.blob=open(D+'\\'+c['file'],'rb').read();t.sha1=bytes.fromhex(c['sha1']);t.size=c['size'];t.slot=0
    import hashlib;assert hashlib.sha1(t.blob).digest()==t.sha1
M.items.sort(key=lambda t:ORDER[t.type])
# the six packages have to sit in every bundle the two team lists are in
f=lambda k:{b&0xffffffff for b in E[k].bundles}
need=f('gameplay/teams/bfteamdata_tarnopol_ger')|f('gameplay/teams/bfteamdata_tarnopol_sov');P='gameplay/vehicles/custom_'
tank=f(P+'is2/is2_packages')
for x in('planetest','stukad5','il2m','il2n','kugel','zsu37'):print(x,'missing',sorted(hex(b) for b in need-f(P+f'{x}/{x}_packages')),'(tank also missing',sorted(hex(b) for b in need-tank),')')
d=dict(M.details);d['version']=b'0.8203';write(out,M.items,d,M.profile,M.game);Z=Mod(out)
a={t.key():t for t in A.items if t.type};z={t.key():t for t in Z.items if t.type};assert set(a)<=set(z)
for k,t in z.items():
    if k[0]=='Ebx' and k[1] in ch:continue
    q=a[k];assert q.meta()==t.meta() and q.bundles==t.bundles and (q.slot==-1)==(t.slot==-1),k
    if t.slot!=-1:assert A.payload(q)==Z.payload(t),k
print('new',n[0],'changed',n[1],'untouched',len(z)-len(ch),digest(out)[:16],'READY')
