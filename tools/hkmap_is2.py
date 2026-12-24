# IS-2 1944 collision & wreck collision mapped from Tiger collision.hkres & wreck.hkres
import hashlib, json, struct, sys
from pathlib import Path
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import hkscale as h

ROOT = Path(__import__('os').environ['STEEL_ROOT'])
src = ROOT / 'ref' / 'tiger_ref' / 'converted-v66' / 'collision.hkres'
wsrc = ROOT / 'ref' / 'tiger_ref' / 'converted-v66' / 'wreck.hkres'
gj = ROOT / 'IS2' / 'converted' / 'geom.json'
out = ROOT / 'IS2' / 'converted'

G = json.loads(gj.read_text())
R_CAR = np.array(G['turret'])
TN_CAR = np.array(G['trunnion'])
TX = G['track_x']

RT = np.array([0.0, 1.82, 0.224])
TNT = np.array([-0.05, 2.192, 1.349])

# IS-2 turret bounds relative to turret ring (R_CAR):
# Cast turret main body: x +-1.26, y 1.68..2.88, z -0.60..+2.36 (coax_tip at z=2.61 stays >0.25 m clear)
ta = np.array([1.26 / 1.215, 1.20 / 1.041, 2.96 / 2.56])
tc = np.array([0.0, 2.28 - R_CAR[1] - ta[1] * (2.2835 - RT[1]), 0.88 - R_CAR[2] - ta[2] * (0.222 - RT[2])])
gun_len = G['muzzle_z'] - G['trunnion'][2]

# IS-2 hull: x +-1.56, y up to 1.65, z -3.15..+3.10
HULL = np.array([1.56 / 1.57, 1.66 / 2.08, 1.0])
TURRET = {29, 31, 32, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24}
RING = {29, 31, 32}
GUN = {0, 1, 2, 3}
WHEEL = {
    33: (G['parts']['33'], 0.276 / 0.54),
    34: (G['parts']['34'], 0.276 / 0.54),
    35: (G['parts']['35'], 0.416 / 0.41),
    36: (G['parts']['36'], 0.416 / 0.41),
}
Z = np.zeros(3)

def plan(j, T):
    T = np.array(T, float)
    if j in GUN:
        a = np.array([1.0, 1.0, gun_len / 4.07]) if j == 0 else np.ones(3)
        return TN_CAR + (T - TNT), a, Z
    if j in TURRET:
        w = R_CAR + ta * (T - RT) + tc
        X = R_CAR if j in RING else w
        return X, ta, w - X
    if j in WHEEL:
        p, r = WHEEL[j]
        return np.array(p), np.array([1.0, r, r]), Z
    if j in range(45, 61) and j not in (55, 56):
        n = T * HULL
        n[0] = np.sign(T[0]) * TX
        return n, np.array([0.38 / 0.73, HULL[1], 1.0]), Z
    return T, HULL, (HULL - 1.0) * T

def hull_lower(y):
    z = y.copy()
    z[:, 0] = np.clip(y[:, 0] * (1.56 / 1.799), -1.56, 1.56)
    z[:, 1] = 0.34 + (y[:, 1] - 0.581) * (1.06 - 0.34) / (1.221 - 0.581)
    z[:, 2] = -3.15 + (y[:, 2] - (-2.558)) * (3.35 - (-3.15)) / (3.233 - (-2.558))
    return z

def hull_upper(y):
    z = y.copy()
    z[:, 0] = np.clip(y[:, 0] * (1.56 / 1.593), -1.56, 1.56)
    z[:, 1] = 1.06 + (y[:, 1] - 0.605) * (1.65 - 1.06) / (2.081 - 0.605)
    z[:, 2] = -3.10 + (y[:, 2] - (-2.884)) * (3.18 - (-3.10)) / (3.279 - (-2.884))
    return z

def fit_convex(b, v, nv, p, c, fn):
    x = h.fl(b, v, 4 * nv).reshape(-1, 4)[:, :3]
    pts = fn(x.astype(float))
    x[:] = pts
    for q in h.fl(b, p, 4 * c).reshape(-1, 4):
        if not q[:3].any(): continue
        m = q[:3].astype(float) / HULL
        m /= np.linalg.norm(m)
        q[:3] = m
        q[3] = -(pts @ m).max()

def fit_turret_convex(b, v, nv, p, c, fn):
    x = h.fl(b, v, 4 * nv).reshape(-1, 4)[:, :3]
    pts = fn(x.astype(float))
    x[:] = pts
    for q in h.fl(b, p, 4 * c).reshape(-1, 4):
        if not q[:3].any(): continue
        m = q[:3].astype(float) / ta
        m /= np.linalg.norm(m)
        q[:3] = m
        q[3] = -(pts @ m).max()

