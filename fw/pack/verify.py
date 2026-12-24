"""Vehicle pack, step 3: read the finished file back and compare it with every car's own file. Does not use fuse.py.
Every resource of every car must be there, byte for byte, unless it is on the list of announced changes. Exit code 1 on any miss."""
import sys, os, json, struct, hashlib, re
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fbmod import Mod, TYPES
from lodcheck import check, undo, unpack
from partno import check_shape
import hitsheet
import glob
LOD = [json.load(open(f)) for f in glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'lod', '*', 'lod.json'))]
LC = {g for j in LOD for g in j['levels'].values()}; LR = {j['res']: j for j in LOD}
root, work, out = sys.argv[1:4]
cfg = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'pack.json'), encoding='utf-8'))
plan = json.load(open(os.path.join(work, 'changes.json'), encoding='utf-8-sig'))
MG = {c['Id']: {g for j in LOD if j['res'] == c['Mesh'] for g in j['source']} for c in cfg['Cars'] if 'HullMgPart' in c}
TX = {int(h, 16): o for h, o in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'texts.json'), encoding='utf-8')).items()}; reworded = 0
pack = Mod(out); bad = []; P = {}
for t in pack.items:
    if t.key() in P: bad.append(f'twice in the pack: {t.key()}')
    P[t.key()] = t
    if t.slot != -1 and t.type != 0 and hashlib.sha1(pack.payload(t)).digest() != t.sha1: bad.append(f'checksum {t.key()}')
change = {(c['type'], c['name'].lower()): c for c in plan['changes']}
shared = re.compile(cfg['SharedPattern']); atl = {a['Chunk'] for a in cfg['Atlases']}; claimed = {}; seen = set(); want = {}; moved = set(); shaped = set()
for car in (c for c in cfg['Cars'] if c['Id'] in plan['cars']):
    m = Mod(os.path.join(root, car['Mod'])); n = dict(same=0, bundles=0, fixed=0, merged=0, texts=0)
    for t in m.items:
        if t.type == 0: continue
        k = t.key(); c = change.get(k); q = P.get((k[0], c['newName']) if c and c['newName'] else k); seen.add(k)
        if k[0] == 'Ebx' and k[1] in car.get('Drop', []):
            n['dropped'] = n.get('dropped', 0) + 1
            if q is not None or c: bad.append(f'{car["Id"]}: {k} should be gone')
            continue
        if q is None: bad.append(f'{car["Id"]}: missing {k}'); continue
        want.setdefault(q.key(), set()).update(t.bundles)
        if not set(t.bundles) <= set(q.bundles): bad.append(f'{car["Id"]}: bundles of {k}')
        if t.slot == -1: n['bundles'] += 1; continue
        if k[1] in LC or k[1] in LR or k[1] in MG.get(car['Id'], ()):  # reduced far levels: checked as a whole model
            n['lod'] = n.get('lod', 0) + 1
            if (t.flags, t.handler, t.user, t.size) != (q.flags, q.handler, q.user, q.size) or (k[0] == 'Res' and t.tail != q.tail): bad.append(f'{car["Id"]}: header of {k}')
            if k[0] == 'Res':
                own = {x.key()[1]: x for x in m.items if x.type == 3 and x.slot != -1}
                rb, rd = pack.payload(q), lambda g: (pack.payload(P['Chunk', g]), P['Chunk', g].tail); e0 = []; mv = car.get('HullMgPart') if k[1] == car.get('Mesh') else None
                if mv: rb, rd, e0, cn = undo(m.payload(t), rb, rd, mv); print('  hull gun on its own part', mv, 'corners', cn); moved.add(car['Id'])
                e, done = check(m.payload(t), rb, lambda g: (m.payload(own[g]), own[g].tail), rd, bool(mv)); e = e0 + e
                if [str(l) for l in done] != sorted(LR[k[1]]['levels']): e.append(f'levels {done}')
                bad += [f'{car["Id"]}: {k[1]}: {x}' for x in e]; print('  reduced', k[1].split('/')[-1], 'levels', done, 'problems', len(e))
            continue
        if (t.flags, t.handler, t.user, t.tail) != (q.flags, q.handler, q.user, q.tail): bad.append(f'{car["Id"]}: header of {k}')
        a, b = m.payload(t), pack.payload(q)
        if a == b: n['same'] += 1
        elif car.get('HullMgShape', {}).get('Res') == k[1]:
            e0, b0 = hitsheet.check(unpack(a), unpack(b), car.get('HitSheets', {})); e = e0 + check_shape(unpack(a), b0, car['HullMgPart'], car['HullMgShape']['Move']); bad += [f'{car["Id"]}: {k[1]}: {x}' for x in e]; shaped.add(car['Id']); print('  hit block of the gun part moved, plates', len(car.get('HitSheets', {})), 'problems', len(e))
        elif t.handler:
            ta = a[a.index(b'\0') + 9:].split(b'\0\0'); miss = 0  # every id+text of the car must be found again
            p = a.index(b'\0') + 9
            while p < len(a):
                e = p + 4
                while a[e:e + 2] != b'\0\0': e += 2
                i, = struct.unpack_from('<I', a, p); w = a[p:e + 2]
                if i in TX and k[1].startswith('localization/'): w = a[p:p + 4] + TX[i]['zh' if k[1].endswith('fs_zh_loc') else 'en'].encode('utf-16-le') + b'\0\0'; reworded += 1
                miss += b.count(w) != 1; p = e + 2
            if miss: bad.append(f'{car["Id"]}: {miss} texts lost in {k}')
            n['texts'] += 1
        elif c and hashlib.sha1(b).hexdigest() == c['sha1']:
            if c['why'] in ('merged', 'atlas'):
                if not (shared.match(k[1]) or k[1] in atl): bad.append(f'{car["Id"]}: {k} merged but not a shared table')
                n['merged'] += 1
            elif c['why'] == 'icon': n['icons'] = n.get('icons', 0) + 1
            else:
                if k in claimed: bad.append(f'{k} fixed for {claimed[k]} and {car["Id"]}')
                claimed[k] = car['Id']; n['fixed'] += 1
        else: bad.append(f'{car["Id"]}: content of {k} changed')
    print(car['Id'], n)
bad += [f"{c['Id']}: hull gun model not checked" for c in cfg['Cars'] if c['Id'] in plan['cars'] and 'HullMgPart' in c and c['Id'] not in moved]
bad += [f"{c['Id']}: hit block not moved" for c in cfg['Cars'] if c['Id'] in plan['cars'] and 'HullMgShape' in c and c['Id'] not in shaped]
extra = [k for k in P if k[0] != 'Embedded' and k not in want]
if extra: bad.append(f'not from any car: {extra[:5]}')
for k, w in want.items():
    if set(P[k].bundles) != w: bad.append(f'extra bundles on {k}')
print('texts reworded and found', reworded); print('resources', len(P), 'problems', len(bad)); print('\n'.join(bad[:40])); sys.exit(bool(bad))
