# Generate BF1 gunner scope mesh (scope.bin / scope.json) for IS-2 TSh-17-2 (lines + Cyrillic/digit labels)
import json, math, re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'deps_earcut'))
import mapbox_earcut as ec
import numpy as np
from fontTools.pens.basePen import BasePen
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw

ROOT = Path(__import__('os').environ['STEEL_ROOT'])
car_dir = ROOT / 'IS2'
tig_dir = ROOT / 'ref' / 'tiger_ref' / 'converted-v54'
out = car_dir / 'converted'
out.mkdir(parents=True, exist_ok=True)

J = json.loads((tig_dir / 'scope.json').read_text())
B = (tig_dir / 'scope.bin').read_bytes()
vs = J['vsize']; V = B[:vs]; I = np.frombuffer(B[vs:], dtype='<u2')
S = J['sections']
assert S[3][1] == 21510 and S[3][2] == 115328 and len(V) == S[3][2] + S[3][3] * 32
n3 = S[3][3]
raw3 = np.frombuffer(V[S[3][2]:], dtype=np.uint8).reshape(n3, 32)
h3 = raw3.view('<f2').reshape(n3, 16)
tri3 = I[S[3][1]:S[3][1] + S[3][0] * 3].reshape(-1, 3)

frame_v = h3[:, 2] > np.float16(0.499)
ftri = tri3[frame_v[tri3].all(1)]
R = float(np.hypot(h3[frame_v, 0].astype(float), h3[frame_v, 1].astype(float)).min())
tmpl = raw3[~frame_v][0].copy()
k = R / 983.0

txt = (car_dir / 'Sight' / 'Ink.svg').read_text(encoding='utf-8')
d = re.search(r'<path d="([^"]+)"', txt)
sw = re.search(r'stroke-width="([\d.]+)"', txt)
W = float(sw.group(1)) if sw else 3.4
raw_segs = [tuple(map(float, m)) for m in re.findall(r'M([-\d.]+) ([-\d.]+)L([-\d.]+) ([-\d.]+)', d.group(1))]

R_CLIP = 980.0
def clip_circle(x0, y0, x1, y1, r=R_CLIP):
    dx, dy = x1 - x0, y1 - y0
    a = dx * dx + dy * dy
    if a < 1e-12: return None
    b = 2.0 * (x0 * dx + y0 * dy)
    c = x0 * x0 + y0 * y0 - r * r
    disc = b * b - 4.0 * a * c
    if disc <= 0: return None
    sd = math.sqrt(disc)
    t0 = max(0.0, (-b - sd) / (2.0 * a))
    t1 = min(1.0, (-b + sd) / (2.0 * a))
    if t1 <= t0 + 1e-6: return None
    return (x0 + t0 * dx, y0 + t0 * dy, x0 + t1 * dx, y0 + t1 * dy)

tris = []
def poly_tris(pts, holes=()):
    allp = [pts] + list(holes)
    flat = np.array([p for c in allp for p in c], dtype=np.float64)
    ends = np.cumsum([len(c) for c in allp]).astype(np.uint32)
    ix = ec.triangulate_float64(flat, ends)
    for a, b, c in ix.reshape(-1, 3):
        tris.append((flat[a], flat[b], flat[c]))

segs = [s for rs in raw_segs if (s := clip_circle(*rs)) is not None]
caps = set()
for x0, y0, x1, y1 in segs:
    dx, dy = x1 - x0, y1 - y0; L = math.hypot(dx, dy)
    if L < 1e-5: continue
    ux, uy = dx / L, dy / L; nx, ny = -uy * W / 2, ux * W / 2
    poly_tris([(x0 + nx, y0 + ny), (x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x0 - nx, y0 - ny)])
    for cx, cy in ((x0, y0), (x1, y1)):
        key = (round(cx, 2), round(cy, 2))
        if key not in caps:
            caps.add(key)
            poly_tris([(cx + W / 2 * math.cos(a), cy + W / 2 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 6, endpoint=False)])

