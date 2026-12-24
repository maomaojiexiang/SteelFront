# PzIV collision / hit shapes mapped from Tiger collision.hkres & wreck.hkres
# Usage: python tools/hkmap_pziv.py <tiger_collision.hkres> <tiger_wreck.hkres> <geom.json> <outdir>
import sys, json, struct, hashlib
import numpy as np
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import hkscale as h

src, wsrc, gj, out = sys.argv[1:5]
out = Path(out)
G = json.load(open(gj))
R_CAR = np.array(G['turret'])
TN_CAR = np.array(G['trunnion'])
TX = G['track_x']
CAR = out.parent.name  # IVF1 or IVJ

RT = np.array([0, 1.82, .224])
TNT = np.array([-.05, 2.192, 1.349])

# Turret bounds relative to ring (bare steel PzIV geometry shared by IVF1 & IVJ)
# rel_x +-0.98, y 0.04..0.96, rel_z -0.93..+1.03
ta = np.array([0.96 / 1.12, 0.90 / 0.80, 1.96 / 2.18])
tc = np.array([0, 0.04 + 0.05 * ta[1], -0.93 + 1.104 * ta[2]])
gun_len = max(1.25, G['muzzle_z'] - G['trunnion'][2])
HULL_X = 1.22
HULL_LX = 0.95

HULL = np.array([HULL_X / 1.57, 1.63 / 2.08, 1.0])
TURRET = {29, 31, 32, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24}
RING = {29, 31, 32}
GUN = {0, 1, 2, 3}
WHEEL = {
    33: (G['parts']['33'], .33 / .54),
    34: (G['parts']['34'], .33 / .54),
    35: (G['parts']['35'], .39 / .41),
    36: (G['parts']['36'], .39 / .41),
}
Z = np.zeros(3)

def plan(j, T):
    T = np.array(T, float)
    if j in GUN:
        a = np.array([1, 1, gun_len / 4.07]) if j == 0 else np.ones(3)
        return TN_CAR + (T - TNT), a, Z
    if j in TURRET:
        w = R_CAR + ta * (T - RT) + tc
        X = R_CAR if j in RING else w
        return X, ta, w - X
    if j in WHEEL:
        p, r = WHEEL[j]
        return np.array(p), np.array([1, r, r]), Z
    if j in range(45, 61) and j not in (55, 56):
        n = T * HULL
        n[0] = np.sign(T[0]) * TX
        return n, np.array([.406 / .73, HULL[1], 1]), Z
    return T, HULL, (HULL - 1) * T

def hull_lower(y):
    z = y.copy()
    z[:, 0] = np.clip(y[:, 0] * (HULL_LX / 1.799), -HULL_LX, HULL_LX)
    z[:, 1] = 0.40 + (y[:, 1] - 0.581) * (1.20 - 0.40) / (1.221 - 0.581)
    z[:, 2] = np.clip(y[:, 2], -2.30, 3.04)
    return z

def hull_upper(y):
    z = y.copy()
    z[:, 0] = np.clip(y[:, 0] * (HULL_X / 1.593), -HULL_X, HULL_X)
    z[:, 1] = 1.20 + (y[:, 1] - 0.605) * (1.59 - 1.20) / (2.081 - 0.605)
    z[:, 2] = np.clip(y[:, 2], -2.01, 2.15)
    return z

def fit_convex(b, v, nv, p, c, fn):
    x = h.fl(b, v, 4 * nv).reshape(-1, 4)[:, :3]
    pts = fn(x.astype(float))
    x[:] = pts
    for q in h.fl(b, p, 4 * c).reshape(-1, 4):
        if not q[:3].any():
            continue
        m = q[:3].astype(float)
        m = m / HULL
        m /= np.linalg.norm(m)
        q[:3] = m
        q[3] = -(pts @ m).max()

def fit_turret_convex(b, v, nv, p, c, fn):
    x = h.fl(b, v, 4 * nv).reshape(-1, 4)[:, :3]
    pts = fn(x.astype(float))
    x[:] = pts
    for q in h.fl(b, p, 4 * c).reshape(-1, 4):
        if not q[:3].any():
            continue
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
        if not q[:3].any() and i >= 6:
            continue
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
            x[0] = np.minimum(lo, [-1.5, lo[1], -2.45])
            x[1] = [1.5, max(hi[1], 2.65) if kind == 'car' else hi[1] * HULL[1], max(hi[2], 3.15)]
    return bytes(raw)

c = run(open(src, 'rb').read(), 'car')
w = run(open(wsrc, 'rb').read(), 'wreck')
out.mkdir(parents=True, exist_ok=True)
(out / 'collision.hkres').write_bytes(c)
(out / 'wreck.hkres').write_bytes(w)
c86 = h.scale(c, [.86] * 3)
(out / 'collision86.hkres').write_bytes(c86)

# Verify key points (hullmg tip, F2 eye, coax tip, muzzle) are strictly OUTSIDE all convex hulls!
pts_check = {
    'hullmg_tip': np.array([G['hullmg'][0], G['hullmg'][1], G['hullmg_tip_z']]),
    'f2_eye':     np.array([G['hullmg'][0], G['hullmg'][1] + 0.188 / 0.86, G['hullmg'][2] + 0.146 / 0.86]),
    'coax_tip':   np.array([G['coax'][0], G['coax'][1], G['coax_tip_z']]),
    'muzzle':     np.array([G['trunnion'][0], G['trunnion'][1], G['muzzle_z']]),
}
for name, pt in pts_check.items():
    mins = []
    for n, A in h.read(c).items():
        if n != 0:
            continue
        for i, (v, nv, p, cc) in enumerate(A['cv']):
            pl = h.fl(A['b'], p, 4 * cc).reshape(-1, 4)
            nz = np.linalg.norm(pl[:, :3], axis=1) > 1e-6
            d = float((pl[nz, :3] @ pt + pl[nz, 3]).max())
            mins.append((i, round(d, 4)))
    assert all(d > 0.03 for _, d in mins), f'{CAR} {name} inside convex hull: {mins}'
    print(f'  {CAR} outside check {name}: {mins}')

for nm, d in (('collision', c), ('wreck', w), ('collision86', c86)):
    print(nm, len(d), hashlib.sha256(d).hexdigest().upper())
