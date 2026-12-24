# 只读：检查 57 GLB 的 UV0 范围是否已烘焙到图集象限，还是源空间（需按 atlas-uv.json 变换）
import sys, json
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'ref' / 't34_toolchain'))
import numpy as np
from glbinfo import load, acc, walk

fn = sys.argv[1]
atlas_uv = json.load(open(str(Path(fn).parent / 'textures' / 'atlas-uv.json')))
b, L, g = load(fn)
uv = {}
def cb(n, t, p):
    if 'mesh' not in n:
        return
    for pr in g['meshes'][n['mesh']]['primitives']:
        if 'TEXCOORD_0' not in pr['attributes']:
            continue
        m = pr.get('material')
        x = acc(b, L, g, pr['attributes']['TEXCOORD_0']).astype(float)
        a = uv.setdefault(m, [x.copy(), 0])
        if a[1]:
            a[0] = np.vstack([a[0], x])
        a[1] += 1
walk(g, cb)
print('mat  nPRIM   uv0 min                max                -> atlas rect')
for m in sorted(uv):
    x = uv[m][0]
    au = atlas_uv.get(str(m))
    if au:
        o = np.array(au['offset']); s = np.array(au['scale'])
        y = x * s + o
        rect = 'offset %s scale %s  -> x %.3f..%.3f y %.3f..%.3f' % (o.round(3), s.round(3), y[:, 0].min(), y[:, 0].max(), y[:, 1].min(), y[:, 1].max())
    else:
        rect = 'no atlas entry'
    print('%-4d %-6d %s %s  %s' % (m, uv[m][1], np.round(x.min(0), 3), np.round(x.max(0), 3), rect))
