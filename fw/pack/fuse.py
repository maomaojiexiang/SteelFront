"""Vehicle pack, step 2: join the car files into one .fbmod. Payloads are copied as they are; only what Merge.ps1 listed is replaced.
usage: fuse.py <root> <work folder> <out.fbmod> <version>"""
import sys, os, json, struct, hashlib
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fbmod import *
ORDER = {0: 0, 4: 1, 1: 2, 2: 3, 3: 4}


def strings(b):
    """FsLocalization edit: type name, 6 bytes, count, then id + utf-16 text."""
    e = b.index(b'\0') + 1; head = b[:e + 4]; n, = struct.unpack_from('<I', b, e + 4); p = e + 8; out = {}
    for _ in range(n):
        k, = struct.unpack_from('<I', b, p); p += 4; q = p
        while b[q:q + 2] != b'\0\0': q += 2
        out[k] = b[p:q]; p = q + 2
    if p != len(b) or len(out) != n: raise ValueError('string table layout')
    return head, out


def join_strings(blobs):
    head, all_ = strings(blobs[0])
    for b in blobs[1:]:
        h, s = strings(b)
        if h != head: raise ValueError('string table head differs')
        for k, v in s.items():
            if all_.get(k, v) != v: raise ValueError(f'text {k:08x} differs between two cars')
            all_[k] = v
    return head + struct.pack('<I', len(all_)) + b''.join(struct.pack('<I', k) + v + b'\0\0' for k, v in all_.items())


def final_texts(name, blob, texts, seen):
    """the agreed wording of texts.json wins over the text a car file brings; ids of cars that are not in the pack are skipped."""
    head, all_ = strings(blob); lang = 'zh' if name.endswith('fs_zh_loc') else 'en'
    for h, o in texts.items():
        if int(h, 16) in all_: all_[int(h, 16)] = o[lang].encode('utf-16-le'); seen.add(h)
    return head + struct.pack('<I', len(all_)) + b''.join(struct.pack('<I', k) + v + b'\0\0' for k, v in all_.items())


def fuse(root, work, out, version):
    cfg = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'pack.json'), encoding='utf-8'))
    texts = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'texts.json'), encoding='utf-8')); seen = set()
    plan = json.load(open(os.path.join(work, 'changes.json'), encoding='utf-8-sig'))
    cars = [c for c in cfg['Cars'] if c['Id'] in plan['cars']]
    mods = [Mod(os.path.join(root, c['Mod'])) for c in cars]
    if len({(m.profile, m.game) for m in mods}) != 1: print('note: game versions in the car files:', {m.game for m in mods})
    new = {(c['type'], c['name'].lower()): c for c in plan['changes']}
    if len(new) != len(plan['changes']): raise ValueError('an asset is listed twice in changes.json')
    got, seq = {}, []
    for m in mods:
        for t in m.items:
            k = t.key()
            if k[0] == 'Embedded' and m is not mods[0]: continue
            if k not in got: got[k] = []; seq.append(k)
            got[k].append(t)
    items, used = [], set(); drop = {('Ebx', n) for c in cars for n in c.get('Drop', [])}
    if drop - set(seq): raise ValueError(f'nothing to leave out: {drop - set(seq)}')
    for k in seq:
        if k in drop: continue
        v = got[k]; full = [t for t in v if t.slot != -1]; t = (full or v)[0].copy()
        for x in v:
            for b in x.bundles:
                if b not in t.bundles: t.bundles.append(b)
        if k in new:
            c = new[k]; used.add(k); t.blob = open(os.path.join(work, c['file']), 'rb').read(); t.sha1 = bytes.fromhex(c['sha1']); t.size = c['size']; t.slot = 0
            if c['newName']: t.name = c['newName'].encode()
        elif len({x.sha1 for x in full}) > 1:
            if len({x.handler for x in full}) != 1 or not t.handler: raise ValueError(f'{k} differs between cars and was not merged')
            t.blob = join_strings([x.src.payload(x) for x in full])
        if t.handler and k[1].startswith('localization/'):
            t.blob = final_texts(k[1], getattr(t, "blob", None) or t.src.payload(t), texts, seen); t.sha1 = hashlib.sha1(t.blob).digest(); t.size = len(t.blob)
        if len({(x.flags, x.handler, x.user, x.tail) for x in full}) > 1: raise ValueError(f'{k}: header differs between cars')
        items.append(t)
    if set(new) - used: raise ValueError(f'changes without a target: {set(new) - used}')
    import lod, partno; lod.apply(items)
    for c in cars:
        if 'HullMgPart' in c: partno.apply(items, c)
    items.sort(key=lambda t: ORDER[t.type])
    d = dict(title=cfg['Title'], author='', category=cfg['Category'], version=version, description=cfg['Description'] + ' Cars: ' + ', '.join(c['Id'] for c in cars), link='')
    n = write(out, items, {k: v.encode() for k, v in d.items()}, mods[0].profile, max(m.game for m in mods))
    if len(cars) == len(cfg['Cars']) and set(texts) != seen: raise ValueError(f'texts.json has ids no car uses: {set(texts) - seen}')
    print('texts reworded', len(seen))
    print('written', out, 'resources', len(items), 'payloads', n, 'MB', round(os.path.getsize(out) / 1e6))


if __name__ == '__main__': fuse(*sys.argv[1:5])
