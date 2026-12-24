# T-34-57 build folder from the Tiger E v0.84 stages (tiger_stages_v84): renames + 57 geometry, every replacement checked by its hit count.
# usage: gen_t3457.py <tiger stages dir> <geom.json> <collision.hkres> <out vehicle dir>
import sys, re, json, hashlib
from pathlib import Path
src, gj, coll, out = Path(sys.argv[1]), sys.argv[2], sys.argv[3], Path(sys.argv[4])
G = json.load(open(gj)); P = {int(k): v for k, v in G['parts'].items()}
K = .86                                                     # stage constants are written in the 0.86 frame (stage 70 scales by 1/0.86)
def f(v): return ('%.4f' % v).rstrip('0').rstrip('.').replace('-0.', '-.').replace('0.', '.', 1) if abs(v) < 1 and v != 0 else ('%.4f' % v).rstrip('0').rstrip('.')
def k3(p): return [p[0] * K, p[1] * K, p[2] * K]
ring = k3(G['turret']); trn = k3(G['trunnion']); ball = k3(G['hullmg']); coax = k3(G['coax'])
gun_rel = [trn[i] - ring[i] for i in range(3)]               # pitch bone relative to the yaw bone
muzzle = (G['muzzle_z'] - G['trunnion'][2]) * K
coax_w = [(G['coax'][0] - G['trunnion'][0]) * K, (G['coax'][1] - G['trunnion'][1]) * K, (G['coax_tip_z'] - G['trunnion'][2]) * K]
hullmg_w = (G['hullmg_tip_z'] - G['hullmg'][2]) * K * .86    # a little inside the tip, like the tiger (.22 of .30)
ball_src = k3(G.get('hullmg_src_pivot', G['hullmg']))
eye = [0, ball_src[1] + .188, ball_src[2] + .146]                # F2 eye where v0.3401 had it (tested): the ball pivot moved, the eye stays
cam_rel = [gun_rel[0] + .343, gun_rel[1] + .065, gun_rel[2] + .40]
shot = [gun_rel[0] + .343, gun_rel[1], gun_rel[2] + .40]
TX = G['track_x'] * K
# road wheels: tiger part order, real T-34 wheels from the converter, the three spare parts per side sit on the middle wheel (no geometry)
road_parts = [52, 50, 48, 46, 54, 51, 49, 47, 45, 53, 42, 41, 6, 11, 27, 8]
road = []
for p in road_parts:
    if p in P: q = k3(P[p])
    else: mid = P[48] if p in (42, 6, 27) else P[47]; q = k3(mid)
    road.append('@(%d,%s,%s,%s)' % (p, f(q[0]), f(q[1]), f(q[2])))
wp = {w: k3(P[w]) for w in (33, 34, 35, 36)}
H = hashlib.sha256(open(coll, 'rb').read()).hexdigest().upper()
NAMES = [('Custom_Tiger_E', 'Custom_T3457'), ('custom_tiger_e', 'custom_t3457'), ('Tiger_E_', 'T3457_'), ('tiger_e_', 't3457_'), ('Tiger_E', 'T3457'), ('tiger_e', 't3457'),
         ('TigerE', 'T3457'), ('Tiger-E', 'T3457'), ('TIGERE', 'T3457'), ('tigere', 't3457'), ('InputConcepts_Tank5', 'InputConcepts_T3457_Tank5'),
         ('VehicleInputMapping_Tank5', 'VehicleInputMapping_T3457_Tank5'), ('KwK36', 'ZiS4'), ('MG34', 'DT'),
         ('Package_88', 'Package_57'), ('PKG_88', 'PKG_57'), ('88B', '57B'), ('HE88', 'HE57'), ('AP88', 'AP57')]
def rename(s):
    for a, b in NAMES: s = s.replace(a, b)
    return re.sub(r'Tiger(?=[A-Z])', 'T3457', s)
