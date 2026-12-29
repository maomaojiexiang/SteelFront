# move the parts, seats and cameras to the Ju 87's places; the numbers come from the converter (ext.json / cock.json)
$pv=(Get-Content "$dir\converted\ext.json" -Raw|ConvertFrom-Json).pivots;$jr=(Get-Content "$dir\converted\ext.json" -Raw|ConvertFrom-Json).rot;$pc=(Get-Content "$dir\converted\cock.json" -Raw|ConvertFrom-Json).pivots
$juAll=@($vehicle.Objects)
function Move-C($i,$type,$was,$now,[switch]$flat,$rot){
 $o=$juAll[$i];if($o.PSObject.TypeNames[0] -notlike "*.$type"){throw "#$i is $($o.PSObject.TypeNames[0]), expected $type"}
 $t=$o.Transform;$v=$t.trans;$k=0;foreach($ax in 'x','y','z'){if([Math]::Abs($v.$ax-$was[$k]) -gt .003){throw "#$i $ax $($v.$ax) expected $($was[$k])"};$v.$ax=[single]$now[$k];$k++};$t.trans=$v
 if($flat){foreach($r in @('right',1,0,0),@('up',0,1,0),@('forward',0,0,1)){$n=$r[0];$v=$t.$n;$v.x=[single]$r[1];$v.y=[single]$r[2];$v.z=[single]$r[3];$t.$n=$v}}
 if($rot){$q=0;foreach($n in 'right','up','forward'){$v=$t.$n;$v.x=[single]$rot[$q][0];$v.y=[single]$rot[$q][1];$v.z=[single]$rot[$q][2];$t.$n=$v;$q++}}
 $o.Transform=$t;$k=0;foreach($ax in 'x','y','z'){if([Math]::Abs($juAll[$i].Transform.trans.$ax-$now[$k]) -gt 1e-4){throw "#$i write $ax $($juAll[$i].Transform.trans.$ax) wanted $($now[$k])"};$k++};$script:mv++}
