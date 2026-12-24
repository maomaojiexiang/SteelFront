# T-34-57 v0.5706 hit volume review renderer (raycast heat maps, four views)
# usage: python render_hit57.py <pkl> <geom.json> <0.bin> <lods.json> <out_prefix>
import sys, json, pickle, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

pkl, geomf, bin0, lodsf, outpre = sys.argv[1:6]
D = pickle.load(open(pkl, 'rb'))
G = json.load(open(geomf))
pp = {int(k): np.asarray(v, float) for k, v in G['parts'].items()}

# ---- model triangles (LOD0) for silhouette ----
spec = json.load(open(lodsf))[0]
d = open(bin0, 'rb').read()
n = spec['vertices']
hf = np.frombuffer(d[:n * 36], dtype='<f2').reshape(n, 18).copy()
bone = hf.view('<u2')[:, 4].copy()
h = hf.astype(float)
W = np.zeros((n, 3))
for b in np.unique(bone):
    W[bone == b] = h[bone == b, :3] + pp.get(int(b), np.zeros(3))
ib = d[spec['vsize']:spec['vsize'] + spec['isize']]
ix = np.frombuffer(ib[:spec['triangles'] * 3 * 2], dtype='<u2').reshape(-1, 3).astype(int)
MT = W[ix]
# drop degenerate
MT = MT[np.linalg.norm(np.cross(MT[:, 1] - MT[:, 0], MT[:, 2] - MT[:, 0]), axis=1) > 1e-9]
# separate track meshes (not in 0.bin): stride 40+16? vb = N*40 + N*16, first 3 halfs = xyz local, centre +-track_x
import os
base = os.path.dirname(bin0)
tj = json.load(open(os.path.join(base, 'tracks.json')))
tx = float(G.get('track_x', (1.55 + 0.979) / 2))
for tfn, cx in (('tracks.bin', tx), ('tracks_r.bin', -tx)):
    tb = open(os.path.join(base, tfn), 'rb').read()
    N = tj['vertices']
    tv = np.frombuffer(tb[:N * 40], dtype='<f2').reshape(N, 20)[:, :3].astype(float) + np.array([cx, 0, 0])
    ti = np.frombuffer(tb[tj['vsize']:tj['vsize'] + tj['triangles'] * 6], dtype='<u2').reshape(-1, 3).astype(int)
    tt = tv[ti]
    tt = tt[np.linalg.norm(np.cross(tt[:, 1] - tt[:, 0], tt[:, 2] - tt[:, 0]), axis=1) > 1e-9]
    MT = np.concatenate([MT, tt])

# ---- hit volume triangles by group ----
COL = {'front': (39, 95, 200), 'side': (236, 140, 20), 'rear': (142, 62, 181),
       'tail': (225, 195, 30), 'track': (15, 160, 180), 'turret': (108, 108, 108),
       'gun': (20, 20, 20)}
PARTS = [(37, 'front'), (38, 'side'), (30, 'side'), (39, 'rear'), (40, 'rear'),
         (55, 'tail'), (56, 'tail'), (29, 'turret'), (31, 'turret'), (32, 'turret'),
         (57, 'track'), (58, 'track'), (0, 'gun'), (1, 'gun')]
TRI, GRP = [], []
for j, g in PARTS:
    V, F, T = D[j]
    if len(F) == 0:
        continue
    tr = V[np.asarray(F, int)]
    ok = np.linalg.norm(np.cross(tr[:, 1] - tr[:, 0], tr[:, 2] - tr[:, 0]), axis=1) > 1e-8
    tr = tr[ok]
    keys = np.round(tr.reshape(-1, 9), 3)
    TRI.append(tr)
    GRP.append(np.full(len(tr), list(COL).index(g)))
TRI = np.concatenate(TRI)
GRP = np.concatenate(GRP)
gname = list(COL)
N3 = np.cross(TRI[:, 1] - TRI[:, 0], TRI[:, 2] - TRI[:, 0])
N3 /= np.linalg.norm(N3, axis=1, keepdims=True) + 1e-12

VIEWS = [
    ('front', '从车头看（左为车体右侧）', (-1, 0, 0), (0, 1, 0), (0, 0, -1)),
    ('side', '从右侧看（右为车头）', (0, 0, 1), (0, 1, 0), (-1, 0, 0)),
    ('rear', '从车尾看', (1, 0, 0), (0, 1, 0), (0, 0, 1)),
    ('top', '从上往下看（右为车头）', (0, 0, 1), (-1, 0, 0), (0, -1, 0)),
]

def font(sz):
    try:
        return ImageFont.truetype('C:/Windows/Fonts/msyh.ttc', sz)
    except Exception:
        return ImageFont.load_default()

