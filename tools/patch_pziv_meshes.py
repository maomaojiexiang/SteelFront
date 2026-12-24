"""Patch IVF1 / IVJ converted/*.bin and lods.json cleanly and idempotently:

1. Split bone 0 -> bone 0 (gun_barrel ONLY, recoils) vs bone 1 (bone_gun mantlet/sleeve + bone_mg_gun_twin, pitches/yaws WITHOUT recoil) across LOD0..LOD5, syncing both main and depth vertex streams.
2. On IVJ, remove the turret-top AA MG34 + mount + pintle clamp (bone_mg_aa_barrel, mg_mount_h, mg_mount_v, bone_turret_01) across LOD0..LOD5, compacting vertices cleanly and updating lods.json.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path
import numpy as np

ROOT = Path(__import__('os').environ['STEEL_ROOT'])
sys.path.insert(0, str(ROOT / "tools"))
from glbinfo import load, acc, walk


def cdist_min(a: np.ndarray, b: np.ndarray, chunk: int = 1024) -> np.ndarray:
    b2 = (b * b).sum(1)[None, :]
    out = np.empty(len(a), dtype=np.float64)
    for i in range(0, len(a), chunk):
        s = a[i : i + chunk]
        d2 = (s * s).sum(1)[:, None] + b2 - 2.0 * (s @ b.T)
        out[i : i + chunk] = np.sqrt(np.maximum(0.0, d2.min(1)))
    return out


def load_source_parts(car: str) -> dict[str, np.ndarray]:
    root = ROOT / car
    geom = json.loads((root / "converted" / "geom.json").read_text(encoding="utf-8"))
    off = np.array(geom["off"], dtype=np.float64)
    b, L, g = load(root / "source" / "Native01.glb")
    by_name: dict[str, list[np.ndarray]] = {}

    def cb(n, t, p):
        if "mesh" not in n:
            return
        nm = n.get("name", "").split("#")[-1]
        for pr in g["meshes"][n["mesh"]]["primitives"]:
            pts = acc(b, L, g, pr["attributes"]["POSITION"]).astype(np.float64) @ t[:3, :3].T + t[:3, 3] + off
            by_name.setdefault(nm, []).append(pts)

    walk(g, cb)
    return {k: np.vstack(v) for k, v in by_name.items()}


def patch_car(car: str) -> None:
    root = ROOT / car
    conv = root / "converted"
    geom = json.loads((conv / "geom.json").read_text(encoding="utf-8"))
    p0 = np.array(geom["parts"]["0"], dtype=np.float64)
    p29 = np.array(geom["parts"]["29"], dtype=np.float64)
    src = load_source_parts(car)

    gb = src["gun_barrel"]
    mant = np.vstack([src["bone_gun"], src["bone_mg_gun_twin"]])

    if car == "IVJ":
        aa_mg = np.vstack([src[k] for k in ("bone_turret_01", "mg_mount_v", "bone_mg_aa_barrel", "mg_mount_h")])
        tur_keep = np.vstack([src[k] for k in ("bone_turret", "ex_armor_turret_l_05", "ex_armor_turret_r_05") if k in src])

    lods_path = conv / "lods.json"
    lods = json.loads(lods_path.read_text(encoding="utf-8"))
    new_lods = []

    for lod, spec in enumerate(lods):
        bin_path = conv / f"{lod}.bin"
        data = bin_path.read_bytes()
        nv, nt = spec["vertices"], spec["triangles"]
        vsize, isize, w = spec["vsize"], spec["isize"], spec["width"]
        assert len(data) == vsize + isize, f"{car} LOD{lod} size mismatch"

        main_v = np.frombuffer(data[: nv * 36], dtype=np.uint8).reshape(nv, 36).copy()
        depth_v = np.frombuffer(data[nv * 36 : nv * 48], dtype=np.uint8).reshape(nv, 12).copy()
        assert np.array_equal(depth_v, main_v[:, :12]), f"{car} LOD{lod} depth stream mismatch"

        idx_dtype = "<u4" if w == 4 else "<u2"
        tris = np.frombuffer(data[vsize : vsize + nt * 3 * w], dtype=idx_dtype).reshape(nt, 3).copy()
        depth_tris = np.frombuffer(data[vsize + nt * 3 * w : vsize + nt * 6 * w], dtype=idx_dtype).reshape(nt, 3)
        assert np.array_equal(tris, depth_tris), f"{car} LOD{lod} depth index mismatch"

        loc = main_v[:, :6].view("<f2").reshape(nv, 3).astype(np.float64)
        bone = main_v[:, 8:10].view("<u2").reshape(nv)

        # Step 1: Split gun_barrel (bone 0) vs mantlet + sleeve + coax MG (bone 1)
        gun_mask = (bone == 0) | (bone == 1)
        ig = np.where(gun_mask)[0]
        wg = loc[ig] + p0
        d_gb = cdist_min(wg, gb)
        d_mn = cdist_min(wg, mant)
        is_barrel = d_gb < d_mn
        new_bones = np.where(is_barrel, 0, 1).astype("<u2")
        bone[ig] = new_bones
        depth_v[ig, 8:10] = main_v[ig, 8:10]

        t_gun = tris[np.isin(bone[tris], [0, 1]).all(1)]
        assert not ((bone[t_gun] == 0).any(1) & (bone[t_gun] == 1).any(1)).any(), f"{car} LOD{lod} mixed barrel/mantlet tris"

        # Step 2: Remove turret-top AA MG on IVJ
        removed_tris = 0
        if car == "IVJ":
            i29 = np.where(bone == 29)[0]
            w29 = loc[i29] + p29
            d_aa = cdist_min(w29, aa_mg)
            d_tk = cdist_min(w29, tur_keep)
            is_aa = (d_aa < 0.015) & (d_aa < d_tk)
            vaa = np.zeros(nv, dtype=bool)
            vaa[i29[is_aa]] = True
            tri_aa = vaa[tris].all(1)
            assert (tri_aa == vaa[tris].any(1)).all(), f"{car} LOD{lod} partial AA triangle"
            removed_tris = int(tri_aa.sum())
            if removed_tris > 0:
                tris = tris[~tri_aa]
                used, inv = np.unique(tris, return_inverse=True)
                tris = inv.reshape(-1, 3).astype(idx_dtype)
                main_v = main_v[used]
                depth_v = main_v[:, :12].copy()
                nv = len(main_v)
                nt = len(tris)

        vb = main_v.tobytes() + depth_v.tobytes()
        vb += bytes(-len(vb) % 16)
        ib = tris.astype(idx_dtype).tobytes() * 2
        ib += bytes(-len(ib) % 16)
        bin_path.write_bytes(vb + ib)

        new_spec = {
            "vertices": int(nv),
            "triangles": int(nt),
            "width": int(w),
            "vsize": int(len(vb)),
            "isize": int(len(ib)),
        }
        new_lods.append(new_spec)
        print(
            f"  [{car}] LOD{lod}: barrel={int(is_barrel.sum())} mantlet+coax={int((~is_barrel).sum())} "
            f"aa_removed_tris={removed_tris} -> verts={nv} tris={nt}"
        )

    lods_path.write_text(json.dumps(new_lods, indent=2), encoding="utf-8")


if __name__ == "__main__":
    for c in ("IVF1", "IVJ"):
        print(f"Patching {c}...")
        patch_car(c)