$mv=0;$P='PartComponentData'
Move-C 322 'RotorComponentData' @(0,0,-.02) @($pv.'41'[0],$pv.'41'[1],($pv.'41'[2]-2))
Move-C 246 'FlapComponentData' @(-.047,-.072,-1.003) @(($pv.'8'[0]-4.361),($pv.'8'[1]-.958),($pv.'8'[2]-.689)) -rot $jr.'8'
Move-C 243 'FlapComponentData' @(-.572,-.127,-.873) @(($pv.'14'[0]+4.361),($pv.'14'[1]-.958),($pv.'14'[2]-.689)) -rot $jr.'14'
Move-C 119 $P @(.61,.055,-.168) @(0,0,0)
Move-C 244 'FlapComponentData' @(.197,0,-.186) @(($pv.'45'[1]-.492),0,($pv.'45'[2]+4.1))
Move-C 144 $P @(0,-.376,.001) @(0,0,0)
Move-C 245 'FlapComponentData' @(0,-.037,-.326) @(0,$pv.'25'[1],($pv.'25'[2]+4.4))
Move-C 100 $P @(0,0,.002) @(0,0,0)
Move-C 98 $P @(.948,-1.259,.544) $pv.'52'
Move-C 126 $P @(-.952,-1.259,.544) $pv.'53'
Move-C 385 'WheelComponentData' @(.951,-1.259,.544) $pv.'52'
Move-C 383 'WheelComponentData' @(-.951,-1.259,.544) $pv.'53'
Move-C 384 'WheelComponentData' @(0,-.361,-4.499) @(0,-.51,-7.18)
Move-C 132 $P @(0,-1.168,0) $pv.'48'
Move-C 99 $P @(.382,-.413,-.076) $pv.'55'
Move-C 149 $P @(-.382,-.413,-.076) $pv.'58'
Move-C 101 $P @(4.019,.124,.195) @(0,1,2|%{$pv.'65'[$_]-$pv.'55'[$_]})
Move-C 129 $P @(-4.019,.124,.195) @(0,1,2|%{$pv.'67'[$_]-$pv.'58'[$_]})
Move-C 118 $P @(0,-.409,.21) $pc.'20'
Move-C 56 'BoneComponentData' @(-.088,.517,.087) $pc.'17'
# v0.1036: the seat's origin sits exactly on the ring/gun pivot: the aiming logic turns the shot position around this origin
Move-C 54 'BoneComponentData' @(0,.713,-.893) @(0,$pv.'35'[1],$pv.'35'[2])   # gunner sits in front of the gun mount, head under the canopy
Move-C 16 'AimRotationBoneComponentData' @(0,1.16,0) @(0,0,0)   # the entry now sits at the eye point (standard 3.7)
Move-C 65 'CameraComponentData' @(0,3.175,-5.432) @(0,4.2,-12)
foreach($i in 66,67){Move-C $i 'CameraComponentData' @(0,.776,-.201) @(0,.705,-.201)}   # aim point in the middle of the front window
Move-C 373 'WeaponComponentData' @(0,.217,.347) @(0,0,0)   # v0.1027: on the receivers, 0.75 m behind the muzzles: effect offsets do not pitch with the gun (measured on a screenshot at 40 degrees), so the shells need offset 0; its holder moves to the pitch part below
Move-C 63 'CameraComponentData' @(-.043,1.589,-.008) @(0,.17,-.36)   # v0.3002: nearer, clear of the canopy frames in the whole arc; eye at the height of the ring sights, just behind the breeches   # behind the ring sights, on the pitch bone
# v0.1036: THE place where shots, flashes and shells start: a constant in the vehicle blueprint (Vector3EntityData -> GunnerSynced -> WeaponTransformProvider.Offset), relative to the seat.
# Stock (0,1.43,.383) = the Parabellum above the stock seat. The seat was raised 1.16 m in v0.1005 and this was left as it was: everything started 1.57 m above the twin MG. The weapon component's own position and Shot.InitialPosition do nothing
$v3=$juAll[363];if($v3.GetType().Name -ne 'Vector3EntityData'){throw 'gun position constant'};$q=$v3.DefaultVec3;if([Math]::Abs($q.y-1.430621) -gt 1e-4 -or [Math]::Abs($q.z-.3827976) -gt 1e-4){throw 'gun position stock value'}
$vo=@($vehicle.RootObject.PropertyConnections|?{[object]::ReferenceEquals($_.Source.Internal,$v3)});if($vo.Count -ne 1 -or !([object]::ReferenceEquals($vo[0].Target.Internal,$juAll[286]))){throw "gun position feeds $($vo.Count)"}
$q.x=[single]0;$q.y=[single]0;$q.z=[single]0;$v3.DefaultVec3=$q;if($v3.DefaultVec3.y -or $v3.DefaultVec3.z){throw 'gun position write'};'shots start on the twin MG (aiming logic constant)'
# rear seat: fixed camera at the eye point instead of the boarding animation's head; the body hangs below it
Add-Type -TypeDefinition 'using System;using System.Reflection;public static class JuP{public static object Get(object o,string n){return o.GetType().GetProperty(n,BindingFlags.Public|BindingFlags.Instance).GetValue(o,null);}public static void Set(object o,string n,object v){o.GetType().GetProperty(n,BindingFlags.Public|BindingFlags.Instance).SetValue(o,v,null);}public static void Vec(object o,string n,float x,float y,float z){var v=Get(o,n);Set(v,"x",x);Set(v,"y",y);Set(v,"z",z);Set(o,n,v);}public static string Str(object o,string n){var v=Get(o,n);return Convert.ToSingle(Get(v,"x")).ToString("0.###")+","+Convert.ToSingle(Get(v,"y")).ToString("0.###")+","+Convert.ToSingle(Get(v,"z")).ToString("0.###");}public static object At(System.Collections.IList l,int i){return l[i];}public static string Name(object o){return o.GetType().Name;}}'
$en=[System.Linq.Enumerable]::ElementAt([object[]]$juAll,171);if([JuP]::Name($en) -ne 'DiceShooterVehicleEntryComponentData'){throw 'rear entry'}
$tf=[JuP]::Get($en,'Transform');if([JuP]::Str($tf,'trans') -ne '0,-1.16,0'){throw "rear entry at $([JuP]::Str($tf,'trans'))"};[JuP]::Vec($tf,'trans',0,0,0);[JuP]::Set($en,'Transform',$tf)   # the gun and the F2 camera hang below this seat: it stays at 0, the body is lowered by SoldierOffset
$soY=[Math]::Round(.70-1.45-$pv.'35'[1],3);$soZ=[Math]::Round(1.4+$pv.'35'[2],3);[JuP]::Vec($en,'SoldierOffset',0,$soY,$soZ);[JuP]::Set($en,'Show1pSoldierInEntry',$true)   # v0.1011: hiding the 1p body made the seat switch animation throw the soldier out in the air
if([JuP]::Str([JuP]::Get($en,'Transform'),'trans') -ne '0,0,0' -or [JuP]::Str($en,'SoldierOffset') -ne "0,$($soY.ToString('0.###')),$($soZ.ToString('0.###'))" -or ![JuP]::Get($en,'Show1pSoldierInEntry')){throw 'rear entry write'}
$cm63=$juAll[63];$juSc=$cm63.SoldierAnimatedCamera;$juSc.EnableFeature=$false;$cm63.SoldierAnimatedCamera=$juSc;if($juAll[63].SoldierAnimatedCamera.EnableFeature){throw 'animated camera'}
# the seat's animation switches the stock gun back on, so it is shrunk to nothing inside the fuselage
Move-C 90 'CharacterAnimatableMeshProxyComponentData' @(0,1.377,.347) @(0,(.70-.8-$pv.'35'[1]),(.1+1.4+$pv.'35'[2])) -rot @(@(.001,0,0),@(0,.001,0),@(0,0,.001))
# v0.1018: with the 1p soldier back on (v0.1011) the gunner animation poses this stock Parabellum MG14 by its bones and it showed up in F2 view.
# It must stay enabled: both aim bones (#16 yaw, #17 pitch) follow its skeleton's GameplayBones_AimBone (v0.1017 switched it off -> the gun could not turn).
# So only its 43 mesh part transforms are shrunk to nothing; the skeleton keeps animating.
$o90=$juAll[90];if("$($am.GetEbxEntry($o90.Mesh.External.FileGuid).Name)" -notmatch 'parabellummg14'){throw 'stock gun proxy mesh'}
$mt=$o90.MeshTransforms;if($mt.Count -ne 43){throw "gun proxy parts $($mt.Count)"}
for($i=0;$i -lt $mt.Count;$i++){$t=$mt[$i];foreach($r in @('right',.0001,0,0),@('up',0,.0001,0),@('forward',0,0,.0001)){$v=[Activator]::CreateInstance($t.right.GetType());$v.x=[single]$r[1];$v.y=[single]$r[2];$v.z=[single]$r[3];$t.($r[0])=$v};$mt[$i]=$t}
$o90.MeshTransforms=$mt
if(!$juAll[90].Enabled -or [Math]::Abs($juAll[90].MeshTransforms[42].up.y-.0001) -gt 1e-6 -or [Math]::Abs($juAll[90].MeshTransforms[0].right.x-.0001) -gt 1e-6){throw 'gun proxy parts shrink'}
'stock Parabellum proxy: still animating, 43 mesh parts shrunk to nothing'
# #63 is a "follow the soldier's head" camera; without the head it falls to the map origin. Give it a fixed camera that rides the pitch bone.
Add-Type -TypeDefinition 'using System;using System.Collections;using System.Reflection;public static class JuT{static object G(object o,string n){return o.GetType().GetProperty(n).GetValue(o,null);}
public static object Dup(object s){var d=Activator.CreateInstance(s.GetType());foreach(var p in s.GetType().GetProperties())if(p.CanWrite&&p.GetIndexParameters().Length==0&&!p.Name.StartsWith("__"))p.SetValue(d,p.GetValue(s,null),null);return d;}
public static int Ix(object parent,object kid){var l=(IList)G(parent,"Components");for(int i=0;i<l.Count;i++)if(object.ReferenceEquals(G(l[i],"Internal"),kid))return i;return -1;}
public static void Move(object a,object b,object kid){int i=Ix(a,kid);if(i<0)throw new Exception("not a child");var l=(IList)G(a,"Components");object p=l[i];l.RemoveAt(i);((IList)G(b,"Components")).Add(p);if((!object.ReferenceEquals(a,b)&&Ix(a,kid)!=-1)||Ix(b,kid)!=((IList)G(b,"Components")).Count-1)throw new Exception("move");}
public static void Empty(object o,string n){var p=o.GetType().GetProperty(n);p.SetValue(o,Activator.CreateInstance(p.PropertyType),null);}
public static uint Part(object o){var l=(IList)G(o,"HealthStates");return Convert.ToUInt32(G(G(l[0],"Internal"),"PartIndex"));}}'
if([JuT]::Part($juAll[131]) -ne 33 -or [JuT]::Part($juAll[103]) -ne 35){throw "gun parts $([JuT]::Part($juAll[131])) $([JuT]::Part($juAll[103]))"}
# order of the parts stays 103, 92, 131: the pitch bone goes to the end of the yaw bone and takes the last part and the camera
[JuT]::Move($juAll[16],$juAll[16],$juAll[17])
[JuT]::Move($juAll[103],$juAll[17],$juAll[131]);[JuT]::Move($juAll[171],$juAll[17],$juAll[63])
# v0.1012: the gun's unlock holder (#44 -> weapon #373) rides the pitch part, so the bullets leave the muzzles when the gun is raised
if([JuP]::Name($juAll[44]) -ne 'BFUnlockComponentData'){throw 'gun unlock holder'};[JuT]::Move($juAll[103],$juAll[131],$juAll[44])
Move-C 131 'PartComponentData' @(0,.06,.389) @(0,0,0) -flat
$juCam=[JuT]::Dup($juAll[353]);if([JuP]::Name($juCam) -ne 'StaticCameraData'){throw 'static camera'}
foreach($n in 'LeftCurve','RightCurve','UpCurve','DownCurve','LoosePartPhysics'){[JuT]::Empty($juCam,$n)}
foreach($n in 'LeftYawAngle','RightYawAngle','UpPitchAngle','DownPitchAngle','YawSensitivityNonZoomed','YawSensitivityZoomed','PitchSensitivityNonZoomed','PitchSensitivityZoomed'){[JuP]::Set($juCam,$n,[single]0)}
$juCam.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$vehicle.AddObject($juCam,$false)
# v0.3002: the fixed camera is a copy of the pilot's one, whose hud says "no crosshair": take the stock rear camera's hud (crosshair on)
$hs=$cm63.Camera.Internal.Hud;function JuXh($h){foreach($q in $h){if([JuP]::Name($q.Internal) -eq 'BfCrosshairHudData'){$am.GetEbxEntry($q.Internal.CrosshairType.External.FileGuid).Name}}}
if((JuXh $hs) -notmatch '/CrosshairDefault$' -or (JuXh $juCam.Hud) -notmatch 'NoCrosshair$'){throw 'rear crosshair stock values'}
$hn=[Activator]::CreateInstance($hs.GetType());foreach($q in $hs){$hn.Add($q)};$juCam.Hud=$hn
if((JuXh $juCam.Hud) -notmatch '/CrosshairDefault$'){throw 'rear crosshair write'};'rear seat: stock crosshair back'
$cm63.Camera=[FrostySdk.Ebx.PointerRef]::new([object]$juCam)
if([JuP]::Name($juAll[63].Camera.Internal) -ne 'StaticCameraData' -or [JuP]::Get($juAll[63].Camera.Internal,'LeftYawAngle') -ne 0){throw 'rear camera write'}
$juAc=[JuP]::Get($juAll[18],'AimingConstraints');foreach($q in @('MinYaw',-180,-35),@('MaxYaw',180,35),@('MinPitch',-70,-9),@('MaxPitch',80,45)){if([JuP]::Get($juAc,$q[0]) -ne $q[1]){throw "aim limit $($q[0])"};[JuP]::Set($juAc,$q[0],[single]$q[2])};[JuP]::Set($juAll[18],'AimingConstraints',$juAc)
if([JuP]::Get([JuP]::Get($juAll[18],'AimingConstraints'),'MaxYaw') -ne 35){throw 'aim limit write'}   # v0.3002: VUB-3 mount: up 45, sides 35, (down 12 ->) 9 where the barrel meets the rear deck
if(Test-Path "$StdRoot\Il2M\DIAG"){$juAc=[JuP]::Get($juAll[18],'AimingConstraints');[JuP]::Set($juAc,'MinYaw',[single]-5);[JuP]::Set($juAc,'MaxYaw',[single]5);[JuP]::Set($juAll[18],'AimingConstraints',$juAc);if([JuP]::Get([JuP]::Get($juAll[18],'AimingConstraints'),'MaxYaw') -ne 5){throw 'diag yaw'};'DIAGNOSTIC: rear gun yaw limited to +-5'}
"rear seat: fixed camera, own gun"
# exhaust flames at the stacks on both sides, damage smoke on the engine, trails at the wing tips
$X='EffectComponentData'
Move-C 175 $X @(-.594,.423,1.025) @(-.55,-.06,2.3)
Move-C 176 $X @(-.594,.423,1.025) @(-.55,-.06,2.3)
Move-C 178 $X @(2.787,.812,-.519) @(.55,-.06,2.3) -rot @(@(-1,0,0),@(0,1,0),@(0,0,-1))
$juAll[178].Effect=$juAll[176].Effect
$pcs=$vehicle.RootObject.PropertyConnections;$juSrc=@($pcs|?{[object]::ReferenceEquals($_.Target.Internal,$juAll[176])});if($juSrc.Count -ne 1){throw "exhaust link $($juSrc.Count)"}
$nw=[Activator]::CreateInstance($juSrc[0].GetType());foreach($q in $juSrc[0].GetType().GetProperties()){if($q.CanWrite -and $q.GetIndexParameters().Count -eq 0){$q.SetValue($nw,$q.GetValue($juSrc[0],$null),$null)}}
$tr=[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef],[object[]]@([object]$juAll[178]));$nw.Target=$tr;$was=$pcs.Count;$pcs.Add($nw)
if($pcs.Count -ne $was+1 -or !([object]::ReferenceEquals($pcs[$was].Target.Internal,$juAll[178])) -or !([object]::ReferenceEquals($juSrc[0].Target.Internal,$juAll[176]))){throw 'exhaust link write'}
Move-C 117 $P @(0,.736,1.676) @(0,.3,2.5)
Move-C 180 $X @(-2.787,.812,-.519) @(-2.787,-.2,-.2)
Move-C 173 $X @(-2.791,-.495,-.765) @(-2.791,-.45,-.4)
Move-C 177 $X @(2.789,-.495,-.765) @(2.789,-.45,-.4)
Move-C 174 $X @(5.367,.845,-.546) @(7.25,-.17,.2)
Move-C 183 $X @(5.283,-.338,-.686) @(7.25,-.17,.2)
Move-C 182 $X @(-5.367,.845,-.546) @(-7.25,-.17,.2)
Move-C 181 $X @(-5.283,-.338,-.686) @(-7.25,-.17,.2)
"exhausts, smoke and trails moved"
Move-C 381 'WeaponComponentData' @(.233,.41,.558) @(0,-.449,1.929)   # 23 mm in the wings, muzzles at x +-2.81
"moved $mv components"
# eight ROFS-132 on their racks: the stock rocket weapon's eight launch points (already left, right, left, right...) go to our rockets, inner pair first. Each keeps its mesh, which disappears when that rocket is fired
$rk=$juAll[379];if("$([JuP]::Get($rk,'DamageGiverName'))" -ne 'Rockets' -or $rk.Components.Count -ne 8){throw 'rocket rack'}
$ra=(Get-Content "$dir\converted\rofs.json" -Raw|ConvertFrom-Json).at;if($ra.Count -ne 8){throw 'rocket places'};$juRkMesh=@()
$sd=@(4,3,5,2,6,1,7,0);for($i=0;$i -lt 8;$i++){$b=$rk.Components[$i].Internal;if([JuP]::Name($b) -ne 'ChildBarrelComponentData' -or $b.Components.Count -ne 1){throw 'rocket barrel'};$at=$ra[$sd[$i]];if([Math]::Sign($b.Transform.trans.x) -ne [Math]::Sign($at[0])){throw 'rocket side'}
 foreach($q in @($b,$at),@($b.Components[0].Internal,@(0,0,0))){$t=$q[0].Transform;foreach($r in @('right',1,0,0),@('up',0,1,0),@('forward',0,0,1),@('trans',$q[1][0],$q[1][1],$q[1][2])){$v=$t.($r[0]);$v.x=[single]$r[1];$v.y=[single]$r[2];$v.z=[single]$r[3];$t.($r[0])=$v};$q[0].Transform=$t}
 if([JuP]::Name($b.Components[0].Internal) -ne 'MeshComponentData' -or [Math]::Abs($rk.Components[$i].Internal.Transform.trans.x-$at[0]) -gt 1e-4){throw 'rocket place write'};$juRkMesh+=,$b.Components[0].Internal}
