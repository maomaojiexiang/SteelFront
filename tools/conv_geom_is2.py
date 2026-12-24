# IS-2 1944 geometry -> BF1 composite mesh (0..5.bin, lods.json, tracks.bin, tracks_r.bin, tracks.json, geom.json, Wreck0..5.bin, Wreck.json)
# Sec[0] (matId=0, ObjectAlphaPreset_CS+NMA, bone 29): WovenMetal bedspring screens (mat 8, wrap UV kept!)
# Sec[1] (matId=1, opaque hull/turret/gun/wheels): all remaining parts except tracks (mat 17, 18)
# Runs in two passes:
#   DUMP=1 py -3 tools/conv_geom_is2.py  -> writes IS2/converted/tris_for_rays.bin (for Blender BVHTree esc.npy -> sides.npy)
#   py -3 tools/conv_geom_is2.py         -> writes full 0..5.bin, tracks*.bin, Wreck0..5.bin, geom.json, lods.json, Wreck.json
import json, os, sys
from pathlib import Path
import numpy as np
ROOT = Path(__import__('os').environ['STEEL_ROOT'])
sys.path.insert(0, str(ROOT / 'tools'))
import meshoptimizer as mo
from glbinfo import load, acc, walk

SRC = ROOT / 'IS2' / 'source' / 'Native01.glb'
OUT = ROOT / 'IS2' / 'converted'
OUT.mkdir(parents=True, exist_ok=True)
AU = json.loads((OUT / 'atlas-uv.json').read_text())
ATLAS = {int(k): (int(round(v['offset'][0] * 4096)), int(round(v['offset'][1] * 4096)),
                  int(round(v['scale'][0] * 4096)), int(round(v['scale'][1] * 4096))) for k, v in AU.items()}
ATLAS[8] = 'net'
ATLAS[17] = 'track'
ATLAS[18] = 'track'

# Align IS-2 track contact center to Tiger/BF1 track contact center (+0.334)
OFF = np.array([0.0, 0.0, 0.34])

b, L, g = load(str(SRC))
piv = {}
def collect_piv(n, t, p):
    nm = n.get('name', '').split('#')[-1]
    if nm:
        piv[nm] = t[:3, 3].copy() + OFF
walk(g, collect_piv)

R = piv['bone_turret'].copy()
R[0] = 0.0
# Center trunnion X=0 at gun_barrel Y / gun_mask Z
TN = np.array([0.0, float(piv['gun_barrel'][1]), float(piv['gun_mask'][2])])
B_OLD = piv['mg_01'].copy()
B = B_OLD.copy()
H = np.array([0.0, 0.6882812, 0.02671135]) / 0.86

# Road wheel 1..5 -> Renault 10 road wheel slots; road wheel 6 -> slots 42(R)/41(L); return rollers -> slots 6,27(R)/11,8(L)
ROAD_R = [52, 50, 48, 46, 54, 42]
ROAD_L = [51, 49, 47, 45, 53, 41]
TOP_R = {'wheel_r_top_01': 6, 'wheel_r_top_02': 27, 'wheel_r_top_03': 6}
TOP_L = {'wheel_l_top_01': 11, 'wheel_l_top_02': 8, 'wheel_l_top_03': 11}
road = {}
for side, rparts in (('r', ROAD_R), ('l', ROAD_L)):
    for i, pn in enumerate(rparts):
        road[f'wheel_{side}_0{i+1}'] = (pn, piv[f'wheel_{side}_0{i+1}'])
for k, pn in list(TOP_R.items()) + list(TOP_L.items()):
    # Note: top_01 & top_03 share bone slot 6 / 11; wait - if top_03 shares pivot with top_01 it orbits!
    # So keep top_03 rotating around its own position OR put top_01, top_02 on slots 6/27 (11/8) and bind top_03 to hull 37 (or road 42/41? top_03 has small diameter).
    pass
