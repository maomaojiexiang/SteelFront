import numpy as np

W = __import__('os').environ['STEEL_ROOT']+r'\IS2\converted'
T = np.fromfile(W + r'\tris_for_rays.bin', np.float32).reshape(-1, 3, 3).astype(float)
e = np.load(W + r'\esc.npy')
N = len(T)
a = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) / 2.0
_, inv = np.unique(np.round(T.reshape(-1, 3) / 2e-4).astype(np.int64), axis=0, return_inverse=True)
V = inv.reshape(-1, 3)
par = np.arange(V.max() + 1)

def find(x):
    r = x
    while par[r] != r:
        r = par[r]
    while par[x] != r:
        par[x], x = r, par[x]
    return r

for t in V:
    r0 = find(t[0])
    for k in (1, 2):
        r = find(t[k])
        if r != r0:
            par[r] = r0
comp = np.array([find(v) for v in V[:, 0]])
f, b = e[:, 0].astype(float), e[:, 1].astype(float)
vote = np.where((f == 0) & (b >= 1), -1, np.where((f >= 1) & (b == 0), 1, 0)) * a * np.maximum(f, b)
cs = {}
for c in np.unique(comp):
    m = comp == c
    s_in = -vote[m][vote[m] < 0].sum()
    s_out = vote[m][vote[m] > 0].sum()
    cs[c] = (s_in, s_out, m.sum(), a[m].sum())
flipc = [c for c, (i, o, n, ar) in cs.items() if i > o * 1.5 and i > 0]
side = np.zeros(N, np.int8)
side[np.isin(comp, flipc)] = 1
print('components', len(cs), 'flipped comps', len(flipc), 'faces', int(side.sum()), 'area %.2f' % a[side == 1].sum())
np.save(W + r'\sides.npy', side)