# ready in the pilot's only stance (stock: only after switching to weapon 2)
$sf=$juAll[345];if([JuP]::Name($sf) -ne 'StanceFilterComponentData' -or $sf.ValidStances.Count -ne 1 -or $sf.ValidStances[0] -ne 1 -or ![object]::ReferenceEquals($sf.Components[0].Internal,$rk)){throw 'rocket stance filter'}
$sf.ValidStances[0]=0;if($juAll[345].ValidStances[0] -ne 0){throw 'rocket stance write'};'eight rockets on the racks, ready in stance 0'
# v0.1029/1030 tried Iron Duke style aim bones (FollowBone RootBone, gun proxy off): the seat could not turn at all and the shells still came out overhead. Undone in v0.1031
foreach($k in 16,17){if("$([JuP]::Get($juAll[$k],'FollowBone'))" -ne 'GameplayBones_AimBone'){throw "aim bone $k"}};if(!$juAll[90].Enabled){throw 'gun proxy must stay on'};'rear gun: aim bones follow the gunner animation, proxy on'
# v0.1030/31 set parts 65 67 8 14 to not fragile; the wings were still lost after a bump. Undone in v0.1032: same as stock and v0.1025
# v0.1034: ailerons (8, 14) no longer snap off in a bump: the stock damage logic only switches them intact/damaged and never brings a snapped one back. Outer wings untouched
$fr=0;foreach($o in $juAll){if([JuP]::Name($o) -ne 'PartComponentData' -or $o.HealthStates.Count -eq 0){continue};if([uint32]$o.HealthStates[0].Internal.PartIndex -in 8,14,65,67){if(!$o.IsFragile){throw 'wing part was not fragile'};$o.IsFragile=$false;if($o.IsFragile){throw 'wing part write'};$fr++}};if($fr -ne 4){throw "wing parts $fr"};'ailerons and outer wings do not snap off (4 parts)'
# v0.1035: a damaged wing no longer sags on its loose hinge (stock -14..+9 degrees): the aileron hangs on another component and stayed behind in the air
$hg=0;foreach($o in $juAll){if([JuP]::Name($o) -ne 'PartComponentData' -or $o.HealthStates.Count -eq 0){continue};if([uint32]$o.HealthStates[0].Internal.PartIndex -in 55,58,65,67){foreach($h in $o.HealthStates){foreach($lp in $h.Internal.LoosePartPhysics){$fh=$lp.Internal.FakePhysics.Internal;if([JuP]::Name($fh) -ne 'FakeHingeData' -or $fh.MinAngle -gt -5){throw 'wing hinge'};$fh.MinAngle=[single]-0.3;$fh.MaxAngle=[single]0.3;if([Math]::Abs($fh.MinAngle+.3) -gt 1e-5 -or [Math]::Abs($fh.MaxAngle-.3) -gt 1e-5){throw 'wing hinge write'};$hg++}}}};if($hg -ne 4){throw "wing hinges $hg"};'damaged wings stay in line'
# v0.1032: the two bomb meshes stay on the rack, six event connections target them (v0.1026-31 left those targets null)
# v0.1026: the twin MG fires from two barrels of its own (from the unused 10 kg bomb rack), one per muzzle: shots, flashes and shells start there, left and right in turn
$w373=$juAll[373];$bk=@();for($i=0;$i -lt $juAll.Count;$i++){if([JuP]::Name($juAll[$i]) -eq 'WeaponComponentData' -and "$([JuP]::Get($juAll[$i],'DamageGiverName'))" -eq '10Kg Bomb'){$bk+=$i}}
if($bk.Count -ne 1 -or $juAll[$bk[0]].Components.Count -ne 8 -or $w373.Components.Count -ne 0){throw "bomb rack $($bk.Count) $($juAll[$bk[0]].Components.Count) gun $($w373.Components.Count)"}
$bk=$juAll[$bk[0]];foreach($x in ,0.0){$pr=$bk.Components[0];$b=$pr.Internal;if([JuP]::Name($b) -ne 'ChildBarrelComponentData'){throw 'rear barrel'};$bk.Components.RemoveAt(0);$km=@($b.Components);if($km.Count -ne 1 -or [JuP]::Name($km[0].Internal) -ne 'MeshComponentData'){throw 'rack mesh'};$kt=$km[0].Internal.Transform;$kv=$kt.trans;$kv.x=$b.Transform.trans.x;$kv.y=$b.Transform.trans.y;$kv.z=$b.Transform.trans.z;$kt.trans=$kv;$km[0].Internal.Transform=$kt;$bk.Components.Add($km[0]);$b.Components.Clear();$t=$b.Transform
 foreach($r in @('right',1,0,0),@('up',0,1,0),@('forward',0,0,1),@('trans',$x,0,0)){$v=$t.($r[0]);$v.x=[single]$r[1];$v.y=[single]$r[2];$v.z=[single]$r[3];$t.($r[0])=$v};$b.Transform=$t;$w373.Components.Add($pr)
 if([Math]::Abs($b.Transform.trans.x-$x) -gt 1e-5 -or $b.Transform.forward.z -ne 1){throw 'rear barrel write'}}
