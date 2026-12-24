"""Split IVF1 Schuerzen & turret cages into 8 independent breakable part slots (0..5.bin + collision.hkres + collision86.hkres):
  13: Turret Left Cage  (Addon_ex_armor_turret_l_01, l_02)
  15: Turret Right Cage (Addon_ex_armor_turret_r_01, r_02)
   5: Hull Left Front   (Addon_ex_armor_body_l_01, l_02, l_05)
  14: Hull Left Mid     (Addon_ex_armor_body_l_03, l_06)
   9: Hull Left Rear    (Addon_ex_armor_body_l_04, l_07)
  16: Hull Right Front  (Addon_ex_armor_body_r_01, r_02, r_08)
  25: Hull Right Mid    (Addon_ex_armor_body_r_03, r_09)
  26: Hull Right Rear   (Addon_ex_armor_body_r_04, r_10)
Idempotent: backs up v4103 converted files on first run and reads clean base collision from backup.
"""
from __future__ import annotations

import hashlib
import json
import shutil
import struct
import sys
from pathlib import Path
import numpy as np

ROOT = Path(__import__('os').environ['STEEL_ROOT'])
sys.path.insert(0, str(ROOT / "tools"))
from glbinfo import load, acc, walk
import hkscale as h

CONV = ROOT / "IVF1" / "converted"
BAK = ROOT / "IVF1" / "converted_bak_v4103"

BACKUP_FILES = [f"{i}.bin" for i in range(6)] + ["lods.json", "collision.hkres", "collision86.hkres", "hit_review.json"]

TURRET_L_NAMES = {"Addon_ex_armor_turret_l_01", "Addon_ex_armor_turret_l_02"}
TURRET_R_NAMES = {"Addon_ex_armor_turret_r_01", "Addon_ex_armor_turret_r_02"}
HULL_SKIRT_GROUPS = {
    5:  {"Addon_ex_armor_body_l_01", "Addon_ex_armor_body_l_02", "Addon_ex_armor_body_l_05"},
    14: {"Addon_ex_armor_body_l_03", "Addon_ex_armor_body_l_06"},
    9:  {"Addon_ex_armor_body_l_04", "Addon_ex_armor_body_l_07"},
    16: {"Addon_ex_armor_body_r_01", "Addon_ex_armor_body_r_02", "Addon_ex_armor_body_r_08"},
    25: {"Addon_ex_armor_body_r_03", "Addon_ex_armor_body_r_09"},
    26: {"Addon_ex_armor_body_r_04", "Addon_ex_armor_body_r_10"},
}


def ensure_backup() -> None:
    if not BAK.exists():
        BAK.mkdir(parents=True)
        for fn in BACKUP_FILES:
            src = CONV / fn
            if src.exists():
                shutil.copy2(src, BAK / fn)
        print(f"Backed up clean v4103 files to {BAK}")


def cdist_min(a: np.ndarray, b: np.ndarray, chunk: int = 1024) -> np.ndarray:
    b2 = (b * b).sum(1)[None, :]
    out = np.empty(len(a), dtype=np.float64)
    for i in range(0, len(a), chunk):
        s = a[i : i + chunk]
        d2 = (s * s).sum(1)[:, None] + b2 - 2.0 * (s @ b.T)
        out[i : i + chunk] = np.sqrt(np.maximum(0.0, d2.min(1)))
    return out


