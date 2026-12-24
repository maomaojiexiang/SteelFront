# T-34-85 collision / hit shapes: the Tiger's tested true size Havok resource, every part moved onto the T-34 shape.
# per part j: new pivot T'(j) and a per axis scale a(j) of its local shapes; world = T' + a * local
# usage: hkmap.py tiger_collision.hkres tiger_wreck.hkres geom.json outdir
import sys, json, struct, hashlib, numpy as np
import hkscale as h
from pathlib import Path
src, wsrc, gj, out = sys.argv[1:5]; out = Path(out)
G = json.load(open(gj)); R34 = np.array(G['turret']); TN34 = np.array(G['trunnion']); TX = G['track_x']
RT = np.array([0, 1.82, .224])                          # Tiger turret pivot (part 29), true size
TNT = np.array([-.05, 2.192, 1.349])                    # Tiger trunnion (part 0)
# turret: Tiger turret box (local to the ring) -> T-34 turret box
# Tiger turret box relative to its ring: x +-1.12, y -.05..+.75, z -1.104..1.076; T-34 turret: x +-1.0, y .14..1.0, z -1.54..1.26
ta = np.array([.900 / 1.12, .857 / .8, 2.227 / 2.18])
tc = np.array([0, -.043 + .05 * ta[1], -1.233 + 1.104 * ta[2]])   # 57: anchored on the turret box min corner like the 85
HULL = np.array([1.311 / 1.57, .97, 1.0])       # 1.311 = 1.291 * (57 hull half 1.546 / 85 hull half 1.522)              # hull hit zones: width to the T-34 hull, height to its deck
TURRET = {29, 31, 32, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24}   # 30 carries the hull side shapes on the tiger (pivot at the ring, boxes on the hull)
RING = {29, 31, 32}
GUN = {0, 1, 2, 3}
WHEEL = {33: (G['parts']['33'], .25 / .54), 34: (G['parts']['34'], .25 / .54), 35: (G['parts']['35'], .32 / .41), 36: (G['parts']['36'], .32 / .41)}
Z = np.zeros(3)
def plan(j, T):
    # -> new pivot X, local scale a, local offset c: new local = a * old local + c
    T = np.array(T, float)
    if j in GUN:
        a = np.array([1, 1, 3.298 / 4.07]) if j == 0 else np.ones(3)
        return TN34 + (T - TNT), a, Z
    if j in TURRET:
        w = R34 + ta * (T - RT) + tc; X = R34 if j in RING else w   # turret parts keep their pivot on the ring
        return X, ta, w - X
    if j in WHEEL: p, r = WHEEL[j]; return np.array(p), np.array([1, r, r]), Z
    if j in range(45, 61) and j not in (55, 56):           # 55/56: tail plate at the centre line                                # suspension and track zones: onto the T-34 track line, track .52 wide
        n = T * HULL; n[0] = np.sign(T[0]) * TX; return n, np.array([.571 / .73, HULL[1], 1]), Z
    return T, HULL, (HULL - 1) * T                       # hull parts keep their pivot (the mesh and the tree use it); the shapes shrink around the origin
def fit_convex(b, v, nv, p, c, f):
    x = h.fl(b, v, 4 * nv).reshape(-1, 4)[:, :3]; x[:] = f(x.astype(float))
    for q in h.fl(b, p, 4 * c).reshape(-1, 4):
        if not q[:3].any(): continue
        m = q[:3].astype(float); a = f(np.eye(3)) - f(np.zeros((1, 3)))       # diagonal scale of the map
        m = m / np.diag(a); m /= np.linalg.norm(m); q[:3] = m; q[3] = -(x.astype(float) @ m).max()
