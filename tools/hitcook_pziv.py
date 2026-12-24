# PzIV hit meshes built from measured PzIV armor planes & GLB track/turret geometry
# Usage: python tools/hitcook_pziv.py <in.hkres> <out.hkres> <Native01.glb> <geom.json>
import sys, struct, hashlib, pickle, json
from pathlib import Path
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import hkscale as h
from glbinfo import load, acc, walk

src, dst, glb, gj = sys.argv[1:5]
G = json.load(open(gj))
OFF = np.array(G['off'], float)
TUR = np.array(G['turret'], float)
CAR = Path(gj).parent.parent.name  # IVF1 or IVJ

raw = bytearray(open(src, 'rb').read())
oT = struct.unpack_from('<I', raw, 8)[0]
oB = struct.unpack_from('<I', raw, 20)[0]
Tj = lambda j: np.frombuffer(raw, '<f4', 3, oT + 16 * j).astype(float)
P = lambda *a: np.array(a, float)

# Measured PzIV bare-steel hull armor planes (game coords, shared by IVF1 & IVJ; excludes skirts/cages)
BY, SF, DK = 0.40, 1.22, 1.59
XL, XF, XS, XSR = 0.94, 1.01, 1.21, 1.17
ZR, Z_SH, Z_DR = -0.80, 1.25, 1.34

def _interp(y, pts):
    for (y0, z0), (y1, z1) in zip(pts[:-1], pts[1:]):
        if y <= y1 + 1e-9:
            return z0 + (z1 - z0) * (y - y0) / (y1 - y0)
    return pts[-1][1]

def zf(y):
    return _interp(y, [(0.40, 2.63), (0.56, 3.05), (0.76, 3.08), (1.02, 2.91), (1.22, 2.17), (1.54, 2.16), (1.59, 1.90)])

def zr(y):
    return _interp(y, [(0.40, -2.08), (0.78, -2.16), (1.04, -2.31), (1.25, -2.29), (1.29, -2.01), (1.54, -2.00), (1.59, -1.72)])

F = [
    ([P(-XL, 0.40, zf(0.40)), P(XL, 0.40, zf(0.40)), P(XL, 0.56, zf(0.56)), P(-XL, 0.56, zf(0.56))], (0, -0.92, 0.38)),
    ([P(-XL, 0.56, zf(0.56)), P(XL, 0.56, zf(0.56)), P(XL, 0.76, zf(0.76)), P(-XL, 0.76, zf(0.76))], (0, -0.15, 0.99)),
    ([P(-XL, 0.76, zf(0.76)), P(XL, 0.76, zf(0.76)), P(XL, 1.02, zf(1.02)), P(-XL, 1.02, zf(1.02))], (0, 0.55, 0.83)),
    ([P(-XL, 1.02, zf(1.02)), P(XL, 1.02, zf(1.02)), P(XF, 1.22, zf(1.22)), P(-XF, 1.22, zf(1.22))], (0, 0.97, 0.26)),
    ([P(-XF, 1.22, zf(1.22)), P(XF, 1.22, zf(1.22)), P(XF, 1.54, zf(1.54)), P(-XF, 1.54, zf(1.54))], (0, 0.03, 1.00)),
    ([P(-XF, 1.54, zf(1.54)), P(XF, 1.54, zf(1.54)), P(XF, DK, zf(DK)), P(-XF, DK, zf(DK))], (0, 0.98, 0.19)),
    ([P(-XF, DK, Z_DR), P(XF, DK, Z_DR), P(XF, DK, zf(DK)), P(-XF, DK, zf(DK))], (0, 1, 0)),
    ([P(-XS, DK, Z_SH), P(XS, DK, Z_SH), P(XF, DK, Z_DR), P(-XF, DK, Z_DR)], (0, 1, 0)),
]
for s in (1, -1):
    F += [
        ([P(s*XS, SF, Z_SH), P(s*XF, SF, Z_DR), P(s*XF, DK, Z_DR), P(s*XS, DK, Z_SH)], (s*0.41, 0, 0.91)),
        ([P(s*XL, SF, Z_SH), P(s*XS, SF, Z_SH), P(s*XF, SF, Z_DR), P(s*XL, SF, Z_DR)], (0, -1, 0)),
    ]