EDIT = {}
def E(fn, old, new, n=1): EDIT.setdefault(fn, []).append((old, new, n))
# ---------- 10 mesh
m = '10-mesh.ps1'
E(m, r'$dir\converted-v66\$i.bin', r'$dir\converted\$i.bin'); E(m, r'$dir\converted-v66\lods.json', r'$dir\converted\lods.json')
E(m, r'$dir\converted-v66\tracks.bin', r'$dir\converted\tracks.bin'); E(m, r'$dir\converted-v66\tracks_r.bin', r'$dir\converted\tracks_r.bin')
for x in ('diffuse.bc7', 'normal.bc7', 'track_cs.bc7', 'track_nma.bc7', 'tracks.json'): E(m, '$dir\\converted-v08\\' + x, '$dir\\converted\\' + x)
E(m, r'$dir\converted-v54\scope.json', r'$tdir\converted-v54\scope.json'); E(m, r'$dir\converted-v54\scope.bin', r'$tdir\converted-v54\scope.bin')
E(m, re.search(r'\$road=@\(.*\)\n', open(src / m, encoding='utf-8-sig').read()).group(0), '$road=@(' + ','.join(road) + ')\n')
E(m, 'foreach($f in @(-1.75,-1.7,-3.25,0,1.75,3.35,4.9,0))', 'foreach($f in @(-1.6,-1.7,-3.0,0,1.6,3.6,5.0,0))')
E(m, 'foreach($f in -0.043,1.885,1.16)', 'foreach($f in %s,%s,%s)' % tuple(f(v) for v in trn))
E(m, 'foreach($w in @(33,1.2447,.631,2.391),@(34,-1.2447,.631,2.391),@(35,-1.2447,.491,-1.877),@(36,1.2447,.491,-1.877))',
  'foreach($w in ' + ','.join('@(%d,%s,%s,%s)' % (w, f(wp[w][0]), f(wp[w][1]), f(wp[w][2])) for w in (33, 34, 35, 36)) + ')')
E(m, ',@(1,-.043,1.885,1.16)', ',@(1,%s,%s,%s)' % tuple(f(v) for v in trn))
E(m, '[Math]::Sign($px)*.5247', '[Math]::Sign($px)*.3331')
E(m, 'foreach($f in 1,0,0,0,0,1,0,0,0,0,1,0,-.506,1.362,2.154)', 'foreach($f in 1,0,0,0,0,1,0,0,0,0,1,0,%s,%s,%s)' % tuple(f(v) for v in ball))
E(m, "# v0.66 hull DT part 43", "# T-34: the turret parts 29-32 sit on the T-34 turret ring (the Renault ring is further back and higher)\n"
  "foreach($o7 in 16512,22512,28512,34512,40512,46496){foreach($w in 29,30,31,32){$q=$o7+64*$w\n"
  " if([Math]::Abs([BitConverter]::ToSingle($raw,$q+4)-1.5653) -gt 1e-3 -or [Math]::Abs([BitConverter]::ToSingle($raw,$q+8)-.1929) -gt 1e-3){throw \"turret part $w\"}\n"
  " $j=0;foreach($f in %s,%s,%s){[BitConverter]::GetBytes([single]$f).CopyTo($raw,($q+$j));$j+=4}}}\n# v0.66 hull DT part 43" % (f(0), f(ring[1]), f(ring[2])))