if($w373.Components.Count -ne 1 -or $bk.Components.Count -ne 8){throw 'rear barrels'}
# D-5: two more barrels of that rack for the wing guns, fired in turn
$w381=$juAll[381];if($w381.Components.Count){throw 'wing gun barrels'}
foreach($x in -2.812,2.812){$pr=$bk.Components[0];$b=$pr.Internal;if([JuP]::Name($b) -ne 'ChildBarrelComponentData'){throw 'wing barrel'};$bk.Components.RemoveAt(0);$km=@($b.Components);if($km.Count -ne 1){throw 'rack mesh 2'};$kt=$km[0].Internal.Transform;$kv=$kt.trans;$kv.x=$b.Transform.trans.x;$kv.y=$b.Transform.trans.y;$kv.z=$b.Transform.trans.z;$kt.trans=$kv;$km[0].Internal.Transform=$kt;$bk.Components.Add($km[0]);$b.Components.Clear();$t=$b.Transform
 foreach($r in @('right',1,0,0),@('up',0,1,0),@('forward',0,0,1),@('trans',$x,0,0)){$v=$t.($r[0]);$v.x=[single]$r[1];$v.y=[single]$r[2];$v.z=[single]$r[3];$t.($r[0])=$v};$b.Transform=$t;$w381.Components.Add($pr)
 if([Math]::Abs($b.Transform.trans.x-$x) -gt 1e-5){throw 'wing barrel write'}}
