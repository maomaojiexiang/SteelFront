"""Vehicle pack: gives the hull machine gun its own part number. The Renault hull, with the solid outer shape of the whole vehicle, is part 43;
the gun used 43 as well, so two owners switched the same solid shape. Merge.ps1 changes the vehicle, this changes the model (all six levels)."""
import struct, uuid, hashlib, numpy as np
from lodcheck import unpack
from lod import raw
OLD = 43


def apply(items, car):
    new = car['HullMgPart']; res = car['Mesh']; at = {t.key(): t for t in items if t.slot != -1}; t = at['Res', res]
    blob = lambda x: getattr(x, 'blob', None) or x.src.payload(x)
    r = bytearray(unpack(blob(t))); u = lambda o: struct.unpack_from('<I', r, o)[0]; say = []
    if len(r) != t.size: raise ValueError('size of the mesh resource')
    for l in range(6):
        q = u(32 + 8 * l); n = u(q + 164); box, mat = u(q + 168), u(q + 176)
        if n != 61: raise ValueError(f'{res}: {n} parts')
        r[box + 32 * new:box + 32 * new + 32] = r[box + 32 * OLD:box + 32 * OLD + 32]; r[mat + 64 * new:mat + 64 * new + 64] = r[mat + 64 * OLD:mat + 64 * OLD + 64]
        c = at['Chunk', str(uuid.UUID(bytes_le=bytes(r[q + 100:q + 116])))]; d = np.frombuffer(unpack(blob(c)), 'u1').copy(); vb = u(q + 92); hit = np.zeros(vb, bool)
        for j in range(u(q + 8)):
            y = u(q + 12) + 304 * j; k, st, vo, vc = struct.unpack_from('<4I', r, y + 32); sd = r[y + 48]
            if not k: continue
            if sd not in (12, 36): raise ValueError(f'{res}: vertex size {sd}')
            at8 = vo + 8 + sd * np.arange(vc); b = d[at8]
            if d[np.concatenate([at8 + i for i in (1, 2, 3)])].any(): raise ValueError('more than one part per corner')
            if (b == new).any() and not hit[at8[b == new]].all(): raise ValueError(f'{res}: part {new} is in use')
            hit[at8[b == OLD]] = True; d[at8[b == OLD]] = new
        if not hit.any(): raise ValueError(f'{res}: no gun on level {l}')
        c.blob = raw(d.tobytes()); c.sha1 = hashlib.sha1(c.blob).digest(); say.append(int(hit.sum()))
    t.blob = raw(bytes(r)); t.sha1 = hashlib.sha1(t.blob).digest(); print(f"{car['Id']}: hull gun part {OLD} -> {new}, corners per level {say}")
    if 'HullMgShape' in car:
        p = at['Res', car['HullMgShape']['Res']]; b = move_shape(unpack(blob(p)), new, car['HullMgShape']['Move'])
        for q, line in car.get('HitSheets', {}).items():
            import hitsheet
            b = hitsheet.write(b, int(q), line); print(f"{car['Id']}: hit block {q} is now a plate")
        if len(b) != p.size: raise ValueError('size of the physics resource')
        p.blob = raw(b); p.sha1 = hashlib.sha1(p.blob).digest(); print(f"{car['Id']}: hit block of part {new} moved by {car['HullMgShape']['Move']}")


def places(r, part):
    """Where the position of the hit block of a part is stored: bounds in the table, and per platform copy the bounds of the mesh and of its sections and the origin of the section corners."""
    import hkshape
    out = [(1056 + 32 * part, 3), (1056 + 32 * part + 16, 3)]; starts = hkshape.packs(r)
    for n, A in hkshape.read(r).items():
        if len(A['mesh']) != 61: raise ValueError('parts in the physics resource')
        k, sec = A['mesh'][part]; base = starts[n] + 608
        for o in [k + 32] + sec: out += [(base + o, 3), (base + o + 16, 3)]
        for o in sec: out.append((base + o + 32, 3))
    return out


def move_shape(r, part, d):
    r = bytearray(r)
    if struct.unpack_from('<2I', r, 0) != (61, 61) or r[3008 + part] != 1: raise ValueError('layout of the physics resource')
    for o, n in places(r, part):
        v = np.frombuffer(r, '<f4', n, o); v[:] = v + np.array(d, '<f4')
    return bytes(r)


def check_shape(a, b, part, d):
    """the finished file against the car's own one: only the listed numbers may differ, each by the wanted amount, and the block must lie inside the hull."""
    import hkshape
    bad = []; pl = places(bytearray(a), part); x, y = bytearray(a), bytearray(b)
    for o, n in pl:
        u, v = np.frombuffer(a, '<f4', n, o), np.frombuffer(b, '<f4', n, o)
        if np.abs(v - u - np.array(d)).max() > 1e-5: bad.append(f'number at {o}')
        x[o:o + 4 * n] = y[o:o + 4 * n] = bytes(4 * n)
    if x != y or len(a) != len(b): bad.append('something else changed')
    return bad
