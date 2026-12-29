"""Plane pack, step 2: join the plane files into one .fbmod. Payloads are copied as they are; only the merged tables are replaced.
usage: fuse_planes.py <root> <work folder> <out.fbmod> <version>"""
import sys, os, json, hashlib
sys.dont_write_bytecode = True
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(here))
from fbmod import *
from fuse import join_strings, ORDER
root, work, out, version = sys.argv[1:5]
cfg = json.load(open(os.path.join(here, 'planes.json'), encoding='utf-8'))
plan = json.load(open(os.path.join(work, 'changes.json'), encoding='utf-8-sig'))
mods = [Mod(os.path.join(root, c['Mod'])) for c in cfg['Cars']]
if len({(m.profile, m.game) for m in mods}) != 1: raise ValueError('game versions differ')
new = {(c['type'], c['name'].lower()): c for c in plan['changes']}; assert len(new) == len(plan['changes'])
got, seq = {}, []
for m in mods:
    for t in m.items:
        k = t.key()
        if k[0] == 'Embedded' and m is not mods[0]: continue
        if k not in got: got[k] = []; seq.append(k)
        got[k].append(t)
items, used = [], set()
for k in seq:
    v = got[k]; full = [t for t in v if t.slot != -1]; t = (full or v)[0].copy()
    for x in v:
        for b in x.bundles:
            if b not in t.bundles: t.bundles.append(b)
    if k in new:
        c = new[k]; used.add(k); t.blob = open(os.path.join(work, c['file']), 'rb').read(); t.sha1 = bytes.fromhex(c['sha1']); t.size = c['size'] if k[0] == 'Ebx' else t.size; t.slot = 0
        if c.get('newName'): t.name = c['newName'].encode()
    elif len({x.sha1 for x in full}) > 1:
        if not t.handler: raise ValueError(f'{k} differs between planes and was not merged')
        t.blob = join_strings([x.src.payload(x) for x in full]); t.sha1 = hashlib.sha1(t.blob).digest(); t.size = len(t.blob)
    if len({(x.flags, x.handler, x.user, x.tail) for x in full}) > 1: raise ValueError(f'{k}: header differs between planes')
    items.append(t)
if set(new) - used: raise ValueError(f'changes without a target: {set(new) - used}')
# a shared file that now refers to a member's own file: that file has to be in every bundle of the shared one, else the game finds nothing there (crash of v0.7502)
at = {t.key(): t for t in items}
for g in cfg.get('Together', []):
    for n in g['Needs']:
        q = at[('Ebx', n)]; more = [b for b in at[('Ebx', g['File'])].bundles if b not in q.bundles]; q.bundles.extend(more); print('together', n, '+', len(more))
items.sort(key=lambda t: ORDER[t.type])
d = dict(title=cfg['Title'], author='', category=cfg['Category'], version=version, description=cfg['Description'], link='')
n = write(out, items, {k: v.encode() for k, v in d.items()}, mods[0].profile, mods[0].game)
print('written', out, 'resources', len(items), 'payloads', n, 'MB', round(os.path.getsize(out) / 1e6))