if($w381.Components.Count -ne 2 -or $bk.Components.Count -ne 8){throw 'wing barrels'};'wing guns: two barrels at x -2.812 / +2.812'
'rear gun: one barrel'
$rt=$juAll[322];$hm=$rt.HighRpmModel;$wasR=$hm.RotationRpm;$hm.RotationRpm=[single]250;$rt.HighRpmModel=$hm;"propeller $wasR -> $($juAll[322].HighRpmModel.RotationRpm)";if($juAll[322].HighRpmModel.RotationRpm -ne 250){throw 'propeller'}
# every reference to the stock models goes to ours, also inside the first person blueprint
Add-Type -ReferencedAssemblies @([FrostySdk.Ebx.PointerRef].Assembly.Location,'System.Core') -TypeDefinition @"
using System;using System.Collections;using System.Reflection;using FrostySdk.Ebx;using FrostySdk.IO;
public static class JuSwap{public static int N;static Guid O,F,OR,NR;
 static object Fix(object v,int d){if(v==null||d>9)return v;if(v is PointerRef){var p=(PointerRef)v;if(p.Type==PointerRefType.External&&p.External.FileGuid==O){N++;return new PointerRef(new EbxImportReference{FileGuid=F,ClassGuid=p.External.ClassGuid==OR?NR:p.External.ClassGuid});}return v;}
  var l=v as IList;if(l!=null){for(int i=0;i<l.Count;i++){var a=l[i];if(a==null||a is string||a.GetType().IsPrimitive)break;var b=Fix(a,d+1);if(!ReferenceEquals(a,b))l[i]=b;}return v;}
  var t=v.GetType();if(t.IsPrimitive||t.IsEnum||t.Namespace==null||!t.Namespace.StartsWith("FrostySdk.Ebx"))return v;Walk(v,d+1);return v;}
 static void Walk(object o,int d){foreach(var p in o.GetType().GetProperties(BindingFlags.Public|BindingFlags.Instance)){if(!p.CanRead||!p.CanWrite||p.GetIndexParameters().Length>0)continue;object v;try{v=p.GetValue(o,null);}catch{continue;}if(v==null||v is string||v.GetType().IsPrimitive)continue;int n=N;var w=Fix(v,d);if(N!=n&&!(v is IList))p.SetValue(o,w,null);}}
 public static int Run(IEnumerable all,Guid o,Guid f,Guid or,Guid nr){N=0;O=o;F=f;OR=or;NR=nr;foreach(var x in all)Walk(x,0);return N;}}
