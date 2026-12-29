"""1.1.0, step 2: v8181 + v7517 -> one file. Payloads are copied as they are; only what Merge110.ps1 listed and the text tables are replaced.
usage: fuse110.py <out.fbmod> <version>"""
import sys,os,json,hashlib
sys.dont_write_bytecode=True
H=os.path.dirname(os.path.abspath(__file__));R=os.path.dirname(H);sys.path.insert(0,os.path.join(R,'fw','pack'))
from fbmod import *;from fuse import join_strings,strings,ORDER
out,ver=sys.argv[1:3];assert not os.path.exists(out)
A=Mod(R+r'\Tarnopol\v8181.fbmod');B=Mod(R+r'\NewPack\v7517.fbmod');X=Mod(H+r'\texts_tank.fbmod');assert (A.profile,A.game)==(B.profile,B.game)
plan=json.load(open(H+r'\work\changes.json',encoding='utf-8-sig'));new={(c['type'],c['name'].lower()):c for c in plan['changes']};baked={('Chunk',i) for i in json.load(open(H+r'\baked.json'))}
# weapon bar: the tank version holds everything v7517 has there (checked entry by entry)
KEEP={'ui/ingame/hud/widgets/vehicleequipmentinventorylayoutwidget','ui/ingame/hud/widgets/vehiclestatusinfowidget','ui/ingame/customization/logic/vehicleinventoryloadoutconfiguration'}
texts={t.key():t for t in X.items if t.handler};b={t.key():t for t in B.items if t.type};items=[];used=set();done=set();n=dict(tank=0,new=0,merged=0,texts=0,refs=0)
for t in A.items:
    k=t.key()
    if k in baked:done.add(k);continue
    t=t.copy();q=b.pop(k,None) if t.type else None
    if q is None:items.append(t);n['tank']+=1;continue
    for x in q.bundles:
        if x not in t.bundles:t.bundles.append(x)
    if q.handler:
        s=texts[k];t.blob=join_strings([X.payload(s),B.payload(q)]);t.sha1=hashlib.sha1(t.blob).digest();t.size=len(t.blob);t.flags,t.handler,t.user,t.slot=q.flags,q.handler,q.user,0;n['texts']+=1
    elif k in new:
        c=new[k];used.add(k);t.blob=open(os.path.join(H,'work',c['file']),'rb').read();t.sha1=bytes.fromhex(c['sha1']);t.size=c['size'] if k[0]=='Ebx' else t.size;n['merged']+=1
        assert (t.flags,t.handler,t.user,t.tail)==(q.flags,q.handler,q.user,q.tail),k
    elif t.slot==-1:assert q.slot==-1,k;n['refs']+=1
    elif k[1] in KEEP:n['kept tank version']=n.get('kept tank version',0)+1
    elif bytes(t.sha1)!=bytes(q.sha1) and A.payload(t)!=B.payload(q):raise ValueError(f'{k} was not merged')
    items.append(t)
assert set(new)==used and done==baked,(set(new)-used,baked-done)
for t in B.items:
    if t.type and t.key() in b:assert t.key() not in baked;items.append(t.copy());n['new']+=1
items.sort(key=lambda t:ORDER[t.type])
d=dict(A.details);d.update(title=b'Steel Front 1.1.0 test',version=ver.encode(),description=b'WWII tanks, attack aircraft and anti-air vehicles for offline Battlefield 1: Tiger E, Panzer IV J/F1, T-34-85, T-34-57, IS-2, Ju 87 G-2/D-5, Il-2, Kugelblitz, ZSU-37, plus the operation Relief of Tarnopol 1944 on Galicia. One file, no other vehicle mod needed.')
print('slots',write(out,items,d,A.profile,A.game),n,'items',len(items),'MB',round(os.path.getsize(out)/1e6))