S = []
for s in (1, -1):
    S += [
        ([P(s*XL, BY, ZR), P(s*XL, BY, zf(BY)-0.002), P(s*XL, 0.76, zf(0.76)-0.002),
          P(s*XL, 1.02, zf(1.02)-0.002), P(s*XL, SF, zf(SF)-0.002), P(s*XL, SF, ZR)], (s, 0, 0)),
        ([P(s*XL, SF, ZR), P(s*XL, SF, Z_SH), P(s*XS, SF, Z_SH), P(s*XS, SF, ZR)], (0, -1, 0)),
        ([P(s*XL, SF, Z_DR), P(s*XL, SF, zf(SF)-0.002), P(s*XF, SF, zf(SF)-0.002), P(s*XF, SF, Z_DR)], (0, -1, 0)),
        ([P(s*XS, SF, ZR), P(s*XS, SF, Z_SH), P(s*XS, DK, Z_SH), P(s*XS, DK, ZR)], (s, 0, 0)),
        ([P(s*XF, SF, Z_DR), P(s*XF, SF, zf(SF)-0.002), P(s*XF, DK, zf(DK)-0.002), P(s*XF, DK, Z_DR)], (s, 0, 0)),
    ]
S += [
    ([P(-XS, DK, ZR), P(XS, DK, ZR), P(XS, DK, Z_SH), P(-XS, DK, Z_SH)], (0, 1, 0)),
    ([P(-XL, BY, ZR), P(XL, BY, ZR), P(XL, BY, zf(BY)), P(-XL, BY, zf(BY))], (0, -1, 0)),
]

R = []
for s in (1, -1):
    R += [
        ([P(s*XL, BY, ZR), P(s*XL, BY, zr(BY)+0.002), P(s*XL, 0.78, zr(0.78)+0.002), P(s*XL, 1.04, zr(1.04)+0.002),
          P(s*XL, 1.25, zr(1.25)+0.002), P(s*XL, 1.25, ZR)], (s, 0, 0)),
        ([P(s*XL, 1.25, ZR), P(s*XL, 1.25, -2.01), P(s*XSR, 1.25, -2.01), P(s*XS, SF, ZR)], (0, -1, 0)),
        ([P(s*XS, SF, ZR), P(s*XSR, 1.25, -2.01), P(s*XSR, 1.54, zr(1.54)+0.002), P(s*XSR, DK, zr(DK)+0.002), P(s*XS, DK, ZR)], (s, 0, 0)),
    ]
R += [
    ([P(-XS, DK, ZR), P(XS, DK, ZR), P(XSR, DK, zr(DK)), P(-XSR, DK, zr(DK))], (0, 1, 0)),
    ([P(-XL, BY, ZR), P(XL, BY, ZR), P(XL, BY, zr(BY)), P(-XL, BY, zr(BY))], (0, -1, 0)),
]

TL = [
    ([P(-XL, 0.40, zr(0.40)), P(XL, 0.40, zr(0.40)), P(XL, 0.78, zr(0.78)), P(-XL, 0.78, zr(0.78))], (0, -0.21, -0.98)),
    ([P(-XL, 0.78, zr(0.78)), P(XL, 0.78, zr(0.78)), P(XL, 1.04, zr(1.04)), P(-XL, 1.04, zr(1.04))], (0, -0.52, -0.85)),
    ([P(-XL, 1.04, zr(1.04)), P(XL, 1.04, zr(1.04)), P(XL, 1.25, zr(1.25)), P(-XL, 1.25, zr(1.25))], (0, 0.10, -0.99)),
    ([P(-XL, 1.25, zr(1.25)), P(XL, 1.25, zr(1.25)), P(XSR, 1.29, zr(1.29)), P(-XSR, 1.29, zr(1.29))], (0, 0.99, -0.14)),
    ([P(-XSR, 1.29, zr(1.29)), P(XSR, 1.29, zr(1.29)), P(XSR, 1.54, zr(1.54)), P(-XSR, 1.54, zr(1.54))], (0, 0.04, -1.00)),
    ([P(-XSR, 1.54, zr(1.54)), P(XSR, 1.54, zr(1.54)), P(XSR, DK, zr(DK)), P(-XSR, DK, zr(DK))], (0, 0.98, -0.21)),
]

# Turret: three homothetic rings centered on (TUR[0], TUR[2] + CZ_OFF) -> planar side quads
CZ_OFF = -0.20
M = np.array([(.58, -0.92), (0.85, -0.72), (0.99, -0.05), (0.95, 0.48), (0.80, 0.92), (0.48, 1.03)])
ring = lambda k, y: [P(TUR[0] + x*k, y, TUR[2] + CZ_OFF + k*(z - CZ_OFF)) for x, z in M] + \
                    [P(TUR[0] - x*k, y, TUR[2] + CZ_OFF + k*(z - CZ_OFF)) for x, z in M[::-1]]