"@
function Swap-Ref($asset,$oldName,$new){$e=$am.GetEbxEntry($oldName);$n=[JuSwap]::Run($asset.Objects,$e.Guid,$new.FileGuid,$am.GetEbx($oldName).RootInstanceGuid,$new.RootInstanceGuid);"references to $($oldName.Split('/')[-1]): $n";if($n -lt 1){throw 'no reference'}}
$hb='Gameplay/Vehicles/GER_Halberstadt_CLII/GER_Halberstadt_CLII'
$cb=Copy-Ebx ($hb+'_cockpit') 'Gameplay/Vehicles/Custom_Il2M/Il2_cockpit'
Swap-Ref $cb ($hb.ToLowerInvariant()+'_cockpit_mesh') $newMesh[$am.GetEbxEntry($hb.ToLowerInvariant()+'_cockpit_mesh').Guid]
$cb.Update();Add-NewAsset $cb @($bid)
Swap-Ref $vehicle ($hb.ToLowerInvariant()+'_mesh') $newMesh[$am.GetEbxEntry($hb.ToLowerInvariant()+'_mesh').Guid]
Swap-Ref $vehicle ($hb+'_cockpit') $cb
Swap-Ref $vehicle 'gameplay/weapons/vehicleweapons/parabellummg14/parabellummg14_Mesh' $newMesh[$am.GetEbxEntry('gameplay/weapons/vehicleweapons/parabellummg14/parabellummg14_Mesh').Guid]
if($juAll[90].Mesh.External.FileGuid -ne $newMesh[$am.GetEbxEntry('gameplay/weapons/vehicleweapons/parabellummg14/parabellummg14_Mesh').Guid].FileGuid){throw 'gun proxy mesh'}
Swap-Ref $vehicle $phO $phA
$vehicle.Update();$am.ModifyEbx($newName,$vehicle)
# diagnostics (print only): world position and facing of the rear gun pieces, vehicle space, so the model and the blueprint can be compared
Add-Type -TypeDefinition 'using System;using System.Collections;using System.Collections.Generic;public static class JuW{
 static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 static double[] V(object v){return new double[]{Convert.ToDouble(G(v,"x")),Convert.ToDouble(G(v,"y")),Convert.ToDouble(G(v,"z"))};}
 public static string Where(IList all,int idx){var par=new Dictionary<object,object>(new RefEq());foreach(var o in all){var l=G(o,"Components") as IList;if(l==null)continue;foreach(var c in l){var k=G(c,"Internal");if(k!=null&&!par.ContainsKey(k))par[k]=o;}}
  var chain=new List<object>();object x=all[idx];while(x!=null){chain.Add(x);object p;x=par.TryGetValue(x,out p)?p:null;}
  double[] R={1,0,0,0,1,0,0,0,1};double[] T={0,0,0};string path="";
  for(int i=chain.Count-1;i>=0;i--){var o=chain[i];path+="/"+o.GetType().Name.Replace("ComponentData","");var t=G(o,"Transform");if(t==null)continue;
   var r=V(G(t,"right"));var u=V(G(t,"up"));var f=V(G(t,"forward"));var tr=V(G(t,"trans"));
   double[] L={r[0],r[1],r[2],u[0],u[1],u[2],f[0],f[1],f[2]};   // rows = local axes in parent space
   var nT=new double[3];for(int k=0;k<3;k++)nT[k]=T[k]+tr[0]*R[k]+tr[1]*R[3+k]+tr[2]*R[6+k];
   var nR=new double[9];for(int a=0;a<3;a++)for(int k=0;k<3;k++)nR[a*3+k]=L[a*3]*R[k]+L[a*3+1]*R[3+k]+L[a*3+2]*R[6+k];R=nR;T=nT;}
  return string.Format("pos ({0:0.000},{1:0.000},{2:0.000}) forward ({3:0.00},{4:0.00},{5:0.00})  {6}",T[0],T[1],T[2],R[6],R[7],R[8],path);}
 class RefEq:IEqualityComparer<object>{public new bool Equals(object a,object b){return ReferenceEquals(a,b);}public int GetHashCode(object o){return System.Runtime.CompilerServices.RuntimeHelpers.GetHashCode(o);}}}'