def split_bins() -> None:
    geom = json.loads((CONV / "geom.json").read_text(encoding="utf-8"))
    off = np.array(geom["off"], dtype=np.float64)
    p29 = np.array(geom["parts"]["29"], dtype=np.float64)
    p44 = np.array(geom["parts"]["44"], dtype=np.float64)

    b, L, g = load(ROOT / "IVF1" / "source" / "Native01.glb")
    by_name: dict[str, list[np.ndarray]] = {}

    def cb(n, t, p):
        if "mesh" not in n:
            return
        nm = n.get("name", "").split("#")[-1]
        for pr in g["meshes"][n["mesh"]]["primitives"]:
            pts = acc(b, L, g, pr["attributes"]["POSITION"]).astype(np.float64) @ t[:3, :3].T + t[:3, 3] + off
            by_name.setdefault(nm, []).append(pts)

    walk(g, cb)
    src = {k: np.vstack(v) for k, v in by_name.items()}

    turret_pools = {
        13: np.vstack([src[k] for k in sorted(TURRET_L_NAMES)]),
        15: np.vstack([src[k] for k in sorted(TURRET_R_NAMES)]),
    }
    turret_rest_names = [
        k for k in src
        if k in {"bone_turret", "ex_decor_04", "hatch_01", "hatch_02", "hatch_03", "hatch_04", "hatch_05", "hatch_06",
                 "Addon_ex_mount_lantern_01", "Addon_ex_lantern_01", "Addon_ex_cabel_lantern_01"}
    ]
    turret_pools[29] = np.vstack([src[k] for k in turret_rest_names])

    all_hull_skirts = {n for s in HULL_SKIRT_GROUPS.values() for n in s}
    excluded_from_44 = all_hull_skirts | TURRET_L_NAMES | TURRET_R_NAMES | set(turret_rest_names) | {
        "gun_barrel", "bone_gun", "bone_mg_gun_twin", "bone_mg_v_02", "track_l", "track_r",
        "wheel_l_back", "wheel_l_drive", "wheel_r_back", "wheel_r_drive",
    } | {k for k in src if k.startswith("wheel_l_0") or k.startswith("wheel_r_0")}
    hull_pools = {part: np.vstack([src[k] for k in sorted(names)]) for part, names in HULL_SKIRT_GROUPS.items()}
    p44_all = np.vstack([v for k, v in src.items() if k not in excluded_from_44])
    hull_pools[44] = p44_all[np.abs(p44_all[:, 0]) > 0.85]

    def assign_by_cc(tris_arr: np.ndarray, cand_idx: np.ndarray, world_pts: np.ndarray, pools: dict[int, np.ndarray], keys: list[int], default_key: int) -> np.ndarray:
        """Assign each triangle connected component in cand_idx to the closest pool, preventing mixed-bone triangles."""
        is_cand = np.zeros(len(world_pts), dtype=bool)
        is_cand[cand_idx] = True
        par = np.arange(len(world_pts), dtype=np.int32)

        def find(a: int) -> int:
            while par[a] != a:
                par[a] = par[par[a]]
                a = par[a]
            return a

        mask_t = is_cand[tris_arr].all(1)
        for a, b0, c0 in tris_arr[mask_t]:
            ra, rb, rc = find(int(a)), find(int(b0)), find(int(c0))
            if rb != ra:
                par[rb] = ra
            if rc != ra:
                par[rc] = ra

        # Map each candidate vertex to root
        roots = np.array([find(int(v)) for v in cand_idx], dtype=np.int32)
        # Compute distance matrix ONLY for unique vertices where needed:
        # For hull (default 44 or 37), vertices with |x| <= 0.90 are definitely hull -> skip cdist!
        out_bones = np.full(len(cand_idx), default_key, dtype="<u2")
        if default_key in (37, 44):
            sub_mask = np.abs(world_pts[cand_idx, 0]) > 0.90
        else:
            sub_mask = np.ones(len(cand_idx), dtype=bool)

        sub_idx = np.where(sub_mask)[0]
        if len(sub_idx):
            d_mat = np.vstack([cdist_min(world_pts[cand_idx[sub_idx]], pools[k]) for k in keys])  # (K, M)
            # Aggregate summed distances per connected component root
            sub_roots = roots[sub_idx]
            uniq_r, inv_r = np.unique(sub_roots, return_inverse=True)
            comp_scores = np.zeros((len(keys), len(uniq_r)), dtype=np.float64)
            for ki in range(len(keys)):
                np.add.at(comp_scores[ki], inv_r, d_mat[ki])
            # However, if a component extends into |x| <= 0.90 (i.e. hull @root!), keep it as default_key:
            if default_key in (37, 44):
                non_cand_roots = set(roots[~sub_mask].tolist())
                for ri, r_id in enumerate(uniq_r):
                    if int(r_id) in non_cand_roots:
                        comp_scores[:, ri] = 1e18
                        comp_scores[keys.index(default_key), ri] = 0.0
            win_k = np.array([keys[i] for i in comp_scores.argmin(0)], dtype="<u2")
            out_bones[sub_idx] = win_k[inv_r]
        return out_bones

    lods = json.loads((CONV / "lods.json").read_text(encoding="utf-8"))
    for lod, spec in enumerate(lods):
        bin_path = CONV / f"{lod}.bin"
        src_bin = BAK / f"{lod}.bin"
        data = bytearray((src_bin if src_bin.exists() else bin_path).read_bytes())
        nv, nt = spec["vertices"], spec["triangles"]
        vsize, isize, w = spec["vsize"], spec["isize"], spec["width"]
        assert len(data) == vsize + isize

        main_v = np.frombuffer(data[: nv * 36], dtype=np.uint8).reshape(nv, 36).copy()
        depth_v = np.frombuffer(data[nv * 36 : nv * 48], dtype=np.uint8).reshape(nv, 12).copy()
        idx_dtype = "<u4" if w == 4 else "<u2"
        tris = np.frombuffer(data[vsize : vsize + nt * 3 * w], dtype=idx_dtype).reshape(nt, 3)
        loc = main_v[:, :6].view("<f2").reshape(nv, 3).astype(np.float64)
        bone = main_v[:, 8:10].view("<u2").reshape(nv)

        # 1. Split turret cages (bones 29, 13, 15)
        t_idx = np.where(np.isin(bone, [29, 13, 15]))[0]
        bone[t_idx] = assign_by_cc(tris, t_idx, loc + p29, turret_pools, [13, 15, 29], 29)
        depth_v[t_idx, 8:10] = main_v[t_idx, 8:10]

        # 2. Split hull skirts (LOD0..3 use bone 44, LOD4..5 use bone 37)
        hull_def = 37 if lod >= 4 else 44
        if hull_def != 44:
            hull_pools_lod = {k: v for k, v in hull_pools.items() if k != 44}
            hull_pools_lod[hull_def] = hull_pools[44]
            h_keys = [5, 14, 9, 16, 25, 26, hull_def]
        else:
            hull_pools_lod = hull_pools
            h_keys = [5, 14, 9, 16, 25, 26, 44]
        h_idx = np.where(np.isin(bone, h_keys))[0]
        bone[h_idx] = assign_by_cc(tris, h_idx, loc + p44, hull_pools_lod, h_keys, hull_def)
        depth_v[h_idx, 8:10] = main_v[h_idx, 8:10]

        # Assert zero mixed-bone triangles across turret or hull pools
        tb = bone[tris]
        bad = (tb[:, 0] != tb[:, 1]) | (tb[:, 1] != tb[:, 2])
        assert not bad.any(), f"LOD{lod}: {bad.sum()} mixed-bone triangles"

        vb = main_v.tobytes() + depth_v.tobytes()
        vb += bytes(-len(vb) % 16)
        assert len(vb) == vsize
        bin_path.write_bytes(vb + bytes(data[vsize:]))

        counts = {k: int((bone == k).sum()) for k in [13, 15, 29, 5, 14, 9, 16, 25, 26, hull_def]}
        print(f"  LOD{lod}: {counts}")