R0, R1, R2 = ring(1.0, 1.60), ring(0.93, 1.97), ring(0.79, 2.25)

TU = []
for a, b in ((R0, R1), (R1, R2)):
    for i in range(12):
        j = (i + 1) % 12
        q = [a[i], a[j], b[j], b[i]]
        c = sum(q) / 4
        o = c - P(TUR[0], c[1], TUR[2] + CZ_OFF)
        TU.append((q, tuple(o)))
TU.append((R2, (0, 1, 0)))

# Cupola (centered around turret rear roof)
CU = []
cx_c, cz_c, rc = TUR[0] + 0.001, TUR[2] - 0.515, 0.385
ang8 = np.linspace(0, 2 * np.pi, 8, endpoint=False) + np.pi / 8
cb_ = [P(cx_c + rc * np.cos(a), 2.24, cz_c + rc * np.sin(a)) for a in ang8]
ct_ = [P(cx_c + rc * np.cos(a), 2.55, cz_c + rc * np.sin(a)) for a in ang8]
for i in range(8):
    j = (i + 1) % 8
    q = [cb_[i], cb_[j], ct_[j], ct_[i]]
    o = sum(q) / 4 - P(cx_c, 2.40, cz_c)
    o[1] = 0
    CU.append((q, tuple(o)))
CU.append((ct_, (0, 1, 0)))

# Tracks from Native01.glb
glbd = load(glb)
TUR_MESH = []
def cb(n, t, p):
    nm = n.get('name', '').split('#')[-1]
    if 'mesh' in n and nm in ('track_l', 'track_r'):
        for pr in glbd[2]['meshes'][n['mesh']]['primitives']:
            TUR_MESH.append((nm, acc(*glbd, pr['attributes']['POSITION']).astype(float) @ t[:3,:3].T + t[:3,3] + OFF))
walk(glbd[2], cb)

