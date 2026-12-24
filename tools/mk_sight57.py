# v0.5705 T-34-57 gunner sight: TMFD-14 picture (Art57-R2 tmfd_14_2/Ink.svg) as geometry in the tiger's scope mesh (same tool as T-34-85 v0.3405).
# Keeps the tiger sections 0-2 and the black frame (section 3, z=.5) byte for byte; replaces only the tiger TZF9 ink (z=.498).
# usage: mk_sight.py <tiger scope.json> <tiger scope.bin> <Ink.svg> <out dir>
import sys, re, json, math
from pathlib import Path
import numpy as np, mapbox_earcut as ec
from fontTools.ttLib import TTFont
from fontTools.pens.basePen import BasePen
sj, sb, svg, out = sys.argv[1:5]; out = Path(out); out.mkdir(parents=True, exist_ok=True)
J = json.load(open(sj)); B = open(sb, 'rb').read(); vs = J['vsize']; V = B[:vs]; I = np.frombuffer(B[vs:], dtype='<u2')
S = J['sections']; assert S[3][1] == 21510 and S[3][2] == 115328 and len(V) == S[3][2] + S[3][3] * 32
n3 = S[3][3]; raw3 = np.frombuffer(V[S[3][2]:], dtype=np.uint8).reshape(n3, 32)
h3 = raw3.view('<f2').reshape(n3, 16); tri3 = I[S[3][1]:S[3][1] + S[3][0] * 3].reshape(-1, 3)
frame_v = h3[:, 2] > np.float16(.499)                         # black surround, z=.5
ftri = tri3[frame_v[tri3].all(1)]; assert len(ftri) and not (frame_v[tri3].any(1) & ~frame_v[tri3].all(1)).any()
R = float(np.hypot(h3[frame_v, 0].astype(float), h3[frame_v, 1].astype(float)).min())   # .0902: inner edge of the frame
tmpl = raw3[~frame_v][0].copy()                                # ink vertex: normal/tangent/uv as the tiger ink
k = R / 983.0                                                  # Art85-R4 mask is fully dark at r .96*1024 px
txt = open(svg, encoding='utf-8').read()
d = re.search(r'<path d="([^"]+)"[^>]*stroke-width="([\d.]+)"', txt); W = float(d.group(2))
segs = [tuple(map(float, m)) for m in re.findall(r'M([-\d.]+) ([-\d.]+)L([-\d.]+) ([-\d.]+)', d.group(1))]
tris = []                                                     # in svg px, y down
def poly_tris(pts, holes=()):
    allp = [pts] + list(holes); flat = np.array([p for c in allp for p in c], dtype=np.float64)
    ends = np.cumsum([len(c) for c in allp]).astype(np.uint32)
    ix = ec.triangulate_float64(flat, ends)
    for a, b, c in ix.reshape(-1, 3): tris.append((flat[a], flat[b], flat[c]))
for x0, y0, x1, y1 in segs:                                    # stroke + round caps
    dx, dy = x1 - x0, y1 - y0; L = math.hypot(dx, dy); ux, uy = dx / L, dy / L; nx, ny = -uy * W / 2, ux * W / 2
    poly_tris([(x0 + nx, y0 + ny), (x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x0 - nx, y0 - ny)])
    for cx, cy in ((x0, y0), (x1, y1)): poly_tris([(cx + W / 2 * math.cos(a), cy + W / 2 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 12, endpoint=False)])
font = TTFont('C:/Windows/Fonts/arial.ttf')   # 57: Windows font path
GS = font.getGlyphSet(); CM = font.getBestCmap(); UPM = font['head'].unitsPerEm; exec('gs=GS;cmap=CM;upm=UPM')
class Flat(BasePen):
    def __init__(s, gs): super().__init__(gs); s.cs = []; s.c = None
    def _moveTo(s, p): s.c = [p]
    def _lineTo(s, p): s.c.append(p)
    def _curveToOne(s, p1, p2, p3):
        p0 = s.c[-1]
        for t in np.linspace(0, 1, 7)[1:]: s.c.append(tuple((1 - t) ** 3 * np.array(p0) + 3 * (1 - t) ** 2 * t * np.array(p1) + 3 * (1 - t) * t * t * np.array(p2) + t ** 3 * np.array(p3)))
    def _qCurveToOne(s, p1, p2):
        p0 = s.c[-1]
        for t in np.linspace(0, 1, 6)[1:]: s.c.append(tuple((1 - t) ** 2 * np.array(p0) + 2 * (1 - t) * t * np.array(p1) + t * t * np.array(p2)))
    def _closePath(s):
        if len(s.c) > 2: s.cs.append(s.c)
        s.c = None
    _endPath = _closePath
