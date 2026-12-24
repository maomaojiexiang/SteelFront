"""map + vehicle pack -> one .fbmod. Car data is copied from the pack byte for byte; only the tables both sides edit come from the map build, which stands on the pack.
usage: fuse_map.py <root> <pack.fbmod> <map build.fbmod> <out.fbmod> <version> [header.json]"""
import sys, os, hashlib
sys.dont_write_bytecode = True
root, pack, delta, out, ver = sys.argv[1:6]
header = sys.argv[6] if len(sys.argv) > 6 and sys.argv[6] else ''   # optional JSON with the release title/author/description/link
sys.path.insert(0, os.path.join(root, 'fw', 'pack'))
from fbmod import *
from fuse import join_strings, strings, ORDER
SHARED = {('Ebx', n) for n in ('ui/metadata/uivehicleaccessorymetadata', 'ui/metadata/uivehiclemetadata', 'ui/static/sharedicons',
          'xpack2/levels/mp/mp_valley/mp_valley', 'xpack2/levels/mp/mp_valley/mp_valley_networkregistry_win32')} | {('Chunk', '61e026ba-7c56-120c-326a-c3b9f5014d9b')}
a, b = Mod(pack), Mod(delta); A = {t.key(): t for t in a.items}; B = {t.key(): t for t in b.items}
assert len(A) == len(a.items) and len(B) == len(b.items) and a.profile == b.profile and a.game == b.game
items, st = [], dict(pack=0, map=0, table=0, text=0, both=0, rewritten=0)
for k in list(A) + [k for k in B if k not in A]:
    x, y = A.get(k), B.get(k)
    if k[0] == 'Embedded': items.append((y or x).copy()); continue
    if x is None or y is None: t = (x or y).copy(); st['pack' if x else 'map'] += 1
    else:
        full = [t for t in (x, y) if t.slot != -1]
        if len(full) == 2:
            hx, hy = ((t.flags, t.handler, t.user, t.tail) for t in (x, y))
            if hx != hy: print('header differs', k, hx, hy)
        if len(full) < 2: t = (full or [x])[0].copy(); st['both'] += 1
        elif k in SHARED: t = y.copy(); st['table'] += 1
        elif x.sha1 == y.sha1: t = x.copy(); st['both'] += 1
        elif x.handler: t = x.copy(); t.blob = join_strings([x.src.payload(x), y.src.payload(y)]); t.sha1 = hashlib.sha1(t.blob).digest(); t.size = len(t.blob); st['text'] += 1
        elif k[0] == 'Ebx': t = x.copy(); st['rewritten'] += 1   # a table of the pack the map build only wrote again; CheckMap.ps1 proves nothing else changed in it
        else: raise SystemExit(f'both sides change {k}')
        for i in x.bundles + y.bundles:
            if i not in t.bundles: t.bundles.append(i)
    items.append(t)
for k in SHARED:
    if k not in A or k not in B: raise SystemExit(f'expected on both sides: {k}')
items.sort(key=lambda t: ORDER[t.type])
d = dict(title='STEEL vehicles + Tarnopol 1944', author='', category='Gameplay', version=ver, description='Vehicle pack and Tarnopol operation in one file.', link='')
if header:
    import json
    h = json.load(open(header, encoding='utf-8'))
    for k in ('title', 'author', 'category', 'version', 'description', 'link'):
        if k in h: d[k] = str(h[k])
    bad = [k for k, v in d.items() if not v.isascii()]
    if bad: raise SystemExit(f'header fields must be plain ASCII (Frosty reads them byte by byte): {bad}')
    print('header', d)
write(out, items, {k: v.encode() for k, v in d.items()}, a.profile, a.game)
# read back with fresh eyes
m = Mod(out); M = {t.key(): t for t in m.items}; bad = []
if len(M) != len(m.items) or set(M) != set(A) | set(B): bad.append('item list')
for k, t in M.items():
    if t.slot != -1 and t.type != 0 and hashlib.sha1(m.payload(t)).digest() != t.sha1: bad.append(f'checksum {k}')
    x, y = A.get(k), B.get(k)
    if k[0] == 'Embedded': continue
    if set(t.bundles) != set(x.bundles if x else []) | set(y.bundles if y else []): bad.append(f'bundles {k}')
    w = y if (k in SHARED or not x or (y and x.slot == -1)) else x
    if t.handler:
        s = strings(m.payload(t))[1]; e = {}
        for q in (x, y):
            if q: e.update(strings(q.src.payload(q))[1])
        if s != e: bad.append(f'texts {k}')
    elif w.slot != -1 and m.payload(t) != w.src.payload(w): bad.append(f'content {k}')
print('merged', st, 'resources', len(M), 'MB', round(os.path.getsize(out) / 1e6), 'problems', len(bad)); print('\n'.join(bad[:20]))
sys.exit(bool(bad))
