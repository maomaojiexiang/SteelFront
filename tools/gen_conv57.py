# 从虎式/T-34-85 的 conv_geom.py 生成 T-34-57 版：只换数据（图集、名称映射、轮轴槽位、UV 平铺规则），
# 主体（切线重算、减面、LOD、履带、残骸）逐字保留。每条替换都校验命中次数。
# 用法: python tools/gen_conv57.py <conv_geom85.py> <out.py> <atlas-uv.json>
import sys, io
from pathlib import Path

src, out, atlas = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
t = src.read_text(encoding='utf-8')
EDIT = []
def E(old, new, n=1): EDIT.append((old, new, n))


E('''ATLAS = {0: (0, 0, 2048, 2048), 3: (2048, 0, 2048, 1024), 4: (2048, 0, 2048, 1024), 5: (2048, 1024, 1024, 512),
         6: (2048, 1536, 128, 512), 7: (3072, 1024, 512, 512), 9: (3584, 1024, 512, 256), 12: (3584, 1280, 256, 256),
         10: (3072, 1536, 512, 512), 11: (3584, 1536, 512, 512), 8: None, 13: None, 1: 'track', 2: 'track'}''',
  '''# 图集直接沿用交付的 4096 BC7（T-34-57 版），格子从 atlas-uv.json 换算
AU = json.load(open(r'%s'))
ATLAS = {int(k): (int(round(v['offset'][0] * 4096)), int(round(v['offset'][1] * 4096)),
                  int(round(v['scale'][0] * 4096)), int(round(v['scale'][1] * 4096))) for k, v in AU.items()}
ATLAS[4] = 'track'; ATLAS[5] = 'track'          # 两条履带，各自单独的 1024x512 贴图''' % atlas)

# ---- 2. 名称集合：57 的车体机枪叫 bone_mg_hull，同轴叫 bone_mg_coax（都挂炮耳）
E("GUN = {'bone_gun', 'gun_barrel', 'bone_mg_gun_twin'}",
  "GUN = {'bone_gun', 'gun_barrel', 'bone_mg_coax'}")
E("HULLMG = {'bone_mg_body', 'bone_mg_body_mask_sphere'}",
  "HULLMG = {'bone_mg_hull'}")

# ---- 3. 枢轴：57 的球座枢轴就是球心（bbox 中心与枢轴完全重合），不需要拟合
E("R = piv['bone_turret']; TN = piv['bone_gun']; B_OLD = piv['bone_mg_body_mask_sphere']",
  "R = piv['bone_turret']; TN = piv['bone_gun']; B_OLD = piv['bone_mg_hull']")

t_head = t.index('def ball_centre():')
t_tail = t.index("B = ball_centre(); print('hull MG ball centre', B.round(4), 'source pivot', B_OLD.round(4))")
E(t[t_head:t_tail + len("B = ball_centre(); print('hull MG ball centre', B.round(4), 'source pivot', B_OLD.round(4))")],
  "B = B_OLD                                  # 57: the source pivot is the sphere centre (verified: mesh bbox centre == pivot)\n"
  "print('hull MG ball centre', B.round(4), 'source pivot', B_OLD.round(4))")

# ---- 4. 轮子槽位：雷诺固定的 61 槽部件表，10 个负重轮 5 个一排，6 个备件槽挂在第 3/4/5 轮（没有几何）
E("WHEEL = {'wheel_l_front': 33, 'wheel_r_front': 34, 'wheel_r_drive': 35, 'wheel_l_drive': 36}",
  "WHEEL = {'wheel_l_idler': 33, 'wheel_r_idler': 34, 'wheel_r_drive': 35, 'wheel_l_drive': 36}")