# v0.3406 the tiger's hull convexes have a near vertical nose; the T-34 glacis is a 60 deg plate, z = 3.50 - 1.732 (y - .85) (measured in the
# GLB at the centre line). Left as it was, the box stood .4-.55 m in front of the plate: the hull MG muzzle (16 cm) and the F2 eye (12 cm)
# sat inside the own collision, so tracers hit the own hull (F2 "line", no tracers).
GZ0, GY0, GK = 3.044, .85, 1.732   # 57 measured glacis .866y+.5z=2.258
def glacis(b, v, nv, p, c):
    x = h.fl(b, v, 4 * nv).reshape(-1, 4)[:, :3]; y = x[:, 1].astype(float); lim = GZ0 - GK * (y - GY0)
    cut = (y > GY0) & (x[:, 2] > lim); x[cut, 2] = lim[cut]
    nrm = np.array([0, GK, 1.]) / np.hypot(GK, 1.); xs = x.astype(float)
    for q in h.fl(b, p, 4 * c).reshape(-1, 4):
        if not q[:3].any(): continue
        if q[2] > .3 and q[1] > .1: q[:3] = nrm
        q[3] = -(xs @ q[:3].astype(float)).max()
    print('glacis: moved', int(cut.sum()), 'of', nv, 'vertices')
def run(raw, kind):
    raw = bytearray(raw); nT = struct.unpack_from('<I', raw, 0)[0]; oT, oB = struct.unpack_from('<I', raw, 8)[0], struct.unpack_from('<I', raw, 20)[0]
    P = {}
    for j in range(nT):
        t = h.fl(raw, oT + 16 * j, 3); P[j] = plan(j, t.astype(float)) if kind == 'car' else (t.astype(float) * HULL, HULL, Z)
        t[:] = P[j][0]
        x = np.frombuffer(raw, '<f4', 8, oB + 32 * j).reshape(2, 4)[:, :3]; x[:] = x * P[j][1] + P[j][2]
    for n, A in h.read(raw).items():
        b = A['b']
        if kind == 'car':
            assert len(A['mesh']) == nT
            for j, (k, ss) in enumerate(A['mesh']):
                a, c = P[j][1], P[j][2]
                for p in [k + 32] + ss: x = h.fl(b, p, 8).reshape(2, 4)[:, :3]; x[:] = x * a + c
                for p in ss: x = h.fl(b, p + 32, 3); x[:] = x * a + c; x = h.fl(b, p + 44, 3); x[:] = x * a
            for v, nv, p, c in A['cv']:                   # chassis shapes in the vehicle frame; the one above the deck is the turret
                x = h.fl(b, v, 4 * nv).reshape(-1, 4)[:, :3]
                if x[:, 1].min() > 1.5: fit_convex(b, v, nv, p, c, lambda y: R34 + ta * (y - RT) + tc)
                else: fit_convex(b, v, nv, p, c, lambda y: y * HULL)
                if kind == 'car' and x[:, 1].min() <= 1.5: glacis(b, v, nv, p, c)
        else:
            for k, ss in A['mesh']:
                for p in [k + 32] + ss: x = h.fl(b, p, 8).reshape(2, 4)[:, :3]; x[:] = x * HULL
                for p in ss: x = h.fl(b, p + 32, 3); x[:] = x * HULL; x = h.fl(b, p + 44, 3); x[:] = x * HULL
            for v, nv, p, c in A['cv']: fit_convex(b, v, nv, p, c, lambda y: y * HULL)
        for k in A['box']:                               # overall bounds: generous box around the T-34
            x = h.fl(b, k, 8).reshape(2, 4)[:, :3]
            lo, hi = x.astype(float).copy(); x[0] = np.minimum(lo * [1, 1, 1], [-1.6, lo[1], -2.95]); x[1] = [1.6, max(hi[1], 2.55) if kind == 'car' else hi[1] * HULL[1], max(hi[2], 3.5)]
    return bytes(raw)
c = run(open(src, 'rb').read(), 'car')
w = run(open(wsrc, 'rb').read(), 'wreck')
out.mkdir(parents=True, exist_ok=True)
(out / 'collision.hkres').write_bytes(c); (out / 'wreck.hkres').write_bytes(w)
c86 = h.scale(c, [.86] * 3); (out / 'collision86.hkres').write_bytes(c86)    # the hull damage stage reads part pivots in the 0.86 frame
for nm, d in (('collision', c), ('wreck', w), ('collision86', c86)): print(nm, len(d), hashlib.sha256(d).hexdigest().upper())
h.show(c)
