# Generate BF1 gunner scope mesh (scope.bin / scope.json) from PzIV Ink.svg
# Usage: py -3.14 tools/mk_sight_pziv.py <car_dir> <tiger_scope_dir>
import sys, re, json, math
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'deps_earcut'))
import numpy as np, mapbox_earcut as ec
from fontTools.ttLib import TTFont
from fontTools.pens.basePen import BasePen
from PIL import Image, ImageDraw

car_dir = Path(sys.argv[1])
tig_dir = Path(sys.argv[2])
sj = tig_dir / 'scope.json'
sb = tig_dir / 'scope.bin'
svg = car_dir / 'Sight' / 'Ink.svg'
out = car_dir / 'converted'
out.mkdir(parents=True, exist_ok=True)

J = json.load(open(sj))
B = open(sb, 'rb').read()
vs = J['vsize']
V = B[:vs]
I = np.frombuffer(B[vs:], dtype='<u2')
S = J['sections']
assert S[3][1] == 21510 and S[3][2] == 115328 and len(V) == S[3][2] + S[3][3] * 32
n3 = S[3][3]
raw3 = np.frombuffer(V[S[3][2]:], dtype=np.uint8).reshape(n3, 32)
h3 = raw3.view('<f2').reshape(n3, 16)
tri3 = I[S[3][1]:S[3][1] + S[3][0] * 3].reshape(-1, 3)

frame_v = h3[:, 2] > np.float16(.499)
ftri = tri3[frame_v[tri3].all(1)]
assert len(ftri) and not (frame_v[tri3].any(1) & ~frame_v[tri3].all(1)).any()
R = float(np.hypot(h3[frame_v, 0].astype(float), h3[frame_v, 1].astype(float)).min())
tmpl = raw3[~frame_v][0].copy()
k = R / 983.0

txt = open(svg, encoding='utf-8').read()
d = re.search(r'<path d="([^"]+)"', txt)
sw = re.search(r'stroke-width="([\d.]+)"', txt)
W = float(sw.group(1)) if sw else 3.4
raw_segs = [tuple(map(float, m)) for m in re.findall(r'M([-\d.]+) ([-\d.]+)L([-\d.]+) ([-\d.]+)', d.group(1))]

# Clip segments to circle r <= 980 px so long stadia lines never protrude past the black surround
R_CLIP = 980.0
def clip_circle(x0, y0, x1, y1, r=R_CLIP):
    dx, dy = x1 - x0, y1 - y0
    a = dx * dx + dy * dy
    if a < 1e-12:
        return None
    b = 2.0 * (x0 * dx + y0 * dy)
    c = x0 * x0 + y0 * y0 - r * r
    disc = b * b - 4.0 * a * c
    if disc <= 0:
        return None
    sd = math.sqrt(disc)
    t0 = max(0.0, (-b - sd) / (2.0 * a))
    t1 = min(1.0, (-b + sd) / (2.0 * a))
    if t1 <= t0 + 1e-6:
        return None
    return (x0 + t0 * dx, y0 + t0 * dy, x0 + t1 * dx, y0 + t1 * dy)

segs = []
for s in raw_segs:
    cs = clip_circle(*s)
    if cs is not None:
        segs.append(cs)

pts_list = []
idx_list = []
def add_poly(pts):
    base = len(pts_list)
    pts_list.extend(pts)
    for i in range(1, len(pts) - 1):
        idx_list.append((base, base + i, base + i + 1))

caps = set()
for x0, y0, x1, y1 in segs:
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    if L < 1e-5:
        continue
    ux, uy = dx / L, dy / L
    nx, ny = -uy * W / 2, ux * W / 2
    add_poly([(x0 + nx, y0 + ny), (x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x0 - nx, y0 - ny)])
    for cx, cy in ((x0, y0), (x1, y1)):
        key = (round(cx, 2), round(cy, 2))
        if key not in caps:
            caps.add(key)
            add_poly([(cx + W / 2 * math.cos(a), cy + W / 2 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 6, endpoint=False)])

# Negate x for game scope mirror (v0.3416 / v0.5706)
P = np.array([[-x * k, -y * k] for x, y in pts_list])
nv = len(P)
ink = np.repeat(tmpl[None], nv, 0)
hv = ink.view('<f2').reshape(nv, 16)
hv[:, 0] = P[:, 0]
hv[:, 1] = P[:, 1]
hv[:, 2] = .498
hv[:, 3] = 1
fv = np.where(frame_v)[0]
remap = -np.ones(n3, int)
remap[fv] = np.arange(len(fv))
nverts = len(fv) + nv
assert nverts < 65536, f'too many scope verts: {nverts}'

new3 = np.concatenate([raw3[fv], ink])
ink_tri = len(fv) + np.array(idx_list, dtype=int)
newtri = np.concatenate([remap[ftri], ink_tri])

def wind(tv, hh):
    a = hh[tv[:, 0], :2].astype(float)
    b = hh[tv[:, 1], :2].astype(float)
    c = hh[tv[:, 2], :2].astype(float)
    return np.sign((b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0]))

tiger_w = np.sign(wind(tri3[~frame_v[tri3].any(1)], h3).sum())
nh = new3.view('<f2').reshape(nverts, 16)
w = wind(newtri, nh)
flip = (w != tiger_w) & (w != 0)
newtri[flip] = newtri[flip][:, [0, 2, 1]]

idx = np.concatenate([I[:S[3][1]], newtri.reshape(-1).astype('<u2')])
Vn = V[:S[3][2]] + new3.tobytes()
S2 = [list(s) for s in S]
S2[3] = [len(newtri), S[3][1], S[3][2], nverts]
Jn = dict(J, sections=S2, vsize=len(Vn), isize=len(idx) * 2)
open(out / 'scope.bin', 'wb').write(Vn + idx.tobytes())
json.dump(Jn, open(out / 'scope.json', 'w'))
print(car_dir.name, 'raw_segs', len(raw_segs), 'clipped', len(segs), 'verts', nverts, 'tris3', len(newtri))

im = Image.new('L', (1600, 1600), 235)
dr = ImageDraw.Draw(im)
Sc = 800 / .0627
for t in newtri:
    dr.polygon([(800 + float(nh[i, 0]) * Sc, 800 - float(nh[i, 1]) * Sc) for i in t], fill=0)
im.save(out / 'sight_preview.png')