E(m, 'foreach($f in -.33,-.02,-2.25,0,.33,1.06,2.82,0)', 'foreach($f in -.25,-.02,-2.25,0,.25,.95,2.81,0)')
sk = open(src / m, encoding='utf-8-sig').read(); sk = sk[sk.index('$skins=@('):]
E(m, rename(sk), "$skins=@(\n @{Key='T3457_Green';Dir='Green';Name='4BO 綠';Desc='蘇聯戰車常見的 4BO 橄欖綠塗裝，沒有額外的迷彩與標記。';En='4BO Green';EnDesc='The plain 4BO olive green of Soviet tanks, without camouflage or markings.'}\n)\n")
# ---------- 20 art
m = '20-art.ps1'
E(m, r'''$(if($sk.Dir -eq 'Sand'){"$dir\converted-v38\Sand.bc7"}elseif($sk.Dir -in "312","509"){"$dir\converted-v32\$($sk.Key).bc7"}else{"$dir\CamoCheck\$($sk.Dir)\diffuse.bc7"})''', r'$(if($sk.Dir -eq "Green"){"$dir\converted\diffuse.bc7"}else{"$dir\skins\$($sk.Dir).bc7"})')
E(m, "-ne 6 -or @($skins|%{$_.Hash}|select -Unique).Count -ne 6", "-ne $skins.Count -or @($skins|%{$_.Hash}|select -Unique).Count -ne $skins.Count")
E(m, 'while($ovl.Count -gt 6){$ovl.RemoveAt(6)}', 'while($ovl.Count -gt $skins.Count){$ovl.RemoveAt($skins.Count)}')
E(m, 'for($i9=0;$i9 -lt 6;$i9++){$ovl[$i9]', 'for($i9=0;$i9 -lt $skins.Count;$i9++){$ovl[$i9]')
E(m, r'"$dir\Wreck\rigid\Scorched.bc7"', r'"$dir\converted\Scorched.bc7"'); E(m, r'"$dir\Wreck\rigid\Neutral_NMA.bc7"', r'"$dir\converted\Wreck_NMA.bc7"')
E(m, r'"$dir\Wreck\rigid\Wreck.json"', r'"$dir\converted\Wreck.json"'); E(m, r'$dir\converted-v66\Wreck$i9.bin', r'$dir\converted\Wreck$i9.bin')
E(m, r'$dir\converted-v66\wreck.hkres', r'$dir\converted\wreck.hkres')
E(m, 'foreach($f in -2.35,-.02,-2.67,0,2.35,1.99,2.86,0)', 'foreach($f in -1.33,-.02,-2.45,0,1.33,1.57,3.03,0)')
# ---------- 30 audio: the tiger recordings for now
m = '30-audio.ps1'
# v0.3403 own T-34 recordings (War Thunder T-34 set, T3457\sound from sndkit\mk_t34snd.py); only the smoke launcher stays on the tiger files
E(m, r'"$dir\sound-v13\meta.json"', r'"$dir\sound\meta.json"'); E(m, r'"$dir\sound-v13\$file.chunk"', r'"$dir\sound\$file.chunk"')
E(m, r'"$dir\sound-v23\wmeta.json"', r'"$dir\sound\wmeta.json"'); E(m, r'"$dir\sound-v47\smeta.json"', r'"$tdir\sound-v47\smeta.json"')
E(m, r'''"$dir\$(if($file -like 'Smoke*'){'sound-v47'}else{'sound-v23'})\${file}_$i.chunk"''', r'''$(if($file -like 'Smoke*'){"$tdir\sound-v47\${file}_$i.chunk"}else{"$dir\sound\${file}_$i.chunk"})'''); E(m, r'"$dir\sound-v23\MgLoop.chunk"', r'"$dir\sound\MgLoop.chunk"')

