# Generate fw\vehicles\IS2\stages\ from fw\vehicles\IVF1\stages\
import hashlib, json, re
from pathlib import Path

ROOT = Path(__import__('os').environ['STEEL_ROOT'])
src = ROOT / 'fw' / 'vehicles' / 'IVF1' / 'stages'
out = ROOT / 'fw' / 'vehicles' / 'IS2'
gj = ROOT / 'IS2' / 'converted' / 'geom.json'
coll = ROOT / 'IS2' / 'converted' / 'collision.hkres'
spots_p = ROOT / 'IS2' / 'ui' / 'spots.json'

G = json.loads(gj.read_text())
P = {int(k): v for k, v in G['parts'].items()}
K = 0.86

def f(v):
    if abs(v) < 1 and v != 0:
        return ('%.4f' % v).rstrip('0').rstrip('.').replace('-0.', '-.').replace('0.', '.', 1)
    return ('%.4f' % v).rstrip('0').rstrip('.')

def f0(v):
    # PowerShell requires leading zero before decimal point in [single]0.3465
    if abs(v) < 1e-6:
        return '0'
    return ('%.4f' % v).rstrip('0').rstrip('.')

def k3(p):
    return [p[0] * K, p[1] * K, p[2] * K]

ring = k3(G['turret'])
trn = k3(G['trunnion'])
ball = k3(G['hullmg'])
coax = k3(G['coax'])
gun_rel = [trn[i] - ring[i] for i in range(3)]
muzzle = (G['muzzle_z'] - G['trunnion'][2]) * K
coax_w = [(G['coax'][0] - G['trunnion'][0]) * K, (G['coax'][1] - G['trunnion'][1]) * K, (G['coax_tip_z'] - G['trunnion'][2]) * K]
hullmg_w = (G['hullmg_tip_z'] - G['hullmg'][2]) * K * 0.86
ball_src = k3(G.get('hullmg_src_pivot', G['hullmg']))
eye = [ball_src[0], ball_src[1] + 0.188, ball_src[2] + 0.146]
cam_rel = [gun_rel[0] + 0.343, gun_rel[1] + 0.04, gun_rel[2] + 0.22]
shot = [gun_rel[0] + 0.343, gun_rel[1], gun_rel[2] + 0.22]
TX = G['track_x'] * K

road_parts = [52, 50, 48, 46, 54, 51, 49, 47, 45, 53, 42, 41, 6, 11, 27, 8]
road = []
for p in road_parts:
    q = k3(P[p])
    road.append('@(%d,%s,%s,%s)' % (p, f(q[0]), f(q[1]), f(q[2])))
wp = {w: k3(P[w]) for w in (33, 34, 35, 36)}
H = hashlib.sha256(coll.read_bytes()).hexdigest().upper()

# Global renames IVF1 -> IS2 (preserving case variants)
NAMES = [
    ('Custom_IVF1', 'Custom_IS2'), ('custom_ivf1', 'custom_is2'),
    ('IVF1_', 'IS2_'), ('ivf1_', 'is2_'), ('_IVF1', '_IS2'), ('_ivf1', '_is2'),
    ('IVF1', 'IS2'), ('ivf1', 'is2'),
    ('KwK37', 'D25T'), ('MG34', 'DT'),
    ('Package_F1B', 'Package_122B'), ('Package_F1', 'Package_122'),
    ('PKG_F1B', 'PKG_122B'), ('PKG_F1', 'PKG_122'),
    ('HE88', 'HE122'), ('AP88', 'AP122'),
]
def rename(s):
    for a, b in NAMES:
        s = s.replace(a, b)
    return s

EDIT = {}
def E(fn, old, new, n=1):
    EDIT.setdefault(fn, []).append((old, new, n))

# ---------- 10-mesh.ps1
m = '10-mesh.ps1'
E(m,
  "  if($j -in 1,4,5){$sec.VertexCount=$spec.vertices;$sec.PrimitiveCount=$spec.triangles}\n"
  "  if($j -in 4,5){$sec.VertexOffset=$spec.vertices*36;$sec.StartIndex=$spec.triangles*3}",
  "  if($j -eq 0){$sec.VertexCount=$spec.net_vertices;$sec.PrimitiveCount=$spec.net_triangles;$sec.VertexOffset=$spec.sec0_voff;$sec.StartIndex=$spec.sec0_start}\n"
  "  if($j -eq 1){$sec.VertexCount=$spec.vertices;$sec.PrimitiveCount=$spec.triangles;$sec.VertexOffset=$spec.sec1_voff;$sec.StartIndex=$spec.sec1_start}\n"
  "  if($j -in 4,5){$sec.VertexCount=$spec.vertices;$sec.PrimitiveCount=$spec.triangles;$sec.VertexOffset=$spec.depth_voff;$sec.StartIndex=$spec.depth_start}")