# Better: road wheels 1..6 get unique spinning parts 52,50,48,46,54,42 (R) and 51,49,47,45,53,41 (L) -> ALL 12 road wheels spin cleanly on their exact axles!
# For the 4 remaining wheel slots (6, 27 on R; 11, 8 on L), bind return rollers top_01 & top_02 to slots 6, 27 (R) and 11, 8 (L),
# and keep top_03 (smallest hidden rear roller under fender) stationary on hull bone 37 so nothing orbits off-axle!
road['wheel_r_top_01'] = (6, piv['wheel_r_top_01'])
road['wheel_r_top_02'] = (27, piv['wheel_r_top_02'])
road['wheel_l_top_01'] = (11, piv['wheel_l_top_01'])
road['wheel_l_top_02'] = (8, piv['wheel_l_top_02'])

WHEEL = {'wheel_l_front': 33, 'wheel_r_front': 34, 'wheel_r_drive': 35, 'wheel_l_drive': 36}
partpos = {0: TN, 1: TN, 29: R, 43: B, 37: H, 44: H}
for k, v in WHEEL.items():
    partpos[v] = piv[k]
for k, (pn, p) in road.items():
    partpos[pn] = p

GUN_RECOIL = {'gun_barrel'}
GUN_MANTLET = {'gun_mask', 'mg_twin_01'}
HULLMG = {'mg_01'}

def fold_uv_tris(x, f, nrm, tan, uv):
    u0, v0 = uv[:, 0].copy(), uv[:, 1].copy()
    fu = np.where((u0 < -0.001) | (u0 > 1.001), u0 - np.floor(u0), u0)
    fv = np.where((v0 < -0.001) | (v0 > 1.001), v0 - np.floor(v0), v0)
    Tu, Tv = u0[f], v0[f]
    cross = (np.floor(Tu.min(1)) != np.floor(Tu.max(1))) | (np.floor(Tv.min(1)) != np.floor(Tv.max(1)))
    if cross.any():
        fu = u0 - np.floor(u0)
        fv = v0 - np.floor(v0)
        dup = {}
        old_f = f.copy()
        for ti in np.where(cross)[0]:
            ru, rv = fu[old_f[ti]], fv[old_f[ti]]
            ua = ru.copy(); ua[ru < 0.5] += 1.0
            ub = ru.copy(); ub[ru >= 0.5] -= 1.0
            useAu = (ua.max() - 1.0) <= -ub.min()
            va = rv.copy(); va[rv < 0.5] += 1.0
            vb = rv.copy(); vb[rv >= 0.5] -= 1.0
            useAv = (va.max() - 1.0) <= -vb.min()
            for ci in range(3):
                v = int(old_f[ti, ci])
                tu = fu[v] + (1.0 if (useAu and fu[v] < 0.5) else (-1.0 if ((not useAu) and fu[v] >= 0.5) else 0.0))
                tv = fv[v] + (1.0 if (useAv and fv[v] < 0.5) else (-1.0 if ((not useAv) and fv[v] >= 0.5) else 0.0))
                if abs(tu - fu[v]) > 1e-6 or abs(tv - fv[v]) > 1e-6:
                    k = (v, round(float(tu), 5), round(float(tv), 5))
                    if k not in dup:
                        dup[k] = len(x)
                        x = np.vstack([x, x[v:v+1]])
                        nrm = np.vstack([nrm, nrm[v:v+1]])
                        tan = np.vstack([tan, tan[v:v+1]])
                        uv = np.vstack([uv, uv[v:v+1]])
                        fu = np.append(fu, tu)
                        fv = np.append(fv, tv)
                    f[ti, ci] = dup[k]
    uv = np.column_stack([fu, fv])
    return x, f, nrm, tan, uv