def make_box_mesh(xmin: float, xmax: float, ymin: float, ymax: float, zmin: float, zmax: float, split_tris: bool = False):
    V = np.array([
        [xmin, ymin, zmin], [xmax, ymin, zmin], [xmax, ymax, zmin], [xmin, ymax, zmin],
        [xmin, ymin, zmax], [xmax, ymin, zmax], [xmax, ymax, zmax], [xmin, ymax, zmax],
    ], dtype=np.float64)
    # 6 outward-facing quads (verified right-hand cross product outward)
    Q = [
        [0, 3, 2, 1],  # -Z back
        [4, 5, 6, 7],  # +Z front
        [0, 4, 7, 3],  # -X right
        [1, 2, 6, 5],  # +X left
        [0, 1, 5, 4],  # -Y bottom
        [3, 7, 6, 2],  # +Y top
    ]
    if not split_tris:
        return V, Q, []
    q0 = Q.pop()
    T = [
        [q0[0], q0[1], q0[2], q0[2]],
        [q0[0], q0[2], q0[3], q0[3]],
    ]
    return V, Q, T


def make_pent_prism(pts_xz: list[tuple[float, float]], ymin: float, ymax: float):
    """5-gon extruded prism (10 verts, 7 quads, 2 tris) covering a bent turret cage plate.
    pts_xz must be ordered CCW when viewed from +Y (so +Y cap is outward).
    """
    assert len(pts_xz) == 5
    # Verify CCW area in XZ: in Y-up right-handed coords, +Y looks down on X(right), Z(down-screen = -up),
    # cross((x1-x0, 0, z1-z0), (x2-x0, 0, z2-z0)).y = (z1-z0)*(x2-x0) - (x1-x0)*(z2-z0).
    # We fix winding automatically per face against centroid!
    V = np.array(
        [[x, ymin, z] for x, z in pts_xz] + [[x, ymax, z] for x, z in pts_xz],
        dtype=np.float64,
    )
    center = V.mean(0)

    def orient_poly(idxs):
        pts = V[idxs]
        n = np.cross(pts[1] - pts[0], pts[2] - pts[0])
        if np.dot(n, pts.mean(0) - center) < 0:
            idxs = idxs[::-1]
        return idxs

    Q = []
    # 5 side quads
    for i in range(5):
        j = (i + 1) % 5
        Q.append(orient_poly([i, j, j + 5, i + 5]))
    # Bottom cap (5-gon -> quad + tri) and Top cap (5-gon -> quad + tri)
    # Split pentagon (0,1,2,3,4) along diagonal (0,2) or (4,2) depending on concavity:
    # Our P4 is inner corner between P3 and P0, while P0->P1->P2->P3->P4 wraps convexly around P4.
    # Triangle (P0, P1, P2) + Quad (P0, P2, P3, P4) decomposes P0..P4 cleanly!
    Q.append(orient_poly([0, 2, 3, 4]))
    Q.append(orient_poly([5, 7, 8, 9]))
    tri_bot = orient_poly([0, 1, 2])
    tri_top = orient_poly([5, 6, 7])
    T = [
        [tri_bot[0], tri_bot[1], tri_bot[2], tri_bot[2]],
        [tri_top[0], tri_top[1], tri_top[2], tri_top[2]],
    ]
    return V, Q, T


