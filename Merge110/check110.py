"""read the finished file back: every item of both inputs is there, byte for byte unless merged; bundles are the union; ids of both packs do not collide"""
import sys,os,json,hashlib,collections
sys.dont_write_bytecode=True
H=os.path.dirname(os.path.abspath(__file__));R=os.path.dirname(H);sys.path.insert(0,os.path.join(R,'fw','pack'))
from fbmod import *;from fuse import strings
P=Mod(sys.argv[1]);final=len(sys.argv)>2;A=Mod(R+r'\Tarnopol\v8181.fbmod');B=Mod(R+r'\NewPack\v7517.fbmod');plan=json.load(open(H+r'\work\changes.json',encoding='utf-8-sig'));new={(c['type'],c['name'].lower()):c for c in plan['changes']};baked={('Chunk',i) for i in json.load(open(H+r'\baked.json'))}
p={};bad=[];n=collections.Counter()
for t in P.items:
    if not t.type:continue
    if t.key() in p:bad.append(('twice',t.key()))
    p[t.key()]=t
want={}
for src,m in(('tank',A),('new',B)):
    for t in m.items:
        if not t.type:continue
        k=t.key();q=p.get(k)
        if q is None:
            if k in baked:continue
            bad.append((src,'missing',k));continue
        want.setdefault(k,set()).update(t.bundles)
        if t.slot==-1:n[src+' ref']+=1;continue
        if 'localization/' in k[1]:n[src+' text']+=1;continue
        if k in baked:continue
        a=bytes(t.sha1)==bytes(q.sha1)
        if (t.flags,t.handler,t.user,t.tail)!=(q.flags,q.handler,q.user,q.tail):bad.append((src,'header',k))
        if a:n[src+' same']+=1
        elif k in new and bytes(q.sha1).hex()==new[k]['sha1']:n[src+' merged']+=1
        elif src=='new' and k[1].split('/')[-1] in('vehicleequipmentinventorylayoutwidget','vehiclestatusinfowidget','vehicleinventoryloadoutconfiguration'):n['new kept tank']+=1
        else:bad.append((src,'content',k))
for k,w in want.items():
    x=set(p[k].bundles)
    if x!=w and not(final and x>w and k[1].startswith('ui/hud/vehiclehud/vhud')):bad.append(('bundles',k,len(x),len(w)))
extra=[k for k in p if k not in want and k not in baked];
for k in extra:bad.append(('extra',k))
if not final:
    for k,t in p.items():
        if t.handler:
            z=strings(P.payload(t))[1];u=B.payload(next(x for x in B.items if x.key()==k));v=strings(u)[1];m=[i for i in v if z.get(i)!=v[i]];n['texts '+str(len(z))]+=1
            if m:bad.append(('text',k,len(m)))
            if k[1].endswith(('zh_loc','wc_loc')):
                o=strings(A.payload(next(x for x in A.items if x.key()==k)))[1]
                if any(z.get(i)!=o[i] for i in o):bad.append(('text tank',k))
S={k for k in p}
print(dict(n),'items',len(P.items),'by type',dict(collections.Counter(t.type for t in P.items)),'bad',len(bad));print('\n'.join(map(str,bad[:30])));sys.exit(bool(bad))