def wsimp(p, f, keep, err):
    idx = f.astype(np.uint32).ravel()
    dst = np.zeros_like(idx)
    pos = np.ascontiguousarray(p['x'], dtype=np.float32)
    n = mo.simplify(dst, idx, pos, target_index_count=max(12, int(len(idx) * keep)) // 3 * 3, target_error=err, options=0)
    r = dst[:n].reshape(-1, 3).astype(np.int64)
    return r[(r[:, 0] != r[:, 1]) & (r[:, 1] != r[:, 2]) & (r[:, 0] != r[:, 2])]

def retan(x, f, n, uv, src_t):
    q = x[f]; w = uv[f]
    e1 = q[:, 1] - q[:, 0]; e2 = q[:, 2] - q[:, 0]
    d1 = w[:, 1] - w[:, 0]; d2 = w[:, 2] - w[:, 0]
    r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    ok = np.abs(r) > 1e-12
    rs = np.where(ok, r, 1.0)
    T = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / rs[:, None]
    B = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / rs[:, None]
    nf = n[f].mean(1)
    h = np.where((np.cross(nf, T) * B).sum(1) < 0, -1, 1)
    area = np.linalg.norm(np.cross(e1, e2), axis=1)
    Tn = T / (np.linalg.norm(T, axis=1, keepdims=True) + 1e-20) * area[:, None]
    key = {}; nx = []; acc_t = []
    hv = np.repeat(h[:, None], 3, 1)
    for k in np.where(~ok)[0]:
        hv[k] = 0
    newf = np.empty_like(f)
    def get(v, s):
        kk = (v, s)
        if kk not in key:
            key[kk] = len(nx); nx.append((v, s)); acc_t.append(np.zeros(3))
        return key[kk]
    for k in range(len(f)):
        for c in range(3):
            if hv[k, c]:
                newf[k, c] = get(int(f[k, c]), int(hv[k, c]))
                acc_t[newf[k, c]] += Tn[k] if ok[k] else 0
    for k in np.where(~ok)[0]:
        for c in range(3):
            v = int(f[k, c])
            newf[k, c] = key.get((v, 1), key.get((v, -1), None)) if ((v, 1) in key or (v, -1) in key) else get(v, 1)
    src = np.array([v for v, s in nx])
    sg = np.array([s for v, s in nx], float)
    t = np.array(acc_t); nn = n[src]
    t = t - nn * (t * nn).sum(1, keepdims=True)
    bad = np.linalg.norm(t, axis=1) < 1e-12
    if bad.any():
        st = src_t[src[bad], :3]; st = st - nn[bad] * (st * nn[bad]).sum(1, keepdims=True)
        alt = np.cross(nn[bad], np.where(np.abs(nn[bad][:, :1]) < 0.9, [[1, 0, 0]], [[0, 1, 0]]))
        st = np.where(np.linalg.norm(st, axis=1, keepdims=True) > 1e-6, st, alt)
        t[bad] = st
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    tan = np.hstack([t, sg[:, None]])
    agree = ((src_t[src, :3] * t).sum(1) > 0) & (src_t[src, 3] == sg)
    return x[src], newf, n[src], uv[src], tan, float(agree.mean())

DUMP = [] if os.environ.get('DUMP') else None
SIDES = None if DUMP is not None else np.load(OUT / 'sides.npy')
SIDES_AT = [0]
FLIPSTAT = [0, 0]

parts = []
net_parts = []
tracks = {}
retan_report = []

def cb(n, t, path):
    if 'mesh' not in n:
        return
    nm = n.get('name', '').split('#')[-1]
    path_names = [p.split('#')[-1] for p in path]
    if nm in GUN_RECOIL:
        bone = 0
    elif nm in GUN_MANTLET:
        bone = 1
    elif nm in HULLMG:
        bone = 37
    elif 'bone_turret' in path_names or nm == 'bone_turret':
        bone = 29
    elif nm in road:
        bone = road[nm][0]
    elif nm in WHEEL:
        bone = WHEEL[nm]
    else:
        bone = 37

    M = t[:3, :3]; Nm = np.linalg.inv(M).T
    for pr in g['meshes'][n['mesh']]['primitives']:
        m = pr['material']
        dst = ATLAS[m]
        a = {k: acc(b, L, g, v).astype(float) for k, v in pr['attributes'].items()}
        x = a['POSITION'] @ M.T + t[:3, 3] + OFF
        nrm = a['NORMAL'] @ Nm.T; nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-12
        tan = a['TANGENT'].copy(); tan[:, :3] = tan[:, :3] @ M.T
        tan[:, :3] /= np.linalg.norm(tan[:, :3], axis=1, keepdims=True) + 1e-12
        if np.linalg.det(M) < 0:
            tan[:, 3] *= -1
        f = acc(b, L, g, pr['indices']).reshape(-1, 3).astype(np.int64)
        u0, inv0 = np.unique(f, return_inverse=True)
        f = inv0.reshape(-1, 3)
        x = x[u0]; nrm = nrm[u0]; tan = tan[u0]; uv = a['TEXCOORD_0'][u0].copy()

        if nm == 'wheel_r_front':
            keep_f = ((x[:, 2] - OFF[2]) >= 2.68)[f].all(1)
            if not keep_f.all():
                f = f[keep_f]
                if not len(f):
                    continue
                u1, inv1 = np.unique(f, return_inverse=True)
                f = inv1.reshape(-1, 3)
                x = x[u1]; nrm = nrm[u1]; tan = tan[u1]; uv = uv[u1]

        if nm in ('ex_decor_30', 'ex_decor_36') and m == 11:
            z_glb = x[:, 2] - OFF[2]
            _, w_inv = np.unique(np.round(x, 4), axis=0, return_inverse=True)
            par = list(range(int(w_inv.max()) + 1))
            def _find(v):
                while par[v] != v:
                    par[v] = par[par[v]]
                    v = par[v]
                return v
            for va, vc, ve in w_inv[f]:
                ra, rc, re = _find(int(va)), _find(int(vc)), _find(int(ve))
                par[rc] = ra; par[re] = ra
            roots = np.array([_find(int(v)) for v in w_inv])
            keep_v = np.ones(len(x), dtype=bool)
            for r in np.unique(roots):
                sel = roots == r
                zs = z_glb[sel]
                if zs.min() <= -2.60 or zs.max() >= -0.65 or np.ptp(zs) >= 0.25:
                    keep_v[sel] = False
            keep_f = keep_v[f].all(1)
            if not keep_f.all():
                f = f[keep_f]
                if not len(f):
                    continue
                u1, inv1 = np.unique(f, return_inverse=True)
                f = inv1.reshape(-1, 3)
                x = x[u1]; nrm = nrm[u1]; tan = tan[u1]; uv = uv[u1]

        q = x[f]
        score = (np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]) * nrm[f[:, 0]]).sum(1)
        if np.median(score) < 0:
            f = f[:, ::-1].copy()

        if dst == 'track':
            f = f[:, ::-1].copy(); nrm = -nrm; uv = uv * [1, -1]
            x, f, nrm, uv, tan, _ = retan(x, f, nrm, uv, tan)
            q = x[f]
            assert (np.cross(q[:, 0], q[:, 1]) * q[:, 2]).sum() > 0, f'{nm} track still inside out'
            tracks[nm] = (x, f, nrm, tan, uv)
            continue

        if dst == 'net':
            # WovenMetal alpha-cutout wire-mesh screens: NEVER merge into opaque atlas!
            # Keep original wrap UVs; emit double-sided faces so screens remain visible from both sides
            if DUMP is not None:
                continue
            nv = len(x)
            x2 = np.vstack([x, x])
            n2 = np.vstack([nrm, -nrm])
            t2 = np.vstack([tan, tan])
            u2 = np.vstack([uv, uv])
            f2 = np.vstack([f, (f[:, ::-1] + nv)])
            x2, f2, n2, u2, t2, ag = retan(x2, f2, n2, u2, t2)
            net_parts.append(dict(name=nm, bone=bone, x=x2, f=f2, n=n2, tan=t2, uv=u2, size=float(np.linalg.norm(np.ptp(x2, axis=0)))))
            continue

        # Ray test for double-sided source opaque meshes (note: track & net excluded from SIDES)
        k0 = SIDES_AT[0]; SIDES_AT[0] += len(f)
        if DUMP is not None:
            DUMP.append(x[f].astype(np.float32))
            continue
        sd = SIDES[k0:k0 + len(f)]; assert len(sd) == len(f)
        fl = np.where(sd > 0)[0]
        if len(fl):
            nv = len(x); used = np.unique(f[fl]); remap = np.full(nv, -1); remap[used] = nv + np.arange(len(used))
            x = np.vstack([x, x[used]]); nrm = np.vstack([nrm, -nrm[used]])
            tan = np.vstack([tan, tan[used]]); uv = np.vstack([uv, uv[used]])
            back = remap[f[fl]][:, ::-1]
            f = np.vstack([f[sd != 1], back])
            FLIPSTAT[0] += int((sd == 1).sum()); FLIPSTAT[1] += int((sd == 2).sum())

        X0, Y0, W, Hh = dst
        if uv.min() < -0.01 or uv.max() > 1.01:
            x, f, nrm, tan, uv = fold_uv_tris(x, f, nrm, tan, uv)
        uv = np.clip(uv, 0.002, 0.998)
        uv = (uv * [W, Hh] + [X0, Y0]) / 4096.0
        nv0 = len(x)
        x, f, nrm, uv, tan, ag = retan(x, f, nrm, uv, tan)
        retan_report.append((nm, m, nv0, len(x), round(ag, 3)))
        parts.append(dict(name=nm, bone=bone, x=x, f=f, n=nrm, tan=tan, uv=uv, size=float(np.linalg.norm(np.ptp(x, axis=0)))))

