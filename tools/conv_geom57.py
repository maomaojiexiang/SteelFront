# T-34-85 geometry for BF1 (same vertex layout as the Tiger converted-v66 set).
# Game frame = GLB + OFF, true size (1:1). Every part is stored relative to its pivot; pivots go to geom.json (true size).
import sys, json, struct, numpy as np, meshoptimizer as mo
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from glbinfo import load, acc, walk

SRC = sys.argv[1]; OUT = Path(sys.argv[2]); OUT.mkdir(parents=True, exist_ok=True)
OFF = np.array([0, 0, .386])        # track contact centre onto the Tiger's (game z .334)
b, L, g = load(SRC)

# ---- atlas: material -> (x, y, w, h) in the 4096 hull atlas; None = dropped, 'track' = track mesh
# 图集直接沿用交付的 4096 BC7（T-34-57 版），格子从 atlas-uv.json 换算
AU = json.load(open(r'T3457\source\57\textures\atlas-uv.json'))
ATLAS = {int(k): (int(round(v['offset'][0] * 4096)), int(round(v['offset'][1] * 4096)),
                  int(round(v['scale'][0] * 4096)), int(round(v['scale'][1] * 4096))) for k, v in AU.items()}
ATLAS[4] = 'track'; ATLAS[5] = 'track'          # 两条履带，各自单独的 1024x512 贴图

GUN = {'gun_barrel'}
MANTLET = {'bone_gun', 'bone_mg_coax'}
HULLMG = {'bone_mg_hull'}
piv = {}
def cbp(n, t, p):
    nm = n.get('name', '')
    if nm.startswith('pivot_'): piv[nm[6:]] = t[:3, 3] + OFF
walk(g, cbp)
R = piv['bone_turret']; TN = piv['bone_gun']; B_OLD = piv['bone_mg_hull']
# v0.3402: the source pivot of the hull MG ball sits 7 cm behind the ball centre, so any aim swings the ball out of its collar.
# The ball and gun turn about the centre of a sphere fitted to the ball mesh instead.
B = B_OLD                                  # 57: the source pivot is the sphere centre (verified: mesh bbox centre == pivot)
print('hull MG ball centre', B.round(4), 'source pivot', B_OLD.round(4))
H = np.array([0, .6882812, .02671135]) / .86            # stock hull part pivot, true size
# road wheels: Renault part numbers, right (-x) and left (+x), front to back; 3 spare parts per side sit on wheels 3,4,5 (no geometry)
ROAD_R = [52, 50, 48, 46, 54]; ROAD_L = [51, 49, 47, 45, 53]
SPARE_R = [(6, 2), (27, 3), (42, 4)]; SPARE_L = [(11, 2), (8, 3), (41, 4)]
road = {}
for side, parts, spare in (('r', ROAD_R, SPARE_R), ('l', ROAD_L, SPARE_L)):
    for i, pn in enumerate(parts): road[f'wheel_{side}_0{i+1}'] = (pn, piv[f'wheel_{side}_0{i+1}'])
    for pn, k in spare: road[f'spare_{pn}'] = (pn, piv[f'wheel_{side}_0{k+1}'])
WHEEL = {'wheel_l_idler': 33, 'wheel_r_idler': 34, 'wheel_r_drive': 35, 'wheel_l_drive': 36}
partpos = {0: TN, 1: TN, 29: R, 43: B, 37: H, 44: H}
for k, v in WHEEL.items(): partpos[v] = piv[k]
for k, (pn, p) in road.items(): partpos[pn] = p