E(m, "'MgTail' 105 13", "'MgTail' 105 16.5"); E(m, "'ObjectOutputNodeData'{$o.MinDistance=3;$o.Gain=13;", "'ObjectOutputNodeData'{$o.MinDistance=3;$o.Gain=16.5;")
E(m, "'Gun' 112 8", "'Gun' 112 10")
# ---------- 40 motion
m = '40-motion.ps1'
E(m, r'"$dir\sound-v23\Tur$part.chunk"', r'"$dir\sound\Tur$part.chunk"')
E(m, '$rc.OutStart=-43;$rc.OutEnd=43', '$rc.OutStart=-41.5;$rc.OutEnd=41.5')
E(m, '$obj.AimingConstraints.MinPitch=-8', '$obj.AimingConstraints.MinPitch=-5;$obj.AimingConstraints.MaxPitch=25')     # ZiS-4 in the T-34-57 turret: -5 / +25
E(m, r'"$dir\converted-v66\collision.hkres"', r'"$dir\converted\collision.hkres"')
E(m, 'F122C8B258F1BFFD0AB5A4A405792D7666BAA73528A8124B213F2693356AA9C7', H)
E(m, '$obj.Transform.trans.z=3.5;', '$obj.Transform.trans.z=%s;' % f(muzzle))
E(m, '$obj.Transform.trans.x=-.357;$obj.Transform.trans.y=.028;$obj.Transform.trans.z=.45', '$obj.Transform.trans.x=%s;$obj.Transform.trans.y=%s;$obj.Transform.trans.z=%s' % tuple(f(v) for v in coax_w))
E(m, '$obj.Transform.trans.x=.30\n  $obj.Transform.trans.y=.385\n  $obj.Transform.trans.z=1.367', '$obj.Transform.trans.x=%s\n  $obj.Transform.trans.y=%s\n  $obj.Transform.trans.z=%s' % tuple(f(v) for v in cam_rel))
E(m, '$obj.Transform.trans.x=-.043;$obj.Transform.trans.y=.320;$obj.Transform.trans.z=.967', '$obj.Transform.trans.x=%s;$obj.Transform.trans.y=%s;$obj.Transform.trans.z=%s' % tuple(f(v) for v in gun_rel), 2)
E(m, '[single](-2.187/$kz)', '[single](-5.4885)'); E(m, "(-2.187/$kz).ToString(", "(-5.4885).ToString(")
E(m, '[Math]::Sign($obj.Transform.trans.x)*1.2447', '[Math]::Sign($obj.Transform.trans.x)*%s' % f(TX))
E(m, 'if($p.z -gt 0){$p.y=.631;$p.z=2.391}else{$p.y=.491;$p.z=-1.877}', 'if($p.z -gt 0){$p.y=%s;$p.z=%s}else{$p.y=%s;$p.z=%s}' % (f(wp[33][1]), f(wp[33][2]), f(wp[36][1]), f(wp[36][2])))
E(m, '$zc_t.ValueIfFalse.x=.30;$zc_t.ValueIfFalse.y=.32;$zc_t.ValueIfFalse.z=1.367', '$zc_t.ValueIfFalse.x=%s;$zc_t.ValueIfFalse.y=%s;$zc_t.ValueIfFalse.z=%s' % tuple(f(v) for v in shot))
E(m, '$zc_t.ValueIfFalse.z -ne [single]1.367', '$zc_t.ValueIfFalse.z -ne [single]%s' % f(shot[2]))
EX = [.669 * K, .922 * K, (-2.916 + G['off'][2]) * K]       # v0.3402: mouths of the two exhaust pipes on the rear plate (found in the model)
# v0.3404: the effect transform is relative to its parent part (0,.433,-.345 in the 0.86 frame, see the Tiger note); v0.3402/03 left that out
# and the smoke floated ~.5 m above and ~.4 m behind the pipes. The T-34 pipes point back and a little down, so the effect does too.
EX = [EX[0], EX[1] - .433, EX[2] + .345 - .03]
# v0.3404 track scroll: the Tiger factor is -2.187/$kz = -2.187*.86 = -1.881 (about its 1.753 V per metre of track); the T-34 links run 1.533 V per metre.
# v0.3402/03 wrote -5.4885 (3.3x too fast)
SCROLL = -2.187 * .86 * 1.3333 / 1.7534   # v0.5702: 57 track links run 1.333 V per metre (T-34 was 1.5333)
E(m, '-5.4885', '%.4f' % SCROLL, 2)
E(m, '$m9=@(1,0,0,0,-0.141,-0.990,0,0.990,-0.141)', '$m9=@(-1,0,0,0,0.981,-0.196,0,-0.196,-0.981)')
E(m, "$side=if($ek -in 'Parameter','SmokeBang'){.313}else{-.313}", "$side=if($ek -in 'Parameter','SmokeBang'){%s}else{-%s}" % (f(EX[0]), f(EX[0])))
E(m, '$xt.trans.x=$side;$xt.trans.y=0.917;$xt.trans.z=-2.017', '$xt.trans.x=$side;$xt.trans.y=%s;$xt.trans.z=%s' % (f(EX[1]), f(EX[2])))
E(m, '$obj.EnginePowerMultiplier=1.0;', '$obj.EnginePowerMultiplier=1.25;')
E(m, '$zv=0,-.43,-.43,-.0146,0', '$zv=0,-.33,-.33,-.0112,0')
E(m, "$entity.ControllableType=$newName\n", "$entity.ControllableType=$newName\n"
  "# T-34: the turret turns on the T-34 ring; the stock rear collision sphere comes in to the shorter hull\n"
  "$zt_y=0;$zt_p=0;$zt_s=0\nforeach($obj in $vehicle.Objects){try{$kind=$obj.GetType().Name}catch{continue}\n"
  " $zt_t=$obj.Transform.trans\n"
  " if($kind -eq 'AimRotationBoneComponentData' -and $obj.ApplyYaw -and !$obj.ApplyPitch){if([Math]::Abs($zt_t.y-1.5653) -gt 1e-3 -or [Math]::Abs($zt_t.z-.1929) -gt 1e-3){throw 'yaw bone'};$zt_t.x=0;$zt_t.y=%s;$zt_t.z=%s;$zt_y++}\n"
  " if($kind -eq 'PartComponentData' -and $obj.HealthStates[0].Internal.PartIndex -eq 31){if([Math]::Abs($zt_t.y-1.5653) -gt 1e-3 -or [Math]::Abs($zt_t.z-.1929) -gt 1e-3){throw 'turret part'};$zt_t.x=0;$zt_t.y=%s;$zt_t.z=%s;$zt_p++}\n"
  " if($kind -eq 'BFVehicleCollisionSphereComponentData' -and $zt_t.z -lt -3){$zt_t.z=-2.2;$zt_s++}}\n"
  "\"t34 ring: yaw $zt_y turret part $zt_p rear sphere $zt_s\";if($zt_y -ne 1 -or $zt_p -ne 1 -or $zt_s -ne 1){throw 't34 ring'}\n" % (f(ring[1]), f(ring[2]), f(ring[1]), f(ring[2])))