# ---- 5. UV：炮管 U 沿长度平铺 6.36 次（图集只有一块）：按三角形把 U 折回同一格
# v0.5702: v0.5701 的 /7 把整张贴图挤进一格，炮管在游戏里纯黑；改回每格循环（跨整数边界的三角形复制顶点保持连续）
a = t.index("        X0, Y0, W, Hh = dst\n")
b = t.index("        uv = (uv * [W, Hh] + [X0, Y0]) / 4096\n")
E(t[a:b],
  "        X0, Y0, W, Hh = dst\n"
  "        if nm == 'gun_barrel':\n"
  "            # v0.5703: source barrel U tiles 6.36 times along the length; fold every triangle back into one tile\n"
  "            u_raw = uv[:, 0]; fu = u_raw - np.floor(u_raw)\n"
  "            T = u_raw[f]; cross = np.floor(T.min(1)) != np.floor(T.max(1))\n"
  "            if cross.any():\n"
  "                dup = {}; old_f = f.copy()\n"
  "                for ti in np.where(cross)[0]:\n"
  "                    row = fu[old_f[ti]]\n"
  "                    a_ = row.copy(); a_[row < .5] += 1.0\n"
  "                    b_ = row.copy(); b_[row >= .5] -= 1.0\n"
  "                    useA = (a_.max() - 1.0) <= -b_.min()\n"
  "                    for ci in range(3):\n"
  "                        v = int(old_f[ti, ci])\n"
  "                        tgt = fu[v] + (1.0 if (useA and fu[v] < .5) else (-1.0 if ((not useA) and fu[v] >= .5) else 0.0))\n"
  "                        if tgt != fu[v]:\n"
  "                            k = (v, round(float(tgt), 6))\n"
  "                            if k not in dup:\n"
  "                                dup[k] = len(x); x = np.vstack([x, x[v:v+1]]); nrm = np.vstack([nrm, nrm[v:v+1]]); tan = np.vstack([tan, tan[v:v+1]]); uv = np.vstack([uv, uv[v:v+1]]); fu = np.append(fu, tgt)\n"
  "                            f[ti, ci] = dup[k]\n"
  "            uv = uv.copy(); uv[:, 0] = fu\n"
  "            ur = uv\n"
  "            assert ur.min() > -.25 and ur.max() < 1.25, (nm, m, ur.min(0), ur.max(0))\n"
  "        else:\n"
  "            ur = uv; assert ur.min() > -.01 and ur.max() < 1.01, (nm, m, ur.min(0), ur.max(0))\n"
  "        uv = ur.clip(.002, .998)\n")

# ---- 5b. 朝向（v0.5702）：驾驶舱盖 sides 投票把盖板 268/332 面判成朝内翻转 -> 游戏里背面剔除，舱盖消失；保留源绕序
E("            sd = SIDES[k0:k0 + len(f)]; assert len(sd) == len(f)\n",
  "            sd = SIDES[k0:k0 + len(f)]; assert len(sd) == len(f)\n"
  "            if nm == 'hatch_driver': sd = sd.copy(); sd[:] = 0   # v0.5702: ray vote flipped the cover (missing hatch in game); keep source winding\n")

# ---- 5c. 履带（v0.5702）：57 源履带面朝内（要翻面），但 V 方向已经和虎式/T-34 转换后一致（底部 dV/dz = +1.333/米），不能再翻 V，否则游戏里滚动反向
E("            # v0.3402: the source track faces and normals point into the loop and its V runs front-to-back on top, both opposite to the Tiger\n"
  "            # (which reads inside-out and scrolls backwards in game): turn the faces out, flip V to the Tiger direction, rebuild tangents\n"
  "            f = f[:, ::-1].copy(); nrm = -nrm; uv = uv * [1, -1]\n",
  "            # v0.5702: 57 source track faces point inward (flip them), but V already runs the Tiger/T-34 way (bottom dV/dz > 0): keep V\n"
  "            f = f[:, ::-1].copy(); nrm = -nrm\n")