parts = []; tracks = {}
def wsimp(p, f, keep, err):
    # v0.3404: plain meshoptimizer on the split source vertices: corners that share a position but not UV/normal are kept as seams
    # (collapsed only along the seam), so no UV is pulled across a texture seam. The old position-only weld streaked far LODs and the wreck.
    idx = f.astype(np.uint32).ravel(); dst = np.zeros_like(idx); pos = np.ascontiguousarray(p['x'], dtype=np.float32)
    n = mo.simplify(dst, idx, pos, target_index_count=max(12, int(len(idx) * keep)) // 3 * 3, target_error=err, options=0)
    r = dst[:n].reshape(-1, 3).astype(np.int64)
    return r[(r[:, 0] != r[:, 1]) & (r[:, 1] != r[:, 2]) & (r[:, 0] != r[:, 2])]

def retan(x, f, n, uv, src_t):
    # tangents rebuilt from the UVs (the source ones flip handedness inside single triangles -> mirror-white faces in game).
    # glTF convention as before: bitangent = cross(normal, tangent) * w. A vertex shared by faces of opposite handedness is split.
    q = x[f]; w = uv[f]
    e1 = q[:, 1] - q[:, 0]; e2 = q[:, 2] - q[:, 0]; d1 = w[:, 1] - w[:, 0]; d2 = w[:, 2] - w[:, 0]
    r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    ok = np.abs(r) > 1e-12; rs = np.where(ok, r, 1)
    T = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / rs[:, None]; B = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / rs[:, None]
    nf = n[f].mean(1)
    h = np.where((np.cross(nf, T) * B).sum(1) < 0, -1, 1)
    area = np.linalg.norm(np.cross(e1, e2), axis=1)
    Tn = T / (np.linalg.norm(T, axis=1, keepdims=True) + 1e-20) * area[:, None]
    # vertex copies per handedness
    key = {}; nx = []
    hv = np.repeat(h[:, None], 3, 1)
    for k in np.where(~ok)[0]: hv[k] = 0                    # no UV area: take whichever copy the vertex gets
    newf = np.empty_like(f)
    acc_t = []
    def get(v, s):
        kk = (v, s)
        if kk not in key: key[kk] = len(nx); nx.append((v, s)); acc_t.append(np.zeros(3))
        return key[kk]
    for k in range(len(f)):
        for c in range(3):
            if hv[k, c]: newf[k, c] = get(int(f[k, c]), int(hv[k, c])); acc_t[newf[k, c]] += Tn[k] if ok[k] else 0
    for k in np.where(~ok)[0]:
        for c in range(3):
            v = int(f[k, c]); newf[k, c] = key.get((v, 1), key.get((v, -1), None)) if ((v, 1) in key or (v, -1) in key) else get(v, 1)
    src = np.array([v for v, s in nx]); sg = np.array([s for v, s in nx], float)
    t = np.array(acc_t); nn = n[src]
    t = t - nn * (t * nn).sum(1, keepdims=True)
    bad = np.linalg.norm(t, axis=1) < 1e-12
    if bad.any():                                           # fall back to the source tangent, then to any perpendicular
        st = src_t[src[bad], :3]; st = st - nn[bad] * (st * nn[bad]).sum(1, keepdims=True)
        alt = np.cross(nn[bad], np.where(np.abs(nn[bad][:, :1]) < .9, [[1, 0, 0]], [[0, 1, 0]]))
        st = np.where(np.linalg.norm(st, axis=1, keepdims=True) > 1e-6, st, alt); t[bad] = st
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    tan = np.hstack([t, sg[:, None]])
    agree = ((src_t[src, :3] * t).sum(1) > 0) & (src_t[src, 3] == sg)
    return x[src], newf, n[src], uv[src], tan, float(agree.mean())
retan_report = []
import os
DUMP = [] if os.environ.get('DUMP') else None
SIDES = None if DUMP is not None else np.load(Path(__file__).with_name('sides.npy'))
SIDES_AT = [0]; FLIPSTAT = [0, 0]
def cb(n, t, path):
    if 'mesh' not in n: return
    nm = n['name']
    if nm in GUN: bone = 0
    elif nm in MANTLET: bone = 1
    elif nm in HULLMG: bone = 43
    elif 'pivot_bone_turret' in path: bone = 29
    elif nm in road: bone = road[nm][0]
    elif nm in WHEEL: bone = WHEEL[nm]
    else: bone = 37
    M = t[:3, :3]; Nm = np.linalg.inv(M).T
    for pr in g['meshes'][n['mesh']]['primitives']:
        m = pr['material']; dst = ATLAS[m]
        if dst is None: continue
        a = {k: acc(b, L, g, v).astype(float) for k, v in pr['attributes'].items()}
        x = a['POSITION'] @ M.T + t[:3, 3] + OFF
        nrm = a['NORMAL'] @ Nm.T; nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-12
        tan = a['TANGENT'].copy(); tan[:, :3] = tan[:, :3] @ M.T; tan[:, :3] /= np.linalg.norm(tan[:, :3], axis=1, keepdims=True) + 1e-12
        if np.linalg.det(M) < 0: tan[:, 3] *= -1
        f = acc(b, L, g, pr['indices']).reshape(-1, 3).astype(np.int64)
        u0, inv0 = np.unique(f, return_inverse=True); f = inv0.reshape(-1, 3)      # primitives share one vertex buffer: keep only their own vertices
        x = x[u0]; nrm = nrm[u0]; tan = tan[u0]; a['TEXCOORD_0'] = a['TEXCOORD_0'][u0]
        q = x[f]; score = (np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]) * nrm[f[:, 0]]).sum(1)
        if np.median(score) < 0: f = f[:, ::-1].copy()
        uv = a['TEXCOORD_0'].copy()
        if dst != 'track' and m != 13:
            # v0.3404: the source is drawn double sided; BF1 is not. Per-face side from the Blender ray test (sides.npy, walk order):
            # 0 keep, 1 flip (faces inward), 2 double (open thin sheet, seen from both sides)
            k0 = SIDES_AT[0]; SIDES_AT[0] += len(f)
            if DUMP is not None: DUMP.append(x[f].astype(np.float32)); continue
            sd = SIDES[k0:k0 + len(f)]; assert len(sd) == len(f)
            if nm == 'hatch_driver': sd = sd.copy(); sd[:] = 0   # v0.5702: ray vote flipped the cover (missing hatch in game); keep source winding
            fl = np.where(sd > 0)[0]
            if len(fl):
                uv0 = uv; nv = len(x); used = np.unique(f[fl]); remap = np.full(nv, -1); remap[used] = nv + np.arange(len(used))
                x = np.vstack([x, x[used]]); nrm = np.vstack([nrm, -nrm[used]]); tan = np.vstack([tan, tan[used]]); uv = np.vstack([uv0, uv0[used]])
                back = remap[f[fl]][:, ::-1]
                f = np.vstack([f[sd != 1], back])
                FLIPSTAT[0] += (sd == 1).sum(); FLIPSTAT[1] += (sd == 2).sum()
        if dst == 'track':
            # v0.5702: 57 source track faces point inward (flip them), but V already runs the Tiger/T-34 way (bottom dV/dz > 0): keep V
            f = f[:, ::-1].copy(); nrm = -nrm
            x, f, nrm, uv, tan, _ = retan(x, f, nrm, uv, tan)
            q = x[f]; assert (np.cross(q[:, 0], q[:, 1]) * q[:, 2]).sum() > 0, 'track still inside out'
            tracks[nm] = (x, f, nrm, tan, uv); continue
        X0, Y0, W, Hh = dst
        if nm == 'gun_barrel':
            # v0.5703: source barrel U tiles 6.36 times along the length; fold every triangle back into one tile
            u_raw = uv[:, 0]; fu = u_raw - np.floor(u_raw)
            T = u_raw[f]; cross = np.floor(T.min(1)) != np.floor(T.max(1))
            if cross.any():
                dup = {}; old_f = f.copy()
                for ti in np.where(cross)[0]:
                    row = fu[old_f[ti]]
                    a_ = row.copy(); a_[row < .5] += 1.0
                    b_ = row.copy(); b_[row >= .5] -= 1.0
                    useA = (a_.max() - 1.0) <= -b_.min()
                    for ci in range(3):
                        v = int(old_f[ti, ci])
                        tgt = fu[v] + (1.0 if (useA and fu[v] < .5) else (-1.0 if ((not useA) and fu[v] >= .5) else 0.0))
                        if tgt != fu[v]:
                            k = (v, round(float(tgt), 6))
                            if k not in dup:
                                dup[k] = len(x); x = np.vstack([x, x[v:v+1]]); nrm = np.vstack([nrm, nrm[v:v+1]]); tan = np.vstack([tan, tan[v:v+1]]); uv = np.vstack([uv, uv[v:v+1]]); fu = np.append(fu, tgt)
                            f[ti, ci] = dup[k]
            uv = uv.copy(); uv[:, 0] = fu
            ur = uv
            assert ur.min() > -.25 and ur.max() < 1.25, (nm, m, ur.min(0), ur.max(0))
        else:
            ur = uv; assert ur.min() > -.01 and ur.max() < 1.01, (nm, m, ur.min(0), ur.max(0))
        uv = ur.clip(.002, .998)
        uv = (uv * [W, Hh] + [X0, Y0]) / 4096
        nv0 = len(x); x, f, nrm, uv, tan, ag = retan(x, f, nrm, uv, tan); retan_report.append((nm, m, nv0, len(x), round(ag, 3)))
        if nm == 'root':
            par = np.arange(len(x))
            def _fd(a):
                while par[a] != a:
                    par[a] = par[par[a]]; a = par[a]
                return a
            for _t in f:
                r0 = _fd(int(_t[0]))
                for _v in _t[1:]:
                    r = _fd(int(_v))
                    if r != r0: par[r] = r0
            rt = np.array([_fd(int(v)) for v in range(len(x))])
            mg_roots = set()
            for r in np.unique(rt):
                pts = x[rt == r]
                lo = pts.min(0); hi = pts.max(0)
                if lo[0] >= -0.625 and hi[0] <= -0.435 and lo[1] >= 1.13 and hi[1] <= 1.34 and lo[2] >= 2.10 and hi[2] <= 2.90 and len(pts) < 800:
                    mg_roots.add(int(r))
                    print('  hull MG root comp', int(r), 'verts', len(pts), 'bbox', lo.round(3), hi.round(3))
            sel = np.array([int(r) in mg_roots for r in rt[f[:, 0]]])
            if sel.any() and (~sel).any():
                def _sub(mask, nm2, bn):
                    ff = f[mask]; uu, iv = np.unique(ff, return_inverse=True)
                    return dict(name=nm2, bone=bn, x=x[uu], f=iv.reshape(-1, 3), n=nrm[uu], tan=tan[uu], uv=uv[uu], size=float(np.linalg.norm(np.ptp(x[uu], axis=0))))
                parts.append(_sub(~sel, 'root', bone)); parts.append(_sub(sel, 'root_mg', 43))
                print('hull MG gun: %d tris bound to part 43' % int(sel.sum()))
            else:
                parts.append(dict(name=nm, bone=bone, x=x, f=f, n=nrm, tan=tan, uv=uv, size=float(np.linalg.norm(np.ptp(x, axis=0)))))
        else:
            parts.append(dict(name=nm, bone=bone, x=x, f=f, n=nrm, tan=tan, uv=uv, size=float(np.linalg.norm(np.ptp(x, axis=0)))))
