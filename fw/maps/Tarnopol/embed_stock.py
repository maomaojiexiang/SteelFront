"""Official Frosty cannot read some stock assets that a mod only references (no data in the mod): it throws in ProcessModResources.
This puts the unchanged stock bytes of those assets into the mod. usage: embed_stock.py <root> <in.fbmod> <list folder> <out.fbmod> [version]"""
import sys, os, hashlib, struct
sys.dont_write_bytecode = True
root, src, folder, out = sys.argv[1:5]; ver = sys.argv[5] if len(sys.argv) > 5 else ''
sys.path.insert(0, os.path.join(root, 'fw', 'pack'))
from fbmod import *
m = Mod(src); want = {}
for l in open(os.path.join(folder, 'list.tsv'), encoding='utf-8-sig').read().splitlines():
    c = l.split('\t'); want[(c[0], c[1].lower())] = c
items, done = [], []
for t in m.items:
    c = want.get(t.key()) if t.type else None
    if c:
        assert t.slot == -1, t.key()
        t = t.copy(); t.blob = open(os.path.join(folder, c[2]), 'rb').read(); t.slot = 0
        t.sha1 = hashlib.sha1(t.blob).digest(); t.size = int(c[4]); t.flags = 0; t.handler = 0; t.user = b''
        if t.type == 2: meta = bytes.fromhex(c[7]); t.tail = struct.pack('<IQi', int(c[5]), int(c[6]), len(meta)) + meta
        done.append(t.key())
    items.append(t)
assert len(done) == len(want), (done, list(want))
d = dict(m.details)
if ver: d['version'] = ver.encode(); d['title'] = d['title'].replace(b'Steel Front 1.0 ', b'Steel Front ' + ver.encode() + b' ')
write(out, items, d, m.profile, m.game)
n = Mod(out); bad = 0; assert len(n.items) == len(m.items)
for x, y in zip(m.items, n.items):
    if x.key() != y.key() or x.bundles != y.bundles: bad += 1; continue
    if x.type and y.key() in want: bad += hashlib.sha1(n.payload(y)).digest() != y.sha1; continue
    if x.meta() != y.meta() or (x.slot == -1) != (y.slot == -1) or n.payload(y) != m.payload(x): bad += 1
print('embedded', done, 'items', len(n.items), 'bad', bad, 'size', os.path.getsize(src), '->', os.path.getsize(out), n.details)
sys.exit(bad > 0)
