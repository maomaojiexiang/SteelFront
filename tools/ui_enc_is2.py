# Generate IS-2 1944 BF1 UI icons, silhouettes, skin thumbnails, and spliced atlases into IS2\ui\
import json, shutil, sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__import__('os').environ['STEEL_ROOT'])
sys.path.insert(0, str(ROOT / 'deps_local'))
import ispc_texcomp as bc

ART = Path(__import__('os').environ['STEEL_ROOT']+r'\IS2\Skins-R2')
TIG = ROOT / 'ref' / 'tiger_ref' / 'converted-v29'
UI = ROOT / 'IS2' / 'ui'
UI.mkdir(parents=True, exist_ok=True)

SPOTS = {'uiveh': [124, 328], 'tiny': [24, 0], 'shared': [64, 0]}

def bc3(d, w, h):
    return bc.compress_blocks_bc3(bc.RGBASurface(d, w, h))

def bc3_mips(im: Image.Image, want: int):
    W, H = im.size
    data = b''
    w, h = W, H
    cur = im.convert('RGBA')
    while True:
        bw = max(4, (w + 3) // 4 * 4)
        bh = max(4, (h + 3) // 4 * 4)
        src = cur if (w, h) == (bw, bh) else cur.resize((bw, bh), Image.LANCZOS)
        data += bc3(src.tobytes(), bw, bh)
        if w == 1 and h == 1:
            break
        w = max(1, w // 2); h = max(1, h // 2)
        cur = im.convert('RGBA').resize((w, h), Image.LANCZOS)
    assert len(data) == want, (len(data), want)
    return data

def fit_silhouette(src_im: Image.Image, size, margin=4, flip_right=True):
    im = src_im.convert('RGBA')
    if flip_right:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    bbox = im.getbbox()
    crop = im.crop(bbox)
    tw, th = size
    scale = min((tw - 2 * margin) / crop.width, (th - 2 * margin) / crop.height)
    nw = max(1, int(round(crop.width * scale)))
    nh = max(1, int(round(crop.height * scale)))
    rz = crop.resize((nw, nh), Image.LANCZOS)
    # Crisp white BF1 icon silhouette from alpha channel
    a = rz.getchannel('A')
    out = Image.new('RGBA', (tw, th), (0, 0, 0, 0))
    px = Image.merge('RGBA', (Image.new('L', (nw, nh), 255), Image.new('L', (nw, nh), 255), Image.new('L', (nw, nh), 255), a))
    out.paste(px, ((tw - nw) // 2, (th - nh) // 2))
    return out

def fit_color_card(src_im: Image.Image, size, margin=2):
    im = src_im.convert('RGBA')
    bbox = im.getbbox()
    crop = im.crop(bbox)
    tw, th = size
    scale = min((tw - 2 * margin) / crop.width, (th - 2 * margin) / crop.height)
    nw = max(1, int(round(crop.width * scale)))
    nh = max(1, int(round(crop.height * scale)))
    rz = crop.resize((nw, nh), Image.LANCZOS)
    out = Image.new('RGBA', (tw, th), (0, 0, 0, 0))
    out.paste(rz, ((tw - nw) // 2, (th - nh) // 2), rz)
    return out

# Copy side & skin hero renders locally first
shutil.copy2(ART / 'Native01-side.png', UI / 'Native01-side.png')
side_im = Image.open(UI / 'Native01-side.png')

# 1. Deploy, HUD, Package, uiveh, tiny16
dep = fit_silhouette(side_im, (128, 64), margin=4, flip_right=True)
dep.save(UI / 'IS2-Deploy.png')
(UI / 'IS2-Deploy.bc3').write_bytes(bc3(dep.tobytes(), 128, 64))

hud = fit_silhouette(side_im, (256, 64), margin=4, flip_right=True)
hud.save(UI / 'IS2-HUD-right.png')
(UI / 'IS2-HUD.bc3').write_bytes(bc3(hud.tobytes(), 256, 64))

pkg = fit_silhouette(side_im, (256, 64), margin=4, flip_right=True)
pkg.save(UI / 'IS2-Package.png')
(UI / 'IS2-Package.bc3').write_bytes(bc3(pkg.tobytes(), 256, 64))

uiveh = fit_silhouette(side_im, (128, 64), margin=4, flip_right=True)
uiveh.save(UI / 'IS2-uiveh.png')

tiny = fit_silhouette(side_im, (16, 16), margin=1, flip_right=True)
tiny.save(UI / 'IS2-tiny16.png')

# 2. 5 skin previews (Show.png for customize preview + 256x64 8-mip BC3 for slot thumbnail)
for k in range(1, 6):
    shutil.copy2(ART / f'Native0{k}-hero.png', UI / f'Native0{k}-Show.png')
    hero = Image.open(UI / f'Native0{k}-Show.png')
    card = fit_color_card(hero, (256, 64), margin=2)
    card.save(UI / f'Native0{k}.png')
    (UI / f'IS2_Native0{k}.bc3').write_bytes(bc3_mips(card, 21904))

# 3. Splice uiveh, tiny, shared onto clean Tiger v29 atlases
a = bytearray((TIG / 'uiveh.bc3').read_bytes())
blk = bc3(uiveh.tobytes(), 128, 64)
x0, y0 = SPOTS['uiveh']
for by in range(64 // 4):
    for bx in range(128 // 4):
        q = ((y0 // 4 + by) * (512 // 4) + x0 // 4 + bx) * 16
        r = (by * (128 // 4) + bx) * 16
        a[q:q + 16] = blk[r:r + 16]
(UI / 'uiveh.bc3').write_bytes(a)

ta = bytearray((TIG / 'tiny.bc3').read_bytes())
tblk = bc3(tiny.tobytes(), 16, 16)
tx0, ty0 = SPOTS['tiny']
for by in range(16 // 4):
    for bx in range(16 // 4):
        q = ((ty0 // 4 + by) * (256 // 4) + tx0 // 4 + bx) * 16
        r = (by * (16 // 4) + bx) * 16
        ta[q:q + 16] = tblk[r:r + 16]
(UI / 'tiny.bc3').write_bytes(ta)

s = Image.frombytes('RGBA', (1024, 1024), (TIG / 'shared.rgba').read_bytes())
sx0, sy0 = SPOTS['shared']
assert s.crop((sx0, sy0, sx0 + 16, sy0 + 16)).getextrema()[3] == (0, 0)
s.alpha_composite(tiny, (sx0, sy0))
(UI / 'shared.rgba').write_bytes(s.tobytes())
(UI / 'spots.json').write_text(json.dumps(SPOTS))
print('IS2 UI assets & spliced atlases ready:', SPOTS)
