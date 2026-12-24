"""Vehicle pack: reduced far levels (1-5) of the car and wreck models. Made by lod/redw.py, one folder per model under lod/.
fuse.py calls apply(); the nearest level (0) is never touched. If a car file brings another model than the one that was reduced, this stops: run the reduction again."""
import os, json, struct, hashlib
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'lod')


def raw(b):
    return b''.join(struct.pack('>IHH', len(b[i:i + 0x8000]), 0x70, len(b[i:i + 0x8000])) + b[i:i + 0x8000] for i in range(0, len(b), 0x8000))


def models():
    for d in sorted(os.listdir(HERE)):
        p = os.path.join(HERE, d, 'lod.json')
        if os.path.exists(p): yield os.path.join(HERE, d), json.load(open(p))


def apply(items):
    at = {t.key(): t for t in items if t.slot != -1}; n = 0; saved = 0
    for d, j in models():
        r = at.get(('Res', j['res']))
        if r is None: continue  # car not in this pack
        blob = lambda t: getattr(t, 'blob', None) or t.src.payload(t)
        if hashlib.sha1(blob(r)).hexdigest() != j['resSha1']: raise ValueError(f"{j['res']}: model changed, reduce it again")
        for g, h in j['source'].items():
            if hashlib.sha1(blob(at['Chunk', g])).hexdigest() != h: raise ValueError(f"{j['res']}: model data {g} changed, reduce it again")
        b = open(os.path.join(d, 'm.res'), 'rb').read()
        if len(b) != r.size: raise ValueError('size of the mesh resource')
        r.blob = raw(b); r.sha1 = hashlib.sha1(r.blob).digest()
        for l, g in j['levels'].items():
            c = at['Chunk', g]; b = open(os.path.join(d, f'l{l}.bin'), 'rb').read(); q = list(struct.unpack('<4I2i', c.tail)); old = q[3]
            if q[0] or q[1] or q[2] or old != j['old'][l]: raise ValueError(f'{g}: chunk header {q}')
            q[3] = len(b); c.tail = struct.pack('<4I2i', *q); c.blob = raw(b); c.sha1 = hashlib.sha1(c.blob).digest(); saved += old - len(b)
            if c.size: raise ValueError(f'{g}: chunk size field {c.size}')
        n += 1
    print('reduced models', n, 'saved MB %.1f' % (saved / 1048576))
