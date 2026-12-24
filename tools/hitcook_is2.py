# IS-2 1944. Run on the mapped collision.hkres, writing a separate hit resource.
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
CAR = Path(gj).parent.parent.name

raw = bytearray(open(src, 'rb').read())
oT = struct.unpack_from('<I', raw, 8)[0]
oB = struct.unpack_from('<I', raw, 20)[0]
Tj = lambda j: np.frombuffer(raw, '<f4', 3, oT + 16 * j).astype(float)
P = lambda *a: np.array(a, float)

# Hull sections from Native01 in game metres: y, half width, nose z, stern z.
# Keep the overhang above the tracks, not a full-width box down to the belly.
sections = [(.44,.82,3.20,-2.70),(.86,.82,3.43,-3.13),
            (1.22,.82,2.88,-3.08),(1.24,1.22,2.83,-3.07),
            (1.62,1.28,2.16,-2.77)]
split = -0.95
F,S,R,TL = [],[],[],[]
def edge(row, z):
    y,x,front,back = row
    return [P(-x,y,z),P(x,y,z)]
for a,b in zip(sections,sections[1:]):
    for faces,z,sign in ((F,2,1),(TL,3,-1)):
        faces.append((edge(a,a[z])+edge(b,b[z])[::-1],(0,0,sign)))
    for sign in (-1,1):
        def pt(row,z):
            return P(sign*row[1],row[0],z)
        for faces,z in ((S,2),(R,3)):
            faces.append(([pt(a,split),pt(a,a[z]),pt(b,b[z]),pt(b,split)],(sign,0,0)))
for row,up in ((sections[0],-1),(sections[-1],1)):
    for faces,z in ((S,2),(R,3)):
        faces.append((edge(row,split)+edge(row,row[z])[::-1],(0,up,0)))
# Front shoulders, sloping outwards from the upper glacis to the track tops.
for side in (-1,1):
    def shoulder(x,y,z):return P(side*x,y,z)
    a=shoulder(.82,1.09,3.08)
    b=shoulder(1.54,1.09,3.08)
    c=shoulder(1.54,1.24,2.83)
    d=shoulder(1.22,1.24,2.83)
    e=shoulder(.82,1.22,2.88)
    f=shoulder(1.28,1.62,2.16)
    F.extend([([a,b,c,d],(0,0,1)),([a,d,e],(0,0,1)),([d,c,f],(0,0,1))])
def split_stern(q):
    (a,b,c,d),normal=q
    m,n=(a+b)/2,(c+d)/2
    return [([a,m,n,d],normal),([m,b,c,n],normal)]
TL=[piece for q in TL for piece in split_stern(q)]
# Cast turret shell, including the mantlet root. Pivot stays on the original ring.
M=np.array([(.51,-.54),(.87,-.12),(1.13,.78),(1.09,1.52),(.82,2.17),(.37,2.49)])
def ring(scale,y):
    return [P(TUR[0]+s*x*scale,y,TUR[2]+scale*(z-TUR[2])) for s in (1,-1)
            for x,z in (M if s==1 else M[::-1])]
R0,R1,R2=ring(.95,1.58),ring(1.,2.08),ring(.81,2.52)

TU = []
for a, b in ((R0, R1), (R1, R2)):
    for i in range(12):
        j = (i + 1) % 12
        q = [a[i], a[j], b[j], b[i]]
        c = sum(q) / 4
        o = c - P(TUR[0], c[1], TUR[2])
        TU.append((q, tuple(o)))
TU.append((R2, (0, 1, 0)))

# Cupola (centered around turret rear roof)
CU = []
cx_c, cz_c, rc = 0.51, 0.54, 0.42
ang8 = np.linspace(0, 2 * np.pi, 8, endpoint=False) + np.pi / 8
cb_ = [P(cx_c + rc * np.cos(a), 2.51, cz_c + rc * np.sin(a)) for a in ang8]
ct_ = [P(cx_c + rc * np.cos(a), 2.74, cz_c + rc * np.sin(a)) for a in ang8]
for i in range(8):
    j = (i + 1) % 8
    q = [cb_[i], cb_[j], ct_[j], ct_[i]]
    o = sum(q) / 4 - P(cx_c, 2.40, cz_c)
    o[1] = 0
    CU.append((q, tuple(o)))
CU.append((ct_, (0, 1, 0)))

# Tracks from Native01.glb
glbd = load(glb)
TRACK_MESH = []
def cb(n, t, p):
    nm = n.get('name', '').split('#')[-1]
    if 'mesh' in n and nm in ('track_l', 'track_r'):
        for pr in glbd[2]['meshes'][n['mesh']]['primitives']:
            TRACK_MESH.append((nm, acc(*glbd, pr['attributes']['POSITION']).astype(float) @ t[:3,:3].T + t[:3,3] + OFF))
walk(glbd[2], cb)

def track(name):
    x = np.vstack([v for k, v in TRACK_MESH if k == name])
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
assert set(rep) >= set(GEOM)
assert len(raw) == Path(src).stat().st_size
Path(dst).write_bytes(raw)
print('sha', hashlib.sha256(raw).hexdigest().upper(), 'size', len(raw))