def cook_collisions() -> None:
    raw = bytearray((BAK / "collision.hkres").read_bytes())
    nT, _, oT, _, _, oB = struct.unpack_from("<6I", raw, 0)
    assert nT == 61

    t44 = np.frombuffer(raw, "<f4", 4, oT + 16 * 44).copy()
    t29 = np.frombuffer(raw, "<f4", 4, oT + 16 * 29).copy()
    for j in (5, 14, 9, 16, 25, 26):
        np.frombuffer(raw, "<f4", 4, oT + 16 * j)[:] = t44
    for j in (13, 15):
        np.frombuffer(raw, "<f4", 4, oT + 16 * j)[:] = t29

    # Define the 8 outer plate shapes in IVF1 1.0x model space
    shapes = {
        5:  make_box_mesh(1.44, 1.61, 0.49, 1.64, 0.99, 2.85, split_tris=False),
        14: make_box_mesh(1.44, 1.61, 0.48, 1.63, -0.77, 0.99, split_tris=True),
        9:  make_box_mesh(1.44, 1.61, 0.49, 1.63, -2.30, -0.77, split_tris=False),
        16: make_box_mesh(-1.61, -1.44, 0.49, 1.64, 0.99, 2.85, split_tris=True),
        25: make_box_mesh(-1.61, -1.44, 0.49, 1.63, -0.77, 0.99, split_tris=False),
        26: make_box_mesh(-1.61, -1.44, 0.49, 1.63, -2.30, -0.77, split_tris=False),
        13: make_pent_prism([(0.98, 1.08), (1.38, 0.19), (1.26, -0.35), (0.08, -1.35), (1.12, -0.35)], 1.716, 2.265),
        15: make_pent_prism([(-0.88, 1.05), (-1.02, -0.35), (0.03, -1.35), (-1.15, -0.35), (-1.26, 0.18)], 1.716, 2.257),
    }

    fl = h.fl
    for n, Aa in h.read(raw).items():
        b = Aa["b"]
        # Expand broadphase compound AABB so +X skirts (+1.61) are never culled
        for bk in Aa["box"]:
            ba = fl(b, bk, 8).reshape(2, 4)[:, :3]
            ba[0, 0] = min(float(ba[0, 0]), -1.82)
            ba[1, 0] = max(float(ba[1, 0]), 1.65)
            ba[1, 1] = max(float(ba[1, 1]), 2.82)
        for j, (V, Q, T_tris) in shapes.items():
            k, ss = Aa["mesh"][j]
            s = ss[0]
            nv, nf = b[s + 60], b[s + 64]
            org = fl(b, s + 32, 3)
            sc = fl(b, s + 44, 3)
            T = np.frombuffer(raw, "<f4", 3, oT + 16 * j).astype(float)

            arr = np.array([V.min(0) - 0.01, V.max(0) + 0.01]) - T
            for p in (k + 32, s):
                fl(b, p, 8).reshape(2, 4)[:, :3][:] = arr
            np.frombuffer(raw, "<f4", 8, oB + 32 * j).reshape(2, 4)[:, :3][:] = arr
            org[:] = arr[0]
            sc[:] = (arr[1] - arr[0]) / [2047.0, 2047.0, 1023.0]

            fp = s + ((80 + (2 * nf - 1) * 4 + 15) // 16 * 16)
            pr = np.frombuffer(b, "u1", 4 * nf, fp).reshape(-1, 4)
            ts = pr[:, 2] == pr[:, 3]
            t = int(ts.sum())
            assert len(V) <= nv, (j, len(V), nv)
            assert t == len(T_tris), (j, t, len(T_tris))
            assert len(Q) <= nf - t, (j, len(Q), nf - t)

            body = list(Q)
            m = len(body)
            while len(body) < nf - t:
                body.append(body[len(body) % m])
            pr[~ts] = body
            if t:
                pr[ts] = T_tris

            d_off = s + (((80 + (2 * nf - 1) * 4 + 15) // 16 * 16 + 4 * nf + 15) // 16) * 16
            u = np.frombuffer(b, "<u4", nv, d_off)
            VV = np.vstack([V, np.repeat(V[:1], nv - len(V), 0)])
            g = np.rint((VV - org - T) / sc).astype("i8")
            assert (g >= 0).all() and (g <= [2047, 2047, 1023]).all(), (j, g.min(0), g.max(0))
            u[:] = g[:, 0] | (g[:, 1] << 11) | (g[:, 2] << 22)

            nodes = np.frombuffer(b, "u1", (2 * nf - 1) * 4, s + 80).reshape(-1, 4)
            assert sorted(int(a) // 2 for a in nodes[:, 3] if a % 2 == 0) == list(range(nf))
            nodes[:, :3] = 0

            W = np.c_[u & 2047, (u >> 11) & 2047, u >> 22] * sc + org + T
            assert abs(W - VV).max() < 5e-3, (j, abs(W - VV).max())
            for f in pr.tolist():
                for tt in ([f[0], f[1], f[2]],) + (([f[0], f[2], f[3]],) if f[2] != f[3] else ()):
                    area = np.linalg.norm(np.cross(W[tt[1]] - W[tt[0]], W[tt[2]] - W[tt[0]])) / 2
                    assert area > 1e-4, (j, f, area)

    (CONV / "collision.hkres").write_bytes(raw)
    raw86 = h.scale(bytes(raw), [0.86, 0.86, 0.86])
    (CONV / "collision86.hkres").write_bytes(raw86)
    print("collision.hkres   SHA256:", hashlib.sha256(raw).hexdigest().upper())
    print("collision86.hkres SHA256:", hashlib.sha256(raw86).hexdigest().upper())


if __name__ == "__main__":
    ensure_backup()
    split_bins()
    cook_collisions()