def render(view, label, right, up, vdir, Wp, Hp, scale):
    right = np.array(right, float); up = np.array(up, float); vdir = np.array(vdir, float)
    # model silhouette mask at low res
    img = Image.new('L', (Wp, Hp), 0)
    dr = ImageDraw.Draw(img)
    allp = np.concatenate([MT.reshape(-1, 3), TRI.reshape(-1, 3), W])
    u = allp @ right; v = allp @ up
    u0, u1 = u.min() - .25, u.max() + .25
    v0, v1 = v.min() - .25, v.max() + .25
    sx = (Wp - 1) / (u1 - u0); sy = (Hp - 1) / (v1 - v0)
    sc = min(sx, sy)
    cx = (u0 + u1) / 2; cy = (v0 + v1) / 2
    ox = Wp / 2; oy = Hp / 2
    def to_px(P):
        uu = P @ right; vv = P @ up
        return np.stack([ox + (uu - cx) * sc, oy - (vv - cy) * sc], 1)
    for t in MT:
        p = to_px(t)
        dr.polygon([tuple(p[0]), tuple(p[1]), tuple(p[2])], fill=255)
    model_mask = np.asarray(img) > 0

    # ray buffer grid: pixel centers <-> world u,v
    px = np.arange(Wp, dtype=float); py = np.arange(Hp, dtype=float)
    PX, PY = np.meshgrid(px, py)
    UW = cx + (PX - ox) / sc
    VW = cy - (PY - oy) / sc
    zbuf = np.full((Hp, Wp), np.inf)
    gbuf = np.full((Hp, Wp), -1, dtype=int)
    fbuf = np.zeros((Hp, Wp))
    for ti in range(len(TRI)):
        p = to_px(TRI[ti])
        x0 = max(int(np.floor(p[:, 0].min())) - 1, 0); x1 = min(int(np.ceil(p[:, 0].max())) + 1, Wp - 1)
        y0 = max(int(np.floor(p[:, 1].min())) - 1, 0); y1 = min(int(np.ceil(p[:, 1].max())) + 1, Hp - 1)
        if x1 < x0 or y1 < y0:
            continue
        ax, ay = p[0]; bx, by = p[1]; cx_, cy_ = p[2]
        den = (by - cy_) * (ax - cx_) + (cx_ - bx) * (ay - cy_)
        if abs(den) < 1e-9:
            continue
        subx = PX[y0:y1 + 1, x0:x1 + 1]; suby = PY[y0:y1 + 1, x0:x1 + 1]
        l1 = ((by - cy_) * (subx - cx_) + (cx_ - bx) * (suby - cy_)) / den
        l2 = ((cy_ - ay) * (subx - cx_) + (ax - cx_) * (suby - cy_)) / den
        l3 = 1 - l1 - l2
        m = (l1 >= -1e-6) & (l2 >= -1e-6) & (l3 >= -1e-6)
        if not m.any():
            continue
        dep = TRI[ti] @ vdir
        z = l1 * dep[0] + l2 * dep[1] + l3 * dep[2]
        zb = zbuf[y0:y1 + 1, x0:x1 + 1]; gb = gbuf[y0:y1 + 1, x0:x1 + 1]; fb = fbuf[y0:y1 + 1, x0:x1 + 1]
        upd = m & (z < zb - 1e-7)
        zb[upd] = z[upd]; gb[upd] = GRP[ti]; fb[upd] = abs(N3[ti] @ vdir)
    # build RGBA at lowres
    out = np.full((Hp, Wp, 3), 255, np.uint8)
    out[model_mask] = (222, 222, 222)
    cols = np.array([COL[g] for g in gname], float)
    hit = gbuf >= 0
    base = cols[gbuf[hit]]; fac = fbuf[hit][:, None]
    light = 255 + (base - 255) * .38
    colr = light + (base - light) * fac
    out[hit] = colr.clip(0, 255).astype(np.uint8)
    # magenta hatch on model but no hit
    unhit = model_mask & ~hit
    over = hit & ~model_mask
    print(view, 'model_px', int(model_mask.sum()), 'hit_px', int(hit.sum()),
          'unhit', int(unhit.sum()), '(%.1f%% of model)' % (100.0 * unhit.sum() / max(1, model_mask.sum())),
          'hit_outside', int(over.sum()))
    yy, xx = np.mgrid[0:Hp, 0:Wp]
    hatch = unhit & (((xx + yy) % 6) < 2)
    out[hatch] = (200, 60, 150)
    im = Image.fromarray(out).resize((Wp * scale, Hp * scale), Image.NEAREST)
    # label
    dr = ImageDraw.Draw(im)
    dr.text((12 * scale // 2, 10 * scale // 2), label, fill=(30, 30, 30), font=font(14 * scale // 2))
    return im

# legend
LW, LH = 1100, 90
leg = Image.new('RGB', (LW, LH), (255, 255, 255)); dr = ImageDraw.Draw(leg)
items = [('正面', COL['front']), ('侧面', COL['side']), ('后部（发动机）', COL['rear']),
         ('车尾', COL['tail']), ('履带', COL['track']), ('炮塔（含指挥塔）', COL['turret']),
         ('炮 / 机枪（不掉血）', COL['gun'])]
x = 14
f = font(20)
for name, c in items:
    dr.rectangle([x, 26, x + 26, 52], fill=c, outline=(80, 80, 80))
    tw = dr.textlength(name, font=f)
    dr.text((x + 34, 26), name, fill=(20, 20, 20), font=f)
    x += 34 + tw + 22
dr.text((14, 62), '深色 = 垂直打中；浅色 = 斜着擦过（会减伤）。浅灰 = 模型轮廓；洋红斜线 = 模型上有、但打不中。', fill=(70, 70, 70), font=font(13))
leg.save(outpre + '_legend.png')

for view, label, right, up, vdir in VIEWS:
    if view in ('side', 'top'):
        im = render(view, label, right, up, vdir, 520, 235, 3)
    else:
        im = render(view, label, right, up, vdir, 420, 250, 3)
    fn = outpre + '_' + view + '.png'
    im.save(fn)
    print(fn, im.size)
