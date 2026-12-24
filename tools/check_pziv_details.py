import json, sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__import__('os').environ['STEEL_ROOT'])
sys.path.insert(0, str(ROOT / 'tools'))
from glbinfo import load, acc, walk

# 1. Check converted tracks.bin V slope for T3457, IVF1, IVJ
for car in ('T3457', 'IVF1', 'IVJ'):
    tb = open(ROOT / car / 'converted' / 'tracks.bin', 'rb').read()
    tj = json.load(open(ROOT / car / 'converted' / 'tracks.json'))
    arr = np.frombuffer(tb[:tj['vertices']*40], dtype=np.uint8).reshape(-1, 40)
    pos = arr[:, :12].view('<f4').reshape(-1, 3)
    uv = arr[:, 32:40].view('<f4').reshape(-1, 2)
    bot = pos[:, 1] < 0.15
    z_b, v_b = pos[bot, 2], uv[bot, 1]
    o = np.argsort(z_b); dz = np.diff(z_b[o]); dv = np.diff(v_b[o])
    g = (dz > 0.05) & (np.abs(dv) < 0.6)
    print(f'{car} converted tracks.bin bottom dV/dz =', round(float(np.median(dv[g]/dz[g])), 4), 'y range', round(float(pos[:,1].min()),3), round(float(pos[:,1].max()),3))

# 2. Check rear exhaust / muffler geometry in IVF1 and IVJ
for car in ('IVF1', 'IVJ'):
    G = json.load(open(ROOT / car / 'converted' / 'geom.json'))
    off = np.array(G['off'])
    b, L, g = load(ROOT / car / 'source' / 'Native01.glb')
    pts = []
    def cb(n, t, p):
        if 'mesh' in n and n.get('name','').split('#')[-1] == '@root':
            for pr in g['meshes'][n['mesh']]['primitives']:
                pts.append(acc(b, L, g, pr['attributes']['POSITION']).astype(float) @ t[:3,:3].T + t[:3,3] + off)
    walk(g, cb)
    body = np.vstack(pts)
    rear = body[(body[:, 2] < -2.20) & (body[:, 1] > 0.70) & (body[:, 1] < 1.30)]
    print(f'=== {car} rear points z<-2.20 (bins in x) ===')
    for x0, x1 in [(-1.0, -0.55), (-0.55, -0.15), (-0.15, 0.15), (0.15, 0.55), (0.55, 1.0)]:
        s = rear[(rear[:, 0] >= x0) & (rear[:, 0] < x1)]
        if len(s):
            i = s[:, 2].argmin()
            print(f'  x[{x0:+.2f},{x1:+.2f}]: n={len(s):4d} zmin={s[i,2]:.3f} at ({s[i,0]:.3f}, {s[i,1]:.3f}) y={s[:,1].min():.3f}..{s[:,1].max():.3f}')

# 3. Check empty spots in Tiger v29 UI atlases, reserving T3485 and T3457 spots
tig = ROOT / 'ref' / 'tiger_ref' / 'converted-v29'
def bc3_alpha(f, w, h):
    raw = (tig / f).read_bytes()[:w*h]
    return np.asarray(Image.frombytes('RGBA', (w, h), raw, 'bcn', 3))[..., 3] > 0
u = bc3_alpha('uiveh.bc3', 512, 512)
t = bc3_alpha('tiny.bc3', 256, 128)
s = np.asarray(Image.frombytes('RGBA', (1024, 1024), (tig / 'shared.rgba').read_bytes()))[..., 3] > 0

# Reserve T3457 spots (268,236 / 212,112 / 0,0) and T3485 spots (268,204 / 48,0 / 980,0) + Tiger/Art57-R1 spots
for ux, uy in [(268, 204), (268, 236), (364, 168)]:
    u[uy:uy+64, ux:ux+128] = True
for tx, ty in [(48, 0), (212, 112), (24, 0)]:
    t[ty:ty+16, tx:tx+16] = True
for sx, sy in [(980, 0), (0, 0)]:
    s[sy:sy+16, sx:sx+16] = True

def find_spot(A, w, h, m, pick):
    Hh, Ww = A.shape
    for y in range(0, Hh - h + 1, 4):
        for x in range(0, Ww - w + 1, 4):
            if pick(x, y) and not A[max(0, y - m):y + h + m, max(0, x - m):x + w + m].any():
                A[y:y+h, x:x+w] = True
                return [x, y]
    raise RuntimeError(f'no spot {w}x{h}')

for car in ('IVF1', 'IVJ'):
    sp = {
        'uiveh': find_spot(u, 128, 64, 4, lambda x, y: y >= 204),
        'tiny': find_spot(t, 16, 16, 2, lambda x, y: True),
        'shared': find_spot(s, 16, 16, 4, lambda x, y: True),
    }
    print(f'{car} free spots:', sp)