def track(name):
    x = np.vstack([v for k, v in TUR_MESH if k == name])
    x0, x1 = x[:, 0].min(), x[:, 0].max()
    yz = x[:, [2, 1]]
    # True 2D convex hull of track silhouette simplified to <=13 outline vertices (from hitcook57)
    def cr(a, b, c):
        return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    P2 = sorted(set(map(tuple, np.round(yz, 5))))
    lo, up = [], []
    for p in P2:
        while len(lo) >= 2 and cr(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(P2):
        while len(up) >= 2 and cr(up[-2], up[-1], p) <= 0:
            up.pop()
        up.append(p)
    hull = np.array(lo[:-1] + up[:-1], float)
    while len(hull) > 13:
        nn = len(hull)
        bi = None
        for i in range(nn):
            a, b_, c = hull[(i - 1) % nn], hull[i], hull[(i + 1) % nn]
            d = abs((b_[0] - a[0]) * (c[1] - a[1]) - (b_[1] - a[1]) * (c[0] - a[0])) / (np.linalg.norm(c - a) + 1e-12)
            if bi is None or d < bi[0]:
                bi = (d, i)
        hull = np.delete(hull, bi[1], axis=0)
    pts = [np.array(p) for p in hull]
    out = [([P(x1, y, z) for z, y in pts][::-1], (1, 0, 0)), ([P(x0, y, z) for z, y in pts], (-1, 0, 0))]
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        (z0, y0), (z1, y1) = pts[i], pts[j]
        out.append(([P(x0, y0, z0), P(x0, y1, z1), P(x1, y1, z1), P(x1, y0, z0)], (0, z1 - z0, -(y1 - y0))))
    print(name, 'profile', len(pts), 'x %.2f..%.2f' % (x0, x1), 'z %.2f..%.2f y %.2f..%.2f' % (yz[:, 0].min(), yz[:, 0].max(), yz[:, 1].min(), yz[:, 1].max()))
    return out

TRL, TRR = track('track_l'), track('track_r')
GEOM = {37: F, 38: S, 30: S, 39: R, 40: R, 55: TL, 56: TL, 29: TU, 31: CU, 32: CU,
        57: TRL if Tj(57)[0] > 0 else TRR, 58: TRR if Tj(57)[0] > 0 else TRL}
TINY = [6, 7, 11, 12, 27, 28, 8, 41, 42, 44]

def quads(polys):
    V, Q = [], []
    def vi(x):
        x = tuple(np.round(x, 5))
        if x not in V: V.append(x)
        return V.index(x)
    for p, o in polys:
        p = [np.asarray(x, float) for x in p]
        nn = np.cross(p[1] - p[0], p[2] - p[0])
        if np.linalg.norm(nn) < 1e-9: nn = np.cross(p[2] - p[0], p[3] - p[0])
        if nn @ np.array(o, float) < 0: p = p[::-1]
        k = 1
        while k + 2 < len(p):
            Q.append([vi(p[0]), vi(p[k]), vi(p[k + 1]), vi(p[k + 2])])
            k += 2
        if k + 1 == len(p) - 1:
            a, b, c = p[0], p[k], p[k + 1]
            Q.append([vi(a), vi(b), vi((b + c) / 2), vi(c)])
    return np.array(V), Q

fl = h.fl
rep = {}
for n, Aa in h.read(raw).items():
    b = Aa['b']
    for j, (k, ss) in enumerate(Aa['mesh']):
        if j not in GEOM and j not in TINY: continue
        s = ss[0]; nv, nf = b[s + 60], b[s + 64]; org = fl(b, s + 32, 3); sc = fl(b, s + 44, 3); T = Tj(j)
        if j in TINY:
            rel = P(0, 1.0, 0.2) - T; arr = np.array([rel - .03, rel + .03])
        else:
            V, Q = quads(GEOM[j]); arr = np.array([V.min(0) - .01, V.max(0) + .01]) - T
        for p in (k + 32, s): fl(b, p, 8).reshape(2, 4)[:, :3][:] = arr
        np.frombuffer(raw, '<f4', 8, oB + 32 * j).reshape(2, 4)[:, :3][:] = arr
        org[:] = arr[0]; sc[:] = (arr[1] - arr[0]) / [2047, 2047, 1023]
        if j in TINY: rep[j] = 'tiny'; continue
        fp = s + ((80 + (2 * nf - 1) * 4 + 15) // 16 * 16)
        pr = np.frombuffer(b, 'u1', 4 * nf, fp).reshape(-1, 4)
        ts = pr[:, 2] == pr[:, 3]; t = int(ts.sum())
        assert len(V) <= nv, (j, len(V), nv)
        assert t % 2 == 0 and len(Q) > t // 2 and len(Q) - t // 2 <= nf - t, (j, len(Q), t, nf)
        tr = []
        [tr.extend([[a, b_, c, c], [a, c, d, d]]) for a, b_, c, d in Q[:t // 2]]
        body = Q[t // 2:]; m = len(body)
        while len(body) < nf - t: body.append(body[len(body) % m])
        pr[~ts] = body
        if t: pr[ts] = tr
        d = s + (((80 + (2 * nf - 1) * 4 + 15) // 16 * 16 + 4 * nf + 15) // 16) * 16
        u = np.frombuffer(b, '<u4', nv, d)
        VV = np.vstack([V, np.repeat(V[:1], nv - len(V), 0)])
        g = np.rint((VV - org - T) / sc).astype('i8')
        assert (g >= 0).all() and (g <= [2047, 2047, 1023]).all(), j
        u[:] = g[:, 0] | (g[:, 1] << 11) | (g[:, 2] << 22)
        nodes = np.frombuffer(b, 'u1', (2 * nf - 1) * 4, s + 80).reshape(-1, 4)
        assert sorted(int(a) // 2 for a in nodes[:, 3] if a % 2 == 0) == list(range(nf))
        nodes[:, :3] = 0
        W = np.c_[u & 2047, (u >> 11) & 2047, u >> 22] * sc + org + T
        assert abs(W - VV).max() < 5e-3, (j, abs(W - VV).max())
        for f in pr.tolist():
            for tt in ([f[0], f[1], f[2]],) + (([f[0], f[2], f[3]],) if f[2] != f[3] else ()):
                assert np.linalg.norm(np.cross(W[tt[1]] - W[tt[0]], W[tt[2]] - W[tt[0]])) / 2 > 1e-4, (j, f)
        rep[j] = '%d/%d verts, %d/%d prims (%d tri)' % (len(V), nv, len(Q), nf, t)

for j in sorted(rep): print(' part', j, rep[j])
open(dst, 'wb').write(raw)
print('sha', hashlib.sha256(raw).hexdigest().upper(), 'size', len(raw))