t10 = rename(open(src / m, encoding='utf-8-sig').read())
E(m, re.search(r'\$road=@\(.*\)\n', t10).group(0), '$road=@(' + ','.join(road) + ')\n')
E(m, 'foreach($f in @(-1.39,-0.02,-2.21,0,1.38,3.13,2.77,0))',
     'foreach($f in @(-1.62,-0.02,-3.35,0,1.62,3.50,6.80,0))')
E(m, 'foreach($f in .0511,1.6718,.8568)',
     'foreach($f in %s,%s,%s)' % tuple(f(v) for v in trn))
E(m, 'foreach($w in @(33,1.0248,.4774,-1.7478),@(34,-1.0248,.4774,-1.7478),@(35,-1.0248,.582,2.3046),@(36,1.0248,.582,2.3046))',
     'foreach($w in ' + ','.join('@(%d,%s,%s,%s)' % (w, f(wp[w][0]), f(wp[w][1]), f(wp[w][2])) for w in (33, 34, 35, 36)) + ')')
E(m, ',@(1,.0511,1.6718,.8568)',
     ',@(1,%s,%s,%s)' % tuple(f(v) for v in trn))
E(m, '[Math]::Sign($px)*.3232', '[Math]::Sign($px)*0.3490')
E(m, 'foreach($f in .0476,1.3666,.1426)',
     'foreach($f in %s,%s,%s)' % tuple(f(v) for v in ring))
E(m, 'foreach($f in 1,0,0,0,0,1,0,0,0,0,1,0,-.5199,1.1755,1.8125)',
     'foreach($f in 1,0,0,0,0,1,0,0,0,0,1,0,%s,%s,%s)' % tuple(f(v) for v in ball))
E(m, 'foreach($f in -0.21,-0.02,-2.08,0,0.21,0.94,2.66,0)',
     'foreach($f in -0.28,-0.02,-2.55,0,0.28,0.96,3.14,0)')

# Patch sec[0].BoneList (37 -> 29 turret bone) in all 6 LODs before AddRes, AND wire ObjectAlphaPreset_CS+NMA onto Materials[0]
NET_PATCH = (
    "# IS2 WovenMetal sec[0]: retarget BoneList[0] (37 -> 29 turret) in all 6 LODs\n"
    "foreach($bo7 in 0x2D70,0x2ED2,0x3030,0x318E,0x32EC,0x33DA){\n"
    " if([BitConverter]::ToUInt16($raw,$bo7) -ne 37 -or [BitConverter]::ToUInt16($raw,$bo7+2) -ne 38){throw \"net bonelist $bo7\"}\n"
    " [BitConverter]::GetBytes([uint16]29).CopyTo($raw,$bo7)\n"
    "}\n"
    "$nr=$am.AddRes($mn,[FrostySdk.Managers.ResourceType]$re.ResType,$re.ResMeta,$raw,[int[]]@($bid))"
)
E(m, '$nr=$am.AddRes($mn,[FrostySdk.Managers.ResourceType]$re.ResType,$re.ResMeta,$raw,[int[]]@($bid))', NET_PATCH)

