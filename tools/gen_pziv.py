"""Generate Frosty stage scripts, vehicle.ps1, and check.json for IVF1 / IVJ.

Follows the Tiger v0.86 / T-34-85 0.3420 generator architecture:
- 2 crew seats (F1 Commander/Gunner + F2 Hull MG34; no F3 observer).
- Built standalone on top of ref\\TigerE_v87.fbmod.
- Exact PzIV geometry (off-center turret ring X=0.0554, 16 road wheels, stepped hulls, sights).
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__import__('os').environ['STEEL_ROOT'])
SRC_TIGER = ROOT / "ref" / "tiger_stages_v86"
SRC_T3457 = ROOT / "fw" / "vehicles" / "T3457" / "stages"

K = 0.86

SPECS = {
    "IVF1": {
        "car": "IVF1",
        "lower": "ivf1",
        "ver": "0.4103",
        "mod_desc": "Panzer IV Ausf. F1 (short 75mm KwK 37 L/24 close-support, experimental slot on Tiger v0.87).",
        "pkg_sfx": "F1",
        "ent_guid": "4f100001-a1b2-4c3d-8e4f-111111114101",
        "is_ap_primary": False,
        "scroll": 2.4154,
        "side_part_dx": 0.3232,
        "hull_box": "-1.39,-0.02,-2.21,0,1.38,3.13,2.77,0",
        "track_box": "-0.21,-0.02,-2.08,0,0.21,0.94,2.66,0",
        "wreck_box": "-1.24,-0.03,-2.22,0,1.24,1.45,2.78,0",
        "exhaust": {
            "single": True,
            "x_pos": -0.1273,
            "y_pos": 0.6334,
            "z_pos": -1.5935,
            "x_neg": -0.1273,
            "y_neg": 0.6334,
            "z_neg": -1.5935,
            "m9": "1,0,0,0,-0.866,-0.5,0,0.5,-0.866",
        },
        # Primary slot 1 (KwK 37 HE anti-infantry) + slot 5 (KwK 37 HEAT anti-armor)
        "slot1_name": "KwK37_HE",
        "slot1_firing": "KwK37_HE_Firing",
        "slot1_unlock": "U_IVF1_KwK37_HE",
        "slot1_reload": "3.6",
        "slot1_speed": "195",
        "slot1_blast": "95",
        "slot1_blast_r": "5.0",
        "slot1_inner_r": "2.0",
        "slot1_dmg_start": "240",
        "slot1_dmg_end": "240",
        "slot5_name": "KwK37_HEAT",
        "slot5_firing": "KwK37_HEAT_Firing",
        "slot5_unlock": "U_IVF1_KwK37_HEAT",
        "slot5_reload": "4.8",
        "slot5_speed": "180",
        "slot5_blast": "40",
        "slot5_blast_r": "2.2",
        "slot5_inner_r": "0.8",
        "slot5_dmg_start": "480",
        "slot5_dmg_end": "480",
        "skins": [
            ("IVF1_Native01", "Native01", "原廠裝甲灰",
             "德軍戰車前期標準暗灰色（RAL 7021 裝甲灰）塗裝，配指揮型附加裝甲與夜視儀。",
             "Panzer Grey",
             "Standard early-war dark grey (Dunkelgrau) finish with command applique armor and night-vision equipment."),
            ("IVF1_Native02", "Native02", "冬季白洗",
             "裝甲灰底色上塗刷冬季白色偽裝塗料，邊角磨損處露出底漆。",
             "Winter Whitewash",
             "Winter whitewash applied over dark grey, worn at the edges."),
            ("IVF1_Native03", "Native03", "非洲沙漠黃",
             "熱帶黃褐色沙漠塗裝，適用於北非及乾燥開闊地形。",
             "Afrika Sand",
             "Tropical desert sand finish suited for North Africa and arid terrain."),
            ("IVF1_Native04", "Native04", "灰白迷彩紋",
             "暗灰色車體配白色不規則條紋偽裝，兼顧雪地與城鎮掩蔽。",
             "Grey & White Stripes",
             "Dark grey base with irregular white camouflage stripes for snow and urban cover."),
        ],
        "strings": {
            "ID_IVF1_VNAME": ("四號戰車 F1 型", "Panzer IV Ausf. F1"),
            "ID_IVF1_VNAME_UP": ("四號戰車 F1 型", "Panzer IV Ausf. F1"),
            "ID_IVF1_VDESC": (
                "德國四號 F1 型短管步兵支援戰車（指揮型附加裝甲+夜視儀外觀）。主砲為 7.5 cm KwK 37 L/24 短管高爆支援砲，備有 Gr.38 破甲彈、同軸與車體雙 MG 34 機槍，以及車體煙霧施放器。",
                "German Panzer IV Ausf. F1 short-barrel close-support tank with command applique armor and night-vision visual kit. Armed with the 7.5 cm KwK 37 L/24 HE gun, backup Gr.38 HEAT shell, coaxial & hull MG 34 machine guns, and hull smoke discharger."
            ),
            "ID_IVF1_PKG_F1": ("短管反步兵支援型", "Short-Barrel Infantry Support"),
            "ID_IVF1_PKG_F1_DESC": (
                "以 75mm KwK 37 高爆榴彈為主、快速裝填反步兵配置，按 5 可切換 Gr.38 破甲彈對抗裝甲目標。",
                "Anti-infantry support loadout built around the fast-reloading 75mm KwK 37 HE shell, with backup Gr.38 HEAT on key 5."
            ),
            "ID_IVF1_PKG_F1B": ("短管反步兵支援型（預留）", "Short-Barrel Infantry Support (Reserved)"),
            "ID_IVF1_PKG_F1B_DESC": (
                "與短管反步兵支援型相同配置，暫時佔位。",
                "Identical loadout to the Short-Barrel Infantry Support package; placeholder slot."
            ),
            "ID_IVF1_ITEM_HE88": ("75mm KwK 37 榴彈", "75mm KwK 37 HE"),
            "ID_IVF1_IDESC_HE88": (
                "短管 L/24 主砲使用的高爆榴彈，破片殺傷半徑大、裝填較快（3.6 秒），擅長壓制步兵與土木工事。",
                "High-explosive shell for the short L/24 gun with wide blast radius and quick 3.6 s reload for clearing infantry and light cover."
            ),
            "ID_IVF1_ITEM_AP88": ("75mm Gr.38 破甲彈", "75mm Gr.38 HEAT"),
            "ID_IVF1_IDESC_AP88": (
                "短管 75mm 專用空心裝藥破甲彈（HEAT），彈道較低但對裝甲目標具穩定穿甲傷害。",
                "Shaped-charge HEAT round for the short 75mm gun, trading flat trajectory for reliable anti-armor damage."
            ),
            "ID_IVF1_ITEM_HULLMG": ("車體 MG 34 機槍", "Hull MG 34"),
            "ID_IVF1_IDESC_HULLMG": (
                "裝在車體前右方球形槍座內的 7.92mm MG 34 機槍，由副駕駛操縱。",
                "7.92mm MG 34 machine gun in the front-right hull ball mount, operated by seat 2."
            ),
        },
    },
    "IVJ": {
        "car": "IVJ",
        "lower": "ivj",
        "ver": "0.4203",
        "mod_desc": "Panzer IV Ausf. J (long 75mm KwK 40 L/48 anti-tank, experimental slot on Tiger v0.87).",
        "pkg_sfx": "J",
        "ent_guid": "4f200001-a1b2-4c3d-8e4f-222222224201",
        "is_ap_primary": True,
        "scroll": -2.3563,
        "side_part_dx": 0.3389,
        "hull_box": "-1.23,-0.02,-2.21,0,1.24,3.69,3.66,0",
        "track_box": "-0.21,-0.02,-2.08,0,0.21,0.95,2.66,0",
        "wreck_box": "-1.24,-0.03,-2.21,0,1.25,1.43,2.77,0",
        "exhaust": {
            "single": False,
            "x_pos": 0.1930,
            "y_pos": 0.7726,
            "z_pos": -1.6034,
            "x_neg": -0.4738,
            "y_neg": 0.7704,
            "z_neg": -1.6056,
            "m9": "1,0,0,0,-0.2588,-0.9659,0,0.9659,-0.2588",
        },
        # Primary slot 1 (KwK 40 AP anti-tank) + slot 5 (KwK 40 HE anti-infantry)
        "slot1_name": "KwK40_AP",
        "slot1_firing": "KwK40_AP_Firing",
        "slot1_unlock": "U_IVJ_KwK40_AP",
        "slot1_reload": "4.6",
        "slot1_speed": "320",
        "slot1_blast": "25",
        "slot1_blast_r": "1.6",
        "slot1_inner_r": "0.6",
        "slot1_dmg_start": "520",
        "slot1_dmg_end": "480",
        "slot5_name": "KwK40_HE",
        "slot5_firing": "KwK40_HE_Firing",
        "slot5_unlock": "U_IVJ_KwK40_HE",
        "slot5_reload": "4.6",
        "slot5_speed": "260",
        "slot5_blast": "75",
        "slot5_blast_r": "4.2",
        "slot5_inner_r": "1.6",
        "slot5_dmg_start": "220",
        "slot5_dmg_end": "220",
        "skins": [
            ("IVJ_Native01", "Native01", "三色黃綠斑",
             "後期暗黃色（Dunkelgelb）底色配橄欖綠迷彩斑塊，已拆除側裙並保留備用履帶。",
             "Yellow & Green Mottle",
             "Late-war Dunkelgelb base with olive green camouflage patches, skirts removed with spare tracks mounted."),
            ("IVJ_Native02", "Native02", "冬季白洗",
             "後期三色底漆上覆蓋冬季白色偽裝。",
             "Winter Whitewash",
             "Winter whitewash over the late-war base coat."),
            ("IVJ_Native03", "Native03", "沙漠暗黃",
             "單一暗黃色沙地塗裝，沒有額外迷彩條紋。",
             "Plain Dunkelgelb",
             "Plain late-war Dunkelgelb sand finish without extra camouflage patterns."),
            ("IVJ_Native04", "Native04", "冬季混色迷彩",
             "冬季白色與暗黃、灰綠混色的過渡期偽裝塗裝。",
             "Winter Mixed Camo",
             "Transitional winter camouflage mixing white, dark yellow, and olive grey."),
        ],
        "strings": {
            "ID_IVJ_VNAME": ("四號戰車 J 型", "Panzer IV Ausf. J"),
            "ID_IVJ_VNAME_UP": ("四號戰車 J 型", "Panzer IV Ausf. J"),
            "ID_IVJ_VDESC": (
                "德國四號 J 型長管反坦克戰車（拆除附加圍板與側裙，保留備用履帶與雙直立排氣管）。搭載 7.5 cm KwK 40 L/48 高初速反坦克主砲，輔以高爆榴彈、同軸與車體雙 MG 34 機槍，以及車體煙霧。",
                "German Panzer IV Ausf. J long-barrel anti-tank medium tank (skirts removed, spare tracks and twin vertical exhausts fitted). Armed with the high-velocity 7.5 cm KwK 40 L/48 anti-tank gun, backup HE shell, coaxial & hull MG 34 machine guns, and hull smoke."
            ),
            "ID_IVJ_PKG_J": ("長管反坦克殲擊型", "Long-Barrel Anti-Tank"),
            "ID_IVJ_PKG_J_DESC": (
                "以 75mm KwK 40 L/48 高初速穿甲彈為核心的反裝甲配置，按 5 可切換高爆彈應對步兵目標。",
                "Armor-hunting loadout built around the high-velocity 75mm KwK 40 L/48 AP shell, with backup HE on key 5."
            ),
            "ID_IVJ_PKG_JB": ("長管反坦克殲擊型（預留）", "Long-Barrel Anti-Tank (Reserved)"),
            "ID_IVJ_PKG_JB_DESC": (
                "與長管反坦克殲擊型相同配置，暫時佔位。",
                "Identical loadout to the Long-Barrel Anti-Tank package; placeholder slot."
            ),
            "ID_IVJ_ITEM_HE88": ("75mm KwK 40 穿甲彈", "75mm KwK 40 AP"),
            "ID_IVJ_IDESC_HE88": (
                "長管 L/48 主砲發射的 PzGr.39 穿甲彈，初速高、彈道平直，對重裝甲目標具備高貫穿傷害。",
                "High-velocity PzGr.39 armor-piercing shell from the L/48 long barrel with flat trajectory and high direct armor damage."
            ),
            "ID_IVJ_ITEM_AP88": ("75mm Sprgr.34 榴彈", "75mm Sprgr.34 HE"),
            "ID_IVJ_IDESC_AP88": (
                "長管 75mm 配發的殺傷爆破榴彈，按 5 切換以清理反坦克步兵與掩體。",
                "75mm high-explosive shell selected with key 5 to clear anti-tank infantry and fortifications."
            ),
            "ID_IVJ_ITEM_HULLMG": ("車體 MG 34 機槍", "Hull MG 34"),
            "ID_IVJ_IDESC_HULLMG": (
                "裝在車體前右方球形槍座內的 7.92mm MG 34 機槍，由副駕駛操縱。",
                "7.92mm MG 34 machine gun in the front-right hull ball mount, operated by seat 2."
            ),
        },
    },
}


def fmt(v: float) -> str:
    if abs(v) < 1e-6:
        return "0"
    s = f"{v:.4f}".rstrip("0").rstrip(".")
    if abs(v) < 1:
        if s.startswith("-0."):
            s = "-." + s[3:]
        elif s.startswith("0."):
            s = "." + s[2:]
    return s


def fmt0(v: float) -> str:
    if abs(v) < 1e-6:
        return "0"
    return f"{v:.4f}".rstrip("0").rstrip(".")


def k3(p):
    return [p[0] * K, p[1] * K, p[2] * K]


def sha256_upper(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest().upper()


def build_vehicle(car_name: str) -> None:
    cfg = SPECS[car_name]
    car = cfg["car"]
    low = cfg["lower"]
    car_dir = ROOT / car
    gj = json.loads((car_dir / "converted" / "geom.json").read_text(encoding="utf-8"))
    parts = {int(k): v for k, v in gj["parts"].items()}

    ring = k3(gj["turret"])
    trn = k3(gj["trunnion"])
    ball = k3(gj["hullmg"])
    gun_rel = [trn[i] - ring[i] for i in range(3)]
    muzzle = (gj["muzzle_z"] - gj["trunnion"][2]) * K
    coax_w = [
        (gj["coax"][0] - gj["trunnion"][0]) * K,
        (gj["coax"][1] - gj["trunnion"][1]) * K,
        (gj["coax_tip_z"] - gj["trunnion"][2]) * K,
    ]
    hullmg_w = (gj["hullmg_tip_z"] - gj["hullmg"][2]) * K * 0.86
    ball_src = k3(gj.get("hullmg_src_pivot", gj["hullmg"]))
    eye = [0.0, ball_src[1] + 0.08, ball_src[2] + 0.146]
    cam_rel = [0.343, 0.04, 0.22]
    shot = [gun_rel[0] + cam_rel[0], gun_rel[1] + cam_rel[1], gun_rel[2] + cam_rel[2]]
    tx_val = gj["track_x"] * K

    road_parts = [52, 50, 48, 46, 54, 51, 49, 47, 45, 53, 42, 41, 6, 11, 27, 8]
    road_items = []
    for p in road_parts:
        q = k3(parts[p])
        road_items.append(f"@({p},{fmt(q[0])},{fmt(q[1])},{fmt(q[2])})")

    wp = {w: k3(parts[w]) for w in (33, 34, 35, 36)}
    coll_sha = sha256_upper(car_dir / "converted" / "collision.hkres")
    coll86_sha = sha256_upper(car_dir / "converted" / "collision86.hkres")
    wreck_sha = sha256_upper(car_dir / "converted" / "wreck.hkres")

    # Rename helper: preserve MG34 since PzIV uses MG34!
    names_map = [
        ("Custom_Tiger_E", f"Custom_{car}"),
        ("custom_tiger_e", f"custom_{low}"),
        ("Tiger_E_", f"{car}_"),
        ("tiger_e_", f"{low}_"),
        ("Tiger_E", car),
        ("tiger_e", low),
        ("TigerE", car),
        ("Tiger-E", car),
        ("TIGERE", car),
        ("tigere", low),
        ("InputConcepts_Tank5", f"InputConcepts_{car}_Tank5"),
        ("VehicleInputMapping_Tank5", f"VehicleInputMapping_{car}_Tank5"),
    ]

    def rename(s: str) -> str:
        for a, b in names_map:
            s = s.replace(a, b)
        return re.sub(r"Tiger(?=[A-Z])", car, s)

    edits: dict[str, list[tuple[str, str, int]]] = {}

    def E(fn: str, old: str, new: str, n: int = 1) -> None:
        edits.setdefault(fn, []).append((old, new, n))

    # --- 10-mesh.ps1 ---
    m = "10-mesh.ps1"
    E(m, r"$dir\converted-v66\$i.bin", r"$dir\converted\$i.bin")
    E(m, r"$dir\converted-v66\lods.json", r"$dir\converted\lods.json")
    E(m, r"$dir\converted-v66\tracks.bin", r"$dir\converted\tracks.bin")
    E(m, r"$dir\converted-v66\tracks_r.bin", r"$dir\converted\tracks_r.bin")
    for x in ("diffuse.bc7", "normal.bc7", "track_cs.bc7", "track_nma.bc7", "tracks.json"):
        E(m, f"$dir\\converted-v08\\{x}", f"$dir\\converted\\{x}")
    E(m, r"$dir\converted-v54\scope.json", r"$dir\converted\scope.json")
    E(m, r"$dir\converted-v54\scope.bin", r"$dir\converted\scope.bin")

    src10 = (SRC_TIGER / m).read_text(encoding="utf-8-sig")
    E(m, re.search(r"\$road=@\(.*\)\n", src10).group(0), "$road=@(" + ",".join(road_items) + ")\n")
    E(m, "foreach($f in @(-1.75,-1.7,-3.25,0,1.75,3.35,4.9,0))", f"foreach($f in @({cfg['hull_box']}))")
    E(m, "foreach($f in -0.043,1.885,1.16)", f"foreach($f in {fmt(trn[0])},{fmt(trn[1])},{fmt(trn[2])})")
    E(
        m,
        "foreach($w in @(33,1.2447,.631,2.391),@(34,-1.2447,.631,2.391),@(35,-1.2447,.491,-1.877),@(36,1.2447,.491,-1.877))",
        "foreach($w in " + ",".join(f"@({w},{fmt(wp[w][0])},{fmt(wp[w][1])},{fmt(wp[w][2])})" for w in (33, 34, 35, 36)) + ")",
    )
    E(m, ",@(1,-.043,1.885,1.16)", f",@(1,{fmt(trn[0])},{fmt(trn[1])},{fmt(trn[2])})")
    E(m, "[Math]::Sign($px)*.5247", f"[Math]::Sign($px)*{fmt(cfg['side_part_dx'])}")
    E(
        m,
        "foreach($f in 1,0,0,0,0,1,0,0,0,0,1,0,-.506,1.362,2.154)",
        f"foreach($f in 1,0,0,0,0,1,0,0,0,0,1,0,{fmt(ball[0])},{fmt(ball[1])},{fmt(ball[2])})",
    )
    E(
        m,
        "# v0.66 hull MG34 part 43: identity bind on the ball mount pivot",
        f"# {car}: turret parts 29-32 on turret ring (note X={fmt(ring[0])})\n"
        "foreach($o7 in 16512,22512,28512,34512,40512,46496){foreach($w in 29,30,31,32){$q=$o7+64*$w\n"
        " if([Math]::Abs([BitConverter]::ToSingle($raw,$q+4)-1.5653) -gt 1e-3 -or [Math]::Abs([BitConverter]::ToSingle($raw,$q+8)-.1929) -gt 1e-3){throw \"turret part $w\"}\n"
        f" $j=0;foreach($f in {fmt(ring[0])},{fmt(ring[1])},{fmt(ring[2])}){{[BitConverter]::GetBytes([single]$f).CopyTo($raw,($q+$j));$j+=4}}}}}}\n"
        "# v0.66 hull MG34 part 43: identity bind on the ball mount pivot",
    )
    E(m, "foreach($f in -.33,-.02,-2.25,0,.33,1.06,2.82,0)", f"foreach($f in {cfg['track_box']})")

    sk_old = rename(src10[src10.index("$skins=@(") :])
    sk_lines = [
        f" @{{Key='{k}';Dir='{d}';Name='{nm}';Desc='{ds}';En='{en}';EnDesc='{ed}'}}"
        for k, d, nm, ds, en, ed in cfg["skins"]
    ]
    E(m, sk_old, "$skins=@(\n" + ",\n".join(sk_lines) + "\n)\n")

    # --- 20-art.ps1 ---
    m = "20-art.ps1"
    E(
        m,
        r"""$(if($sk.Dir -eq 'Sand'){"$dir\converted-v38\Sand.bc7"}elseif($sk.Dir -in "312","509"){"$dir\converted-v32\$($sk.Key).bc7"}else{"$dir\CamoCheck\$($sk.Dir)\diffuse.bc7"})""",
        r"""$(if($sk.Dir -eq 'Native01'){"$dir\converted\diffuse.bc7"}else{"$dir\converted\$($sk.Dir).bc7"})""",
    )
    E(m, "-ne 6 -or @($skins|%{$_.Hash}|select -Unique).Count -ne 6", "-ne $skins.Count -or @($skins|%{$_.Hash}|select -Unique).Count -ne $skins.Count")
    E(m, "while($ovl.Count -gt 6){$ovl.RemoveAt(6)}", "while($ovl.Count -gt $skins.Count){$ovl.RemoveAt($skins.Count)}")
    E(m, "for($i9=0;$i9 -lt 6;$i9++){$ovl[$i9]", "for($i9=0;$i9 -lt $skins.Count;$i9++){$ovl[$i9]")
    E(m, r'"$dir\Wreck\rigid\Scorched.bc7"', r'"$dir\converted\Scorched.bc7"')
    E(m, r'"$dir\Wreck\rigid\Neutral_NMA.bc7"', r'"$dir\converted\Wreck_NMA.bc7"')
    E(m, r'"$dir\Wreck\rigid\Wreck.json"', r'"$dir\converted\Wreck.json"')
    E(m, r"$dir\converted-v66\Wreck$i9.bin", r"$dir\converted\Wreck$i9.bin")
    E(m, r"$dir\converted-v66\wreck.hkres", r"$dir\converted\wreck.hkres")
    E(m, "foreach($f in -2.35,-.02,-2.67,0,2.35,1.99,2.86,0)", f"foreach($f in {cfg['wreck_box']})")
    E(m, f"U_{car}_Package_88", f"U_{car}_Package_{cfg['pkg_sfx']}", n=3)

    # --- 25-unlocks.ps1 ---
    # Keep slot 1, slot 5, 2 packages, hull MG; omit unused Periscope
    m = "25-unlocks.ps1"
    E(m, f"U_{car}_Package_88B", f"U_{car}_Package_{cfg['pkg_sfx']}B", n=3)
    E(m, f"U_{car}_HE88", cfg["slot1_unlock"], n=3)
    E(m, f"U_{car}_AP88", cfg["slot5_unlock"], n=3)
    E(
        m,
        f"$zq_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Secondary_LMG') ($tg+'Unlocks/U_{car}_Periscope')\n"
        f"$zq_u.RootObject.DebugUnlockId='U_{car}_Periscope';$zq_u.RootObject.Identifier=Get-PlainHash 'U_{car}_Periscope';$zq_u.RootObject.AutoAvailable=$true\n"
        "Add-NewAsset $zq_u ($paintBundles+@($bid))\n",
        "",
    )
    E(m, "$extra=@($skins|%{$_.Unlock})+@($own,$zp_u,$zq_u,$own2,$zh_u,$zm_u)", "$extra=@($skins|%{$_.Unlock})+@($own,$zp_u,$own2,$zh_u,$zm_u)")

    # --- 30-audio.ps1 ---
    m = "30-audio.ps1"
    E(m, r'"$dir\sound-v13\meta.json"', r'"$dir\sound\meta.json"')
    E(m, r'"$dir\sound-v13\$file.chunk"', r'"$dir\sound\$file.chunk"')
    E(m, r'"$dir\sound-v23\wmeta.json"', r'"$dir\sound\wmeta.json"')
    E(m, r'"$dir\sound-v47\smeta.json"', r'"$tdir\sound-v47\smeta.json"')
    E(
        m,
        r'''"$dir\$(if($file -like 'Smoke*'){'sound-v47'}else{'sound-v23'})\${file}_$i.chunk"''',
        r'''$(if($file -like 'Smoke*'){"$tdir\sound-v47\${file}_$i.chunk"}else{"$dir\sound\${file}_$i.chunk"})''',
    )
    E(m, r'"$dir\sound-v23\MgLoop.chunk"', r'"$dir\sound\MgLoop.chunk"')
    E(m, "KwK36_HE_Firing", cfg["slot1_firing"], n=0)
    E(m, "KwK36_AP_Firing", cfg["slot5_firing"], n=0)
    E(m, "KwK36_CA_Firing", f"{car}_CA_Firing", n=1)
    E(m, "KwK36_Shot", f"{cfg['slot1_name']}_Shot", n=1)
    ap_mat_prep = (
        "$ap_mat=($am.GetEbx('Gameplay/Vehicles/common/WeaponData/MarkV/GBR_MarkV_Sponson_Firing_AT').Objects|?{$_.GetType().Name -eq 'BulletEntityData'})[0].MaterialPair\n"
        if cfg["is_ap_primary"]
        else ""
    )
    ap_mat_assign = ";$obj.MaterialPair=$ap_mat" if cfg["is_ap_primary"] else ""
    E(
        m,
        "  $xa_he=$fx;foreach($obj in $fx.Objects){if($obj.GetType().Name -eq 'FiringFunctionData'){$obj.Shot.InitialSpeed.z=222;$xa_a=$obj.FireLogic.ReloadInfoArray;$xa_q=$xa_a[0];$xa_q.ReloadTime=5;$xa_a[0]=$xa_q\n"
        "    if($xa_a.Count -ne 1 -or $obj.FireLogic.ReloadInfoArray[0].ReloadTime -ne 5 -or $obj.Ammo.MagazineCapacity -ne 5 -or $obj.Ammo.AutoReplenishDelay -ne 3 -or $obj.FireLogic.RateOfFire -ne 60 -or $obj.Shot.InitialSpeed.z -ne 222){throw 'he fire'}}\n"
        "   if($obj.GetType().Name -eq 'BulletEntityData'){$obj.Drag=.005;$obj.StartDamage=85;$obj.EndDamage=85;$xa_x=$obj.Explosion.Internal;if($xa_x.BlastDamage -ne 100){throw 'he blast'};$xa_x.BlastDamage=125;$xa_x.InnerBlastRadius=2;$xa_x.BlastRadius=5.5}}",
        f"  {ap_mat_prep}$xa_he=$fx;foreach($obj in $fx.Objects){{if($obj.GetType().Name -eq 'FiringFunctionData'){{$obj.Shot.InitialSpeed.z={cfg['slot1_speed']};$xa_a=$obj.FireLogic.ReloadInfoArray;$xa_q=$xa_a[0];$xa_q.ReloadTime={cfg['slot1_reload']};$xa_a[0]=$xa_q\n"
        f"    if($xa_a.Count -ne 1 -or [Math]::Abs($obj.FireLogic.ReloadInfoArray[0].ReloadTime-{cfg['slot1_reload']}) -gt .01 -or $obj.Ammo.MagazineCapacity -ne 5 -or $obj.Ammo.AutoReplenishDelay -ne 3 -or $obj.FireLogic.RateOfFire -ne 60 -or $obj.Shot.InitialSpeed.z -ne {cfg['slot1_speed']}){{throw 'he fire'}}}}\n"
        f"   if($obj.GetType().Name -eq 'BulletEntityData'){{$obj.Drag=.005;$obj.StartDamage={cfg['slot1_dmg_start']};$obj.EndDamage={cfg['slot1_dmg_end']}{ap_mat_assign};$xa_x=$obj.Explosion.Internal;if($xa_x.BlastDamage -ne 100){{throw 'he blast'}};$xa_x.BlastDamage={cfg['slot1_blast']};$xa_x.InnerBlastRadius={cfg['slot1_inner_r']};$xa_x.BlastRadius={cfg['slot1_blast_r']}}}}}",
    )

    # --- 40-motion.ps1 ---
    m = "40-motion.ps1"
    E(m, "$rc.OutStart=-43;$rc.OutEnd=43;", "$rc.OutStart=-85;$rc.OutEnd=85;", n=1)
    E(m, "$obj.AimingConstraints.MinPitch=-8", "$obj.AimingConstraints.MinPitch=-10")
    E(m, r"$dir\converted-v66\collision.hkres", r"$dir\converted\collision.hkres")
    E(m, "F122C8B258F1BFFD0AB5A4A405792D7666BAA73528A8124B213F2693356AA9C7", coll_sha)
    E(m, "$obj.Transform.trans.x=0;$obj.Transform.trans.y=0;$obj.Transform.trans.z=3.5;", f"$obj.Transform.trans.x=0;$obj.Transform.trans.y=0;$obj.Transform.trans.z={fmt(muzzle)};")
    E(m, "$obj.Transform.trans.x=-.357;$obj.Transform.trans.y=.028;$obj.Transform.trans.z=.45;", f"$obj.Transform.trans.x={fmt(coax_w[0])};$obj.Transform.trans.y={fmt(coax_w[1])};$obj.Transform.trans.z={fmt(coax_w[2])};")
    E(m, "$obj.Transform.trans.x=-.043;$obj.Transform.trans.y=.320;$obj.Transform.trans.z=.967;$pivotBone++", f"$obj.Transform.trans.x={fmt(gun_rel[0])};$obj.Transform.trans.y={fmt(gun_rel[1])};$obj.Transform.trans.z={fmt(gun_rel[2])};$pivotBone++")
    E(m, "$obj.Transform.trans.x=-.043;$obj.Transform.trans.y=.320;$obj.Transform.trans.z=.967;$pivotPart++", f"$obj.Transform.trans.x={fmt(gun_rel[0])};$obj.Transform.trans.y={fmt(gun_rel[1])};$obj.Transform.trans.z={fmt(gun_rel[2])};$pivotPart++")
    E(m, "[Math]::Sign($obj.Transform.trans.x)*1.2447", f"[Math]::Sign($obj.Transform.trans.x)*{fmt(tx_val)}")
    E(m, "[single](-2.187/$kz)", f"[single]({cfg['scroll']})")
    E(m, "(-2.187/$kz)", f"({cfg['scroll']})")
    E(m, "if($p.z -gt 0){$p.y=.631;$p.z=2.391}else{$p.y=.491;$p.z=-1.877}", f"if($p.z -gt 0){{$p.y={fmt(wp[35][1])};$p.z={fmt(wp[35][2])}}}else{{$p.y={fmt(wp[33][1])};$p.z={fmt(wp[33][2])}}}")
    E(m, "if($p.z -gt .5){$p.z=1.45}elseif($p.z -lt -.5){$p.z=-1.05}else{$p.z=.2}", "if($p.z -gt .5){$p.z=1.5}elseif($p.z -lt -.5){$p.z=-1.0}else{$p.z=.2}")
    ex = cfg["exhaust"]
    E(
        m,
        "$side=if($ek -in 'Parameter','SmokeBang'){.313}else{-.313}",
        f"$ex_p=if($ek -in 'Parameter','SmokeBang'){{@({ex['x_pos']},{ex['y_pos']},{ex['z_pos']})}}else{{@({ex['x_neg']},{ex['y_neg']},{ex['z_neg']})}}",
    )
    E(m, "$m9=@(1,0,0,0,-0.141,-0.990,0,0.990,-0.141)", f"$m9=@({ex['m9']})")
    E(m, "$xt.trans.x=$side;$xt.trans.y=0.917;$xt.trans.z=-2.017", "$xt.trans.x=$ex_p[0];$xt.trans.y=$ex_p[1];$xt.trans.z=$ex_p[2]")
    if ex.get("single"):
        E(
            m,
            "$twin.Effect=$main.Effect;foreach($p in $main.EffectParameters){$twin.EffectParameters.Add($p)}\n"
            "$twin.Flags=$twin.Flags -bor 0x08000000\n"
            "function Copy-Link($q){$n=[Activator]::CreateInstance($q.GetType());foreach($p in $q.GetType().GetProperties()){if($p.CanWrite -and $p.GetIndexParameters().Length -eq 0){$p.SetValue($n,$p.GetValue($q,$null),$null)}};$n.Target=[FrostySdk.Ebx.PointerRef]::new([object]$twin);return $n}\n"
            "$exo=0;$exn=0\n"
            "$evs=$vehicle.RootObject.EventConnections\n"
            "for($k=$evs.Count-1;$k -ge 0;$k--){if([object]::ReferenceEquals($evs[$k].Target.Internal,$twin)){$evs.RemoveAt($k);$exo++}}\n"
            "foreach($q in @($evs|?{[object]::ReferenceEquals($_.Target.Internal,$main)})){$evs.Add((Copy-Link $q));$exn++}\n"
            "foreach($q in @($pc|?{[object]::ReferenceEquals($_.Target.Internal,$main)})){$pc.Add((Copy-Link $q));$exn++}\n"
            "\"exhaust removed=$exo added=$exn\"\n"
            "if($exo -ne 1 -or $exn -ne 4){throw 'exhaust links'}",
            "$twin.Effect=$main.Effect;$twin.Excluded=$true;$exo=0;$evs=$vehicle.RootObject.EventConnections\n"
            "for($k=$evs.Count-1;$k -ge 0;$k--){if([object]::ReferenceEquals($evs[$k].Target.Internal,$twin)){$evs.RemoveAt($k);$exo++}}\n"
            "\"exhaust single pipe: twin excluded removed=$exo\"\n"
            "if($exo -ne 1){throw 'exhaust single links'}",
        )
    E(m, "$zc_1.Transform.trans.x=.343;$zc_1.Transform.trans.y=0;$zc_1.Transform.trans.z=.40", f"$zc_1.Transform.trans.x={fmt(cam_rel[0])};$zc_1.Transform.trans.y={fmt(cam_rel[1])};$zc_1.Transform.trans.z={fmt(cam_rel[2])}")
    E(m, "$zc_v.LockMeshToRenderView=$true;$zc_v.FadeToBlack=$true;", "$zc_v.LockMeshToRenderView=$true;$zc_v.FadeToBlack=$false;")
    E(m, "$zc_t=$q.Target.Internal;$zc_t.ValueIfFalse.x=.30;$zc_t.ValueIfFalse.y=.32;$zc_t.ValueIfFalse.z=1.367;$pc.RemoveAt($k);$zc_o++", f"$zc_t=$q.Target.Internal;$zc_ok=[VecZ]::Set($zc_t,'ValueIfFalse',[single]({fmt0(shot[0])}),[single]({fmt0(shot[1])}),[single]({fmt0(shot[2])}));$pc.RemoveAt($k);$zc_o++")
    E(m, "if($zc_n -ne 3 -or $zc_o -ne 1 -or $zc_t.ValueIfFalse.z -ne [single]1.367){throw 'camera wiring'}", f"if($zc_n -ne 3 -or $zc_o -ne 1 -or !$zc_ok){{throw 'camera wiring'}}")
    E(m, "# wheels, exhaust, camera, crosshair, handling, recoil, turret, mantlet, wiring",
         "# wheels, exhaust, camera, crosshair, handling, recoil, turret, mantlet, wiring\n"
         "if(!('VecZ' -as [type])){Add-Type -TypeDefinition 'using System;using System.Reflection;\n"
         "public static class VecZ{\n"
         " static object G(object o,string n){var t=o.GetType();foreach(var f in t.GetFields())if(string.Equals(f.Name,n,StringComparison.OrdinalIgnoreCase))return f.GetValue(o);foreach(var p in t.GetProperties())if(string.Equals(p.Name,n,StringComparison.OrdinalIgnoreCase))return p.GetValue(o,null);throw new Exception(n);}\n"
         " static void S(object o,string n,float val){var t=o.GetType();foreach(var f in t.GetFields())if(string.Equals(f.Name,n,StringComparison.OrdinalIgnoreCase)){f.SetValue(o,val);return;}foreach(var p in t.GetProperties())if(string.Equals(p.Name,n,StringComparison.OrdinalIgnoreCase)&&p.CanWrite){p.SetValue(o,val,null);return;}throw new Exception(n);}\n"
         " public static int Set(object o,string prop,float x,float y,float z){int ok=0;foreach(var p in o.GetType().GetProperties()){if(!string.Equals(p.Name,prop,StringComparison.OrdinalIgnoreCase)||!p.CanWrite)continue;var src=p.GetValue(o,null);try{S(src,\"x\",x);S(src,\"y\",y);S(src,\"z\",z);p.SetValue(o,src,null);}catch{}var back=p.GetValue(o,null);if(Math.Abs((float)G(back,\"x\")-x)<1e-5&&Math.Abs((float)G(back,\"y\")-y)<1e-5&&Math.Abs((float)G(back,\"z\")-z)<1e-5)ok++;}return ok;}}'}\n")
    # Handling: IVF1 set slightly below T-34 (15t, 1.35x engine, gears/1.25); IVJ unchanged until tuned
    if car == "IVF1":
        E(m, "$obj.BodyMass=20000;$obj.InertiaOverride.x=85000;$obj.InertiaOverride.y=60000;$obj.InertiaOverride.z=50000;", "$obj.BodyMass=15000;$obj.InertiaOverride.x=60000;$obj.InertiaOverride.y=44000;$obj.InertiaOverride.z=36000;")
        E(m, "if($kind -eq 'RigidBodyData' -and $obj.Mass -eq 2500){$obj.Mass=20000;$hv.body++}", "if($kind -eq 'RigidBodyData' -and $obj.Mass -eq 2500){$obj.Mass=15000;$hv.body++}")
        E(m, "$in.ThrottleInertiaInDuration=.8;", "$in.ThrottleInertiaInDuration=.6;")
        E(m, "$obj.EnginePowerMultiplier=1.0;$obj.InternalAccelerationFactor=1.0;$obj.InternalDeaccelerationFactor=1.5;", "$obj.EnginePowerMultiplier=1.35;$obj.InternalAccelerationFactor=1.0;$obj.InternalDeaccelerationFactor=1.5;")
        E(m, "if($kind -eq 'TrackedSteeringConfig'){$obj.YawAsThrottleScale=1.05;$obj.ScaleDownBrakeByThrottle=.5;$hv.steer++}",
             "if($kind -eq 'TrackedSteeringConfig'){$obj.YawAsThrottleScale=1.05;$obj.ScaleDownBrakeByThrottle=.5;$hv.steer++}\n"
             " if($kind -match 'GearboxConfig'){$gr=$obj.ForwardGearRatios;if($gr.Count -ne 2 -or [Math]::Abs($gr[0]-5.53) -gt .01){throw 'gears'};for($k=0;$k -lt 2;$k++){$gr[$k]=[single]($gr[$k]/1.25)};\"gears $(($gr|%{[Math]::Round($_,2)}) -join ',')\";$hv.gear++}")
        E(m, "if($hv.cfg -ne 1 -or $hv.body -ne 2 -or $hv.engine -ne 1 -or $hv.steer -ne 3 -or $hv.wheel -ne 3){throw 'heavy handling'}",
             "if($hv.gear -lt 1){throw 'gearbox'};if($hv.cfg -ne 1 -or $hv.body -ne 2 -or $hv.engine -ne 1 -or $hv.steer -ne 3 -or $hv.wheel -ne 3){throw 'heavy handling'}")
    else:
        E(m, "$obj.BodyMass=20000;$obj.InertiaOverride.x=85000;$obj.InertiaOverride.y=60000;$obj.InertiaOverride.z=50000;", "$obj.BodyMass=16000;$obj.InertiaOverride.x=65000;$obj.InertiaOverride.y=48000;$obj.InertiaOverride.z=40000;")
        E(m, "if($kind -eq 'RigidBodyData' -and $obj.Mass -eq 2500){$obj.Mass=20000;$hv.body++}", "if($kind -eq 'RigidBodyData' -and $obj.Mass -eq 2500){$obj.Mass=16000;$hv.body++}")
        E(m, "$obj.EnginePowerMultiplier=1.0;$obj.InternalAccelerationFactor=1.0;$obj.InternalDeaccelerationFactor=1.5;", "$obj.EnginePowerMultiplier=1.25;$obj.InternalAccelerationFactor=1.15;$obj.InternalDeaccelerationFactor=1.5;")
        E(m, "$obj.RollingResistanceBaseFactor=68;$obj.BrakeForce=8000", "$obj.RollingResistanceBaseFactor=55;$obj.BrakeForce=7000")
        E(m, "if($obj.EngineBrakeFactor -ne 12){throw 'engine brake'};$obj.EngineBrakeFactor=120", "if($obj.EngineBrakeFactor -ne 12){throw 'engine brake'};$obj.EngineBrakeFactor=100")
    E(m, "  if($obj.TurretRotationSpeed", "  # turret ring yaw bone X=ring[0] checked below\n  if($obj.TurretRotationSpeed", n=0)
    # Also move yaw AimRotationBoneComponentData & PartComponentData 31 onto PzIV ring
    E(
        m,
        " if($kind -eq 'AimRotationBoneComponentData' -and $obj.ApplyPitch -and !$obj.ApplyYaw){\n"
        f"  $obj.Transform.trans.x={fmt(gun_rel[0])};$obj.Transform.trans.y={fmt(gun_rel[1])};$obj.Transform.trans.z={fmt(gun_rel[2])};$pivotBone++\n"
        " }",
        " if($kind -eq 'AimRotationBoneComponentData' -and $obj.ApplyYaw -and !$obj.ApplyPitch){\n"
        f"  $obj.Transform.trans.x={fmt(ring[0])};$obj.Transform.trans.y={fmt(ring[1])};$obj.Transform.trans.z={fmt(ring[2])}\n"
        " }\n"
        " if($kind -eq 'PartComponentData' -and $obj.HealthStates.Count -eq 1 -and $obj.HealthStates[0].Internal.PartIndex -in 29,30,31,32){\n"
        f"  $obj.Transform.trans.x={fmt(ring[0])};$obj.Transform.trans.y={fmt(ring[1])};$obj.Transform.trans.z={fmt(ring[2])}\n"
        " }\n"
        " if($kind -eq 'AimRotationBoneComponentData' -and $obj.ApplyPitch -and !$obj.ApplyYaw){\n"
        f"  $obj.Transform.trans.x={fmt(gun_rel[0])};$obj.Transform.trans.y={fmt(gun_rel[1])};$obj.Transform.trans.z={fmt(gun_rel[2])};$pivotBone++\n"
        " }",
    )
    E(m, "$zv=0,-.43,-.43,-.0146,0;", "$zv=0,-.30,-.30,-.01,0;")
    E(m, "KwK36_HE_Firing", cfg["slot1_firing"], n=1)
    E(m, "$obj.ImpulseStrength=[single]4000", "$obj.ImpulseStrength=[single]2800")
    E(m, r"$dir\sound-v23\Tur$part.chunk", r"$dir\sound\Tur$part.chunk")
    # Locator check: FT17 turret locator was near (0.088, ?, -0.59) - kept intact, just verify gun wiring name

    # --- 50-crew-kit.ps1 ---
    m = "50-crew-kit.ps1"
    E(m, "KwK36_HE_Firing", cfg["slot1_firing"], n=2)
    E(m, "KwK36_CA_Firing", f"{car}_CA_Firing", n=2)
    if cfg["is_ap_primary"]:
        # Slot 5 = HE backup (keep HE material pair)
        slot5_bullet = (
            f"  $o.Drag=.005;$o.StartDamage={cfg['slot5_dmg_start']};$o.EndDamage={cfg['slot5_dmg_end']};$x=$o.Explosion.Internal;$y=$zp_sb.Explosion.Internal\n"
            f"  $x.BlastDamage={cfg['slot5_blast']};$x.InnerBlastRadius={cfg['slot5_inner_r']};$x.BlastRadius={cfg['slot5_blast_r']};$x.BlastImpulse=$y.BlastImpulse\n"
            f"  if($o.Drag -lt .0049 -or $o.Drag -gt .0051 -or $x.BlastDamage -ne {cfg['slot5_blast']}){{throw 'ap shell'}}"
        )
    else:
        # Slot 5 = HEAT anti-armor (use AT material pair)
        slot5_bullet = (
            f"  $o.Drag=.005;$o.StartDamage={cfg['slot5_dmg_start']};$o.EndDamage={cfg['slot5_dmg_end']};$o.MaterialPair=$zp_sb.MaterialPair;$x=$o.Explosion.Internal;$y=$zp_sb.Explosion.Internal\n"
            f"  $x.BlastDamage={cfg['slot5_blast']};$x.InnerBlastRadius={cfg['slot5_inner_r']};$x.BlastRadius={cfg['slot5_blast_r']};$x.MaterialPair=$y.MaterialPair;$x.BlastImpulse=$y.BlastImpulse\n"
            f"  if($o.Drag -lt .0049 -or $o.Drag -gt .0051 -or $o.MaterialPair.Packed -ne 1007714304 -or $x.BlastDamage -ne {cfg['slot5_blast']}){{throw 'ap shell'}}"
        )
    E(
        m,
        "  $o.Shot.InitialSpeed.z=450;$o.Ammo.MagazineCapacity=1;$o.Ammo.AutoReplenishDelay=0;$zp_a1=$o.FireLogic.ReloadInfoArray;$zp_q=$zp_a1[0];$zp_q.ReloadTime=5;$zp_a1[0]=$zp_q\n"
        "  if($o.Shot.InitialSpeed.z -ne 450 -or $o.Ammo.MagazineCapacity -ne 1 -or $o.Ammo.AutoReplenishDelay -ne 0 -or $o.FireLogic.ReloadInfoArray[0].ReloadTime -ne 5 -or $o.Shot.NumberOfBulletsPerShell -ne 1){throw 'ap fire'};$zp_n++}\n"
        " if($o.GetType().Name -eq 'BulletEntityData'){\n"
        "  $o.Drag=.005;$o.StartDamage=450;$o.EndDamage=450;$o.MaterialPair=$zp_sb.MaterialPair;$x=$o.Explosion.Internal;$y=$zp_sb.Explosion.Internal\n"
        "  $x.BlastDamage=10;$x.InnerBlastRadius=.1;$x.BlastRadius=1;$x.MaterialPair=$y.MaterialPair;$x.BlastImpulse=$y.BlastImpulse\n"
        "  if($o.Drag -lt .0049 -or $o.Drag -gt .0051 -or $o.MaterialPair.Packed -ne 1007714304 -or $x.BlastDamage -ne 10){throw 'ap shell'}",
        f"  $o.Shot.InitialSpeed.z={cfg['slot5_speed']};$o.Ammo.MagazineCapacity=1;$o.Ammo.AutoReplenishDelay=0;$zp_a1=$o.FireLogic.ReloadInfoArray;$zp_q=$zp_a1[0];$zp_q.ReloadTime={cfg['slot5_reload']};$zp_a1[0]=$zp_q\n"
        f"  if($o.Shot.InitialSpeed.z -ne {cfg['slot5_speed']} -or $o.Ammo.MagazineCapacity -ne 1 -or $o.Ammo.AutoReplenishDelay -ne 0 -or [Math]::Abs($o.FireLogic.ReloadInfoArray[0].ReloadTime-{cfg['slot5_reload']}) -gt .01 -or $o.Shot.NumberOfBulletsPerShell -ne 1){{throw 'ap fire'}};$zp_n++}}\n"
        " if($o.GetType().Name -eq 'BulletEntityData'){\n" + slot5_bullet,
    )
    E(
        m,
        "foreach($o in $zp_o.Objects){if(($o.GetType().Name -eq 'BulletEntityData' -and ($o.StartDamage -ne 85 -or $o.Explosion.Internal.BlastDamage -ne 125)) -or ($o.GetType().Name -eq 'FiringFunctionData' -and ($o.Shot.InitialSpeed.z -ne 222 -or $o.Ammo.MagazineCapacity -ne 5))){throw 'HE shell changed'}}",
        f"foreach($o in $zp_o.Objects){{if(($o.GetType().Name -eq 'BulletEntityData' -and ($o.StartDamage -ne {cfg['slot1_dmg_start']} -or $o.Explosion.Internal.BlastDamage -ne {cfg['slot1_blast']})) -or ($o.GetType().Name -eq 'FiringFunctionData' -and ($o.Shot.InitialSpeed.z -ne {cfg['slot1_speed']} -or $o.Ammo.MagazineCapacity -ne 5))){{throw 'HE shell changed'}}}}",
    )
    E(m, "if($zp_h.ImpulseStrength -ne 4000){throw 'ap recoil'}", "if($zp_h.ImpulseStrength -ne 2800){throw 'ap recoil'}")
    d_ok = round(float(cfg["slot5_reload"]) - 0.5, 2)
    d_nx = round(float(cfg["slot1_reload"]) - 0.1, 2)
    d_he = round(float(cfg["slot1_reload"]) + 0.3, 2)
    E(
        m,
        "$dOk=Mk 'Delay' 'Server' ($dl+@{Delay=[float]4.5});$aH=Mk 'And' 'ClientAndServer' @{InputCount=[uint32]2};$cHold=Mk 'CompareBool' 'ClientAndServer' $cb;$dHe=Mk 'Delay' 'Server' ($dl+@{Delay=[float]5.3});$dNx=Mk 'Delay' 'Server' ($dl+@{Delay=[float]4.9})",
        f"$dOk=Mk 'Delay' 'Server' ($dl+@{{Delay=[float]{d_ok}}});$aH=Mk 'And' 'ClientAndServer' @{{InputCount=[uint32]2}};$cHold=Mk 'CompareBool' 'ClientAndServer' $cb;$dHe=Mk 'Delay' 'Server' ($dl+@{{Delay=[float]{d_he}}});$dNx=Mk 'Delay' 'Server' ($dl+@{{Delay=[float]{d_nx}}})",
    )

    if car == "IVF1":
        # T-34 repair & turret durability (without turret knock-out disarm loop)
        E(m, "$xr_n.Value='Float32 320'", "$xr_n.Value='Float32 200'")
        E(m, "$xd[0].MaxHealth=1000", "$xd[0].MaxHealth=425")

    # --- 55-hull-damage.ps1 ---
    m = "55-hull-damage.ps1"
    E(m, r"$dir\converted-v60\collision.hkres", r"$dir\converted\collision86.hkres")
    if car == "IVF1":
        # Keep Tiger-like fragile Tail (2.4 / 100 HP); apply T-34 AlwaysDamage on turret
        E(m, "$hull.DamageModifierCurveVehicle=CvZ 'Front';$eng.DamageModifierCurveVehicle=CvZ 'Rear';$trR.DamageModifierCurveVehicle=CvZ 'Side';$trL.DamageModifierCurveVehicle=CvZ 'Side';$tur.DamageModifierCurveVehicle=CvZ 'Turret';$tail.DamageModifierCurveVehicle=CvZ 'Tail'",
             "$hull.DamageModifierCurveVehicle=CvZ 'Front';$eng.DamageModifierCurveVehicle=CvZ 'Rear';$trR.DamageModifierCurveVehicle=CvZ 'Side';$trL.DamageModifierCurveVehicle=CvZ 'Side';$tur.DamageModifierCurveVehicle=CvZ 'Turret';$tail.DamageModifierCurveVehicle=CvZ 'Tail'\n"
             "$tp_a=$am.GetEbxEntry($tail.DamageModifierCurve.External.FileGuid).Name;$tp_b=$am.GetEbxEntry($tur.DamageModifierCurve.External.FileGuid).Name;if($tp_a -notlike '*/DamageCurve_Parts_AlwaysDamage' -or $tp_b -notlike '*/DamageCurve_Parts_75degrees'){throw \"turret part curve $tp_a $tp_b\"}\n"
             "$tur.DamageModifierCurve=[FrostySdk.Ebx.PointerRef]::new($tail.DamageModifierCurve.External);if($am.GetEbxEntry($tur.DamageModifierCurve.External.FileGuid).Name -ne $tp_a){throw 'turret part curve set'};\"turret part curve $($tp_b.Split('/')[-1]) -> $($tp_a.Split('/')[-1])\"")

    # --- 60-seat2-hull-mg.ps1 ---
    # 2 seats only: keep stock MG gate untouched (never reverse it!), check exact hull MG coords
    m = "60-seat2-hull-mg.ps1"
    E(m, "Tr $bone -.506 0 0;Tr $zSq 0 1.55 2.30;Tr $zCq 0 1.55 2.30;Tr $R1 0 1.362 2.154;Tr $R2 0 0 0;Tr $Wp 0 0 .22;Tr $Pq 0 0 0",
         f"Tr $bone {fmt(ball[0])} 0 0;Tr $zSq 0 {fmt(eye[1])} {fmt(eye[2])};Tr $zCq 0 {fmt(eye[1])} {fmt(eye[2])};Tr $R1 0 {fmt(ball[1])} {fmt(ball[2])};Tr $R2 0 0 0;Tr $Wp 0 0 {fmt(hullmg_w)};Tr $Pq 0 0 0")

    # --- 70-true-size.ps1 ---
    m = "70-true-size.ps1"
    E(m, "# true size (model converted at 0.86)",
         "# true size (model converted at 0.86)\nif(!('TypZ' -as [type])){Add-Type 'public static class TypZ{public static object Prop(object o,string n){return o.GetType().GetProperty(n);}}'}", n=1)
    E(m, "if($o.ValueIfFalse.z -gt 1){$v=[TreeIx]::Dup($o.ValueIfFalse);$v.x=[single]($v.x*$kz);$v.y=[single]($v.y*$kz);$v.z=[single]($v.z*$kz);$o.ValueIfFalse=$v;if([Math]::Abs($o.ValueIfFalse.z-1.367*$kz) -gt 1e-3)",
         f"if($o.ValueIfFalse.z -gt .5){{$v=[TreeIx]::Dup($o.ValueIfFalse);$v.x=[single]($v.x*$kz);$v.y=[single]($v.y*$kz);$v.z=[single]($v.z*$kz);$o.ValueIfFalse=$v;if([Math]::Abs($o.ValueIfFalse.z-{fmt(shot[2])}* $kz) -gt 1e-3)".replace("* ", "*"))
    if car == "IVF1":
        E(m, "$v=[TreeIx]::Dup($o.InertiaOverride);$v.x=[single](85000*$kz);$v.y=[single](60000*$kz);$v.z=[single](50000*$kz);$o.InertiaOverride=$v;if([Math]::Abs($o.CenterOfMass.y-.7*$kz) -gt 1e-3 -or $o.InertiaOverride.x -lt 98000)",
             "$v=[TreeIx]::Dup($o.InertiaOverride);$v.x=[single](60000*$kz);$v.y=[single](44000*$kz);$v.z=[single](36000*$kz);$o.InertiaOverride=$v;if([Math]::Abs($o.CenterOfMass.y-.7*$kz) -gt 1e-3 -or $o.InertiaOverride.x -lt 69000)")
    else:
        E(m, "$v=[TreeIx]::Dup($o.InertiaOverride);$v.x=[single](85000*$kz);$v.y=[single](60000*$kz);$v.z=[single](50000*$kz);$o.InertiaOverride=$v;if([Math]::Abs($o.CenterOfMass.y-.7*$kz) -gt 1e-3 -or $o.InertiaOverride.x -lt 98000)",
             "$v=[TreeIx]::Dup($o.InertiaOverride);$v.x=[single](65000*$kz);$v.y=[single](48000*$kz);$v.z=[single](40000*$kz);$o.InertiaOverride=$v;if([Math]::Abs($o.CenterOfMass.y-.7*$kz) -gt 1e-3 -or $o.InertiaOverride.x -lt 74000)")
    E(m, "if($cnt.shot -ne 1 -or $cnt.cfg -ne 1 -or $cnt.sphere -ne 4 -or $cnt.tread -ne 2 -or $cnt.spin -ne 2 -or $cnt.entry -ne 3 -or $cnt.smoke -ne 4){throw 'true size counts'}",
         "if($cnt.shot -ne 1 -or $cnt.cfg -ne 1 -or $cnt.sphere -ne 4 -or $cnt.tread -ne 2 -or $cnt.spin -ne 2 -or $cnt.entry -ne 2 -or $cnt.smoke -ne 4){throw 'true size counts'}")
    E(m, "$at=@{Driver=@(0,86);DriverSeat=@(0,86);Gunner1=@(40,45);Gunner1Seat=@(40,45);Gunner2=@(-40,45);Gunner2Seat=@(-40,45)}",
         "$at=@{Driver=@(0,86);DriverSeat=@(0,86);Gunner1=@(40,45);Gunner1Seat=@(40,45)}")
    # Use shared VehicleHudRoot slot 22 -> 23 (base Tiger already added slot 21 = Out21/Compare21!)
    E(m, "if($cmp.Count -ne 1 -or $ifd.Count -ne 1 -or $wr.Count -ne 1 -or $ly.Count -ne 1 -or $cmp[0].CompareCount -ne 21 -or $wr[0].Layers.Count -ne 21){throw 'stock root shape'}",
         "if($cmp.Count -ne 1 -or $ifd.Count -ne 1 -or $wr.Count -ne 1 -or $ly.Count -ne 1 -or $cmp[0].CompareCount -ne 22 -or $wr[0].Layers.Count -ne 22){throw 'stock root shape'}")
    E(m, "$cmp.CompareCount=22", "$cmp.CompareCount=23")
    E(m, "Out21", "Out22")
    E(m, "Compare21", "Compare22")
    E(m, "+7919", "+15887", n=2)

    # --- 80-registration.ps1 ---
    m = "80-registration.ps1"
    E(m, "if($tc.RootObject.Bundles.Count -ne 6){throw 'tank class count'}", "if($tc.RootObject.Bundles.Count -ne 7){throw 'tank class count'}")
    E(m, "$tc.RootObject.Bundles.Add($all.RootObject.Bundles[22])", "$tc.RootObject.Bundles.Add($all.RootObject.Bundles[23])")
    E(m, "$group=($am.GetEbx($spn).Objects|Where-Object SelectionItemGroups).SelectionItemGroups[2]", "$group=($am.GetEbx($spn,$true).Objects|Where-Object SelectionItemGroups).SelectionItemGroups[2]")
    E(m, "$group.Variations[0].MappedIndex=6", "$group.Variations[0].MappedIndex=7")
    E(m, "if($zz_ids.Count -ne 12){throw 'new ids'}", "if($zz_ids.Count -ne $extra.Count){throw 'new ids'}")
    E(m, "if($zz_tb.Count -ne $zz_was+12", "if($zz_tb.Count -ne $zz_was+$($zz_ids.Count)")

    # --- 85-interface.ps1 ---
    m = "85-interface.ps1"
    spots = json.loads((car_dir / "ui" / "spots.json").read_text(encoding="utf-8"))
    ux, uy = spots["uiveh"]
    txx, tyy = spots["tiny"]
    hx, hy = spots["shared"]
    u_u0, u_v0, u_u1, u_v1 = ux / 512.0, uy / 512.0, (ux + 128) / 512.0, (uy + 64) / 512.0
    t_u0, t_v0, t_u1, t_v1 = txx / 256.0, tyy / 128.0, (txx + 16) / 256.0, (tyy + 16) / 128.0
    s_u0, s_v0, s_u1, s_v1 = hx / 1024.0, hy / 1024.0, (hx + 16) / 1024.0, (hy + 16) / 1024.0

    # Replace Tiger slot5 creation block FIRST (before per-token renames mutate inside it)
    src85 = rename((SRC_TIGER / "85-interface.ps1").read_text(encoding="utf-8-sig"))
    slot5_start = src85.index("# v0.55 optional fifth weapon slot.")
    slot5_end = src85.index("$ac.Update();$am.ModifyEbx($md,$ac)")
    E(
        m,
        src85[slot5_start:slot5_end],
        "& {\n"
        "$cat5='ID_P_CAT_SLOT5'\n"
        f"Add-Item $ac 'ID_P_VNAME_ITEM_37MM_AIR' {{param($o) $o.Name='ID_{car}_ITEM_AP88';$o.Description='ID_{car}_IDESC_AP88';$o.Category=$cat5;$o.__Id='{cfg['slot5_unlock']}';foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){{$o.$k='UI/Textures/Icons/HudIcons/Putilov_Antitank'}};$o.ItemIds[0]=[uint32]$zp_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){{throw 'ap item'}}}}\n"
        "$n='UI/Ingame/Customization/Logic/VehicleInventoryLoadoutConfiguration';if($am.GetEbx($n).RootObject.Slots.Count -ne 5){throw 'slot 5 from the base mod'}\n"
        "}\n",
    )

    E(m, r'$side="$dir\UI-Side\raw"', r'$side="$dir\ui"')
    E(m, f'"$dir\\converted-v50\\{car}-Package.bc3"', f'"$dir\\ui\\{car}-Package.bc3"')
    E(m, r'"$dir\UI-Skins\$($sk.Key).bc3"', r'"$dir\ui\$($sk.Key).bc3"')
    E(m, "$fresh=$am.GetEbx($asset.RootObject.Name.ToString())", "$fresh=$am.GetEbx($asset.RootObject.Name.ToString(),$true)")
    E(m, f"ID_{car}_PKG_88B", f"ID_{car}_PKG_{cfg['pkg_sfx']}B", n=3)
    E(m, f"ID_{car}_PKG_88", f"ID_{car}_PKG_{cfg['pkg_sfx']}", n=3)
    E(m, f"U_{car}_Package_88B", f"U_{car}_Package_{cfg['pkg_sfx']}B", n=1)
    E(m, f"U_{car}_Package_88", f"U_{car}_Package_{cfg['pkg_sfx']}", n=1)
    E(m, f"U_{car}_HE88", cfg["slot1_unlock"], n=1)
    E(m, f"U_{car}_AP88", cfg["slot5_unlock"], n=0)
    # Omit unused F3 Periscope row & make SeatList 2 seats
    E(
        m,
        "# v0.72 F3 weapon row: the trench periscope line art and its own name; same category as the coax row it replaces\n"
        "$zq_t=$am.GetEbxEntry('UI/Textures/Persistence/Gadgets/Lineart/GadgetTrenchPeriscope');if(!$zq_t){throw 'periscope icon'};\"periscope icon bundles $(@($zq_t.Bundles).Count)\"\n"
        f"Add-Item $ac 'ID_P_VNAME_ITEM_COAX' {{param($o) $o.Name='ID_{car}_ITEM_PERISCOPE';$o.Description='ID_{car}_IDESC_PERISCOPE';foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){{$o.$k='UI/Textures/Persistence/Gadgets/Lineart/GadgetTrenchPeriscope'}};$o.__Id='U_{car}_Periscope';$o.ItemIds[0]=[uint32]$zq_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1 -or \"$($o.Category)\" -ne 'ID_P_CAT_SECONDARY'){{throw 'periscope item'}}}}\n",
        "",
    )
    E(
        m,
        " $p=1;foreach($w9 in @([uint32]$zm_u.RootObject.Identifier),@([uint32]$zq_u.RootObject.Identifier)){$sx=[TreeIx]::Dup($s0);$nl=[Activator]::CreateInstance($ws.GetType());foreach($id in $w9){$nl.Add([uint32]$id)};$sx.Weapons=$nl;$sx.PreferredOrder=$p++;$ss.Add($sx)}\n"
        " $sl.Seats=$ss;$fi.SeatList=$sl;$fl[0]=$fi\n"
        f" if($o.FactionVehicleInformation[0].VehicleHash -ne [uint32]$tigerItem -or $o.FactionVehicleInformation[0].SeatList.Seats.Count -ne 3 -or $o.FactionVehicleInformation[0].SeatList.Seats[0].Weapons.Count -ne 5 -or $o.FactionVehicleInformation[0].SeatList.Seats[2].Weapons[0] -ne [uint32]$zq_u.RootObject.Identifier){{throw 'faction info set'}};$fv_n++}}",
        " $p=1;foreach($w9 in ,@([uint32]$zm_u.RootObject.Identifier)){$sx=[TreeIx]::Dup($s0);$nl=[Activator]::CreateInstance($ws.GetType());foreach($id in $w9){$nl.Add([uint32]$id)};$sx.Weapons=$nl;$sx.PreferredOrder=$p++;$ss.Add($sx)}\n"
        " $sl.Seats=$ss;$fi.SeatList=$sl;$fl[0]=$fi\n"
        " if($o.FactionVehicleInformation[0].VehicleHash -ne [uint32]$tigerItem -or $o.FactionVehicleInformation[0].SeatList.Seats.Count -ne 2 -or $o.FactionVehicleInformation[0].SeatList.Seats[0].Weapons.Count -ne 5 -or $o.FactionVehicleInformation[0].SeatList.Seats[1].Weapons[0] -ne [uint32]$zm_u.RootObject.Identifier){throw 'faction info set'};$fv_n++}",
    )
    E(m, r'"$dir\converted-v29\uiveh.bc3"', r'"$dir\ui\uiveh.bc3"')
    E(m, r'"$dir\converted-v29\tiny.bc3"', r'"$dir\ui\tiny.bc3"')
    E(m, r'"$dir\converted-v29\shared.rgba"', r'"$dir\ui\shared.rgba"')
    E(
        m,
        f"foreach($mp9 in @('UI/Textures/UIVehicleIcons','LightTank','{car}',.5234375,.2734375,.7734375,.3984375),@('UI/Shared/TextureMappings/VehicleDeployTexturesTiny','vehicles.Renault','vehicles.{car}',.90625,.78125,.96875,.90625)){{\n"
        " $x9=$am.GetEbx($mp9[0]);$y9=@($am.GetEbx($mp9[0]).RootObject.Output|?{\"$($_.Id)\" -eq $mp9[1]});if($y9.Count -ne 1){throw 'map row'}",
        f"foreach($mp9 in @('UI/Textures/UIVehicleIcons','LightTank','{car}',{u_u0},{u_v0},{u_u1},{u_v1}),@('UI/Shared/TextureMappings/VehicleDeployTexturesTiny','vehicles.Renault','vehicles.{car}',{t_u0},{t_v0},{t_u1},{t_v1})){{\n"
        " $x9=$am.GetEbx($mp9[0]);$y9=@($am.GetEbx($mp9[0],$true).RootObject.Output|?{\"$($_.Id)\" -eq $mp9[1]});if($y9.Count -ne 1){throw 'map row'}",
    )
    E(
        m,
        f"$x9=$am.GetEbx('UI/Static/SharedIcons');$y9=@($am.GetEbx('UI/Static/SharedIcons').RootObject.Icons|?{{\"$($_.Name)\" -eq 'vehicles.Renault'}});if($y9.Count -ne 1){{throw 'hud icon'}}\n"
        f"$y9[0].Name='vehicles.{car}';Set-Uv $y9[0].States[0].TextureInfos[0] .9375 .0078125 .953125 .0234375 'MinUv' 'MaxUv'",
        f"$x9=$am.GetEbx('UI/Static/SharedIcons');$y9=@($am.GetEbx('UI/Static/SharedIcons',$true).RootObject.Icons|?{{\"$($_.Name)\" -eq 'vehicles.Renault'}});if($y9.Count -ne 1){{throw 'hud icon'}}\n"
        f"$y9[0].Name='vehicles.{car}';Set-Uv $y9[0].States[0].TextureInfos[0] {s_u0} {s_v0} {s_u1} {s_v1} 'MinUv' 'MaxUv'",
    )
    E(m, "if(\"$($all.RootObject.Bundles.Count)\" -ne '23'){throw \"vehicle list $($all.RootObject.Bundles.Count)\"}", "if(\"$($all.RootObject.Bundles.Count)\" -ne '24'){throw \"vehicle list $($all.RootObject.Bundles.Count)\"}")
    E(m, f"$g9=@(@($am.GetEbx($vp).Objects|?{{$_.SelectionItemGroups}}).SelectionItemGroups|?{{\"$($_.GroupName)\" -eq 'lighttank'}})", f"$g9=@(@($am.GetEbx($vp,$true).Objects|?{{$_.SelectionItemGroups}}).SelectionItemGroups|?{{\"$($_.GroupName)\" -eq 'lighttank'}})")
    E(m, f"$z9.ItemId='{low}';$z9.MappedIndex=22", f"$z9.ItemId='{low}';$z9.MappedIndex=23")
    E(m, "if($si -ge 6){$ents.RemoveAt($r9);continue}", "if($si -ge $skins.Count){$ents.RemoveAt($r9);continue}")
    E(m, "if($si -ne 6 -or $wr9 -ne 1){throw 'variation rows'}", "if($si -ne $skins.Count -or $wr9 -ne 1){throw 'variation rows'}")
    E(m, "$c.H32=if($id -eq $t.ChunkId){[int]$t.AssetNameHash}else{[int]$m.NameHash}",
         "$c.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$(if($id -eq $t.ChunkId){$t.AssetNameHash}else{$m.NameHash})),0)")
    E(m, "$proj.ModSettings.Title='Tiger E - independent vehicle test'", f"$proj.ModSettings.Title='{car} - Panzer IV'")
    E(m, "$proj.ModSettings.Version='0.76'", f"$proj.ModSettings.Version='{cfg['ver']}'")
    E(m, "$proj.ModSettings.Description='Offline prototype. Experimental seventh tank slot.'", f"$proj.ModSettings.Description='{cfg['mod_desc']}'")

    # --- 87-stats.ps1 ---
    m = "87-stats.ps1"
    E(m, "6b1f2c9e-3d47-4a8b-9e15-7c2d4f8a1b63", cfg["ent_guid"])
    E(m, "$zst_h=$zst_l['taHtA7V'];$zst_r=$zst_l['taLtFT17']",
         "if($zst_l['taHtA7V'].ObjectInstanceGuids.Count -ne 2){throw 'tiger not in the heavy tank leaf'};$zst_h=$zst_l['taLaMark'];$zst_r=$zst_l['taLtFT17']")

    # --- 90-boarding.ps1 ---
    m = "90-boarding.ps1"
    E(m, "if($nc -ne 3 -or $ne -ne 3", "if($nc -ne 2 -or $ne -ne 2")

    # --- 95-strings.ps1 ---
    m = "95-strings.ps1"
    # Replace strings completely below

    # Write output
    out_dir = ROOT / "fw" / "vehicles" / car
    st_out = out_dir / "stages"
    st_out.mkdir(parents=True, exist_ok=True)

    # Copy 00-clone.ps1 & 99-unique.ps1 from T3457 (fixing T3457->car & $tdir)
    for extra_st in ("00-clone.ps1", "99-unique.ps1"):
        txt = (SRC_T3457 / extra_st).read_text(encoding="utf-8-sig")
        txt = txt.replace("T3457", car).replace("t3457", low)
        txt = re.sub(r"\$tdir\s*=.*", lambda _m: '$tdir="$StdRoot\\ref\\tiger_ref"', txt)
        (st_out / extra_st).write_text(txt, encoding="utf-8-sig")

    stages_to_copy = [
        "10-mesh.ps1", "20-art.ps1", "25-unlocks.ps1", "30-audio.ps1", "40-motion.ps1",
        "50-crew-kit.ps1", "55-hull-damage.ps1", "60-seat2-hull-mg.ps1", "70-true-size.ps1",
        "80-registration.ps1", "85-interface.ps1", "86-own-assets.ps1", "87-stats.ps1",
        "88-own-refs.ps1", "90-boarding.ps1",
    ]
    for fn in stages_to_copy:
        s = rename((SRC_TIGER / fn).read_text(encoding="utf-8-sig"))
        for old, new, n in edits.get(fn, []):
            if n == 0:
                if old in s:
                    s = s.replace(old, new)
                continue
            cnt = s.count(old)
            if cnt != n:
                raise RuntimeError(f"[{car}] {fn}: expected {n} hits for {old[:80]!r}, found {cnt}")
            s = s.replace(old, new)
        (st_out / fn).write_text(s, encoding="utf-8-sig")

    # Write 95-strings.ps1 directly
    st95 = [
        f"# {car} localized strings (Traditional Chinese -> zh-TW, fallback -> en-US)",
        "& {",
        "$tx=@{}",
    ]
    for k, (zh, en) in cfg["strings"].items():
        zh_q = zh.replace("'", "''")
        en_q = en.replace("'", "''")
        st95.append(f"$tx['{k}']=@('{zh_q}','{en_q}')")
    st95.append(f"foreach($s in $skins){{$tx['ID_{car}_SKIN_'+$s.Dir]=@($s.Name,$s.En);$tx['ID_{car}_SKIN_DESC_'+$s.Dir]=@($s.Desc,$s.EnDesc)}}")
    st95.append("Set-GameStrings $tx")
    st95.append("}")
    (st_out / "95-strings.ps1").write_text("\n".join(st95) + "\n", encoding="utf-8-sig")

    # Write vehicle.ps1
    veh_ps1 = (
        f"# {car} build configuration\n"
        "$StdCfg = @{\n"
        f"  Dir             = '{car}'\n"
        "  BaseMods        = @(\"$StdRoot\\ref\\TigerE_v87.fbmod\")\n"
        "  BaseOverlapOk   = $true\n"
        "  BaseProject     = 'Empty.fbproject'\n"
        "  Donor           = 'Gameplay/Vehicles/FRA_Renault-FT17/FRA_Renault-FT17'\n"
        "  DonorBundle     = 892\n"
        "  DonorBundleLike = '*lighttank_fra-ft17'\n"
        f"  Bundle          = 'Gameplay/BlueprintBundles/Vehicle_Custom_{car}'\n"
        f"  Asset           = 'Gameplay/Vehicles/Custom_{car}/Custom_{car}'\n"
        "  PackPrefix      = 'TigerTest_'\n"
        "  Stages          = @(\n"
        "    '00-clone.ps1', '10-mesh.ps1', '20-art.ps1', '25-unlocks.ps1', '30-audio.ps1',\n"
        "    '40-motion.ps1', '50-crew-kit.ps1', '55-hull-damage.ps1', '60-seat2-hull-mg.ps1',\n"
        "    '70-true-size.ps1', '80-registration.ps1', '85-interface.ps1', '86-own-assets.ps1',\n"
        "    '87-stats.ps1', '88-own-refs.ps1', '90-boarding.ps1', '95-strings.ps1', '99-unique.ps1'\n"
        "  )\n"
        "  DonorPattern    = '(?i)renault|ft-?17|/FT_|FRA_FT_'\n"
        "  BorrowAllow     = @{\n"
        "    '(?i)Skeleton\\|'           = 'bone layout of the cloned tracks; the mesh itself is replaced'\n"
        "    '(?i)/Unlocks/U_FRA_FT'     = 'unlocks (Equipment Smoke)'\n"
        "    '(?i)MeshEmitter_FT17Wreck' = 'wreck particle emitter'\n"
        "  }\n"
        "  AuditAllow      = @{\n"
        "    'UI/HUD/VehicleHUD/VehicleHudRoot|BFMultiCompareStringEntityData|CompareCount' = 'added Compare22 slot for vehicle seat diagram'\n"
        "  }\n"
        "}\n"
    )
    (out_dir / "vehicle.ps1").write_text(veh_ps1, encoding="utf-8-sig")

    # Initial check.json (extra_chunks / extra_firstmip2 updated after first Pack.ps1 output)
    chk = {
        "donor_bundle": "vehicle_lighttank_fra-ft17",
        "new_bundle": f"vehicle_custom_{low}",
        "extra_chunks": 66,
        "extra_firstmip2": 12,
        "must_h32_firstmip2": [],
    }
    (out_dir / "check.json").write_text(json.dumps(chk, indent=1) + "\n", encoding="utf-8")

    print(f"Generated stages, vehicle.ps1, check.json for {car} (ring X={fmt(ring[0])}, coll_sha={coll_sha[:12]}...)")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--car", choices=["IVF1", "IVJ", "ALL"], default="ALL")
    args = ap.parse_args()
    targets = ["IVF1", "IVJ"] if args.car == "ALL" else [args.car]
    for t in targets:
        build_vehicle(t)
