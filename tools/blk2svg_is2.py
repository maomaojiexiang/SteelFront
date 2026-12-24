# Build IS-2 1944 TSh-17-2 gunner sight Ink.svg from TSh17_2.blk
# Usage: py -3 tools/blk2svg_is2.py
import math
from pathlib import Path

ROOT = Path(__import__('os').environ['STEEL_ROOT'])
OUT = ROOT / 'IS2' / 'Sight' / 'Ink.svg'

MIL = 8.0   # 1 mil = 8 px in 2048x2048 SVG (matches WT sight mil spacing inside R=623 circle)
segs = []
texts = []

def add_line_mil(x0, y0, x1, y1):
    segs.append((x0 * MIL, y0 * MIL, x1 * MIL, y1 * MIL))

def add_line_px(x0, y0, x1, y1):
    segs.append((x0, y0, x1, y1))

def add_text_mil(x, y, s):
    texts.append((x * MIL, y * MIL, s))

# 1. Outer sight bezel ring (R = 623 px matching BF1 tank scope aperture) + cardinal marks
R_RING = 623.0
N_SEG = 96
for i in range(N_SEG):
    a0 = 2.0 * math.pi * i / N_SEG
    a1 = 2.0 * math.pi * (i + 1) / N_SEG
    add_line_px(R_RING * math.cos(a0), R_RING * math.sin(a0), R_RING * math.cos(a1), R_RING * math.sin(a1))
for ang in (0, 90, 180, 270):
    ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    add_line_px(R_RING * ca, R_RING * sa, (R_RING + 70.0) * ca, (R_RING + 70.0) * sa)

# 2. TSh17_2.blk central chevron & vertical reference line (SVG +y is down)
add_line_mil(0.0, 0.0, -3.75, 6.5)
add_line_mil(0.0, 0.0,  3.75, 6.5)
add_line_mil(0.0, 2.0,  0.0, 42.0)

# 3. TSh17_2.blk horizontal windage/lead triangles (+/-8, +/-16, +/-24, +/-32 mils) and half-ticks (+/-4, 12, 20, 28)
for mx in (8, 16, 24, 32, -8, -16, -24, -32):
    sx = 1 if mx > 0 else -1
    add_line_mil(mx, 0.0, mx - sx * 1.0, 2.2)
    add_line_mil(mx, 0.0, mx + sx * 1.0, 2.2)
for mx in (4, 12, 20, 28, -4, -12, -20, -28):
    add_line_mil(mx, 0.0, mx, 1.2)
for mx in (8, 16, 24, 32):
    add_text_mil(mx, -2.5, str(mx))
    add_text_mil(-mx, -2.5, str(mx))

# 4. Three vertical ballistic scales from TSh17_2.blk:
#    Left  (-26 mil): ПГЗ (122mm OF-471 HE, 795 m/s)
#    Mid-L (-12 mil): ПГП (122mm BR-471B APHEBC, 795 m/s)
#    Right (+26 mil): ДТ (7.62mm coax DT, 817.5 m/s)
def mil_drop(dist_m, v0, drag=0.00018):
    t = (dist_m / v0) * (1.0 + drag * dist_m)
    drop_m = 0.5 * 9.81 * t * t
    return 1000.0 * drop_m / max(1.0, dist_m)

# Scale label positions & ladders (y > 0 goes down below horizontal lead line)
ladders = [
    (-28.0, 'ПГЗ', 795.0, 0.00022, [(400,'4'), (800,'8'), (1200,'12'), (1600,'16'), (2000,'20'), (2400,'24'), (2800,'28')]),
    (-13.0, 'ПГП', 795.0, 0.00016, [(400,'4'), (800,'8'), (1200,'12'), (1600,'16'), (2000,'20'), (2400,'24'), (2800,'28')]),
    ( 28.0, 'ДТ',  817.5, 0.00065, [(400,'4'), (800,'8'), (1200,'12'), (1600,'16')]),
]
for lx, title, v0, drg, ticks in ladders:
    add_text_mil(lx, 5.5, title)
    y_top = 7.5
    y_bot = y_top + mil_drop(ticks[-1][0], v0, drg) + 2.0
    add_line_mil(lx, y_top, lx, y_bot)
    for dist, lbl in ticks:
        ym = y_top + mil_drop(dist, v0, drg)
        add_line_mil(lx - 1.6, ym, lx + 1.6, ym)
        add_text_mil(lx - 4.2 if lx < 0 else lx + 4.2, ym + 0.8, lbl)
    # Intermediate 200m minor ticks
    for dist in range(200, ticks[-1][0], 400):
        ym = y_top + mil_drop(dist, v0, drg)
        add_line_mil(lx - 0.8, ym, lx + 0.8, ym)

d_str = ''.join(f'M{x0:.2f} {y0:.2f}L{x1:.2f} {y1:.2f}' for x0, y0, x1, y1 in segs)
t_str = ''.join(f'<text x="{x:.2f}" y="{y:.2f}">{s}</text>' for x, y, s in texts)
svg = (
    f'<svg xmlns="http://www.w3.org/2000/svg" width="2048" height="2048" viewBox="-1024 -1024 2048 2048">'
    f'<g stroke="#171510" fill="none" stroke-width="4.8" stroke-linecap="round"><path d="{d_str}"/></g>'
    f'<g fill="#171510" font-family="Arial" font-size="28" text-anchor="middle">{t_str}</g>'
    f'</svg>'
)
OUT.write_text(svg, encoding='utf-8')
print(f'Wrote {OUT}: segs={len(segs)}, texts={len(texts)}')