ALPHA_MAT = (
    "$mr.Materials[1].Internal.Shader.Shader=New-Ref $sh\n"
    "# IS2 WovenMetal alpha-cutout material on Materials[0] (ObjectAlphaPreset_CS+NMA)\n"
    "$ncsOld='Gameplay/Vehicles/GBR_BarrageBaloon/T_GBR_BarrageBaloonBackdrop_CS';$ncsName='Gameplay/Vehicles/Custom_IS2/IS2_Net_CS'\n"
    "$nnmOld='Gameplay/Vehicles/GBR_BarrageBaloon/T_GBR_BarrageBaloonBackdrop_N';$nnmName='Gameplay/Vehicles/Custom_IS2/IS2_Net_NMA'\n"
    "$script:netChunks=@()\n"
    "function New-MeshTex($old,$new,$file){$x=Copy-Ebx $old $new;$e=$am.GetResEntry($old);$q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($e,$null));$d=[IO.File]::ReadAllBytes($file);if($d.Length -ne $q.ChunkSize){throw \"net tex $new $($d.Length) $($q.ChunkSize)\"};$q.AssetNameHash=Get-Hash32 $new;$q.SetData($d);$q.ChunkId=$am.AddChunk($d,$null,$q,[int[]]@($bid));$z=$am.AddRes($new.ToLowerInvariant(),[FrostySdk.Managers.ResourceType]$e.ResType,$e.ResMeta,$q.SaveBytes(),[int[]]@($bid));$x.RootObject.Resource=[FrostySdk.Ebx.ResourceRef]::new($z.ResRid);$null=Add-NewAsset $x @($bid);$script:netChunks+=,@($q.ChunkId,[uint32]$q.AssetNameHash);return $x}\n"
    "$ncs=New-MeshTex $ncsOld $ncsName \"$dir\\converted\\net_cs.bc7\"\n"
    "$nnm=New-MeshTex $nnmOld $nnmName \"$dir\\converted\\net_nma.bc7\"\n"
    "$trSh=$am.GetEbx('gameplay/vehicles/rus_armoredtrain/rus_armoredtrain_short_Mesh').RootObject.Materials[6].Internal.Shader\n"
    "$m0s=$mr.Materials[0].Internal.Shader;$m0s.Shader=$trSh.Shader;$m0s.VectorParameters.Clear();$m0s.BoolParameters.Clear();$m0s.TextureParameters.Clear()\n"
    "foreach($tp in $trSh.TextureParameters){$cp=[Activator]::CreateInstance($tp.GetType());$cp.ParameterName=$tp.ParameterName;$cp.Value=New-Ref $(if(\"$($tp.ParameterName)\" -eq 'BaseColor'){$ncs}else{$nnm});$m0s.TextureParameters.Add($cp)}\n"
    "Add-NewAsset $ma @($bid)"
)
E(m, "$mr.Materials[1].Internal.Shader.Shader=New-Ref $sh\nAdd-NewAsset $ma @($bid)", ALPHA_MAT)
E(m, "$trackChunks=@()\n", "$trackChunks=@();$trackChunks+=$script:netChunks\n")

sk = t10[t10.index('$skins=@('):]
E(m, sk, """$skins=@(
 @{Key='IS2_Native01';Dir='Native01';Name='蘇軍標準綠';Desc='蘇聯紅軍重戰車標準 4BO 橄欖綠塗裝，保留炮塔防破甲網與車長 DShK 高射機槍。';En='Soviet 4BO Olive Green';EnDesc='Standard Red Army 4BO olive green finish with turret bedspring screens and cupola DShK.'},
 @{Key='IS2_Native02';Dir='Native02';Name='冬季白洗';Desc='4BO 綠漆底色上塗刷冬季白色偽裝塗料，邊角磨損露底。';En='Winter Whitewash';EnDesc='Winter whitewash applied over 4BO green, worn along armor edges.'},
 @{Key='IS2_Native03';Dir='Native03';Name='森林三色迷彩';Desc='綠、沙黃與棕褐色塊交錯的野戰森林三色迷彩。';En='Woodland Three-Tone';EnDesc='Green, tan, and brown three-tone woodland camouflage.'},
 @{Key='IS2_Native04';Dir='Native04';Name='沙漠紅褐雙色';Desc='沙黃底色配深紅褐色斜紋帶，適用於開闊乾燥地區。';En='Sand & Red-Brown Camo';EnDesc='Desert sand finish with bold red-brown stripes.'},
 @{Key='IS2_Native05';Dir='Native05';Name='黃綠黑三色';Desc='墨黑、黃土與深綠三色不規則斑紋偽裝。';En='Ochre, Green & Black';EnDesc='Three-tone camouflage of dark green, ochre, and black patches.'}
)
""")

# ---------- 20-art.ps1
m = '20-art.ps1'
E(m, 'foreach($f in -1.24,-0.03,-2.22,0,1.24,1.45,2.78,0)',
     'foreach($f in -1.62,-0.02,-3.35,0,1.62,1.82,3.70,0)')

