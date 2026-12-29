"""Release checks that need no game: usage gate.py <root> <mod.fbmod>"""
import sys, os, hashlib, collections
sys.dont_write_bytecode = True
root, src = sys.argv[1:3]; sys.path.insert(0, os.path.join(root, 'fw', 'pack'))
from fbmod import *
m = Mod(src); err = []
d = [k for k, c in collections.Counter(t.key() for t in m.items if t.type).items() if c > 1]
if d: err.append(f'double items {d[:5]}')
b = [t.key() for t in m.items if t.type and t.slot != -1 and hashlib.sha1(m.payload(t)).digest() != t.sha1]
if b: err.append(f'checksums {b[:5]}')
w = [t.name.decode() for t in m.items if t.handler and t.name.decode().lower() not in ('localization/fs_zh_loc', 'localization/fs_wc_loc')]
if w: err.append(f'texts not baked {w}')
print('items', len(m.items), 'problems', len(err)); print('\n'.join(err)); sys.exit(bool(err))
