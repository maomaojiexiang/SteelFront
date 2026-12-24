# IS-2 1944 textures -> BF1 BC7 atlases, WornRim linear factor bake, standalone alpha-cutout net & track textures
# Outputs into IS2\converted\:
#   diffuse.bc7 (Native01), Native02..05.bc7 (4096x4096 BC7 13 mips = 22,369,648 B)
#   normal.bc7 (4096x4096 BC7 13 mips alpha_basic = 22,369,648 B)
#   track_cs.bc7, track_nma.bc7 (1024x512 BC7 11 mips = 699,088 B)
#   net_cs.bc7, net_nma.bc7 (256x256 BC7 9 mips = 87,408 B, coverage-preserving alpha mips)
#   Scorched.bc7, Wreck_NMA.bc7 (2048x2048 BC7 12 mips = 5,592,432 B)
#   atlas-uv.json
import io, json, struct, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__import__('os').environ['STEEL_ROOT'])
sys.path.insert(0, str(ROOT / 'deps_local'))
import ispc_texcomp as bc

SRC_DIR = ROOT / 'IS2' / 'source'
OUT = ROOT / 'IS2' / 'converted'
OUT.mkdir(parents=True, exist_ok=True)

# Material -> atlas tile (x, y, w, h) at native resolution
ATLAS_RECTS = {
    0:  (0,    0,    2048, 2048),
    2:  (0,    0,    2048, 2048),
    22: (1024, 2048, 1024, 1024),  # WornRim (baked linear baseColorFactor [0.205, 0.195, 0.185])
    11: (2048, 0,    2048, 1024),
    1:  (2048, 1024, 1024, 1024),
    5:  (2048, 1024, 1024, 1024),
    6:  (2048, 1024, 1024, 1024),
    12: (3072, 1024, 1024, 1024),
    9:  (0,    2048, 1024, 512),
    4:  (0,    2560, 512,  512),
    7:  (512,  2560, 256,  256),
    3:  (768,  2560, 256,  256),
    13: (0,    3072, 512,  512),
    14: (0,    3072, 512,  512),
    16: (512,  3072, 512,  512),
    19: (1024, 3072, 512,  512),
    15: (2048, 2048, 1024, 128),
    10: (2048, 2176, 128,  512),
    20: (2176, 2176, 256,  256),
    21: (2432, 2176, 256,  256),   # lantern lens glass
}

def load_glb(path: Path):
    b = path.read_bytes()
    L = struct.unpack_from('<I', b, 12)[0]
    g = json.loads(b[20:20 + L])
    return b, L, g

def glb_img(b, L, g, tex_idx):
    im_idx = g['textures'][tex_idx]['source']
    v = g['bufferViews'][g['images'][im_idx]['bufferView']]
    o = 28 + L + v.get('byteOffset', 0)
    return Image.open(io.BytesIO(b[o:o + v['byteLength']]))

def linear_bake_factor(im: Image.Image, fac):
    arr = np.asarray(im.convert('RGB'), dtype=np.float32) / 255.0
    # sRGB -> linear
    lin = np.where(arr <= 0.04045, arr / 12.92, ((arr + 0.055) / 1.055) ** 2.4)
    lin *= np.array(fac[:3], dtype=np.float32)[None, None, :]
    lin = np.clip(lin, 0.0, 1.0)
    # linear -> sRGB
    srgb = np.where(lin <= 0.0031308, lin * 12.92, 1.055 * (lin ** (1.0 / 2.4)) - 0.055)
    return Image.fromarray(np.round(np.clip(srgb, 0.0, 1.0) * 255.0).astype(np.uint8), 'RGB')

def maps_for_mat(b, L, g, mi, size, is_diffuse_only=False):
    mat = g['materials'][mi]
    pbr = mat['pbrMetallicRoughness']
    col = glb_img(b, L, g, pbr['baseColorTexture']['index']).convert('RGB')
    if mi == 22:
        fac = pbr.get('baseColorFactor', [0.205, 0.195, 0.185, 1.0])
        col = linear_bake_factor(col, fac)
    elif mi == 21:
        # Dark glass lantern lens instead of zeroed black
        col = linear_bake_factor(col, [0.06, 0.07, 0.08, 1.0])
    if col.size != size:
        col = col.resize(size, Image.LANCZOS)
    if is_diffuse_only:
        return col, None
    nm_raw = glb_img(b, L, g, mat['normalTexture']['index']).convert('RGB')
    if nm_raw.size != size:
        nm_raw = nm_raw.resize(size, Image.LANCZOS)
    r, gg, _ = nm_raw.split()
    if 'occlusionTexture' in mat:
        ao_im = glb_img(b, L, g, mat['occlusionTexture']['index']).convert('RGB')
        if ao_im.size != size:
            ao_im = ao_im.resize(size, Image.LANCZOS)
        ao = ao_im.getchannel(0)
    else:
        ao = Image.new('L', size, 255)
    nma = Image.merge('RGBA', (r, gg, Image.new('L', size, 0), ao))
    return col, nma

