# 最小 BC3(DXT5) 解码器 + 找空闲块：用来在图集里挑不撞车的空位。
import struct
from pathlib import Path

def _c565(c):
    r = (c >> 11) & 31; g = (c >> 5) & 63; b = c & 31
    return (r << 3) | (r >> 2), (g << 2) | (g >> 4), (b << 3) | (b >> 2)

def decode_bc3(data, w, h):
    out = bytearray(w * h * 4)
    bw = w // 4
    for by in range(h // 4):
        for bx in range(bw):
            o = (by * bw + bx) * 16
            a0, a1 = data[o], data[o + 1]
            ab = int.from_bytes(data[o + 2:o + 8], 'little')
            c0, c1 = struct.unpack_from('<HH', data, o + 8)
            cb = int.from_bytes(data[o + 12:o + 16], 'little')
            pal = [_c565(c0), _c565(c1)]
            if c0 > c1:
                pal += [tuple((2 * pal[0][k] + pal[1][k]) // 3 for k in range(3)),
                        tuple((pal[0][k] + 2 * pal[1][k]) // 3 for k in range(3))]
            else:
                pal += [tuple((pal[0][k] + pal[1][k]) // 2 for k in range(3)), (0, 0, 0)]
            ap = [a0, a1]
            if a0 > a1:
                ap += [((7 - i) * a0 + i * a1) // 7 for i in range(1, 7)]
            else:
                ap += [((5 - i) * a0 + i * a1) // 5 for i in range(1, 5)] + [0, 255]
            for j in range(16):
                a = ap[(ab >> (3 * j)) & 7]
                r, g, b = pal[(cb >> (2 * j)) & 3]
                q = ((by * 4 + j // 4) * w + bx * 4 + j % 4) * 4
                out[q:q + 4] = bytes((r, g, b, a))
    return bytes(out)

def free_blocks(alpha_or_rgba, w, h, bw_, bh_):
    """返回所有「块对齐 + 区域内全空(alpha==0 或完全一致)」的矩形左上角"""
    hits = []
    for y in range(0, h - bh_ + 1, 4):
        for x in range(0, w - bw_ + 1, 4):
            ok = True
            for yy in range(y, y + bh_, 4):
                for xx in range(x, x + bw_, 4):
                    q = (yy * w + xx) * 4
                    if alpha_or_rgba[q + 3] != 0:
                        ok = False; break
                if not ok: break
            if ok: hits.append((x, y))
    return hits

if __name__ == '__main__':
    import sys
    p = Path(sys.argv[1]); w, h = int(sys.argv[2]), int(sys.argv[3])
    d = p.read_bytes()
    if p.suffix == '.rgba':
        px = d[:w * h * 4]
    else:
        px = decode_bc3(d, w, h)
    nz = sum(1 for i in range(3, len(px), 4) if px[i])
    print(p.name, w, h, 'px with alpha>0:', nz, '/', w * h)
    for bw_, bh_ in ((128, 64), (16, 16)):
        f = free_blocks(px, w, h, bw_, bh_)
        print(' free %dx%d: %d spots' % (bw_, bh_, len(f)), f[:6])