def area(c): c = np.array(c); return .5 * np.sum(c[:, 0] * np.roll(c[:, 1], -1) - np.roll(c[:, 0], -1) * c[:, 1])
def inside(p, c):
    c = np.array(c); x, y = p; n = 0
    for (x1, y1), (x2, y2) in zip(c, np.roll(c, -1, 0)):
        if (y1 > y) != (y2 > y) and x < x1 + (y - y1) * (x2 - x1) / (y2 - y1): n += 1
    return n % 2 == 1
nglyph = 0
fs = float(re.search(r'font-size="([\d.]+)"', txt).group(1)); sc = fs / upm
for x, y, s in re.findall(r'<text x="([-\d.]+)" y="([-\d.]+)">([^<]+)</text>', txt):
    x, y = float(x), float(y); names = [cmap[ord(ch)] for ch in s]
    adv = sum(font['hmtx'][g][0] for g in names) * sc; pen_x = x - adv / 2       # text-anchor middle
    for g in names:
        p = Flat(gs); gs[g].draw(p)
        cs = [[(pen_x + gx * sc, y - gy * sc) for gx, gy in c] for c in p.cs]     # svg y down
        outer = [c for c in cs if area(c) < 0]; holes = [c for c in cs if area(c) >= 0]   # truetype outer = clockwise (y up) -> negative after y flip? decide by containment below
        if not outer or not all(any(inside(h[0], o) for o in outer) for h in holes): outer, holes = holes, outer
        for o in outer: poly_tris(o, [h for h in holes if inside(h[0], o)])
        pen_x += font['hmtx'][g][0] * sc; nglyph += 1
P = np.array([[-x * k, -y * k] for t in tris for x, y in t])
nv = len(P); ink = np.repeat(tmpl[None], nv, 0); hv = ink.view('<f2').reshape(nv, 16)
hv[:, 0] = P[:, 0]; hv[:, 1] = P[:, 1]; hv[:, 2] = .498; hv[:, 3] = 1
fv = np.where(frame_v)[0]; remap = -np.ones(n3, int); remap[fv] = np.arange(len(fv))
nverts = len(fv) + nv; assert nverts < 65536
new3 = np.concatenate([raw3[fv], ink]); newtri = np.concatenate([remap[ftri], len(fv) + np.arange(nv).reshape(-1, 3)])
# ink is wound like the tiger ink? make every ink triangle face the same way as the tiger's
def wind(tv, hh): a = hh[tv[:, 0], :2].astype(float); b = hh[tv[:, 1], :2].astype(float); c = hh[tv[:, 2], :2].astype(float); return np.sign((b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0]))
tiger_w = np.sign(wind(tri3[~frame_v[tri3].any(1)], h3).sum()); nh = new3.view('<f2').reshape(nverts, 16)
w = wind(newtri, nh); flip = (w != tiger_w) & (w != 0); newtri[flip] = newtri[flip][:, [0, 2, 1]]
idx = np.concatenate([I[:S[3][1]], newtri.reshape(-1).astype('<u2')])
Vn = V[:S[3][2]] + new3.tobytes()
S2 = [list(s) for s in S]; S2[3] = [len(newtri), S[3][1], S[3][2], nverts]
Jn = dict(J, sections=S2, vsize=len(Vn), isize=len(idx) * 2)
open(out / 'scope.bin', 'wb').write(Vn + idx.tobytes()); json.dump(Jn, open(out / 'scope.json', 'w'))
print('frame R', round(R, 5), 'k', k, 'segments', len(segs), 'glyphs', nglyph, 'ink tris', len(tris), 'verts', nverts, 'tris3', len(newtri), 'flipped', int(flip.sum()), 'box', J['box'])
from PIL import Image, ImageDraw
im = Image.new('L', (1600, 1600), 235); dr = ImageDraw.Draw(im); Sc = 800 / .0627                # preview at the screen's half height (fov 14.3 at z .5)
for t in newtri:
    dr.polygon([(800 + float(nh[i, 0]) * Sc * 1.0, 800 - float(nh[i, 1]) * Sc) for i in t], fill=0)
im.save(out / 'sight_preview.png')