walk(g, cb)
if DUMP is not None:
    T = np.concatenate(DUMP)
    (OUT / 'tris_for_rays.bin').write_bytes(T.tobytes())
    print('Dumped tris_for_rays.bin:', len(T))
    raise SystemExit(0)

assert SIDES_AT[0] == len(SIDES), (SIDES_AT, len(SIDES))
print('sides: flipped', FLIPSTAT[0], 'doubled', FLIPSTAT[1], 'of', len(SIDES))
ra = np.array([r[2] for r in retan_report]); rb = np.array([r[3] for r in retan_report]); rg = np.array([r[4] for r in retan_report])
print('tangents rebuilt: vertices', ra.sum(), '->', rb.sum(), 'agreement %.3f' % ((rg * rb).sum() / rb.sum()))

LODS = [
    (1.0,  0.0,  0.0,  1),
    (0.45, 0.0,  0.01, 1),
    (0.30, 0.0,  0.02, 1),
    (0.18, 0.12, 0.04, 0),
    (0.10, 0.25, 0.08, 0),
    (0.06, 0.40, 0.15, 0),
]

def pack_verts(p, u, f, lod, v_off):
    bone = p['bone']
    if bone == 37 and lod < 4:
        bone = 44
    loc = p['x'][u] - partpos[bone]
    v = np.ones((len(u), 18), dtype='<f2')
    v[:, :3] = loc; v[:, 3] = p['tan'][u, 3]
    v[:, 4:6] = 0; v.view('<u2')[:, 4] = bone
    v[:, 6:9] = p['n'][u]; v[:, 10:13] = p['tan'][u, :3]
    v[:, 14:16] = p['uv'][u]; v[:, 16:] = p['uv'][u]
    assert abs(v[:, :3].astype(float) - loc).max() < 0.005, (p['name'], abs(v[:, :3].astype(float) - loc).max())
    return v, f + v_off

