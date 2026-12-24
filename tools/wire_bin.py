# 把转换出来的 .bin（LOD）按部件原点还原成世界坐标，画侧视线框，用来和源模型对比。
# 用法: python tools/wire_bin.py <converted dir> <lod> <out.png> [m_per_px]
import sys, json
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

D, LOD, out = Path(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
MPP = float(sys.argv[4]) if len(sys.argv) > 4 else 0.012
G = json.load(open(D / 'geom.json')); P = {int(k): np.array(v) for k, v in G['parts'].items()}
J = json.load(open(D / 'lods.json'))[LOD]; raw = open(D / ('%d.bin' % LOD), 'rb').read()
v = np.frombuffer(raw[:J['vertices'] * 36], '<f2').reshape(-1, 18).astype(np.float32)
bone = np.frombuffer(raw[:J['vertices'] * 36], '<u2').reshape(-1, 18)[:, 4]
f = np.frombuffer(raw[J['vsize']:J['vsize'] + J['triangles'] * 3 * J['width']], '<u%d' % J['width']).astype(np.uint32).reshape(-1, 3)
x = v[:, :3] + np.array([P[int(b)] for b in bone], dtype=np.float32)
q = x[f][:, :, [2, 1]]
segs = np.concatenate([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 0]]])
mn = segs.reshape(-1, 2).min(0); mx = segs.reshape(-1, 2).max(0)
W = int(np.ceil((mx[0] - mn[0]) / MPP)) + 21; H = int(np.ceil((mx[1] - mn[1]) / MPP)) + 21
im = Image.new('RGB', (W, H), (16, 18, 22)); d = ImageDraw.Draw(im)
def PT(p): return ((p[0] - mn[0]) / MPP + 10, H - 10 - (p[1] - mn[1]) / MPP)
for a, c in segs:
    d.line([PT(a), PT(c)], fill=(255, 190, 120), width=1)
im.save(out)
print(out, W, 'x', H, 'tri', len(f), 'verts', len(v), 'bbox', np.round(mn, 2), np.round(mx, 2))
