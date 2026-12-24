# T-34-57 界面贴图：BC3 单图 + 缩略图 mip 链，以及把图标拼进虎式的三张共享图集（只改空位里的块）。
# 用法: python tools/ui_enc57.py <57 ui dir> <tiger converted-v29 dir> <out dir> <spots.json>
import sys, json
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'deps_local'))
import ispc_texcomp as bc
from PIL import Image

SRC, TIG, OUT, SPOTS = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3]), json.loads(Path(sys.argv[4]).read_text())
OUT.mkdir(parents=True, exist_ok=True)

def rgba(name, w, h):
    im = Image.open(SRC / name).convert('RGBA')
    if im.size != (w, h):
        im = im.resize((w, h), Image.LANCZOS)
    return im.tobytes()

def bc3(d, w, h):
    return bc.compress_blocks_bc3(bc.RGBASurface(d, w, h))

# 所有车体侧面图标统一水平翻转为朝右（原图均为朝左）
for name, png, w, h, size in (('T3457-HUD', 'hud.png', 256, 64, 16384),
                              ('T3457-Package', 'loadout.png', 256, 64, 16384)):
    im = Image.open(SRC / png).convert('RGBA')
    if im.size != (w, h):
        im = im.resize((w, h), Image.LANCZOS)
    im = im.transpose(Image.FLIP_LEFT_RIGHT)
    x = bc3(im.tobytes(), w, h)
    assert len(x) == size, (name, len(x))
    (OUT / (name + '.bc3')).write_bytes(x); print(name, len(x))

# 部署图标与皮肤剪影共用同一张朝右剪影（原 deploy.png 朝左，统一水平翻转）
deploy = Image.open(SRC / 'deploy.png').convert('RGBA')
if deploy.size != (128, 64):
    deploy = deploy.resize((128, 64), Image.LANCZOS)
deploy = deploy.transpose(Image.FLIP_LEFT_RIGHT)
x = bc3(deploy.tobytes(), 128, 64)
assert len(x) == 8192, len(x)
(OUT / 'T3457-Deploy.bc3').write_bytes(x); print('T3457-Deploy', len(x))

# 车辆卡缩略图：256x64 + 8 级 mip，BC3 共 21904 字节（和虎式/85 同格式）
im = Image.open(SRC / 'menu.png').convert('RGBA'); th = b''
for i in range(9):
    w, h = max(4, 256 >> i), max(4, 64 >> i)
    th += bc3(im.resize((w, h), Image.LANCZOS).tobytes(), w, h)
assert len(th) == 21904, len(th)
(OUT / 'T3457_Green.bc3').write_bytes(th); print('thumb', len(th))

def splice(atlas, W, H, x0, y0, d, w, h, outname=None):
    a = bytearray((TIG / atlas).read_bytes()); assert len(a) == W * H, (atlas, len(a))
    blk = bc3(d, w, h); bw = W // 4
    for by in range(h // 4):
        for bx in range(w // 4):
            q = ((y0 // 4 + by) * bw + x0 // 4 + bx) * 16; r = (by * (w // 4) + bx) * 16
            a[q:q + 16] = blk[r:r + 16]
    (OUT / (outname or atlas)).write_bytes(a); print(atlas, 'spot', x0, y0, w, h)

# 部署选择栏图标、小图标与皮肤剪影统一朝右
small_r = Image.open(SRC / 'small.png').convert('RGBA')
if small_r.size != (16, 16):
    small_r = small_r.resize((16, 16), Image.LANCZOS)
small_r = small_r.transpose(Image.FLIP_LEFT_RIGHT)
splice('uiveh.bc3', 512, 512, SPOTS['uiveh'][0], SPOTS['uiveh'][1], deploy.tobytes(), 128, 64)
splice('tiny.bc3', 256, 128, SPOTS['tiny'][0], SPOTS['tiny'][1], small_r.tobytes(), 16, 16)

# shared 是未压缩 RGBA：只要那块区域全透明就直接贴
s = Image.frombytes('RGBA', (1024, 1024), (TIG / 'shared.rgba').read_bytes())
x0, y0 = SPOTS['shared']
assert s.crop((x0, y0, x0 + 16, y0 + 16)).getextrema()[3] == (0, 0), 'shared spot not empty'
s.alpha_composite(small_r, (x0, y0))
(OUT / 'shared.rgba').write_bytes(s.tobytes()); print('shared spot', x0, y0)
print('spots', SPOTS)