report = []
for lod, (keep, small, err, lock) in enumerate(LODS):
    # Sec[0] = net_parts (ObjectAlphaPreset_CS+NMA, bone 29, no decimation so screens stay crisp!)
    vs0, fs0, off0 = [], [], 0
    for p in net_parts:
        f = p['f']
        u, inv = np.unique(f, return_inverse=True); f = inv.reshape(-1, 3)
        v, f2 = pack_verts(p, u, f, lod, off0)
        vs0.append(v); fs0.append(f2); off0 += len(u)
    v0 = np.vstack(vs0); f0 = np.vstack(fs0)

    # Sec[1] = opaque parts (main pass + depth/shadow passes sec[4,5])
    vs1, fs1, off1 = [], [], 0
    for p in parts:
        if p['size'] < small:
            continue
        f = p['f']
        if keep < 1 and len(f) > 60 and not lock:
            f = wsimp(p, f, keep, err)
            if not len(f): continue
        elif keep < 1 and len(f) > 60:
            idx = f.astype(np.uint32).ravel(); dst = np.zeros_like(idx)
            pos = np.ascontiguousarray(p['x'], dtype=np.float32)
            n = mo.simplify(dst, idx, pos, target_index_count=max(60, int(len(idx) * keep)) // 3 * 3,
                            target_error=err, options=mo.SIMPLIFY_LOCK_BORDER if lock else 0)
            f = dst[:n].reshape(-1, 3).astype(np.int64)
            if not len(f): continue
        u, inv = np.unique(f, return_inverse=True); f = inv.reshape(-1, 3)
        v, f2 = pack_verts(p, u, f, lod, off1)
        vs1.append(v); fs1.append(f2); off1 += len(u)
    v1 = np.vstack(vs1); f1 = np.vstack(fs1)

    tot_v = len(v0) + len(v1)
    ix = 4 if tot_v > 65535 else 2
    assert f0.max() < len(v0) and f1.max() < len(v1)
    assert np.isfinite(v0.astype(float)).all() and np.isfinite(v1.astype(float)).all()
    # Layout in chunk:
    #   Main VB: [sec0 main (len(v0)*36)] + [sec1 main (len(v1)*36)]
    #   Depth VB: [sec1 depth (len(v1)*12)] (sec0 alpha screens omitted from opaque depth pass)
    #   Main IB: [sec0 main (len(f0)*3*ix)] + [sec1 main (len(f1)*3*ix)]
    #   Depth IB: [sec1 depth (len(f1)*3*ix)]
    vb = v0.tobytes() + v1.tobytes() + v1[:, :6].tobytes()
    ib = f0.astype(f'<u{ix}').tobytes() + f1.astype(f'<u{ix}').tobytes() + f1.astype(f'<u{ix}').tobytes()
    vb += bytes(-len(vb) % 16); ib += bytes(-len(ib) % 16)
    (OUT / f'{lod}.bin').write_bytes(vb + ib)
    rep = dict(
        vertices=len(v1), triangles=len(f1),
        net_vertices=len(v0), net_triangles=len(f0),
        total_vertices=tot_v, width=ix,
        vsize=len(vb), isize=len(ib),
        sec0_voff=0, sec0_start=0,
        sec1_voff=len(v0) * 36, sec1_start=len(f0) * 3,
        depth_voff=(len(v0) + len(v1)) * 36, depth_start=(len(f0) + len(f1)) * 3,
    )
    report.append(rep)
    print(f'lod {lod}: opaque=({len(v1)}, {len(f1)}) net=({len(v0)}, {len(f0)}) ix={ix}')