# ---------- 55 hull damage: side shapes from the T-34 collision (0.86 frame)
E('55-hull-damage.ps1', r'"$dir\converted-v60\collision.hkres"', r'"$dir\converted\collision86.hkres"')
# ---------- 60/61 seats on the T-34 ball mount / driver side
tr = 'Tr $zSq 0 %s %s;Tr $zCq 0 %s %s;Tr $R1 0 %s %s;Tr $R2 0 0 0;Tr $Wp 0 0 %s' % (f(eye[1]), f(eye[2]), f(eye[1]), f(eye[2]), f(ball[1]), f(ball[2]), f(hullmg_w))
E('60-seat2-hull-mg.ps1', 'Tr $bone -.506 0 0;Tr $zSq 0 1.55 2.30;Tr $zCq 0 1.55 2.30;Tr $R1 0 1.362 2.154;Tr $R2 0 0 0;Tr $Wp 0 0 .22', 'Tr $bone %s 0 0;' % f(ball[0]) + tr)
E('61-seat3-observer.ps1', 'Tr $bone .45 0 0;Tr $zSq 0 1.55 2.30;Tr $zCq 0 1.55 2.30;Tr $R1 0 1.362 2.154;Tr $R2 0 0 0;Tr $Wp 0 0 .22', 'Tr $bone %s 0 0;' % f(-ball[0]) + tr)
# ---------- 70 own HUD root copy from the stock one; the shared root already carries the tiger: 22 -> 23 names
m = '70-true-size.ps1'
E(m, "if([Math]::Abs($o.ValueIfFalse.z-1.367*$kz) -gt 1e-3)", "if([Math]::Abs($o.ValueIfFalse.z-%s*$kz) -gt 1e-3)" % f(shot[2]))
E(m, "$cmp[0].CompareCount -ne 21 -or $wr[0].Layers.Count -ne 21", "$cmp[0].CompareCount -ne 22 -or $wr[0].Layers.Count -ne 22")
E(m, "$cmp.CompareCount=22", "$cmp.CompareCount=23")
E(m, "Fi 'Out21'", "Fi 'Out22'"); E(m, "Fi 'Compare21'", "Fi 'Compare22'")
E(m, "$nw.Flags=[uint32]($wg.Flags+7919)", "$nw.Flags=[uint32]($wg.Flags+15887)"); E(m, "$nl.Flags=[uint32]($ly.Flags+7919)", "$nl.Flags=[uint32]($ly.Flags+15887)")
# v0.3402 no observer seat: the T-34 seats two (commander-gunner, hull MG); stage 61 is left out of the build
E(m, "Gunner1=@(40,45);Gunner1Seat=@(40,45);Gunner2=@(-40,45);Gunner2Seat=@(-40,45)}", "Gunner1=@(40,45);Gunner1Seat=@(40,45)}   # no F3 seat: its spot is moved off the panel like the other unused ones")
E(m, "$cnt.entry -ne 3", "$cnt.entry -ne 2")
E(m, "& {\n$tp=@(", "# the helper type used to come with stage 61 (left out on the T-34)\nif(!('TypZ' -as [type])){Add-Type 'public static class TypZ{public static object Prop(object o,string n){return o.GetType().GetProperty(n);}}'}\n& {\n$tp=@(")
E('90-boarding.ps1', "if($nc -ne 3 -or $ne -ne 3 -or", "if($nc -ne 2 -or $ne -ne 2 -or")
# ---------- 80 registration: the tiger is already in the lists (base mod)
m = '80-registration.ps1'
E(m, "if($tc.RootObject.Bundles.Count -ne 6){throw 'tank class count'}", "if($tc.RootObject.Bundles.Count -ne 7){throw 'tank class count'}")
E(m, "$tc.RootObject.Bundles.Add($all.RootObject.Bundles[22])", "if(\"$($all.RootObject.Bundles[23].Name)\" -ne $bn){throw 'spawn row'};$tc.RootObject.Bundles.Add($all.RootObject.Bundles[23])")
E(m, "$group=($am.GetEbx($spn).Objects", "$group=($am.GetEbx($spn,$true).Objects")
E(m, "$group.Variations[0].MappedIndex=6", "$group.Variations[0].MappedIndex=7")
E(m, "if($zz_ids.Count -ne 12){throw 'new ids'}", "if($zz_ids.Count -ne $extra.Count){throw 'new ids'}")
E(m, "$zz_tb.Count -ne $zz_was+12", "$zz_tb.Count -ne $zz_was+$zz_ids.Count")
# ---------- 85 interface: shared slot 5 machinery already comes with the tiger; only the T-34 rows, icons and preview
m = '85-interface.ps1'
t85 = open(src / m, encoding='utf-8-sig').read()
E(m, r'$side="$dir\UI-Side\raw"', r'$side="$dir\ui"')
E(m, r'"$dir\converted-v50\T3457-Package.bc3"', r'"$dir\ui\T3457-Package.bc3"')
E(m, r'"$dir\UI-Skins\$($sk.Key).bc3"', r'"$dir\ui\$($sk.Key).bc3"')
E(m, "$fresh=$am.GetEbx($asset.RootObject.Name.ToString())", "$fresh=$am.GetEbx($asset.RootObject.Name.ToString(),$true)")
a = t85.index('# v0.55 optional fifth weapon slot'); b = t85.index('$ac.Update();$am.ModifyEbx($md,$ac)')
blk = rename(t85[a:b]); ap = re.search(r"Add-Item \$ac 'ID_P_VNAME_ITEM_37MM_AIR' .*\n", blk).group(0)
E(m, blk, "# slot 5: the shared machinery (fifth loadout slot, status rows, loading bar) comes with the tiger base mod; the T-34 only adds its AP row\n& {\n$cat5='ID_P_CAT_SLOT5'\n" + ap +
  "$n='UI/Ingame/Customization/Logic/VehicleInventoryLoadoutConfiguration';if($am.GetEbx($n).RootObject.Slots.Count -ne 5){throw 'slot 5 from the base mod'}\n}\n")