foreach($k in 54,171,16,17,103,131,44,373,63){"where #$k $([JuW]::Where([Collections.IList]@($juAll),$k))"}
# v0.3002: the stock pilot gun model (Spandau) came through the cowling: shrink it to nothing inside the nose (the component stays)
$juSpan=0;foreach($o in $juAll){if([JuP]::Name($o) -ne 'MeshComponentData'){continue};$e=$am.GetEbxEntry($o.Mesh.External.FileGuid);if(!$e -or $e.Name -notmatch 'spandauairplane_proxy_Mesh$'){continue};$t=$o.Transform;foreach($ax in 'right','up','forward'){$w=$t.$ax;foreach($c in 'x','y','z'){$w.$c=[single]($w.$c*.0001)};$t.$ax=$w};$w=$t.trans;$w.x=[single]0;$w.y=[single]-.1;$w.z=[single]1;$t.trans=$w;$o.Transform=$t;if([Math]::Abs($o.Transform.up.y) -gt .001 -or $o.Transform.trans.z -ne 1){throw 'stock gun model write'};$juSpan++}
if($juSpan -ne 1){throw "stock gun models $juSpan"};'stock Spandau model hidden'
# customize screen: the stock values (13.6 deg nose up, 1.5 m) are for the Halberstadt's short legs and buried our wheels; now main and tail wheels stand on the ground
$ce=$vehicle.RootObject.Object.Internal;$ch=$ce.HudData;$ct=$ch.CustomizationTransform;if([Math]::Abs($ct.trans.y-1.5) -gt .01 -or [Math]::Abs([Math]::Abs($ct.up.z)-.235) -gt .01){throw 'customize transform'}
$cs=[Math]::Sign($ct.up.z);$ca=11.79*[Math]::PI/180;$w=$ct.up;$w.y=[single][Math]::Cos($ca);$w.z=[single]($cs*[Math]::Sin($ca));$ct.up=$w;$w=$ct.forward;$w.y=[single](-$cs*[Math]::Sin($ca));$w.z=[single][Math]::Cos($ca);$ct.forward=$w;$w=$ct.trans;$w.y=[single]2.164;$ct.trans=$w;$ch.CustomizationTransform=$ct;$ce.HudData=$ch
$ct=$vehicle.RootObject.Object.Internal.HudData.CustomizationTransform;if([Math]::Abs($ct.trans.y-2.164) -gt 1e-3 -or [Math]::Abs([Math]::Abs($ct.up.z)-[Math]::Sin($ca)) -gt 1e-3){throw 'customize write'};"customize screen: height 2.164, nose up 11.79 deg, up.z $($ct.up.z) forward.y $($ct.forward.y)"
