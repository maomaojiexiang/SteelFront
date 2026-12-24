import json, sys
from pathlib import Path
import numpy as np

ROOT = Path(__import__('os').environ['STEEL_ROOT'])
sys.path.insert(0, str(ROOT / 'tools'))
from glbinfo import load, acc, walk

for car in ('IVF1', 'IVJ'):
    G = json.load(open(ROOT / car / 'converted' / 'geom.json'))
    off = np.array(G['off'])
    b, L, g = load(ROOT / car / 'source' / 'Native01.glb')
    print(f'=== {car} ===')
    body_pts = []
    tur_pts = []
    trk_pts = []
    trk_uvs = []
    all_nodes = []
    def cb(n, t, p):
        nm = n.get('name', '').split('#')[-1]
        if 'mesh' not in n:
            return
        pts = []
        for pr in g['meshes'][n['mesh']]['primitives']:
            x = acc(b, L, g, pr['attributes']['POSITION']).astype(float) @ t[:3, :3].T + t[:3, 3] + off
            pts.append(x)
            if nm == 'track_l':
                uv = acc(b, L, g, pr['attributes']['TEXCOORD_0']).astype(float)
                trk_uvs.append((x, uv))
        x = np.vstack(pts)
        all_nodes.append((nm, x.min(0), x.max(0), len(x)))
        if nm == '@root':
            body_pts.append(x)
        elif nm == 'bone_turret':
            tur_pts.append(x)
        elif nm in ('track_l', 'track_r'):
            trk_pts.append((nm, x))
    walk(g, cb)
    body = np.vstack(body_pts)
    tur = np.vstack(tur_pts)
    print('  @root bbox:', np.round(body.min(0), 3).tolist(), np.round(body.max(0), 3).tolist())
    print('  turret bbox (world):', np.round(tur.min(0), 3).tolist(), np.round(tur.max(0), 3).tolist())
    print('  turret local to ring:', np.round(tur.min(0) - np.array(G['turret']), 3).tolist(), np.round(tur.max(0) - np.array(G['turret']), 3).tolist())
    # Hull width at lower and upper sections
    low = body[(body[:, 1] > 0.45) & (body[:, 1] < 0.95) & (body[:, 2] > -2.0) & (body[:, 2] < 2.2)]
    upp = body[(body[:, 1] > 1.25) & (body[:, 1] < 1.55) & (body[:, 2] > -2.0) & (body[:, 2] < 2.2)]
    print('  low hull x:', round(float(np.abs(low[:, 0]).max()), 3), 'upp hull x:', round(float(np.abs(upp[:, 0]).max()), 3))
    # Front/rear profile slices in center x
    for y0, y1 in [(0.42, 0.55), (0.60, 0.78), (0.82, 0.95), (1.02, 1.18), (1.22, 1.38), (1.40, 1.55)]:
        sl = body[(body[:, 1] >= y0) & (body[:, 1] <= y1) & (np.abs(body[:, 0]) < 0.7)]
        if len(sl):
            print(f'  y={y0:.2f}..{y1:.2f} z_min={sl[:,2].min():.3f} z_max={sl[:,2].max():.3f}')
    # Cupola (y > 2.25)
    cup = tur[(tur[:, 1] > 2.25) & (tur[:, 1] < 2.70)]
    if len(cup):
        print('  cupola bbox:', np.round(cup.min(0), 3).tolist(), np.round(cup.max(0), 3).tolist())
    # Rear body points (z < -2.35, y > 0.6) for muffler/exhaust pipe
    rear = body[(body[:, 2] < -2.35) & (body[:, 1] > 0.6)]
    if len(rear):
        print('  rear @root z < -2.35 bbox:', np.round(rear.min(0), 3).tolist(), np.round(rear.max(0), 3).tolist())
        # Check horizontal muffler / pipes: y between 0.7 and 1.25, z < -2.4
        muff = body[(body[:, 2] < -2.40) & (body[:, 1] > 0.70) & (body[:, 1] < 1.25)]
        if len(muff):
            print('  muffler area bbox:', np.round(muff.min(0), 3).tolist(), np.round(muff.max(0), 3).tolist())
            for xbin in [(-1.0, -0.3), (-0.3, 0.3), (0.3, 1.0)]:
                sub = muff[(muff[:, 0] >= xbin[0]) & (muff[:, 0] < xbin[1])]
                if len(sub):
                    print(f'    x={xbin}: z_min={sub[:,2].min():.3f} y_at_zmin={sub[sub[:,2].argmin(),1]:.3f} x_at_zmin={sub[sub[:,2].argmin(),0]:.3f}')
    # Tracks width and dV/dz on bottom run (y < 0.15)
    for nm, x in trk_pts:
        print(f'  {nm}: x={x[:,0].min():.3f}..{x[:,0].max():.3f} width={x[:,0].max()-x[:,0].min():.3f} y={x[:,1].min():.3f}..{x[:,1].max():.3f} z={x[:,2].min():.3f}..{x[:,2].max():.3f}')
    tx, tuv = trk_uvs[0]
    bot = tx[:, 1] < 0.05
    if bot.sum() > 10:
        z_bot = tx[bot, 2]; v_bot = tuv[bot, 1]
        # Fit v vs z on continuous pieces (use median finite diff of nearby pairs)
        order = np.argsort(z_bot); z_s, v_s = z_bot[order], v_bot[order]
        dz = np.diff(z_s); dv = np.diff(v_s)
        good = (dz > 0.05) & (np.abs(dv) < 0.6)
        if good.any():
            print('  track_l raw dV/dz (bottom):', round(float(np.median(dv[good] / dz[good])), 4))
    # Check converted tracks.bin V coordinate
    tb = open(ROOT / car / 'converted' / 'tracks.bin', 'rb').read()
    tj = json.load(open(ROOT / car / 'converted' / 'tracks.json'))
    vtx = np.frombuffer(tb, dtype='<f4', count=tj['vertices']*9, offset=0).reshape(-1, 9) # Wait, stride is 40 bytes in tracks!
    arr = np.frombuffer(tb[:tj['vertices']*40], dtype=np.uint8).reshape(-1, 40)
    pos = arr[:, :12].view('<f4').reshape(-1, 3)
    uv_conv = arr[:, 32:40].view('<f4').reshape(-1, 2)
    bot2 = pos[:, 1] < 0.05
    if bot2.sum() > 10:
        z_b = pos[bot2, 2]; v_b = uv_conv[bot2, 1]
        o2 = np.argsort(z_b); dz2 = np.diff(z_b[o2]); dv2 = np.diff(v_b[o2])
        g2 = (dz2 > 0.05) & (np.abs(dv2) < 0.6)
        if g2.any():
            print('  track_l converted dV/dz (bottom):', round(float(np.median(dv2[g2] / dz2[g2])), 4))