(OUT / 'lods.json').write_text(json.dumps(report, indent=2))

# Tracks (use native track_l / track_r so staggered right roadwheel & front idler wrap cleanly)
TX = (tracks['track_l'][0][:, 0].min() + tracks['track_l'][0][:, 0].max()) / 2.0
tj = None
for nm, fn, cx in (('track_l', 'tracks.bin', TX), ('track_r', 'tracks_r.bin', -TX)):
    x, f, n, tan, uv = tracks[nm]
    x = x - [cx, 0, 0]
    N = len(x); assert N < 65536
    tan = tan.copy()
    u8 = np.zeros((N, 40), 'u1'); h = u8.view('<f2')
    h[:, :3] = x; h[:, 3] = tan[:, 3]; u8[:, 12:16] = [0, 0, 0, 255]
    h[:, 8:11] = n; h[:, 11] = 1; h[:, 12:15] = tan[:, :3]; h[:, 15] = 1; h[:, 16:18] = uv; h[:, 18:20] = uv
    d8 = np.zeros((N, 16), 'u1'); d8.view('<f2')[:, :3] = x; d8.view('<f2')[:, 3] = 1; d8[:, 12:16] = [0, 0, 0, 255]
    vb = u8.tobytes() + d8.tobytes(); vb += bytes(-len(vb) % 16)
    ib = f.astype('<u2').tobytes() * 2; ib += bytes(-len(ib) % 16)
    (OUT / fn).write_bytes(vb + ib)
    j = dict(vertices=N, triangles=len(f), vsize=len(vb), isize=len(ib))
    assert tj is None or tj == j
    tj = j
    print(nm, fn, j)
(OUT / 'tracks.json').write_text(json.dumps(tj))

