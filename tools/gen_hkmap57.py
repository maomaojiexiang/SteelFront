# 从 T-34-85 的 hkmap.py 生成 T-34-57 版：只换碰撞映射的尺度常数（炮塔盒、车体宽度、炮管长度、履带宽、总包围盒）。
# 用法: python tools/gen_hkmap57.py <hkmap85.py> <out.py>
import sys
from pathlib import Path

src, out = Path(sys.argv[1]), Path(sys.argv[2])
t = src.read_text(encoding='utf-8')
EDIT = []
def E(old, new, n=1): EDIT.append((old, new, n))

# 不再自己拼 sys.path：hkscale 由 PYTHONPATH 提供
E("sys.path.insert(0, sys.path[0] + '/..')\n", "")

# 炮塔盒：虎式参考盒 x ±1.12, y -.05..+.75, z -1.104..1.076 -> 57 实测（相对炮塔环）
#   57 炮塔网格（bone 29，含顶盖）相对环: x ±0.900, y -0.043..0.814, z -1.233..0.994
E("ta = np.array([1.0 / 1.12, .86 / .8, 2.8 / 2.18]); tc = np.array([0, .14 + .05 * ta[1], -.14 + .014 * ta[2]])",
  "ta = np.array([.900 / 1.12, .857 / .8, 2.227 / 2.18])\n"
  "tc = np.array([0, -.043 + .05 * ta[1], -1.233 + 1.104 * ta[2]])   # 57: anchored on the turret box min corner like the 85")

# 车体宽度：85 用 1.291（装甲盒半宽），57 网格半宽 1.546 vs 85 的 1.522 -> 按比例
E("HULL = np.array([1.291 / 1.57, .97, 1.0])",
  "HULL = np.array([1.311 / 1.57, .97, 1.0])       # 1.311 = 1.291 * (57 hull half 1.546 / 85 hull half 1.522)")

# 炮管长度：85 用 3.567/4.07；57 的炮口到炮耳 = 4.9655-1.6678
E("a = np.array([1, 1, 3.567 / 4.07]) if j == 0 else np.ones(3)",
  "a = np.array([1, 1, 3.298 / 4.07]) if j == 0 else np.ones(3)")

# 履带宽度：85 用 .52/.73；57 实测履带 0.571 宽
E("return n, np.array([.52 / .73, HULL[1], 1]), Z",
  "return n, np.array([.571 / .73, HULL[1], 1]), Z")

# 总包围盒：85 是 [-1.6, lo1, -2.95] .. [1.6, max(hi1,2.75), max(hi2,3.4)]；57 车体 ±1.55 / 顶 2.35 / 前 3.49
E("lo, hi = x.astype(float).copy(); x[0] = np.minimum(lo * [1, 1, 1], [-1.6, lo[1], -2.95]); x[1] = [1.6, max(hi[1], 2.75) if kind == 'car' else hi[1] * HULL[1], max(hi[2], 3.4)]",
  "lo, hi = x.astype(float).copy(); x[0] = np.minimum(lo * [1, 1, 1], [-1.6, lo[1], -2.95]); x[1] = [1.6, max(hi[1], 2.55) if kind == 'car' else hi[1] * HULL[1], max(hi[2], 3.5)]")

# v0.5706 车头 glacis 压回 57 实测斜面（同 T-34-85 v0.3406）：.866y+.5z=2.258 -> z(y=.85)=3.044
E("GZ0, GY0, GK = 3.50, .85, 1.732",
  "GZ0, GY0, GK = 3.044, .85, 1.732   # 57 measured glacis .866y+.5z=2.258")

for old, new, n in EDIT:
    c = t.count(old)
    if c != n:
        raise SystemExit('hits %d (want %d) for %r' % (c, n, old[:70]))
    t = t.replace(old, new)
out.write_text(t, encoding='utf-8')
print('written', out, len(EDIT), 'edits')
