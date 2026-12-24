# T-34-57 贴图：车身/履带直接沿用交付的 BC7（尺寸与 85 完全相同），只本地烤两张残骸图。
# 用法: python tools/conv_tex57.py <textures dir> <out dir>
import sys, shutil
from pathlib import Path
import numpy as np
from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'deps_local'))
import ispc_texcomp as bc

SRC, OUT = Path(sys.argv[1]), Path(sys.argv[2])
OUT.mkdir(parents=True, exist_ok=True)
for n in ('diffuse.bc7', 'normal.bc7', 'track_cs.bc7', 'track_nma.bc7'):
    shutil.copyfile(SRC / n, OUT / n)
    print('copied', n, (OUT / n).stat().st_size)

def bc7(im, levels, want, prof='basic'):
    data = b''; W, H = im.size
    for j in range(levels):
        w, h = [max(4, (max(1, k >> j) + 3) // 4 * 4) for k in (W, H)]
        data += bc.compress_blocks_bc7(bc.RGBASurface(im.convert('RGBA').resize((w, h), Image.LANCZOS).tobytes(), w, h),
                                       bc.BC7EncSettings.from_profile(prof))
    assert len(data) == want, (len(data), want)
    return data

atlas = Image.open(SRC / 'diffuse.png').convert('RGB')
nma = Image.open(SRC / 'normal.png').convert('RGBA')
print('atlas', atlas.size, 'normal', nma.size)

# 残骸：图集的烧毁版本（同一套 UV）+ 图集法线，2048 BC7 12 mip，尺寸与虎式残骸一致
a = np.asarray(atlas.resize((2048, 2048), Image.LANCZOS)).astype(float); lum = a @ [.3, .59, .11]
rng = np.random.default_rng(7)
soot = np.asarray(Image.fromarray((rng.random((64, 64)) * 255).astype('uint8')).resize((2048, 2048), Image.BICUBIC)).astype(float) / 255
sc = lum[..., None] * (.22 + .12 * soot[..., None]) + np.array([14, 11, 9]) * (1 - soot[..., None] * .5)
scorched = Image.fromarray(sc.clip(0, 255).astype('uint8'))
scorched.save(OUT / 'Scorched.png')
(OUT / 'Scorched.bc7').write_bytes(bc7(scorched, 12, 5592432))
(OUT / 'Wreck_NMA.bc7').write_bytes(bc7(nma.resize((2048, 2048), Image.LANCZOS), 12, 5592432, 'alpha_basic'))
print('wreck textures', (OUT / 'Scorched.bc7').stat().st_size, (OUT / 'Wreck_NMA.bc7').stat().st_size)