# ---------- 30-audio.ps1
m = '30-audio.ps1'
# HE main cannon tuning for 122mm D-25T OF-471
E(m, '$obj.Shot.InitialSpeed.z=195;$xa_a=$obj.FireLogic.ReloadInfoArray;$xa_q=$xa_a[0];$xa_q.ReloadTime=3.6;$xa_a[0]=$xa_q\n'
     '    if($xa_a.Count -ne 1 -or [Math]::Abs($obj.FireLogic.ReloadInfoArray[0].ReloadTime-3.6) -gt .01 -or $obj.Ammo.MagazineCapacity -ne 5 -or $obj.Ammo.AutoReplenishDelay -ne 3 -or $obj.FireLogic.RateOfFire -ne 60 -or $obj.Shot.InitialSpeed.z -ne 195){throw \'he fire\'}}\n'
     '   if($obj.GetType().Name -eq \'BulletEntityData\'){$obj.Drag=.005;$obj.StartDamage=240;$obj.EndDamage=240;$xa_x=$obj.Explosion.Internal;if($xa_x.BlastDamage -ne 100){throw \'he blast\'};$xa_x.BlastDamage=95;$xa_x.InnerBlastRadius=2.0;$xa_x.BlastRadius=5.0}',
     '$obj.Shot.InitialSpeed.z=260;$xa_a=$obj.FireLogic.ReloadInfoArray;$xa_q=$xa_a[0];$xa_q.ReloadTime=4.6;$xa_a[0]=$xa_q\n'
     '    if($xa_a.Count -ne 1 -or [Math]::Abs($obj.FireLogic.ReloadInfoArray[0].ReloadTime-4.6) -gt .01 -or $obj.Ammo.MagazineCapacity -ne 5 -or $obj.Ammo.AutoReplenishDelay -ne 3 -or $obj.FireLogic.RateOfFire -ne 60 -or $obj.Shot.InitialSpeed.z -ne 260){throw \'he fire\'}}\n'
     '   if($obj.GetType().Name -eq \'BulletEntityData\'){$obj.Drag=.005;$obj.StartDamage=240;$obj.EndDamage=240;$xa_x=$obj.Explosion.Internal;if($xa_x.BlastDamage -ne 100){throw \'he blast\'};$xa_x.BlastDamage=120;$xa_x.InnerBlastRadius=2.8;$xa_x.BlastRadius=6.5}')
E(m, "$shotGun=New-Shot 'D25T_HE_Shot' 'Gun' 112 8", "$shotGun=New-Shot 'D25T_HE_Shot' 'Gun' 114 11")

# ---------- 40-motion.ps1
m = '40-motion.ps1'
E(m, '$obj.AimingConstraints.MinPitch=-10', '$obj.AimingConstraints.MinPitch=-3;$obj.AimingConstraints.MaxPitch=20')
E(m, '879358EAFC963CBF014684B7451363E280F01A70D140CC798C2986F3DB52843A', H)
E(m, '$obj.Transform.trans.z=1.0519;', '$obj.Transform.trans.z=%s;' % f(muzzle))
E(m, '$obj.Transform.trans.x=-.2918;$obj.Transform.trans.y=.0006;$obj.Transform.trans.z=.4884',
     '$obj.Transform.trans.x=%s;$obj.Transform.trans.y=%s;$obj.Transform.trans.z=%s' % tuple(f(v) for v in coax_w))
E(m, '$obj.Transform.trans.x=.30\n  $obj.Transform.trans.y=.385\n  $obj.Transform.trans.z=1.367',
     '$obj.Transform.trans.x=%s\n  $obj.Transform.trans.y=%s\n  $obj.Transform.trans.z=%s' % tuple(f(v) for v in cam_rel))
E(m, '$obj.Transform.trans.x=.0476;$obj.Transform.trans.y=1.3666;$obj.Transform.trans.z=.1426',
     '$obj.Transform.trans.x=%s;$obj.Transform.trans.y=%s;$obj.Transform.trans.z=%s' % tuple(f(v) for v in ring), 2)
E(m, '$obj.Transform.trans.x=.0035;$obj.Transform.trans.y=.3053;$obj.Transform.trans.z=.7142',
     '$obj.Transform.trans.x=%s;$obj.Transform.trans.y=%s;$obj.Transform.trans.z=%s' % tuple(f(v) for v in gun_rel), 2)

SCROLL = -2.187 * 0.86 * 1.513 / 1.7534
E(m, '2.4154', '%.4f' % SCROLL, 2)
E(m, '$obj.Transform.trans.x=[Math]::Sign($obj.Transform.trans.x)*1.0212;',
     '$obj.Transform.trans.x=[Math]::Sign($obj.Transform.trans.x)*%s;' % f(TX))
