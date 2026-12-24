"""Vehicle pack: a hit block that is a thin upright plate following a line seen from above (turret cage of the Panzer IV F1).
The car's own file closed a hollow five sided block with flat caps, and the caps lay over the turret roof. A plate has no caps.
line = five places [x, z, bottom, top] in metres in the vehicle; ten corners and nine faces, as many as the old block, so the file keeps its layout."""
import struct, numpy as np
import hkshape

FACES = [[i, i + 1, i + 6, i + 5] for i in range(4)]                       # one side
BACK = [f[::-1] for f in FACES[:3]]                                        # other side, the fourth one as two triangles
TRI = [[8, 9, 4, 4], [8, 4, 3, 3]]


def corners(line):
    L = np.array(line, float)
    if L.shape != (5, 4): raise ValueError('a plate needs five places')
    return np.r_[np.c_[L[:, 0], L[:, 2], L[:, 1]], np.c_[L[:, 0], L[:, 3], L[:, 1]]]


def spots(r, part):
    """(platform copy start, shape, section, corner count, face count) for every platform copy"""
    st = hkshape.packs(r)
    for n, A in hkshape.read(r).items():
        k, ss = A['mesh'][part]; base = st[n] + 608; s = ss[0]
        if len(A['mesh']) != 61 or len(ss) != 1 or r[base + s + 60] != 10 or r[base + s + 64] != 9: raise ValueError(f'part {part}: layout of the hit block')
        a = base + s + (80 + 17 * 4 + 15) // 16 * 16; yield base + k + 32, base + s, a, a + (4 * 9 + 15) // 16 * 16


def write(r, part, line):
    r = bytearray(r); V = corners(line)
    if struct.unpack_from('<2I', r, 0) != (61, 61): raise ValueError('layout of the physics resource')
    T = np.frombuffer(r, '<f4', 3, struct.unpack_from('<I', r, 8)[0] + 16 * part).astype(float); oB = struct.unpack_from('<I', r, 20)[0] + 32 * part
    box = np.array([V.min(0) - .01, V.max(0) + .01]) - T
    put = lambda o, v: struct.pack_into('<3f', r, o, *v)
    for i in (0, 1): put(oB + 16 * i, box[i])
    for k, s, fp, vp in spots(r, part):
        for o in (k, s):
            for i in (0, 1): put(o + 16 * i, box[i])
        org = np.array(box[0], '<f4').astype(float); sc = np.array((box[1] - box[0]) / [2047, 2047, 1023], '<f4').astype(float); put(s + 32, org); put(s + 44, sc)
        f = np.frombuffer(r, 'u1', 36, fp).reshape(9, 4); t = f[:, 2] == f[:, 3]
        if t.sum() != 2: raise ValueError(f'part {part}: triangles')
        f[~t] = FACES + BACK; f[t] = TRI
        g = np.rint((V - org - T) / sc).astype(int)
        if (g < 0).any() or (g > [2047, 2047, 1023]).any(): raise ValueError('corner out of range')
        np.frombuffer(r, '<u4', 10, vp)[:] = g[:, 0] | g[:, 1] << 11 | g[:, 2] << 22
    return bytes(r)


def check(a, b, lines):
    """finished file against the car's own one: only the plates may differ, and their stored corners must be the wanted ones. Returns problems and the finished file with the old plates put back."""
    bad = []; y = bytearray(b)
    if len(a) != len(b): return ['size'], bytes(y)
    for part, line in lines.items():
        part = int(part); V = corners(line); T = np.frombuffer(b, '<f4', 3, struct.unpack_from('<I', b, 8)[0] + 16 * part).astype(float); oB = struct.unpack_from('<I', b, 20)[0] + 32 * part
        if [z for z in spots(a, part)] != [z for z in spots(b, part)]: bad.append(f'part {part}: moved in the file')
        hide = [(oB, 12), (oB + 16, 12)]
        for k, s, fp, vp in spots(b, part):
            hide += [(k, 12), (k + 16, 12), (s, 12), (s + 16, 12), (s + 32, 24), (fp, 36), (vp, 40)]
            org, sc = (np.frombuffer(b, '<f4', 3, s + o).astype(float) for o in (32, 44)); u = np.frombuffer(b, '<u4', 10, vp)
            W = np.c_[u & 2047, u >> 11 & 2047, u >> 22] * sc + org + T
            if np.abs(W - V).max() > 3e-3: bad.append(f'part {part}: corners off by {np.abs(W - V).max():.4f}')
            F = np.frombuffer(b, 'u1', 36, fp).reshape(9, 4).tolist(); tri = [t for f in F for t in ([f[:3]] + ([[f[0], f[2], f[3]]] if f[2] != f[3] else []))]
            n = [np.cross(W[t[1]] - W[t[0]], W[t[2]] - W[t[0]]) / 2 for t in tri]; area = sum(np.linalg.norm(q) for q in n)
            want = 2 * sum(np.hypot(*(V[i + 1, [0, 2]] - V[i, [0, 2]])) * (V[i + 5, 1] - V[i, 1] + V[i + 6, 1] - V[i + 1, 1]) / 2 for i in range(4))
            if abs(area - want) > .02 or max(abs(q[1]) for q in n) > 5e-3 or np.abs(sum(n)).max() > .02: bad.append(f'part {part}: faces {area:.3f} instead of {want:.3f}')
            for o in (oB, k, s):
                q = np.frombuffer(b, '<f4', 8, o).reshape(2, 4)[:, :3] + T
                if (q[0] > W.min(0)).any() or (q[1] < W.max(0)).any(): bad.append(f'part {part}: bounds')
        for o, n in hide: y[o:o + n] = a[o:o + n]
    return bad, bytes(y)
