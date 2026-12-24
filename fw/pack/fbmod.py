"""Read and write Frosty .fbmod files without touching the payload bytes."""
import struct
MAGIC = 0x01005954534F5246
TYPES = {0: 'Embedded', 1: 'Ebx', 2: 'Res', 3: 'Chunk', 4: 'Bundle'}


class Reader:
    def __init__(self, data): self.d, self.p = data, 0
    def take(self, n):
        b = self.d[self.p:self.p + n]
        if len(b) != n: raise ValueError('unexpected end')
        self.p += n
        return b
    def u(self, f):
        return struct.unpack('<' + f, self.take(struct.calcsize('<' + f)))[0]
    def z(self):
        e = self.d.index(b'\0', self.p); b = self.d[self.p:e]; self.p = e + 1
        return b
    def s7(self):
        n = shift = 0
        while True:
            c = self.u('B'); n |= (c & 127) << shift; shift += 7
            if c < 128: return self.take(n)


class Item:
    """One resource header. `src`/`slot` say which file and data slot hold its payload (slot -1: no payload)."""
    FIELDS = ('type', 'name', 'sha1', 'size', 'flags', 'handler', 'user', 'bundles', 'tail')
    def key(self): return TYPES[self.type], self.name.decode('latin1').lower()
    def meta(self): return self.sha1, self.size, self.flags, self.handler, self.user, self.tail
    def copy(self):
        c = Item(); c.__dict__.update(self.__dict__); c.bundles = list(self.bundles)
        return c


def read_item(r):
    t = Item(); t.type = r.u('B'); t.slot = r.u('i'); t.name = r.z()
    t.sha1 = t.user = b''; t.size = t.flags = t.handler = 0
    if t.slot != -1:
        t.sha1 = r.take(20); t.size = r.u('q'); t.flags = r.u('B'); t.handler = r.u('i'); t.user = r.z()
    t.bundles = [r.u('i') for _ in range(r.u('i'))]
    at = r.p
    if t.type == 2: r.take(12); r.take(r.u('i'))
    elif t.type == 3: r.take(24)
    elif t.type == 4: r.z(); r.take(4)
    elif t.type not in (0, 1): raise ValueError(f'resource type {t.type} at {at}')
    t.tail = r.d[at:r.p]
    return t


def pack_item(t, slot):
    out = [struct.pack('<Bi', t.type, slot), t.name, b'\0']
    if slot != -1: out += [t.sha1, struct.pack('<qBi', t.size, t.flags, t.handler), t.user, b'\0']
    out += [struct.pack(f'<i{len(t.bundles)}i', len(t.bundles), *t.bundles), t.tail]
    return b''.join(out)


class Mod:
    DETAILS = ('title', 'author', 'category', 'version', 'description', 'link')
    def __init__(self, path):
        self.path = path; self.f = open(path, 'rb')
        magic, self.ver, off, count = struct.unpack('<QIqi', self.f.read(24))
        if magic != MAGIC or self.ver != 5: raise ValueError(f'{path}: not a v5 frosty mod')
        self.f.seek(0); r = Reader(self.f.read(off)); r.p = 24
        self.profile = r.s7(); self.game = r.u('I')
        self.details = {k: r.z() for k in self.DETAILS}
        self.items = [read_item(r) for _ in range(r.u('i'))]
        if r.p != off: raise ValueError(f'{path}: {off - r.p} header bytes left')
        self.table = [struct.unpack('<qq', self.f.read(16)) for _ in range(count)]
        self.base = off + 16 * count
        for t in self.items: t.src = self
    def data(self, slot):
        off, n = self.table[slot]; self.f.seek(self.base + off); b = self.f.read(n)
        if len(b) != n: raise ValueError(f'{self.path}: slot {slot} truncated')
        return b
    def payload(self, t): return b'' if t.slot == -1 else t.src.data(t.slot)


def write(path, items, details, profile, game):
    """Equal payloads are stored once, as Frosty does. Returns the number of data slots."""
    slots, order, heads = {}, [], []
    for t in items:
        n = -1
        if t.slot != -1:
            k = getattr(t, 'blob', None) or (t.src.path, t.slot)
            if k not in slots: slots[k] = len(order); order.append(t)
            n = slots[k]
        heads.append(pack_item(t, n))
    head = b''.join([bytes([len(profile)]), profile, struct.pack('<I', game)] + [details[k] + b'\0' for k in Mod.DETAILS]
                    + [struct.pack('<i', len(items))] + heads)
    off = 24 + len(head)
    with open(path, 'wb') as f:
        f.write(struct.pack('<QIqi', MAGIC, 5, off, len(order))); f.write(head)
        f.write(b'\0' * (16 * len(order))); table, pos = [], 0
        for t in order:
            b = getattr(t, 'blob', None) or t.src.data(t.slot)
            f.write(b); table.append((pos, len(b))); pos += len(b)
        f.seek(off)
        for e in table: f.write(struct.pack('<qq', *e))
    return len(order)


def digest(path):
    import hashlib
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for b in iter(lambda: f.read(1 << 22), b''): h.update(b)
    return h.hexdigest()


if __name__ == '__main__':
    import sys, os, collections
    for p in sys.argv[1:]:
        m = Mod(p); out = p + '.roundtrip'
        n = write(out, m.items, m.details, m.profile, m.game)
        same = digest(p) == digest(out); os.remove(out)
        print(os.path.basename(p), 'roundtrip identical' if same else 'DIFFERENT', 'slots', n, m.count if hasattr(m, 'count') else len(m.table),
              dict(collections.Counter(TYPES[t.type] for t in m.items)), 'handlers', {t.handler for t in m.items if t.handler}, 'flags', sorted({t.flags for t in m.items}))
        l = [t for t in m.items if t.handler][0]; print('  loc', l.name, l.size, m.payload(l)[:64])