E(m, 'if($p.z -gt 0){$p.y=.582;$p.z=2.3046}else{$p.y=.4774;$p.z=-1.7478}',
     'if($p.z -gt 0){$p.y=%s;$p.z=%s}else{$p.y=%s;$p.z=%s}' % (f(wp[33][1]), f(wp[33][2]), f(wp[36][1]), f(wp[36][2])))

# Twin side exhaust vents on IS-2
EX = [1.20 * K, 1.48 * K - 0.5035411, (-1.08 + 0.34) * K + 0.4010765]
E(m,
  " $ex_p=if($ek -in 'Parameter','SmokeBang'){@(-0.1273,0.6334,-1.5935)}else{@(-0.1273,0.6334,-1.5935)}\n"
  " $xt=$obj.Transform\n"
  " # v0.42 on the pipe axis, 15 cm below its top, so the smoke creeps out around the pipe\n"
  " $m9=@(1,0,0,0,-0.866,-0.5,0,0.5,-0.866)\n"
  " $i9=0;foreach($ax in 'right','up','forward'){foreach($cc in 'x','y','z'){$xt.$ax.$cc=[single]($m9[$i9]);$i9++}}\n"
  " $xt.trans.x=$ex_p[0];$xt.trans.y=$ex_p[1];$xt.trans.z=$ex_p[2]\n"
  " $obj.Transform=$xt\n"
  "}\n"
  "if($ex.Count -ne 4){throw \"exhaust $($ex.Count)\"}\n"
  "$main=$ex['Parameter'];$twin=$ex['SmokeBangEmbers']\n"
  "$twin.Effect=$main.Effect;$twin.Excluded=$true;$exo=0;$evs=$vehicle.RootObject.EventConnections\n"
  "for($k=$evs.Count-1;$k -ge 0;$k--){if([object]::ReferenceEquals($evs[$k].Target.Internal,$twin)){$evs.RemoveAt($k);$exo++}}\n"
  "\"exhaust single pipe: twin excluded removed=$exo\"\n"
  "if($exo -ne 1){throw 'exhaust single links'}",
  " $side=if($ek -in 'Parameter','SmokeBang'){%s}else{-%s}\n"
  " $xt=$obj.Transform\n"
  " $m9=@(-1,0,0,0,1,0,0,0,-1)\n"
  " $i9=0;foreach($ax in 'right','up','forward'){foreach($cc in 'x','y','z'){$xt.$ax.$cc=[single]($m9[$i9]);$i9++}}\n"
  " $xt.trans.x=$side;$xt.trans.y=%s;$xt.trans.z=%s\n"
  " $obj.Transform=$xt\n"
  "}\n"
  "if($ex.Count -ne 4){throw \"exhaust $($ex.Count)\"}\n"
  "$main=$ex['Parameter'];$twin=$ex['SmokeBangEmbers']\n"
  "$twin.Effect=$main.Effect;foreach($p in $main.EffectParameters){$twin.EffectParameters.Add($p)}\n"
  "$twin.Flags=$twin.Flags -bor 0x08000000\n"
  "function Copy-Link($q){$n=[Activator]::CreateInstance($q.GetType());foreach($p in $q.GetType().GetProperties()){if($p.CanWrite -and $p.GetIndexParameters().Length -eq 0){$p.SetValue($n,$p.GetValue($q,$null),$null)}};$n.Target=[FrostySdk.Ebx.PointerRef]::new([object]$twin);return $n}\n"
  "$exo=0;$exn=0;$evs=$vehicle.RootObject.EventConnections\n"
  "for($k=$evs.Count-1;$k -ge 0;$k--){if([object]::ReferenceEquals($evs[$k].Target.Internal,$twin)){$evs.RemoveAt($k);$exo++}}\n"
  "foreach($q in @($evs|?{[object]::ReferenceEquals($_.Target.Internal,$main)})){$evs.Add((Copy-Link $q));$exn++}\n"
  "foreach($q in @($pc|?{[object]::ReferenceEquals($_.Target.Internal,$main)})){$pc.Add((Copy-Link $q));$exn++}\n"
  "if($exo -ne 1 -or $exn -ne 4){throw 'exhaust links'}" % (f(EX[0]), f(EX[0]), f(EX[1]), f(EX[2])))