walk(g, cb)
if DUMP is not None:
    T = np.concatenate(DUMP); (OUT / 'tris_for_rays.bin').write_bytes(T.tobytes()); print('dumped', len(T)); raise SystemExit
assert SIDES_AT[0] == len(SIDES), (SIDES_AT, len(SIDES))
print('sides: flipped', FLIPSTAT[0], 'doubled', FLIPSTAT[1], 'of', len(SIDES))

ra = np.array([r[2] for r in retan_report]); rb = np.array([r[3] for r in retan_report]); rg = np.array([r[4] for r in retan_report])
print('tangents rebuilt: vertices', ra.sum(), '->', rb.sum(), 'agreement with source (vertex weighted) %.3f' % ((rg * rb).sum() / rb.sum()), 'worst', sorted(retan_report, key=lambda r: r[4])[:5])
# ---- LODs: per part index-only simplification (attributes stay exact), far LODs also drop small parts
LODS = [(1, 0, 0, 1),           # v0.3404: LOD0 is the full source (the 70 % cut left long slivers, gaps and floating bolts)
         (.45, 0, .01, 1), (.3, 0, .02, 1), (.18, .12, .04, 0), (.1, .25, .08, 0), (.06, .4, .15, 0)]
report = []
for lod, (keep, small, err, lock) in enumerate(LODS):
    vs = []; fs = []; off = 0
    for p in parts:
        if p['size'] < small: continue
        f = p['f']
        if keep < 1 and len(f) > 60 and not lock:
            f = wsimp(p, f, keep, err)
            if not len(f): continue
        elif keep < 1 and len(f) > 60:
            idx = f.astype(np.uint32).ravel(); dst = np.zeros_like(idx)
            pos = np.ascontiguousarray(p['x'], dtype=np.float32)
            n = mo.simplify(dst, idx, pos, target_index_count=max(60, int(len(idx) * keep)) // 3 * 3, target_error=err, options=mo.SIMPLIFY_LOCK_BORDER if lock else 0)
            f = dst[:n].reshape(-1, 3).astype(np.int64)
            if not len(f): continue
        u, inv = np.unique(f, return_inverse=True); f = inv.reshape(-1, 3)
        bone = p['bone']
        if bone == 37 and lod < 4: bone = 44
        loc = p['x'][u] - partpos[bone]
        v = np.ones((len(u), 18), dtype='<f2'); v[:, :3] = loc; v[:, 3] = p['tan'][u, 3]; v[:, 4:6] = 0; v.view('<u2')[:, 4] = bone
        v[:, 6:9] = p['n'][u]; v[:, 10:13] = p['tan'][u, :3]; v[:, 14:16] = p['uv'][u]; v[:, 16:] = p['uv'][u]
        assert abs(v[:, :3].astype(float) - loc).max() < .004, (p['name'], abs(v[:, :3].astype(float) - loc).max())
        vs.append(v); fs.append(f + off); off += len(u)
    v = np.vstack(vs); f = np.vstack(fs)
    assert f.min() >= 0 and f.max() < len(v) and np.isfinite(v.astype(float)).all()
    ix = 4 if len(v) > 65535 else 2
    vb = v.tobytes() + v[:, :6].tobytes(); ib = f.astype('<u' + str(ix)).tobytes() * 2
    vb += bytes(-len(vb) % 16); ib += bytes(-len(ib) % 16)
    (OUT / f'{lod}.bin').write_bytes(vb + ib)
    report.append(dict(vertices=len(v), triangles=len(f), width=ix, vsize=len(vb), isize=len(ib)))
    print('lod', lod, report[-1])
(OUT / 'lods.json').write_text(json.dumps(report, indent=2))

# ---- tracks: left mesh relative to +track centre, right relative to -track centre
TX = (tracks['track_l'][0][:, 0].min() + tracks['track_l'][0][:, 0].max()) / 2
tj = None
# the right track is the left one mirrored (same vertex count, one tracks.json for both, as on the Tiger)
for nm, fn, mir in (('track_l', 'tracks.bin', 1), ('track_l', 'tracks_r.bin', -1)):
    x, f, n, tan, uv = tracks[nm]; x = (x - [TX, 0, 0]) * [mir, 1, 1]; N = len(x); assert N < 65536
    n = n * [mir, 1, 1]; tan = tan.copy(); tan[:, 0] *= mir
    if mir < 0: f = f[:, ::-1]; tan[:, 3] *= -1
    u8 = np.zeros((N, 40), 'u1'); h = u8.view('<f2')
    h[:, :3] = x; h[:, 3] = tan[:, 3]; u8[:, 12:16] = [0, 0, 0, 255]
    h[:, 8:11] = n; h[:, 11] = 1; h[:, 12:15] = tan[:, :3]; h[:, 15] = 1; h[:, 16:18] = uv; h[:, 18:20] = uv
    d8 = np.zeros((N, 16), 'u1'); d8.view('<f2')[:, :3] = x; d8.view('<f2')[:, 3] = 1; d8[:, 12:16] = [0, 0, 0, 255]
    vb = u8.tobytes() + d8.tobytes(); vb += bytes(-len(vb) % 16)
    ib = f.astype('<u2').tobytes() * 2; ib += bytes(-len(ib) % 16)
    (OUT / fn).write_bytes(vb + ib)
    j = dict(vertices=N, triangles=len(f), vsize=len(vb), isize=len(ib))
    assert tj is None or tj == j, (tj, j); tj = j
    print(nm, j, 'local bbox', x.min(0).round(3), x.max(0).round(3))
(OUT / 'tracks.json').write_text(json.dumps(tj))

allx = np.vstack([p['x'] for p in parts] + [tracks[k][0] for k in tracks])
geom = dict(off=OFF.tolist(), turret=R.tolist(), trunnion=TN.tolist(), hullmg=B.tolist(), hullmg_src_pivot=B_OLD.tolist(), hull=H.tolist(), track_x=float(TX),
            muzzle_z=float(max(p['x'][:, 2].max() for p in parts if p['name'] == 'gun_barrel')),
            coax=(piv['bone_mg_coax']).tolist(), coax_tip_z=float(max(p['x'][:, 2].max() for p in parts if p['name'] == 'bone_mg_coax')),
            hullmg_tip_z=float(max(p['x'][:, 2].max() for p in parts if p['name'] in ('bone_mg_hull', 'root_mg'))),
            parts={str(k): np.asarray(v).tolist() for k, v in partpos.items()},
            bbox=[allx.min(0).tolist(), allx.max(0).tolist()],
            hull_bbox=[np.vstack([p['x'] for p in parts if p['bone'] == 37]).min(0).tolist(), np.vstack([p['x'] for p in parts if p['bone'] == 37]).max(0).tolist()],
            turret_bbox=[np.vstack([p['x'] for p in parts if p['bone'] == 29]).min(0).tolist(), np.vstack([p['x'] for p in parts if p['bone'] == 29]).max(0).tolist()],
            track_bbox=[tracks['track_l'][0].min(0).tolist(), tracks['track_l'][0].max(0).tolist()])
(OUT / 'geom.json').write_text(json.dumps(geom, indent=1))
print('bbox', allx.min(0).round(3), allx.max(0).round(3))

# ---- wreck: hull, running gear and tracks without turret and gun, world coordinates, one section on the scorched copy of the atlas
# 32 byte vertex (pos3, sign, normal4, tangent4, uv0, uv1), depth stream half4 positions, 16 bit indices (main + depth)
DARK = np.array([300, 3900]) / 4096                      # a plain spot of the atlas for the track links
wparts = [p for p in parts if p['bone'] not in (0, 1, 29)]
tl = tracks['track_l']; tr_ = (tl[0] * [-1, 1, 1], tl[1][:, ::-1], tl[2] * [-1, 1, 1], tl[3] * [-1, 1, 1, -1], tl[4])
for nm, (x, f, n, tan, uv) in (('track_l', tl), ('track_r', tr_)):
    wparts.append(dict(name=nm, bone=37, x=x, f=f, n=n, tan=tan, uv=np.tile(DARK, (len(x), 1)), size=9.0))
WL = [(.35, .01), (.25, .02), (.15, .03), (.1, .05), (.06, .08), (.04, .12)]
wrep = []
def wbuild(keep, err):
    vs = []; fs = []; off = 0
    for p in wparts:
        f = p['f']
        if len(f) > 40:
            f = wsimp(p, f, keep, err)
            if not len(f): continue
        u, inv = np.unique(f, return_inverse=True); f = inv.reshape(-1, 3)
        v = np.zeros((len(u), 16), '<f2'); v[:, :3] = p['x'][u]; v[:, 3] = p['tan'][u, 3]; v[:, 4:7] = p['n'][u]; v[:, 7] = 1
        v[:, 8:11] = p['tan'][u, :3]; v[:, 11] = 1; v[:, 12:14] = p['uv'][u]; v[:, 14:16] = p['uv'][u]
        vs.append(v); fs.append(f + off); off += len(u)
    return np.vstack(vs), np.vstack(fs)
for lod, (keep, err) in enumerate(WL):
    v, f = wbuild(keep, err)
    while len(v) >= 60000: keep *= .8; err *= 1.3; v, f = wbuild(keep, err)
    N = len(v)
    d = np.ones((N, 4), '<f2'); d[:, :3] = v[:, :3]
    vb = v.tobytes(); dvo = len(vb); vb += d.tobytes(); vb += bytes(-len(vb) % 16)
    ib = f.astype('<u2').tobytes(); dsi = len(f) * 3; ib += f.astype('<u2').tobytes(); ib += bytes(-len(ib) % 16)
    (OUT / f'Wreck{lod}.bin').write_bytes(vb + ib)
    x = v[:, :3].astype(float)
    wrep.append(dict(lod=lod, vertices=N, triangles=len(f), width=2, vsize=len(vb), isize=len(ib), depthVertices=N, depthVertexOffset=dvo, depthStartIndex=dsi,
                     bounds=[(x.min(0) - .01).tolist(), (x.max(0) + .01).tolist()]))
    print('wreck', lod, N, len(f))
(OUT / 'Wreck.json').write_text(json.dumps(wrep, indent=1))
