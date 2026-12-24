# 只读检查 GLB：节点/网格/材质/双面标记/贴图/枢轴。不改任何东西。
# 用法: python tools\inspect_glb.py <glb> [--mats] [--nodes]
import sys, json, struct
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'ref' / 't34_toolchain'))
import numpy as np
from glbinfo import load, acc, walk

fn = sys.argv[1]
b, L, g = load(fn)
print('glb', Path(fn).name, 'json bytes', L)
print('nodes', len(g.get('nodes', [])), 'meshes', len(g.get('meshes', [])),
      'materials', len(g.get('materials', [])), 'images', len(g.get('images', [])),
      'textures', len(g.get('textures', [])))

mats = g.get('materials', [])
print('\n-- materials --')
for i, m in enumerate(mats):
    pbr = m.get('pbrMetallicRoughness', {})
    bc = pbr.get('baseColorTexture', {}).get('index')
    nm = m.get('normalTexture', {}).get('index')
    ao = m.get('occlusionTexture', {}).get('index')
    mr = pbr.get('metallicRoughnessTexture', {}).get('index')
    print('%-3d %-26s double=%-5s base=%-4s normal=%-4s ao=%-4s mr=%-4s alphaMode=%s' % (
        i, (m.get('name') or '?')[:26], m.get('doubleSided'), bc, nm, ao, mr, m.get('alphaMode', '-')))

print('\n-- images --')
for i, im in enumerate(g.get('images', [])):
    bv = g['bufferViews'][im['bufferView']]
    print('%-3d %-40s %8d bytes' % (i, (im.get('name') or im.get('mimeType') or '?')[:40], bv['byteLength']))

per_mat = {}
per_mesh = []
def cb(n, t, p):
    nm = n.get('name', '')
    if 'mesh' not in n:
        return
    mi = n['mesh']
    prims = g['meshes'][mi]['primitives']
    tris = 0
    ms = []
    for pr in prims:
        idx = pr.get('indices')
        ntri = (g['accessors'][idx]['count'] // 3) if idx is not None else 0
        tris += ntri
        m = pr.get('material')
        ms.append(m)
        per_mat[m] = per_mat.get(m, 0) + ntri
    per_mesh.append((nm, mi, tris, ms, t[:3, 3]))
walk(g, cb)

print('\n-- meshes (%d) --' % len(per_mesh))
tot = 0
for nm, mi, tris, ms, tr in per_mesh:
    tot += tris
    print('%-32s mesh%-4d tris%-7d mats%-9s pos%s' % (
        nm[:32], mi, tris, ','.join(str(x) for x in ms), np.round(tr, 3)))
print('total triangles', tot)

print('\n-- triangles per material --')
for k in sorted(per_mat):
    print('mat %-3d %-26s %7d tris' % (k, (mats[k].get('name') or '?')[:26] if k is not None else '-', per_mat[k]))

print('\n-- pivot / named nodes --')
def cb2(n, t, p):
    nm = n.get('name', '')
    if nm.startswith('pivot_') or nm in ('root', 'track_l', 'track_r'):
        print('%-34s %s' % (nm[:34], np.round(t[:3, 3], 4)))
walk(g, cb2)

allx = []
def cb3(n, t, p):
    if 'mesh' in n:
        for pr in g['meshes'][n['mesh']]['primitives']:
            x = acc(b, L, g, pr['attributes']['POSITION']).astype(float) @ t[:3, :3].T + t[:3, 3]
            allx.append(x)
walk(g, cb3)
x = np.vstack(allx)
print('\nbbox', np.round(x.min(0), 3), np.round(x.max(0), 3), 'size', np.round(x.max(0) - x.min(0), 3))