allx = np.vstack([p['x'] for p in parts] + [p['x'] for p in net_parts] + [tracks[k][0] for k in tracks])
geom = dict(
    off=OFF.tolist(),
    turret=R.tolist(),
    trunnion=TN.tolist(),
    hullmg=B.tolist(),
    hullmg_src_pivot=B_OLD.tolist(),
    hull=H.tolist(),
    track_x=float(TX),
    muzzle_z=float(max(p['x'][:, 2].max() for p in parts if p['name'] == 'gun_barrel')),
    coax=piv['mg_twin_01'].tolist(),
    coax_tip_z=float(max(p['x'][:, 2].max() for p in parts if p['name'] == 'mg_twin_01')),
    hullmg_tip_z=float(max(p['x'][:, 2].max() for p in parts if p['name'] == 'mg_01')),
    parts={str(k): np.asarray(v).tolist() for k, v in partpos.items()},
    bbox=[allx.min(0).tolist(), allx.max(0).tolist()],
    hull_bbox=[np.vstack([p['x'] for p in parts if p['bone'] in (37, 43)]).min(0).tolist(),
               np.vstack([p['x'] for p in parts if p['bone'] in (37, 43)]).max(0).tolist()],
    turret_bbox=[np.vstack([p['x'] for p in parts if p['bone'] == 29] + [p['x'] for p in net_parts]).min(0).tolist(),
                 np.vstack([p['x'] for p in parts if p['bone'] == 29] + [p['x'] for p in net_parts]).max(0).tolist()],
    track_bbox=[tracks['track_l'][0].min(0).tolist(), tracks['track_l'][0].max(0).tolist()],
)
(OUT / 'geom.json').write_text(json.dumps(geom, indent=1))
print('bbox', allx.min(0).round(3), allx.max(0).round(3))

# Wreck LODs (hull + running gear + tracks, scorched atlas)
DARK = np.array([100, 100]) / 4096.0
wparts = [p for p in parts if p['bone'] not in (0, 1, 29)]
tl = tracks['track_l']; tr_ = tracks['track_r']
for nm, (x, f, n, tan, uv) in (('track_l', tl), ('track_r', tr_)):
    wparts.append(dict(name=nm, bone=37, x=x, f=f, n=n, tan=tan, uv=np.tile(DARK, (len(x), 1)), size=9.0))
WL = [(0.35, 0.01), (0.25, 0.02), (0.15, 0.03), (0.10, 0.05), (0.06, 0.08), (0.04, 0.12)]
wrep = []
def wbuild(keep, err):
    vs, fs, off = [], [], 0
    for p in wparts:
        f = p['f']
        if len(f) > 40:
            f = wsimp(p, f, keep, err)
            if not len(f): continue
        u, inv = np.unique(f, return_inverse=True); f = inv.reshape(-1, 3)
        v = np.zeros((len(u), 16), '<f2')
        v[:, :3] = p['x'][u]; v[:, 3] = p['tan'][u, 3]
        v[:, 4:7] = p['n'][u]; v[:, 7] = 1
        v[:, 8:11] = p['tan'][u, :3]; v[:, 11] = 1
        v[:, 12:14] = p['uv'][u]; v[:, 14:16] = p['uv'][u]
        vs.append(v); fs.append(f + off); off += len(u)
    return np.vstack(vs), np.vstack(fs)

for lod, (keep, err) in enumerate(WL):
    v, f = wbuild(keep, err)
    while len(v) >= 60000:
        keep *= 0.8; err *= 1.3; v, f = wbuild(keep, err)
    N = len(v)
    d = np.ones((N, 4), '<f2'); d[:, :3] = v[:, :3]
    vb = v.tobytes(); dvo = len(vb); vb += d.tobytes(); vb += bytes(-len(vb) % 16)
    ib = f.astype('<u2').tobytes(); dsi = len(f) * 3; ib += f.astype('<u2').tobytes(); ib += bytes(-len(ib) % 16)
    (OUT / f'Wreck{lod}.bin').write_bytes(vb + ib)
    x = v[:, :3].astype(float)
    wrep.append(dict(lod=lod, vertices=N, triangles=len(f), width=2, vsize=len(vb), isize=len(ib),
                     depthVertices=N, depthVertexOffset=dvo, depthStartIndex=dsi,
                     bounds=[(x.min(0) - 0.01).tolist(), (x.max(0) + 0.01).tolist()]))
    print('wreck', lod, N, len(f))
(OUT / 'Wreck.json').write_text(json.dumps(wrep, indent=1))