E(m, '$zc_1.Transform.trans.x=.343;$zc_1.Transform.trans.y=.04;$zc_1.Transform.trans.z=.22',
     '$zc_1.Transform.trans.x=%s;$zc_1.Transform.trans.y=%s;$zc_1.Transform.trans.z=%s' % tuple(f(v) for v in cam_rel))
E(m, '$zc_t=$q.Target.Internal;$zc_ok=[VecZ]::Set($zc_t,\'ValueIfFalse\',[single](0.3465),[single](0.3453),[single](0.9342));',
     '$zc_t=$q.Target.Internal;$zc_ok=[VecZ]::Set($zc_t,\'ValueIfFalse\',[single](%s),[single](%s),[single](%s));' % tuple(f0(v) for v in shot))

# Heavy tank mass & impulse tuning for 46-ton IS-2
E(m, '$obj.BodyMass=16000;$obj.InertiaOverride.x=65000;$obj.InertiaOverride.y=48000;$obj.InertiaOverride.z=40000;',
     '$obj.BodyMass=25000;$obj.InertiaOverride.x=95000;$obj.InertiaOverride.y=72000;$obj.InertiaOverride.z=62000;')
E(m, '$obj.Mass=16000;$hv.body++', '$obj.Mass=25000;$hv.body++')
E(m, '$obj.EnginePowerMultiplier=1.25;', '$obj.EnginePowerMultiplier=1.15;')
E(m, '$obj.ImpulseStrength=[single]2800;', '$obj.ImpulseStrength=[single]4800;')

# ---------- 50-crew-kit.ps1
m = '50-crew-kit.ps1'
t50 = rename(open(src / m, encoding='utf-8-sig').read())
a50 = t50.index('foreach($o in $zp_f.Objects){')
b50 = t50.index("if($zp_n -ne 2){throw 'ap objects'}")
AP_BLOCK = """foreach($o in $zp_f.Objects){
 if($o.GetType().Name -eq 'FiringFunctionData'){
  $o.Shot.InitialSpeed.z=360;$o.Ammo.MagazineCapacity=1;$o.Ammo.AutoReplenishDelay=0;$zp_a1=$o.FireLogic.ReloadInfoArray;$zp_q=$zp_a1[0];$zp_q.ReloadTime=5.8;$zp_a1[0]=$zp_q
  if($o.Shot.InitialSpeed.z -ne 360 -or $o.Ammo.MagazineCapacity -ne 1 -or $o.Ammo.AutoReplenishDelay -ne 0 -or [Math]::Abs($o.FireLogic.ReloadInfoArray[0].ReloadTime-5.8) -gt .01 -or $o.Shot.NumberOfBulletsPerShell -ne 1){throw 'ap fire'};$zp_n++}
 if($o.GetType().Name -eq 'BulletEntityData'){
  $o.Drag=.005;$o.StartDamage=550;$o.EndDamage=550;$o.MaterialPair=$zp_sb.MaterialPair;$x=$o.Explosion.Internal;$y=$zp_sb.Explosion.Internal
  $x.BlastDamage=35;$x.InnerBlastRadius=.8;$x.BlastRadius=2.0;$x.MaterialPair=$y.MaterialPair;$x.BlastImpulse=$y.BlastImpulse
  if($o.Drag -lt .0049 -or $o.Drag -gt .0051 -or $o.MaterialPair.Packed -ne 1007714304 -or $x.BlastDamage -ne 35){throw 'ap shell'};$zp_n++}}
"""
E(m, t50[a50:b50], AP_BLOCK)
E(m, "$o.Shot.InitialSpeed.z -ne 195", "$o.Shot.InitialSpeed.z -ne 260")
E(m, "($o.StartDamage -ne 240 -or $o.Explosion.Internal.BlastDamage -ne 95)",
     "($o.StartDamage -ne 240 -or $o.Explosion.Internal.BlastDamage -ne 120)")
E(m, "if($zp_h.ImpulseStrength -ne 2800){throw 'ap recoil'}", "if($zp_h.ImpulseStrength -ne 4800){throw 'ap recoil'}")
E(m, "Delay=[float]4.3", "Delay=[float]5.1")
E(m, "Delay=[float]3.9", "Delay=[float]4.9")
E(m, "Delay=[float]3.5", "Delay=[float]4.5")
E(m, "$xd[0].MaxHealth=1000", "$xd[0].MaxHealth=650")