E(m, r'"$dir\converted-v29\uiveh.bc3"', r'"$dir\ui\uiveh.bc3"'); E(m, r'"$dir\converted-v29\tiny.bc3"', r'"$dir\ui\tiny.bc3"'); E(m, r'"$dir\converted-v29\shared.rgba"', r'"$dir\ui\shared.rgba"')
SP = json.load(open(Path(gj).parent.parent / 'ui' / 'spots.json'))
u = SP['uiveh']; t = SP['tiny']; s = SP['shared']
E(m, "'LightTank','T3457',.5234375,.2734375,.7734375,.3984375", "'LightTank','T3457',%r,%r,%r,%r" % (u[0] / 512, u[1] / 512, (u[0] + 128) / 512, (u[1] + 64) / 512))
E(m, "'vehicles.Renault','vehicles.T3457',.90625,.78125,.96875,.90625", "'vehicles.Renault','vehicles.T3457',%r,%r,%r,%r" % (t[0] / 256, t[1] / 128, (t[0] + 16) / 256, (t[1] + 16) / 128))
E(m, "$y9=@($am.GetEbx($mp9[0]).RootObject.Output", "$y9=@($am.GetEbx($mp9[0],$true).RootObject.Output")
E(m, "$y9=@($am.GetEbx('UI/Static/SharedIcons').RootObject.Icons", "$y9=@($am.GetEbx('UI/Static/SharedIcons',$true).RootObject.Icons")
E(m, "Set-Uv $y9[0].States[0].TextureInfos[0] .9375 .0078125 .953125 .0234375", "Set-Uv $y9[0].States[0].TextureInfos[0] %r %r %r %r" % (s[0] / 1024, s[1] / 1024, (s[0] + 16) / 1024, (s[1] + 16) / 1024))
E(m, "if(\"$($all.RootObject.Bundles.Count)\" -ne '23')", "if(\"$($all.RootObject.Bundles.Count)\" -ne '24')")
E(m, "@(@($am.GetEbx($vp).Objects", "@(@($am.GetEbx($vp,$true).Objects")
E(m, "$z9.MappedIndex=22", "$z9.MappedIndex=23")
E(m, "foreach($w9 in @([uint32]$zm_u.RootObject.Identifier),@([uint32]$zq_u.RootObject.Identifier))", "foreach($w9 in ,@([uint32]$zm_u.RootObject.Identifier))")
E(m, "SeatList.Seats.Count -ne 3 -or", "SeatList.Seats.Count -ne 2 -or")
E(m, "SeatList.Seats[2].Weapons[0] -ne [uint32]$zq_u.RootObject.Identifier", "SeatList.Seats[1].Weapons[0] -ne [uint32]$zm_u.RootObject.Identifier")
E(m, "if($si -ge 6){$ents.RemoveAt($r9);continue}", "if($si -ge $skins.Count){$ents.RemoveAt($r9);continue}")
E(m, "if($si -ne 6 -or $wr9 -ne 1)", "if($si -ne $skins.Count -or $wr9 -ne 1)")
E(m, "$c.H32=if($id -eq $t.ChunkId){[int]$t.AssetNameHash}else{[int]$m.NameHash}", "$c.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$(if($id -eq $t.ChunkId){$t.AssetNameHash}else{$m.NameHash})),0)")
# ---------- 87 stats: own entity guid, heavy tank leaf already holds the A7V and the tiger
m = '87-stats.ps1'
E(m, "6b1f2c9e-3d47-4a8b-9e15-7c2d4f8a1b63", "9f57c2d4-1b8e-4a63-8c07-5d2e91b0f4c8")
E(m, "$zst_h.ObjectInstanceGuids.Count -ne 1 -or", "$zst_h.ObjectInstanceGuids.Count -ne 2 -or")
out.mkdir(parents=True, exist_ok=True); (out / 'stages').mkdir(exist_ok=True)
for fp in sorted(src.glob('*.ps1')):
    t = rename(fp.read_text(encoding='utf-8-sig'))
    for old, new, n in EDIT.get(fp.name, []):
        c = t.count(old)
        if c != n: raise SystemExit('%s: %d hits (want %d) for %r' % (fp.name, c, n, old[:90]))
        t = t.replace(old, new)
    if fp.name == '95-strings.ps1': continue
    (out / 'stages' / fp.name).write_text('﻿' + t, encoding='utf-8')
left = {fn: [o[:60] for o, _, _ in v] for fn, v in EDIT.items() if not (src / fn).exists()}
assert not left, left
print('ring', [round(v, 4) for v in ring], 'gun rel', [round(v, 4) for v in gun_rel], 'muzzle', round(muzzle, 4), 'coax', [round(v, 4) for v in coax_w], 'hull mg', round(hullmg_w, 3))
print('cam', [round(v, 4) for v in cam_rel], 'eye', [round(v, 4) for v in eye], 'ball', [round(v, 4) for v in ball], 'TX', round(TX, 4))
print('road', ' '.join(road)); print('wheels', {k: [round(x, 4) for x in v] for k, v in wp.items()}); print('collision', H[:16])