def fit_box_convex(b, v, nv, p, c, fn):
    x = h.fl(b, v, 4 * nv).reshape(-1, 4)[:, :3]
    pts = fn(x.astype(float))
    x[:] = pts
    axes = [
        np.array([ 1.0, 0.0, 0.0]), np.array([-1.0, 0.0, 0.0]),
        np.array([ 0.0, 1.0, 0.0]), np.array([ 0.0,-1.0, 0.0]),
        np.array([ 0.0, 0.0, 1.0]), np.array([ 0.0, 0.0,-1.0]),
    ]
    planes = h.fl(b, p, 4 * c).reshape(-1, 4)
    for i, q in enumerate(planes):
        if not q[:3].any() and i >= 6: continue
        m = axes[i % 6]
        q[:3] = m
        q[3] = -(pts @ m).max()

def run(raw, kind):
    raw = bytearray(raw)
    nT = struct.unpack_from('<I', raw, 0)[0]
    oT, oB = struct.unpack_from('<I', raw, 8)[0], struct.unpack_from('<I', raw, 20)[0]
    P = {}
    for j in range(nT):
        t = h.fl(raw, oT + 16 * j, 3)
        P[j] = plan(j, t.astype(float)) if kind == 'car' else (t.astype(float) * HULL, HULL, Z)
        t[:] = P[j][0]
        x = np.frombuffer(raw, '<f4', 8, oB + 32 * j).reshape(2, 4)[:, :3]
        x[:] = x * P[j][1] + P[j][2]
    for n, A in h.read(raw).items():
        b = A['b']
        if kind == 'car':
            assert len(A['mesh']) == nT
            for j, (k, ss) in enumerate(A['mesh']):
                a, c = P[j][1], P[j][2]
                for p in [k + 32] + ss:
                    x = h.fl(b, p, 8).reshape(2, 4)[:, :3]; x[:] = x * a + c
                for p in ss:
                    x = h.fl(b, p + 32, 3); x[:] = x * a + c
                    x = h.fl(b, p + 44, 3); x[:] = x * a
            for v, nv, p, c in A['cv']:
                x = h.fl(b, v, 4 * nv).reshape(-1, 4)[:, :3]
                if x[:, 1].min() > 1.5:
                    fit_turret_convex(b, v, nv, p, c, lambda y: R_CAR + ta * (y - RT) + tc)
                elif x[:, 1].max() < 1.4:
                    fit_box_convex(b, v, nv, p, c, hull_lower)
                else:
                    fit_box_convex(b, v, nv, p, c, hull_upper)
        else:
            for k, ss in A['mesh']:
                for p in [k + 32] + ss:
                    x = h.fl(b, p, 8).reshape(2, 4)[:, :3]; x[:] = x * HULL
                for p in ss:
                    x = h.fl(b, p + 32, 3); x[:] = x * HULL
                    x = h.fl(b, p + 44, 3); x[:] = x * HULL
            for v, nv, p, c in A['cv']:
                fit_convex(b, v, nv, p, c, lambda y: y * HULL)
        for k in A['box']:
            x = h.fl(b, k, 8).reshape(2, 4)[:, :3]
            lo, hi = x.astype(float).copy()
            x[0] = [-1.62, -0.05 if hi[2] > 4.0 else 0.25, -3.35]
            top_y = 3.48 if kind == 'car' else float(hi[1] * HULL[1])
            x[1] = [1.62, top_y, max(float(G['muzzle_z']) + 0.03, 6.82) if hi[2] > 4.0 else 3.70]
    return bytes(raw)

c = run(src.read_bytes(), 'car')
w = run(wsrc.read_bytes(), 'wreck')
out.mkdir(parents=True, exist_ok=True)
(out / 'collision.hkres').write_bytes(c)
(out / 'wreck.hkres').write_bytes(w)
c86 = h.scale(c, [0.86] * 3)
(out / 'collision86.hkres').write_bytes(c86)

pts_check = {
    'coax_tip':   np.array([G['coax'][0], G['coax'][1], G['coax_tip_z']]),
    'muzzle':     np.array([G['trunnion'][0], G['trunnion'][1], G['muzzle_z']]),
}
for name, pt in pts_check.items():
    mins = []
    for n, A in h.read(c).items():
        if n != 0: continue
        for i, (v, nv, p, cc) in enumerate(A['cv']):
            pl = h.fl(A['b'], p, 4 * cc).reshape(-1, 4)
            nz = np.linalg.norm(pl[:, :3], axis=1) > 1e-6
            d = float((pl[nz, :3] @ pt + pl[nz, 3]).max())
            mins.append((i, round(d, 4)))
    assert all(d > 0.03 for _, d in mins), f'IS2 {name} inside convex hull: {mins}'
    print(f'  IS2 outside check {name}: {mins}')

for nm, d in (('collision', c), ('wreck', w), ('collision86', c86)):
    print(nm, len(d), hashlib.sha256(d).hexdigest().upper())
