"""Plane pack, step 3: read the finished file back and compare it with every plane's own file. Exit code 1 on any miss."""
import sys, os, json, struct, hashlib, re
sys.dont_write_bytecode = True
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(here))
from fbmod import Mod
root, work, out = sys.argv[1:4]
cfg = json.load(open(os.path.join(here, 'planes.json'), encoding='utf-8')); plan = json.load(open(os.path.join(work, 'changes.json'), encoding='utf-8-sig'))
pack = Mod(out); bad = []; P = {}
for t in pack.items:
    if t.key() in P: bad.append(f'twice {t.key()}')
    P[t.key()] = t
    if t.slot != -1 and t.type != 0 and hashlib.sha1(pack.payload(t)).digest() != t.sha1: bad.append(f'checksum {t.key()}')
change = {(c['type'], c['name'].lower()): c for c in plan['changes']}; shared = re.compile(cfg['SharedPattern']); atl = {a['Chunk'] for a in cfg['Atlases']}; want = {}; total = {}
for car in cfg['Cars']:
    m = Mod(os.path.join(root, car['Mod'])); n = dict(same=0, bundles=0, merged=0, texts=0)
    for t in m.items:
        if t.type == 0: continue
        k = t.key(); c = change.get(k)
        if c and c.get('newName'):
            if k in P: bad.append(f'{car["Id"]}: old name still there')
            k = (k[0], c['newName'])
        q = P.get(k)
        if q is None: bad.append(f'{car["Id"]}: missing {k}'); continue
        want.setdefault(k, set()).update(t.bundles)
        if t.slot == -1: n['bundles'] += 1; continue
        if (t.flags, t.handler, t.user, t.tail) != (q.flags, q.handler, q.user, q.tail): bad.append(f'{car["Id"]}: header of {k}')
        a, b = m.payload(t), pack.payload(q)
        if a == b: n['same'] += 1
        elif t.handler:
            p = a.index(b'\0') + 9; miss = 0
            while p < len(a):
                e = p + 4
                while a[e:e + 2] != b'\0\0': e += 2
                miss += b.count(a[p:e + 2]) != 1; p = e + 2; total.setdefault(k, 0); total[k] += 1
            if miss: bad.append(f'{car["Id"]}: {miss} texts lost in {k}')
            n['texts'] += 1
        elif c and hashlib.sha1(b).hexdigest() == c['sha1'] and (shared.match(k[1]) or k[1] in atl or c.get('newName')): n['merged'] += 1
        else: bad.append(f'{car["Id"]}: content of {k} changed')
    print(car['Id'], n)
for k, x in total.items():
    b = pack.payload(P[k]); c, = struct.unpack_from('<I', b, b.index(b'\0') + 5)
    if c != x: bad.append(f'{k}: {c} texts, planes bring {x}')
extra = [k for k in P if k[0] != 'Embedded' and k not in want]
if extra: bad.append(f'not from any plane: {extra[:5]}')
for g in cfg.get('Together', []):
    for n in g['Needs']: want[('Ebx', n)] |= want[('Ebx', g['File'])]
for k, w in want.items():
    if set(P[k].bundles) != w: bad.append(f'bundles of {k}')
print('resources', len(P), 'text tables', len(total), 'problems', len(bad)); print('\n'.join(bad[:40])); sys.exit(bool(bad))
