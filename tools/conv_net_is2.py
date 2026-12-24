# IS-2 turret screens for the stock VehicleRoot_TurretChains material (its compiled shader is in vehiclescommonbundle, so it shows on every map)
# in : IS2\converted\net_cs.png, net_nma.png (from conv_tex_is2.py)   out: net_c.bc7 (colour + cutout), net_n.bc7 (normal xy), net_srm.bc7 (smoothness, reflectance, metal)
import re, sys
from pathlib import Path
import numpy as np
from PIL import Image
ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'deps_local'))
import ispc_texcomp as bc
src = (Path(__file__).with_name('conv_tex_is2.py')).read_text(encoding='utf-8')
exec(src[src.index('def encode_bc7('):src.index("ONLY_NET =")])
C = ROOT / 'IS2' / 'converted'
cs = np.array(Image.open(C / 'net_cs.png').convert('RGBA')); nma = np.array(Image.open(C / 'net_nma.png').convert('RGBA'))
one = np.full(cs.shape[:2], 1, np.uint8)
col = np.dstack([cs[..., :3], nma[..., 3]])
nor = np.dstack([nma[..., :2], one * 0, one * 255])
srm = np.dstack([cs[..., 3], one * 130, one * 0, one * 0])   # same smoothness as before, reflectance of the stock chain, not metal (as before)
for a, n, f in ((col, 'net_c', encode_bc7_alpha_cov), (nor, 'net_n', encode_bc7), (srm, 'net_srm', lambda i, l, w: encode_bc7(i, l, w, 'alpha_basic'))):
    d = f(Image.fromarray(a, 'RGBA'), 9, 87408); (C / (n + '.bc7')).write_bytes(d); print(n, len(d), 'cutout share', round(float((a[..., 3] >= 128).mean()), 3))
