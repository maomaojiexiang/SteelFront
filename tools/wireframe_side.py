# 侧视线框图：把 GLB 的三角网格按侧视投影画成线框，用来直观比较面数密度。
# 用法: python tools/wireframe_side.py <glb> <out.png> [m_per_px]
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'ref' / 't34_toolchain'))
import numpy as np
from PIL import Image, ImageDraw
from glbinfo import load, acc, walk

fn, out = sys.argv[1], sys.argv[2]
MPP = float(sys.argv[3]) if len(sys.argv) > 3 else 0.01      # 米/像素

b, L, g = load(fn)
segs = []
def cb(n, t, p):
    if 'mesh' not in n:
        return
    for pr in g['meshes'][n['mesh']]['primitives']:
        x = acc(b, L, g, pr['attributes']['POSITION']).astype(float) @ t[:3, :3].T + t[:3, 3]
        f = acc(b, L, g, pr['indices']).reshape(-1, 3).astype(np.int64)
        q = x[f]                                       # n,3,3
        for a in (0, 1):
            e = np.concatenate([q[:, [a, a + 1]], q[:, [(a + 1) % 3, a]]], 0)
            segs.append(e[:, :, [2, 1]])               # 侧视: z -> 横, y -> 竖
walk(g, cb)
S = np.concatenate(segs)                               # n,2,2
mn = S.reshape(-1, 2).min(0); mx = S.reshape(-1, 2).max(0)
W = int(np.ceil((mx[0] - mn[0]) / MPP)) + 21; H = int(np.ceil((mx[1] - mn[1]) / MPP)) + 21
im = Image.new('RGB', (W, H), (16, 18, 22)); d = ImageDraw.Draw(im)
def P(q):
    return ((q[0] - mn[0]) / MPP + 10, H - 10 - (q[1] - mn[1]) / MPP)
for a, c in S:
    d.line([P(a), P(c)], fill=(120, 190, 255), width=1)
im.save(out)
print(out, W, 'x', H, 'tri', len(S) // 3, 'bbox', np.round(mn, 2), np.round(mx, 2))