def encode_bc7(im: Image.Image, levels: int, want: int, prof='basic'):
    data = b''
    W, H = im.size
    rgba = im.convert('RGBA')
    for j in range(levels):
        w = max(4, (max(1, W >> j) + 3) // 4 * 4)
        h = max(4, (max(1, H >> j) + 3) // 4 * 4)
        mip = rgba if j == 0 else rgba.resize((w, h), Image.LANCZOS)
        data += bc.compress_blocks_bc7(bc.RGBASurface(mip.tobytes(), w, h), bc.BC7EncSettings.from_profile(prof))
    assert len(data) == want, (len(data), want)
    return data

def encode_bc7_alpha_cov(im: Image.Image, levels: int, want: int):
    # Preserve binary alpha cutoff (0.5) wire coverage across mip levels; increase coverage at far mips so distant mesh doesn't fade out
    src = np.asarray(im.convert('RGBA'), dtype=np.float32)
    cov0 = float((src[..., 3] >= 128.0).mean())
    W, H = im.size
    data = b''
    for j in range(levels):
        w = max(4, (max(1, W >> j) + 3) // 4 * 4)
        h = max(4, (max(1, H >> j) + 3) // 4 * 4)
        if j == 0:
            cur = src.astype(np.uint8)
        else:
            # Premultiplied RGB resize so wire colors don't bleed background
            a = src[..., 3:4] / 255.0
            pm = np.concatenate([src[..., :3] * a, src[..., 3:4]], axis=2)
            pm_img = Image.fromarray(np.clip(pm, 0, 255).astype(np.uint8), 'RGBA').resize((w, h), Image.LANCZOS)
            arr = np.asarray(pm_img, dtype=np.float32)
            alpha = arr[..., 3]
            rgb = np.where(alpha[..., None] > 1.0, arr[..., :3] / np.maximum(alpha[..., None] / 255.0, 1e-4), src[..., :3].mean(axis=(0, 1)))
            cov_j = min(0.92, cov0 + 0.16 * j)
            if 0.01 < cov_j < 0.99 and alpha.max() > 0:
                q = float(np.quantile(alpha, 1.0 - cov_j))
                if q > 1.0:
                    # Rescale around cutoff 128 with gentle contrast so distant mips stay solid rather than breaking into sparse holes
                    alpha = np.clip((alpha - q) * (128.0 / max(q, 1.0)) * 2.5 + 128.0, 0.0, 255.0)
            cur = np.dstack([np.clip(rgb, 0, 255), alpha]).round().astype(np.uint8)
        data += bc.compress_blocks_bc7(bc.RGBASurface(cur.tobytes(), w, h), bc.BC7EncSettings.from_profile('alpha_basic'))
    assert len(data) == want, (len(data), want)
    return data

ONLY_NET = ('--only-net' in sys.argv)

# Unique source tiles by rectangle
rect_mat = {}
for mi, rect in ATLAS_RECTS.items():
    rect_mat.setdefault(rect, mi)

atlas_uv = {str(mi): {'offset': [r[0] / 4096.0, r[1] / 4096.0], 'scale': [r[2] / 4096.0, r[3] / 4096.0]} for mi, r in ATLAS_RECTS.items()}
(OUT / 'atlas-uv.json').write_text(json.dumps(atlas_uv, indent=2))

# Build all 5 skins + Native01 normal, tracks, wreck, and standalone wire mesh
nma_atlas = Image.new('RGBA', (4096, 4096), (128, 128, 0, 255))
atlas1 = None

for skin in (['Native01'] if ONLY_NET else ['Native01', 'Native02', 'Native03', 'Native04', 'Native05']):
    b, L, g = load_glb(SRC_DIR / f'{skin}.glb')
    if not ONLY_NET:
        atlas = Image.new('RGB', (4096, 4096), (68, 76, 50))
        need_norm = (skin == 'Native01')
        for (x, y, w, h), mi in rect_mat.items():
            col, nma = maps_for_mat(b, L, g, mi, (w, h), is_diffuse_only=not need_norm)
            atlas.paste(col, (x, y))
            if need_norm and nma is not None:
                nma_atlas.paste(nma, (x, y))
        out_bc7 = 'diffuse.bc7' if skin == 'Native01' else f'{skin}.bc7'
        (OUT / out_bc7).write_bytes(encode_bc7(atlas, 13, 22369648, 'basic'))
        print(f'Encoded {out_bc7} (4096x4096 BC7 13 mips)')
    if skin == 'Native01':
        if not ONLY_NET:
            atlas1 = atlas
            atlas.save(OUT / 'diffuse.png')
            nma_atlas.save(OUT / 'normal.png')
            (OUT / 'normal.bc7').write_bytes(encode_bc7(nma_atlas, 13, 22369648, 'alpha_basic'))
            print('Encoded normal.bc7 (4096x4096 BC7 13 mips)')

            # Tracks (mat 17 -> img 39/40/41, 1024x512)
            t_col, t_nma = maps_for_mat(b, L, g, 17, (1024, 512), is_diffuse_only=False)
            t_col.save(OUT / 'track_cs.png')
            (OUT / 'track_cs.bc7').write_bytes(encode_bc7(t_col, 11, 699088, 'alpha_basic'))
            (OUT / 'track_nma.bc7').write_bytes(encode_bc7(t_nma, 11, 699088, 'alpha_basic'))
            print('Encoded track_cs.bc7 & track_nma.bc7 (1024x512 BC7 11 mips)')

        # Standalone WovenMetal bedspring screen textures (mat 8: thickened Mask.png cutout in NMA.A + matte dark CS)
        metal_im = Image.open(SRC_DIR / 'Metal.png').convert('RGBA')
        mask_raw = Image.open(SRC_DIR / 'Mask.png').convert('L')
        assert metal_im.size == (256, 256) and mask_raw.size == (256, 256)
        mask_l = mask_raw.filter(ImageFilter.MaxFilter(3))
        m_arr = np.array(metal_im, dtype=np.uint8)
        k_arr = np.array(mask_l, dtype=np.uint8)
        # Darken bedspring wire RGB so screens stand out crisply at both close and far range
        m_arr[k_arr >= 128, :3] = np.clip(m_arr[k_arr >= 128, :3].astype(float) * 0.34, 0, 255).astype(np.uint8)
        m_arr[k_arr < 128, :3] = [28, 27, 26]
        m_arr[:, :, 3] = 28
        metal_im = Image.fromarray(m_arr, 'RGBA')
        _, net_nma = maps_for_mat(b, L, g, 8, (256, 256), is_diffuse_only=False)
        net_nma = net_nma.convert('RGBA')
        net_nma.putalpha(mask_l)
        metal_im.save(OUT / 'net_cs.png')
        net_nma.save(OUT / 'net_nma.png')
        (OUT / 'net_cs.bc7').write_bytes(encode_bc7(metal_im, 9, 87408, 'alpha_basic'))
        (OUT / 'net_nma.bc7').write_bytes(encode_bc7_alpha_cov(net_nma, 9, 87408))
        print('Encoded net_cs.bc7 & net_nma.bc7 (256x256 BC7 9 mips, thickened wire + mip coverage boost)')

        if not ONLY_NET:
            # Wreck textures (2048x2048 12 mips = 5,592,432 B)
            a = np.asarray(atlas1.resize((2048, 2048), Image.LANCZOS)).astype(float)
            lum = a @ [0.3, 0.59, 0.11]
            rng = np.random.default_rng(7)
            soot = np.asarray(Image.fromarray((rng.random((64, 64)) * 255).astype('uint8')).resize((2048, 2048), Image.BICUBIC)).astype(float) / 255.0
            sc = lum[..., None] * (0.22 + 0.12 * soot[..., None]) + np.array([14, 11, 9]) * (1.0 - soot[..., None] * 0.5)
            scorched = Image.fromarray(sc.clip(0, 255).astype('uint8'))
            scorched.save(OUT / 'Scorched.png')
            (OUT / 'Scorched.bc7').write_bytes(encode_bc7(scorched, 12, 5592432, 'basic'))
            (OUT / 'Wreck_NMA.bc7').write_bytes(encode_bc7(nma_atlas.resize((2048, 2048), Image.LANCZOS), 12, 5592432, 'alpha_basic'))
            print('Encoded Scorched.bc7 & Wreck_NMA.bc7 (2048x2048 BC7 12 mips)')
