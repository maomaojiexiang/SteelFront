# Re-encode HUD silhouette facing right and splice IVF1/IVJ UI icons cleanly onto Tiger v29 atlases
import sys, json
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'deps_local'))
import ispc_texcomp as bc
from PIL import Image

ROOT = Path(__import__('os').environ['STEEL_ROOT'])
TIG = ROOT / 'ref' / 'tiger_ref' / 'converted-v29'

SPOTS = {
    'IVF1': {'uiveh': [252, 304], 'tiny': [68, 0], 'shared': [20, 0]},
    'IVJ':  {'uiveh': [384, 304], 'tiny': [164, 20], 'shared': [40, 0]},
}

def bc3(d, w, h):
    return bc.compress_blocks_bc3(bc.RGBASurface(d, w, h))

for key, sp in SPOTS.items():
    ui = ROOT / key / 'ui'
    # Flip HUD horizontally so all deploy silhouettes face right (matching Deploy/Package/uiveh)
    hud = Image.open(ui / f'{key}-HUD.png').convert('RGBA')
    assert hud.size == (256, 64), (key, hud.size)
    hud_r = hud.transpose(Image.FLIP_LEFT_RIGHT)
    hud_r.save(ui / f'{key}-HUD-right.png')
    xb = bc3(hud_r.tobytes(), 256, 64)
    assert len(xb) == 16384
    (ui / f'{key}-HUD.bc3').write_bytes(xb)
    assert len((ui / f'{key}-Deploy.bc3').read_bytes()) == 8192
    assert len((ui / f'{key}-Package.bc3').read_bytes()) == 16384
    for k in range(1, 5):
        assert len((ui / f'{key}_Native0{k}.bc3').read_bytes()) == 21904

    # Splice uiveh & tiny & shared onto clean Tiger v29 atlases
    u_img = Image.open(ui / f'{key}-uiveh.png').convert('RGBA')
    assert u_img.size == (128, 64)
    a = bytearray((TIG / 'uiveh.bc3').read_bytes())
    assert len(a) == 512 * 512
    blk = bc3(u_img.tobytes(), 128, 64)
    x0, y0 = sp['uiveh']
    for by in range(64 // 4):
        for bx in range(128 // 4):
            q = ((y0 // 4 + by) * (512 // 4) + x0 // 4 + bx) * 16
            r = (by * (128 // 4) + bx) * 16
            a[q:q+16] = blk[r:r+16]
    (ui / 'uiveh.bc3').write_bytes(a)

    t_img = Image.open(ui / f'{key}-tiny16.png').convert('RGBA')
    assert t_img.size == (16, 16)
    ta = bytearray((TIG / 'tiny.bc3').read_bytes())
    assert len(ta) == 256 * 128
    tblk = bc3(t_img.tobytes(), 16, 16)
    tx0, ty0 = sp['tiny']
    for by in range(16 // 4):
        for bx in range(16 // 4):
            q = ((ty0 // 4 + by) * (256 // 4) + tx0 // 4 + bx) * 16
            r = (by * (16 // 4) + bx) * 16
            ta[q:q+16] = tblk[r:r+16]
    (ui / 'tiny.bc3').write_bytes(ta)

    s = Image.frombytes('RGBA', (1024, 1024), (TIG / 'shared.rgba').read_bytes())
    sx0, sy0 = sp['shared']
    assert s.crop((sx0, sy0, sx0 + 16, sy0 + 16)).getextrema()[3] == (0, 0), f'{key} shared spot not empty'
    s.alpha_composite(t_img, (sx0, sy0))
    (ui / 'shared.rgba').write_bytes(s.tobytes())
    (ui / 'spots.json').write_text(json.dumps(sp))
    print(key, 'UI atlases & HUD.bc3 ready:', sp)