# ---- 5d. 车体机枪（v0.5703）：57 源模型只把球形罩 bone_mg_hull 挂在机枪骨上，枪管/机匣被烘进 root（骨 37/44）-> 罩子转枪管不转。
# 把 root 里位于球座轴线附近、整块连通的小部件（机匣筒、枪管、枪口、支架、罩后板）改绑到部件 43（球座枢轴 B），随球座一起转动
E("        parts.append(dict(name=nm, bone=bone, x=x, f=f, n=nrm, tan=tan, uv=uv, size=float(np.linalg.norm(np.ptp(x, axis=0)))))\n",
  "        if nm == 'root':\n"
  "            par = np.arange(len(x))\n"
  "            def _fd(a):\n"
  "                while par[a] != a:\n"
  "                    par[a] = par[par[a]]; a = par[a]\n"
  "                return a\n"
  "            for _t in f:\n"
  "                r0 = _fd(int(_t[0]))\n"
  "                for _v in _t[1:]:\n"
  "                    r = _fd(int(_v))\n"
  "                    if r != r0: par[r] = r0\n"
  "            rt = np.array([_fd(int(v)) for v in range(len(x))])\n"
  "            mg_roots = set()\n"
  "            for r in np.unique(rt):\n"
  "                pts = x[rt == r]\n"
  "                lo = pts.min(0); hi = pts.max(0)\n"
  "                if lo[0] >= -0.625 and hi[0] <= -0.435 and lo[1] >= 1.13 and hi[1] <= 1.34 and lo[2] >= 2.10 and hi[2] <= 2.90 and len(pts) < 800:\n"
  "                    mg_roots.add(int(r))\n"
  "                    print('  hull MG root comp', int(r), 'verts', len(pts), 'bbox', lo.round(3), hi.round(3))\n"
  "            sel = np.array([int(r) in mg_roots for r in rt[f[:, 0]]])\n"
  "            if sel.any() and (~sel).any():\n"
  "                def _sub(mask, nm2, bn):\n"
  "                    ff = f[mask]; uu, iv = np.unique(ff, return_inverse=True)\n"
  "                    return dict(name=nm2, bone=bn, x=x[uu], f=iv.reshape(-1, 3), n=nrm[uu], tan=tan[uu], uv=uv[uu], size=float(np.linalg.norm(np.ptp(x[uu], axis=0))))\n"
  "                parts.append(_sub(~sel, 'root', bone)); parts.append(_sub(sel, 'root_mg', 43))\n"
  "                print('hull MG gun: %d tris bound to part 43' % int(sel.sum()))\n"
  "            else:\n"
  "                parts.append(dict(name=nm, bone=bone, x=x, f=f, n=nrm, tan=tan, uv=uv, size=float(np.linalg.norm(np.ptp(x, axis=0)))))\n"
  "        else:\n"
  "            parts.append(dict(name=nm, bone=bone, x=x, f=f, n=nrm, tan=tan, uv=uv, size=float(np.linalg.norm(np.ptp(x, axis=0)))))\n")
# 车体机枪枪口位置随枪管一起改到 root_mg 部件上（原来只量球罩，枪口点停在球心附近）
E("            hullmg_tip_z=float(max(p['x'][:, 2].max() for p in parts if p['name'] == 'bone_mg_body')),",
  "            hullmg_tip_z=float(max(p['x'][:, 2].max() for p in parts if p['name'] in ('bone_mg_hull', 'root_mg'))),")

# ---- 6. geom.json 里的网格名
E("piv['bone_mg_gun_twin']", "piv['bone_mg_coax']")
E("p['name'] == 'bone_mg_gun_twin'", "p['name'] == 'bone_mg_coax'")

for old, new, n in EDIT:
    c = t.count(old)
    if c != n:
        raise SystemExit('hits %d (want %d) for %r' % (c, n, old[:80]))
    t = t.replace(old, new)
out.write_text(t, encoding='utf-8')
print('written', out, len(t), 'bytes,', len(EDIT), 'edits')