# ---------- 55-hull-damage.ps1
m = '55-hull-damage.ps1'
E(m, r'"$dir\converted\collision86.hkres"', r'"$dir\converted\collision86.hkres"', 0)  # already $dir
E(m, "@('Front','DamageCurve_Vehicle_NoPartDamage',0.8)",
     "@('Front','DamageCurve_Vehicle_NoPartDamage',0.72)")
E(m, "@('Tail','DamageCurve_Vehicle_Constant080_NoRicochet',2.4)",
     "@('Tail','DamageCurve_Vehicle_Constant080_NoRicochet',0.8)")

# ---------- 60-seat2-hull-mg.ps1
m = '60-seat2-hull-mg.ps1'
tr = 'Tr $zSq 0 %s %s;Tr $zCq 0 %s %s;Tr $R1 0 %s %s;Tr $R2 0 0 0;Tr $Wp 0 0 %s' % (
    f(eye[1]), f(eye[2]), f(eye[1]), f(eye[2]), f(ball[1]), f(ball[2]), f(hullmg_w))
E(m, 'Tr $bone -.5199 0 0;Tr $zSq 0 1.2555 1.9585;Tr $zCq 0 1.2555 1.9585;Tr $R1 0 1.1755 1.8125;Tr $R2 0 0 0;Tr $Wp 0 0 .322;Tr $Pq 0 0 0',
     'Tr $bone %s 0 0;' % f(ball[0]) + tr + ';Tr $Pq 0 0 0')

# ---------- 70-true-size.ps1
m = '70-true-size.ps1'
E(m, "if([Math]::Abs($o.ValueIfFalse.z-.9342*$kz) -gt 1e-3)",
     "if([Math]::Abs($o.ValueIfFalse.z-%s*$kz) -gt 1e-3)" % f0(shot[2]))

# ---------- 85-interface.ps1
m = '85-interface.ps1'
SP = json.loads(spots_p.read_text())
u, t, s = SP['uiveh'], SP['tiny'], SP['shared']
E(m, "'LightTank','IS2',0.4921875,0.59375,0.7421875,0.71875",
     "'LightTank','IS2',%r,%r,%r,%r" % (u[0]/512, u[1]/512, (u[0]+128)/512, (u[1]+64)/512))
E(m, "'vehicles.Renault','vehicles.IS2',0.265625,0.0,0.328125,0.125",
     "'vehicles.Renault','vehicles.IS2',%r,%r,%r,%r" % (t[0]/256, t[1]/128, (t[0]+16)/256, (t[1]+16)/128))
E(m, "Set-Uv $y9[0].States[0].TextureInfos[0] 0.01953125 0.0 0.03515625 0.015625 'MinUv' 'MaxUv'",
     "Set-Uv $y9[0].States[0].TextureInfos[0] %r %r %r %r 'MinUv' 'MaxUv'" % (s[0]/1024, s[1]/1024, (s[0]+16)/1024, (s[1]+16)/1024))
E(m, "$proj.ModSettings.Title='IS2 - Panzer IV'", "$proj.ModSettings.Title='IS2 - IS-2 1944'")
E(m, "$proj.ModSettings.Version='0.4103'", "$proj.ModSettings.Version='0.4401'")
E(m, "$proj.ModSettings.Description='Panzer IV Ausf. F1 (short 75mm KwK 37 L/24 close-support, experimental slot on Tiger v0.87).'",
     "$proj.ModSettings.Description='Soviet IS-2 Model 1944 heavy tank (122mm D-25T cannon, coaxial & bow DT, 5 skins, bedspring screens, on Tiger v0.87).'")

# ---------- 87-stats.ps1 (Heavy Tank leaf taHtA7V!)
m = '87-stats.ps1'
E(m, "4f100001-a1b2-4c3d-8e4f-111111114101", "4f400001-a1b2-4c3d-8e4f-111111114401")
E(m, "if($zst_l['taHtA7V'].ObjectInstanceGuids.Count -ne 2){throw 'tiger not in the heavy tank leaf'};$zst_h=$zst_l['taLaMark'];$zst_r=$zst_l['taLtFT17']\nif(!$zst_h -or !$zst_r -or $zst_h.ObjectInstanceGuids.Count -ne 1",
     "$zst_h=$zst_l['taHtA7V'];$zst_r=$zst_l['taLtFT17']\nif(!$zst_h -or !$zst_r -or $zst_h.ObjectInstanceGuids.Count -ne 2")

