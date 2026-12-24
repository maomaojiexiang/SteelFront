"""Used by verify.py: reads a reduced model back from the finished pack and compares it with the car's own file. Shares no code with lod.py."""
import struct, uuid, numpy as np


def unpack(b):
    p = 0; o = []
    while p < len(b):
        n, t, c = struct.unpack_from('>IHH', b, p); p += 8; c |= (t & 15) << 16; s = b[p:p + c]; p += c
        if t >> 8 == 0: o.append(s); continue
        if t >> 8 != 9: raise ValueError('packing %x' % t)
        d = bytearray(); i = 0
        while i < len(s):
            k = s[i]; i += 1; l = k >> 4
            if l == 15:
                while True:
                    x = s[i]; i += 1; l += x
                    if x != 255: break
            d += s[i:i + l]; i += l
            if i >= len(s): break
            f = s[i] | s[i + 1] << 8; i += 2; m = k & 15
            if m == 15:
                while True:
                    x = s[i]; i += 1; m += x
                    if x != 255: break
            for _ in range(m + 4): d.append(d[-f])
        if len(d) != n: raise ValueError('unpacked size')
        o.append(bytes(d))
    return b''.join(o)


def undo(ra, rb, new, part, old=43):
    """The gun of this car moved from part `old` to `part`. Takes that back; returns (mesh resource, chunk reader, problems, corners) - anything else that differs is left for check()."""
    a, b = unpack(ra), bytearray(unpack(rb)); u = lambda r, o: struct.unpack_from('<I', r, o)[0]; bad = []; D = {}; num = 0
    for l in range(6):
        q = u(a, 32 + 8 * l); g = str(uuid.UUID(bytes_le=a[q + 100:q + 116])); d = bytearray(unpack(new(g)[0]))
        for p, w in ((u(a, q + 168), 32), (u(a, q + 176), 64)):
            if b[p + w * part:p + w * part + w] != a[p + w * old:p + w * old + w]: bad.append(f'level {l}: place of the moved part')
            b[p + w * part:p + w * part + w] = a[p + w * part:p + w * part + w]
        s = u(b, q + 12); S = set(); k = 0
        for j in range(u(b, q + 8)):
            n, st, vo, vc = struct.unpack_from('<4I', b, s + 304 * j + 32); sd = b[s + 304 * j + 48]
            if n: S.update(range(vo + 8, vo + 8 + vc * sd, sd))
        for i in S:
            if d[i] == old: bad.append(f'level {l}: corner still on part {old}'); break
            if d[i] == part: d[i] = old; k += 1
        if not k: bad.append(f'level {l}: no corner on part {part}')
        num += k; D[g] = bytes(d)
    return bytes(b), (lambda g: (D[g], new(g)[1])), bad, num


def check(ra, rb, own, new, plain=False):
    """ra/rb: mesh resource of the car / of the pack; own, new: functions guid -> (chunk payload, chunk tail, header). Returns (problems, levels changed)."""
    a, b = unpack(ra), rb if plain else unpack(rb); u = lambda r, o: struct.unpack_from('<I', r, o)[0]; bad = []; ok = set(); done = []; last = None
    if len(a) != len(b): return ['resource size'], done
    for l in range(6):
        q = u(a, 32 + 8 * l); g = str(uuid.UUID(bytes_le=a[q + 100:q + 116])); ca, ta = own(g); cb, tb = new(g); s = u(a, q + 12)
        faces = sum(u(b, s + 304 * j + 32) for j in range(u(a, q + 8)) if b[s + 304 * j + 48] in (32, 36))
        if last is not None and faces > last: bad.append(f'level {l} has more faces than level {l - 1}')
        last = faces
        if ca == cb or (plain and unpack(ca) == cb):
            if ta != tb or a[q:q + 192] != b[q:q + 192]: bad.append(f'level {l}: header changed, data not')
            continue
        done.append(l)
        if l == 0: bad.append('level 0 changed'); continue
        d = cb if plain else unpack(cb); ib, vb = u(b, q + 88), u(b, q + 92); f = u(b, q + 84)
        if f not in (0x21, 0x2e): bad.append('index type'); continue
        w = 4 if f == 0x2e else 2; ok |= set(range(q + 84, q + 96)); x, y = struct.unpack('<4I2i', ta), struct.unpack('<4I2i', tb)
        if len(d) != ib + vb or y[3] != len(d) or x[:3] + x[4:] != y[:3] + y[4:]: bad.append(f'level {l}: sizes')
        if len(d) >= x[3]: bad.append(f'level {l}: not smaller')
        M = {}
        for j in range(u(a, q + 8)):
            e = s + 304 * j; ok |= set(range(e + 32, e + 48)); n, st, vo, vc = struct.unpack_from('<4I', b, e + 32); sd = b[e + 48]
            if (n > 0) != (u(a, e + 32) > 0): bad.append(f'level {l} section {j} appeared or vanished')
            if not n: continue
            if vo + vc * sd > vb or (st + 3 * n) * w > ib: bad.append(f'level {l} section {j} out of the data'); continue
            F = np.frombuffer(d, '<u%d' % w, 3 * n, vb + st * w).reshape(-1, 3); V = np.frombuffer(d, 'u1', vc * sd, vo).reshape(vc, sd)
            if F.max() >= vc: bad.append(f'level {l} section {j}: index too large'); continue
            K = V[:, :6] if sd in (8, 32) else np.c_[V[:, :6], V[:, 8:9]]
            M['shadow' if sd in (8, 12) else 'seen'] = {t.tobytes() for t in K[F].reshape(n, -1)}
            if sd in (12, 36) and not set(np.unique(V[:, 8])) <= parts(a, unpack(ca), q, e, sd): bad.append(f'level {l} section {j}: part the old level does not use')
        if set(M) != {'seen', 'shadow'}: bad.append(f'level {l}: sections {list(M)}')
        elif M['shadow'] - M['seen'] or len(M['seen']) - len(M['shadow']) > 50: bad.append(f'level {l}: shadow and visible faces differ')
    df = [i for i in range(len(a)) if a[i] != b[i] and i not in ok]
    if df: bad.append(f'{len(df)} other bytes of the resource changed')
    return bad, done


def parts(r, d, q, e, sd):
    n, st, vo, vc = struct.unpack_from('<4I', r, e + 32); return set(np.unique(np.frombuffer(d, 'u1', vc * sd, vo).reshape(vc, sd)[:, 8]))