font = TTFont('C:/Windows/Fonts/arialbd.ttf')
gs = font.getGlyphSet(); cmap = font.getBestCmap(); upm = font['head'].unitsPerEm
class Flat(BasePen):
    def __init__(s, gset): super().__init__(gset); s.cs = []; s.c = None
    def _moveTo(s, p): s.c = [p]
    def _lineTo(s, p): s.c.append(p)
    def _curveToOne(s, p1, p2, p3):
        p0 = s.c[-1]
        for t in np.linspace(0, 1, 7)[1:]:
            s.c.append(tuple((1 - t)**3*np.array(p0) + 3*(1 - t)**2*t*np.array(p1) + 3*(1 - t)*t*t*np.array(p2) + t**3*np.array(p3)))
    def _qCurveToOne(s, p1, p2):
        p0 = s.c[-1]
        for t in np.linspace(0, 1, 6)[1:]:
            s.c.append(tuple((1 - t)**2*np.array(p0) + 2*(1 - t)*t*np.array(p1) + t*t*np.array(p2)))
    def _closePath(s):
        if s.c and len(s.c) > 2: s.cs.append(s.c)
        s.c = None
    _endPath = _closePath

def area(c):
    c = np.array(c)
    return 0.5 * np.sum(c[:, 0] * np.roll(c[:, 1], -1) - np.roll(c[:, 0], -1) * c[:, 1])

def inside(p, c):
    c = np.array(c); x, y = p; n = 0
    for (x1, y1), (x2, y2) in zip(c, np.roll(c, -1, 0)):
        if (y1 > y) != (y2 > y) and x < x1 + (y - y1) * (x2 - x1) / (y2 - y1):
            n += 1
    return n % 2 == 1

fs = float(re.search(r'font-size="([\d.]+)"', txt).group(1)); sc = fs / upm
nglyph = 0
for x, y, s in re.findall(r'<text x="([-\d.]+)" y="([-\d.]+)">([^<]+)</text>', txt):
    x, y = float(x), float(y)
    if math.hypot(x, y) > R_CLIP - 40: continue
    names = [cmap[ord(ch)] for ch in s]
    adv = sum(font['hmtx'][gn][0] for gn in names) * sc; pen_x = x - adv / 2
    for gn in names:
        p = Flat(gs); gs[gn].draw(p)
        cs = [[(pen_x + gx * sc, y - gy * sc) for gx, gy in c] for c in p.cs]
        outer = [c for c in cs if area(c) < 0]; holes = [c for c in cs if area(c) >= 0]
        if not outer or not all(any(inside(h[0], o) for o in outer) for h in holes):
            outer, holes = holes, outer
        for o in outer:
            poly_tris(o, [h for h in holes if inside(h[0], o)])
        pen_x += font['hmtx'][gn][0] * sc; nglyph += 1

P = np.array([[-x * k, -y * k] for t in tris for x, y in t])
nv = len(P)
ink = np.repeat(tmpl[None], nv, 0)
hv = ink.view('<f2').reshape(nv, 16)
hv[:, 0] = P[:, 0]; hv[:, 1] = P[:, 1]; hv[:, 2] = 0.496; hv[:, 3] = 1
fv = np.where(frame_v)[0]; remap = -np.ones(n3, int); remap[fv] = np.arange(len(fv))
nverts = len(fv) + nv; assert nverts < 65536, nverts
new3 = np.concatenate([raw3[fv], ink])
newtri = np.concatenate([remap[ftri], len(fv) + np.arange(nv).reshape(-1, 3)])

def wind(tv, hh):
    a = hh[tv[:, 0], :2].astype(float); b = hh[tv[:, 1], :2].astype(float); c = hh[tv[:, 2], :2].astype(float)
    return np.sign((b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0]))

tiger_w = np.sign(wind(tri3[~frame_v[tri3].any(1)], h3).sum())
nh = new3.view('<f2').reshape(nverts, 16)
w = wind(newtri, nh); flip = (w != tiger_w) & (w != 0); newtri[flip] = newtri[flip][:, [0, 2, 1]]
idx = np.concatenate([I[:S[3][1]], newtri.reshape(-1).astype('<u2')])
Vn = V[:S[3][2]] + new3.tobytes()
S2 = [list(s) for s in S]; S2[3] = [len(newtri), S[3][1], S[3][2], nverts]
box = [-0.55, -0.30, 0.45, 0.55, 0.30, 0.55]
Jn = dict(J, sections=S2, vsize=len(Vn), isize=len(idx) * 2, box=box)
(out / 'scope.bin').write_bytes(Vn + idx.tobytes())
(out / 'scope.json').write_text(json.dumps(Jn))
print('IS2 TSh-17-2 scope:', 'segs', len(segs), 'glyphs', nglyph, 'verts', nverts, 'tris3', len(newtri))

im = Image.new('L', (1600, 1600), 235)
dr = ImageDraw.Draw(im)
Sc = 800 / 0.0627
for t in newtri:
    dr.polygon([(800 - float(nh[i, 0]) * Sc, 800 - float(nh[i, 1]) * Sc) for i in t], fill=0)
im.save(out / 'sight_preview.png')
