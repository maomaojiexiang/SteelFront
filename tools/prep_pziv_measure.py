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
    print(f'=== {car} ARMOR & EXHAUST ===')
    hull_pts = []
    tur_pts = []
    def cb(n, t, p):
        nm = n.get('name', '').split('#')[-1]
        if 'mesh' not in n:
            return
        if nm in ('@root', 'ex_armor_body_01', 'ex_armor_body_02', 'ex_armor_body_03', 'ex_armor_body_04', 'ex_armor_body_05'):
            for pr in g['meshes'][n['mesh']]['primitives']:
                hull_pts.append(acc(b, L, g, pr['attributes']['POSITION']).astype(float) @ t[:3,:3].T + t[:3,3] + off)
        elif nm == 'bone_turret' or nm.startswith(('Addon_ex_armor_turret', 'ex_armor_turret')):
            for pr in g['meshes'][n['mesh']]['primitives']:
                tur_pts.append(acc(b, L, g, pr['attributes']['POSITION']).astype(float) @ t[:3,:3].T + t[:3,3] + off)
    walk(g, cb)
    H = np.vstack(hull_pts)
    T = np.vstack(tur_pts)
    # Check hull front z at center x (|x|<0.6) across y
    print('  Hull front profile (|x|<0.6):')
    for y0 in np.arange(0.35, 1.65, 0.10):
        sl = H[(H[:, 1] >= y0) & (H[:, 1] < y0 + 0.10) & (np.abs(H[:, 0]) < 0.6)]
        if len(sl):
            print(f'    y={y0:.2f}..{y0+0.10:.2f}: z=[{sl[:,2].min():.3f}, {sl[:,2].max():.3f}]')
    # Check belly and deck y
    mid = H[(np.abs(H[:, 0]) < 0.7) & (H[:, 2] > -1.8) & (H[:, 2] < 1.8)]
    print('  Center hull y min/max:', round(float(mid[:,1].min()),3), round(float(mid[:,1].max()),3))
    # Check sponson floor y (|x| > 1.15)
    sp = H[(np.abs(H[:, 0]) > 1.15) & (H[:, 2] > -1.8) & (H[:, 2] < 1.8)]
    print('  Sponson (|x|>1.15) y min/max:', round(float(sp[:,1].min()),3), round(float(sp[:,1].max()),3), 'x max:', round(float(np.abs(sp[:,0]).max()),3))
    # Check turret horizontal ring slices
    tr = np.array(G['turret'])
    for y0, y1 in [(1.55, 1.75), (1.85, 2.05), (2.15, 2.30)]:
        sl = T[(T[:, 1] >= y0) & (T[:, 1] < y1)]
        if len(sl):
            print(f'  Turret y={y0:.2f}..{y1:.2f}: x=[{sl[:,0].min():.3f},{sl[:,0].max():.3f}] z=[{sl[:,2].min():.3f},{sl[:,2].max():.3f}]')
    cup = T[(T[:, 1] > 2.30) & (T[:, 1] < 2.65)]
    if len(cup):
        print('  Cupola: x=[%.3f, %.3f] y=[%.3f, %.3f] z=[%.3f, %.3f]' % (cup[:,0].min(), cup[:,0].max(), cup[:,1].min(), cup[:,1].max(), cup[:,2].min(), cup[:,2].max()))
    # Check exhaust details at rear (z < -2.20)
    rear = H[(H[:, 2] < -2.20)]
    if car == 'IVF1':
        # Check horizontal muffler (y 0.85..1.20) and left/right pipe ends
        muff = rear[(rear[:, 1] > 0.85) & (rear[:, 1] < 1.25)]
        print('  IVF1 rear muff x=[%.3f,%.3f] y=[%.3f,%.3f] z=[%.3f,%.3f]' % (muff[:,0].min(), muff[:,0].max(), muff[:,1].min(), muff[:,1].max(), muff[:,2].min(), muff[:,2].max()))
        for xb in [(-0.85,-0.55), (-0.55,-0.25), (-0.25,0.25), (0.25,0.55), (0.55,0.85)]:
            s = muff[(muff[:,0]>=xb[0]) & (muff[:,0]<xb[1])]
            if len(s):
                print('    x%s: zmin=%.3f y@zmin=%.3f ymax=%.3f' % (xb, s[:,2].min(), s[s[:,2].argmin(),1], s[:,1].max()))
    else:
        # Check vertical pipes (y > 1.15, z < -2.15)
        vp = H[(H[:, 2] < -2.15) & (H[:, 1] > 1.15) & (H[:, 1] < 1.50)]
        for sgn in (-1, 1):
            s = vp[vp[:, 0] * sgn > 0.1]
            if len(s):
                top = s[s[:, 1] > s[:, 1].max() - 0.04]
                print(f'  IVJ pipe side={sgn:+d}: x={top[:,0].mean():.3f} y_top={s[:,1].max():.3f} z={top[:,2].mean():.3f} z_range=[{s[:,2].min():.3f},{s[:,2].max():.3f}]')
