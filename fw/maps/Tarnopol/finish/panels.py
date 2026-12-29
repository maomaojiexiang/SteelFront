"""Seat panels: the shared vehicle HUD root loads every own panel, so each own panel must be in every bundle the root is in (missing = crash on deploy).
usage: panels.py <root> <in.fbmod> [out.fbmod]   without out: only check, exit 1 when something is missing"""
import sys, os, hashlib
sys.dont_write_bytecode = True
root, src = sys.argv[1:3]; out = sys.argv[3] if len(sys.argv) > 3 else ''
sys.path.insert(0, os.path.join(root, 'fw', 'pack'))
from fbmod import *
def h(n):
    x = 5381
    for c in n.lower().encode(): x = ((x * 33) & 0xffffffff) ^ c
    return x - (1 << 32) if x >> 31 else x
R = {h(l) for l in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'hudroot-bundles.txt')).read().split('\n') if l}
m = Mod(src); name = lambda t: t.name.decode().lower(); full = set(R)
for t in m.items:
    if t.type == 1 and name(t) == 'ui/hud/vehiclehud/vehiclehudroot': full |= set(t.bundles)
items, gap, own = [], {}, 0
for t in m.items:
    if t.type == 1 and name(t).startswith('ui/hud/vehiclehud/vhud') and len(set(t.bundles) & R) > 200:
        own += 1; miss = sorted(full - set(t.bundles))
        if miss: gap[name(t)] = len(miss); t = t.copy(); t.bundles = list(t.bundles) + miss
    items.append(t)
print('own panels', own, 'root bundles', len(full), 'missing', gap)
if not own: sys.exit(1)
if not out: sys.exit(bool(gap))
write(out, items, m.details, m.profile, m.game); n = Mod(out); bad = len(n.items) != len(m.items)
for x, y in zip(m.items, n.items):
    if x.key() != y.key() or (x.type and x.meta() != y.meta()) or (x.slot != -1 and m.payload(x) != n.payload(y)): bad += 1
    if x.bundles != y.bundles and name(x) not in gap: bad += 1
print('panels completed', len(gap), 'bad', bad); sys.exit(bad > 0)