# ---------- 95-strings.ps1
STRINGS = """# IS2 localized strings (Traditional Chinese -> zh-TW, fallback -> en-US)
& {
$tx=@{}
$tx['ID_IS2_VNAME']=@('IS-2 1944 型','IS-2 Model 1944')
$tx['ID_IS2_VNAME_UP']=@('IS-2 1944 型','IS-2 Model 1944')
$tx['ID_IS2_VDESC']=@('蘇聯 IS-2 (1944 年型) 重型突破戰車，裝有 122mm D-25T 主砲、同軸與車體 DT 機槍，炮塔周圍加裝防破甲格柵鋼網。','Soviet IS-2 Model 1944 heavy breakthrough tank armed with the 122mm D-25T cannon, coaxial & bow DT machine guns, and turret bedspring armor screens.')
$tx['ID_IS2_PKG_122']=@('重型突破支援型','Heavy Breakthrough')
$tx['ID_IS2_PKG_122_DESC']=@('裝備 122mm D-25T 高爆榴彈與煙霧彈發射器，按 5 可切換 BR-471B 穿甲彈擊毀重甲戰車。','Equipped with 122mm D-25T OF-471 HE shells and smoke discharger; switch to key 5 for BR-471B APHEBC anti-tank rounds.')
$tx['ID_IS2_PKG_122B']=@('重型突破支援型（預留）','Heavy Breakthrough (Reserved)')
$tx['ID_IS2_PKG_122B_DESC']=@('與重型突破支援型相同配置，暫時佔位。','Identical loadout to the Heavy Breakthrough package; placeholder slot.')
$tx['ID_IS2_ITEM_HE122']=@('122mm OF-471 榴彈','122mm OF-471 HE')
$tx['ID_IS2_IDESC_HE122']=@('122mm 大口徑高爆榴彈，擁有極強破片殺傷範圍與衝擊力，適合摧毀步兵陣地與輕中型載具。','Large-caliber 122mm HE shell with wide blast radius and heavy direct damage.')
$tx['ID_IS2_ITEM_AP122']=@('122mm BR-471B 穿甲彈','122mm BR-471B APHEBC')
$tx['ID_IS2_IDESC_AP122']=@('122mm 被帽風帽穿甲榴彈，初速較高且單發毀傷極強（550 點），專門擊毀重型戰車裝甲。','122mm APHEBC anti-armor shell delivering 550 heavy penetration damage against armored targets.')
$tx['ID_IS2_ITEM_HULLMG']=@('車體 DT 機槍','Bow DT MG')
$tx['ID_IS2_IDESC_HULLMG']=@('安裝於車體前右方固定防盾內的 7.62mm DT 車載機槍，由副駕駛操縱。','7.62mm DT machine gun mounted in the front hull glacis port, operated by seat 2.')
foreach($s in $skins){$tx['ID_IS2_SKIN_'+$s.Dir]=@($s.Name,$s.En);$tx['ID_IS2_SKIN_DESC_'+$s.Dir]=@($s.Desc,$s.EnDesc)}
Set-GameStrings $tx
}
"""

out.mkdir(parents=True, exist_ok=True)
(out / 'stages').mkdir(exist_ok=True)
for fp in sorted(src.glob('*.ps1')):
    if fp.name == '95-strings.ps1':
        (out / 'stages' / fp.name).write_text('\ufeff' + STRINGS, encoding='utf-8')
        continue
    t = rename(fp.read_text(encoding='utf-8-sig'))
    for old, new, n in EDIT.get(fp.name, []):
        if n == 0:
            continue
        c = t.count(old)
        if c != n:
            raise SystemExit(f'{fp.name}: {c} hits (want {n}) for {old[:100]!r}')
        t = t.replace(old, new)
    (out / 'stages' / fp.name).write_text('\ufeff' + t, encoding='utf-8')

print('IS2 stages generated successfully!')
print('  ring:', [round(v, 4) for v in ring], 'trn:', [round(v, 4) for v in trn], 'gun_rel:', [round(v, 4) for v in gun_rel])
print('  muzzle:', round(muzzle, 4), 'coax_w:', [round(v, 4) for v in coax_w], 'hullmg:', [round(v, 4) for v in ball], 'hullmg_w:', round(hullmg_w, 4))
print('  cam_rel:', [round(v, 4) for v in cam_rel], 'shot:', [round(v, 4) for v in shot], 'EX:', [round(v, 4) for v in EX], 'SCROLL:', round(SCROLL, 4))
print('  collision sha256:', H[:16])
