# Run inside Blender (MCP execute_blender_code or Blender's Text editor). Input: tris_for_rays.bin from
#   DUMP=1 python conv_geom.py <src.glb> <dir>      (float32 N x 3 x 3, game frame, walk order)
# Output: esc.npy (N x 2 int16): how many of 12 hemisphere rays escape (no hit within 12 m) on the front / back side of each face.

import numpy as np
from mathutils.bvhtree import BVHTree
from mathutils import Vector
W = __import__('os').environ['STEEL_ROOT']+r'\T3457/converted'
T = np.fromfile(W + r'\tris_for_rays.bin', np.float32).reshape(-1, 3, 3).astype(np.float64); N = len(T)
bvh = BVHTree.FromPolygons(T.reshape(-1, 3).tolist(), [(3 * i, 3 * i + 1, 3 * i + 2) for i in range(N)], all_triangles=True, epsilon=0.0)
fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); ar = np.linalg.norm(fn, axis=1); fn = fn / (ar[:, None] + 1e-20); C = T.mean(1)
rng = np.random.default_rng(1); K = 12
u = rng.random((K, 2)); r = np.sqrt(u[:, 0]); ph = 2 * np.pi * u[:, 1]; H = np.stack([r * np.cos(ph), r * np.sin(ph), np.sqrt(1 - u[:, 0])], 1); H[0] = [0, 0, 1]
esc = np.zeros((N, 2), np.int16)
for i in range(N):
    if ar[i] < 1e-14: continue
    n = fn[i]; a = np.array([1., 0, 0]) if abs(n[0]) < .9 else np.array([0, 1., 0]); t = np.cross(n, a); t /= np.linalg.norm(t); b = np.cross(n, t)
    for s, sg in ((0, 1.), (1, -1.)):
        nn = n * sg; o = Vector(C[i] + nn * 3e-4); cnt = 0
        for d in H:
            if bvh.ray_cast(o, Vector(t * d[0] + b * d[1] + nn * d[2]), 12.0)[0] is None: cnt += 1
        esc[i, s] = cnt
np.save(W + r'\esc.npy', esc); print('done', N)   # ~55 s for 222k faces
