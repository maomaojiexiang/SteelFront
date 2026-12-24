# seat 3: observer with trench periscope
# v0.66 third seat: observer at the driver visor, front left, no gun, first person only. Same A7V donor seat, its third seat wiring is kept
& {
function SmZ($a,$b){[object]::ReferenceEquals($a,$b)}
function RpZ($o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
$sn='Gameplay/Vehicles/GER_A7V/GER_A7V';$sv=$am.GetEbx($sn);$sx=$am.GetEbx($sn);if([object]::ReferenceEquals($sv.RootObject,$sx.RootObject)){throw 'shared donor'}
$ae=$sv.RootObject.Object.Internal;$ppc=$vehicle.RootObject.PropertyConnections;$lc=$vehicle.RootObject.LinkConnections;$ec=$vehicle.RootObject.EventConnections
$bone=$null;foreach($b in [TreeIx]::Kind([TreeIx]::All($ae),'BoneComponentData')){$t=$b.Transform.trans;if([Math]::Abs($t.x-.17) -lt .01 -and [Math]::Abs($t.y-1.5) -lt .01 -and [Math]::Abs($t.z-1.5) -lt .01){if($bone){throw 'two donor bones'};$bone=$b}}
if(!$bone -or [Seat]::Kids($bone) -ne 3){throw 'donor bone'}
$zSq=$null;$zCq=$null;$R1=$null;for($k=0;$k -lt 3;$k++){$o=[Seat]::Kid($bone,$k);switch([KnZ]::Of($o)){'DiceShooterVehicleEntryComponentData'{$zSq=$o}'CameraComponentData'{$zCq=$o}'AimRotationBoneComponentData'{$R1=$o}}}
if(!$zSq -or !$zCq -or !$R1 -or [Ry]::Get($zSq,'EntryOrderNumber') -ne 2 -or [Seat]::Kids($zSq) -ne 1 -or [Seat]::Kids($zCq) -ne 0){throw 'donor seat'}
$R2=$null;for($k=[Seat]::Kids($R1)-1;$k -ge 0;$k--){$o=[Seat]::Kid($R1,$k);if([KnZ]::Of($o) -eq 'AimRotationBoneComponentData'){$R2=$o}else{[Seat]::Cut($R1,$k)}}
$zUq=$null;$Wp=$null;for($k=[Seat]::Kids($R2)-1;$k -ge 0;$k--){$o=[Seat]::Kid($R2,$k);$keep=$false
 if([KnZ]::Of($o) -eq 'BFUnlockComponentData'){for($j=[Seat]::Kids($o)-1;$j -ge 0;$j--){$w=[Seat]::Kid($o,$j);if([KnZ]::Of($w) -eq 'WeaponComponentData' -and $am.GetEbxEntry($w.WeaponFiring.External.FileGuid).Name -match '/HMG_Firing_ArmoredCar$'){$zUq=$o;$Wp=$w;$keep=$true}else{[Seat]::Cut($o,$j)}}}
 if(!$keep){[Seat]::Cut($R2,$k)}}
if(!$zUq -or !$Wp -or [Seat]::Kids($R1) -ne 1 -or [Seat]::Kids($R2) -ne 1 -or [Seat]::Kids($zUq) -ne 1){throw 'donor gun'}
# v0.72 the observer spots like the periscope: passive and automatic spotting on this seat only
$zSp=[Seat]::Kid($zSq,0);if([KnZ]::Of($zSp) -ne 'SpottingComponentData'){throw 'observer spotting'};[Ry]::Set($zSp,'PassiveSpottingEnabled',$true);[Ry]::Set($zSp,'AutoSpottingEnabled',$true);if(![Ry]::Get($zSp,'AutoSpottingEnabled') -or ![Ry]::Get($zSp,'PassiveSpottingEnabled')){throw 'observer spotting set'}
# the logic objects that belong to this seat
$dp=$sv.RootObject.PropertyConnections;$dl=$sv.RootObject.LinkConnections;$de=$sv.RootObject.EventConnections
function Bp($o){if([KnZ]::Of($o) -ne 'LogicPrefabReferenceObjectData'){return ''};$am.GetEbxEntry($o.Blueprint.External.FileGuid).Name}
$zAq=$null;$zSnq=$null;$zStq=$null;$zXq=$null;$An=$null;$Ol=$null
foreach($q in $dl){$a=$q.Source.Internal;$b=$q.Target.Internal;if((SmZ $a $zSq) -and (Bp $b) -match '/AimPrefab_PortGunner$'){$zAq=$b};if((SmZ $b $zSq) -and (Bp $a) -match '/AnimatableGameStateRead$'){$zStq=$a}}
foreach($q in $dp){$a=$q.Source.Internal;$b=$q.Target.Internal;if((SmZ $a $zSq) -and (Bp $b) -match '/VehicleSensitivityDefaultTurret$'){$zSnq=$b};if((Bp $b) -match '/SimpleCrosshair$' -and [int]$q.TargetFieldId -eq (Hx 0xa3d955f0L)){$zXq=$b;$An=$a}
 if((Bp $b) -match '/VehicleInformationPrefab$' -and [int]$q.TargetFieldId -eq (Get-Id32 'Enabled')){$Ol=$a}}
if(!$zAq -or !$zStq -or !$zSnq -or !$zXq -or [KnZ]::Of($An) -ne 'AndEntityData' -or [KnZ]::Of($Ol) -ne 'OrEntityData'){throw 'donor logic'}
$logic=@($zAq,$zStq,$zSnq,$An,$Ol);$tree=@($bone,$zSq,$zCq,$R1,$R2,$zUq,$Wp)
# tiger side
$te=@{};foreach($o in $vehicle.Objects){if([KnZ]::Of($o) -eq 'LogicPrefabReferenceObjectData'){$te[(Bp $o).Split('/')[-1]]=$o}};$zVq=$te['VehicleInformationPrefab']
$before=[TreeIx]::All($entity);$cox=$null;foreach($o in [TreeIx]::Kind($before,'WeaponComponentData')){if($am.GetEbxEntry($o.WeaponFiring.External.FileGuid).Name -match '/DT_Firing$'){if($cox){throw 'two coax'};$cox=$o}}
$cxu=[TreeIx]::Find($before,$cox);$cxu=$null;foreach($o in [TreeIx]::Kind($before,'BFUnlockComponentData')){if([Seat]::Kids($o) -and (SmZ ([Seat]::Kid($o,0)) $cox)){$cxu=$o}}
$tc1=@([TreeIx]::Kind($before,'CameraComponentData')|?{$_.IsFirstPerson})[0];if(!$zVq -or !$cox -or !$cxu -or !$tc1){throw 'tiger side'}
# place: ball mount at x -.588 y 1.553 z 2.28, front is +z
function Tr($o,$x,$y,$z,$pn='Transform'){$m=[Activator]::CreateInstance($tc1.Transform.GetType());$m.right.x=[single]1;$m.up.y=[single]1;$m.forward.z=[single]1;$m.right.y=$m.right.z=$m.up.x=$m.up.z=$m.forward.x=$m.forward.y=[single]0;$m.trans.x=[single]$x;$m.trans.y=[single]$y;$m.trans.z=[single]$z;[Ry]::Set($o,$pn,$m);$r=[Ry]::Get($o,$pn);if([Math]::Abs($r.trans.x-$x) -gt .001 -or [Math]::Abs($r.trans.y-$y) -gt .001 -or [Math]::Abs($r.trans.z-$z) -gt .001 -or $r.right.x -ne 1 -or $r.up.y -ne 1 -or $r.forward.z -ne 1 -or $r.forward.x -ne 0){throw 'seat transform'}}
# numbers in the 0.86 frame, scaled with everything else at the end. The eye is the entry point, the camera has to sit on the same spot
Tr $bone .4616 0 0;Tr $zSq 0 1.2557 2.2476;Tr $zCq 0 1.2557 2.2476;Tr $R1 0 1.0677 2.1016;Tr $R2 0 0 0;Tr $Wp 0 0 .3026
# seat values
$e0=[Ry]::Get($zSq,'EntryOrderNumber');[Ry]::Set($zSq,'EntryOrderNumber',[Convert]::ChangeType(2,$e0.GetType()))
$h=[Ry]::Get($zSq,'HudData');[Ry]::Set($h,'Index',[Convert]::ChangeType(2,[Ry]::Get($h,'Index').GetType()));[Ry]::Set($zSq,'HudData',$h)
if([Ry]::Get($zSq,'EntryOrderNumber') -ne 2 -or [Ry]::Get([Ry]::Get($zSq,'HudData'),'Index') -ne 2 -or "$([Ry]::Get([Ry]::Get($zSq,'HudData'),'SeatType'))" -ne 'EST_Gunner'){throw 'seat number'}
# the stance sound of the donor only exists in the A7V levels
[Ry]::Set($zSq,'EntryComponentSound',[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef]));if("$([Ry]::Get($zSq,'EntryComponentSound').Type)" -ne 'Null'){throw 'stance sound'}
# view: no sight picture at all, the right button only narrows the view
$null0=[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef]);$v0=$zCq.RegularView;$v0.Mesh=$null0;$v0.FieldOfView=[single]55;$zCq.RegularView=$v0;$zCq.FieldOfView=[single]55;$zCq.EnableCameraMesh=$false
$v1=$zCq.AlternateView.Internal;$v1.Mesh=$null0;$v1.FieldOfView=[single]20;if(!$zCq.AlternateViewEnabled -or "$($zCq.RegularView.Mesh.Type)" -ne 'Null' -or "$($zCq.AlternateView.Internal.Mesh.Type)" -ne 'Null' -or $zCq.RegularView.FieldOfView -ne 55 -or $zCq.AlternateView.Internal.FieldOfView -ne 20 -or !$zCq.UseOverrideTransform){throw 'seat view'}
# no shooting: the look reads a gun, so the seat keeps one that fires the periscope's dry shot
$pscShot=$null;foreach($o9 in $am.GetEbx('Gameplay/Gadgets/Scout/TrPeriscope/TrPeriscope').Objects){if($o9.GetType().Name -eq 'FiringFunctionData'){$pscShot=$o9.Shot}};if(!$pscShot -or $am.GetEbxEntry($pscShot.ProjectileData.External.FileGuid).Name -ne 'Gameplay/Gadgets/Melee/Club/Club_Projectile'){throw 'periscope shot'}
[void]$am.GetEbxEntry($pscShot.ProjectileData.External.FileGuid).AddToBundle($bid)
$ofx=Copy-Ebx 'Gameplay/Vehicles/common/WeaponData/LMG_Firing_FT-17' 'Gameplay/Vehicles/Custom_T3457/Observer_NoFire';$on=0
foreach($obj in $ofx.Objects){if($obj.GetType().Name -eq 'FiringFunctionData'){$obj.Shot.ProjectileData=$pscShot.ProjectileData;$obj.Shot.InitialSpeed.x=[single]0;$obj.Shot.InitialSpeed.y=[single]0;$obj.Shot.InitialSpeed.z=[single]0.1;$obj.Shot.NumberOfBulletsPerShell=1
 $obj.FireEffects1p.Clear();$obj.FireEffects3p.Clear();$oh=$obj.OverHeat;$oh.HeatPerBullet=[single]0;$obj.OverHeat=$oh;if($obj.OverHeat.HeatPerBullet -ne 0){throw 'observer heat'}
 if($obj.Shot.ProjectileData.External.FileGuid -ne $pscShot.ProjectileData.External.FileGuid -or $obj.Shot.InitialSpeed.z -gt .2 -or $obj.FireEffects3p.Count){throw 'observer shot'};$on++}}
if($on -ne 1){throw 'observer firing'};$null=Add-NewAsset $ofx @($bid);$oin=$ofx.RootObject.Data.Internal;$oir=[FrostySdk.IO.EbxImportReference]::new();$oir.FileGuid=$ofx.FileGuid;$oir.ClassGuid=$oin.GetInstanceGuid().ExportedGuid
$Wp.WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($oir);$Wp.DamageGiverName=$cox.DamageGiverName;$Wp.WeaponItemHash=$cox.WeaponItemHash;$Wp.SoundsEnabledTunguskaHack=$cox.SoundsEnabledTunguskaHack;$Wp.AIData=$cox.AIData
$zUq.UnlockAssetGuid=$zq_u.RootInstanceGuid;$zUq.UnlockIdentifier=$zq_u.RootObject.Identifier;if(!$zUq.UnlockableFromAllEntries -or $zUq.UnlockIdentifier -ne $zq_u.RootObject.Identifier){throw 'observer unlock'}
# look limits: 45 degrees to each side, 10 down, 20 up; the eye sits above the driver visor just outside the plate
$ap=Copy-Ebx 'Gameplay/Vehicles/Prefabs/Aiming/AimPrefab_PortGunner' 'Gameplay/Vehicles/Custom_T3457/AimPrefab_T3457_Observer';$n=0
foreach($o in $ap.Objects){$kn=[KnZ]::Of($o)
 if($kn -eq 'AimingConstraintEntityData'){$c=$o.AimingConstraints;if($c.MinYaw -ne -68 -or $c.MaxPitch -ne 38){throw 'aim limits'};$c.MinYaw=[single]-45;$c.MaxYaw=[single]45;$c.MinPitch=[single]-10;$c.MaxPitch=[single]20;$o.AimingConstraints=$c;if($o.AimingConstraints.MaxYaw -ne 45 -or $o.AimingConstraints.MinPitch -ne -10){throw 'aim limits set'};$n++}
 if($kn -eq 'TransformMultiplierEntityData'){if([Math]::Abs($o.In1.trans.z+.2) -gt .001){throw 'eye offset'};Tr $o 0 (.188*$kz) (.146*$kz) 'In1';$n++}}
if($n -ne 2){throw 'aim objects'};$null=Add-NewAsset $ap @($bid);$zAq.Blueprint=New-Ref $ap
$sb=$am.GetEbxEntry('Gameplay/Vehicles/Prefabs/Aiming/Sensitivity/VehicleSensitivityDefaultTurret');[void]$sb.AddToBundle($bid)
# bring the objects over
$ids=0;$seen=New-Object Collections.ArrayList;$names=@{}
foreach($root in @($bone)+$logic){foreach($o in [Seat]::Reach($root)){$dupe=$false;foreach($z in $seen){if(SmZ $z $o){$dupe=$true;break}};if($dupe){continue};$null=$seen.Add($o);$ids++
 [Seat]::Id($o,[FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$null=[Seat]::Flag($o,[uint32](15485*$ids));$names[[KnZ]::Of($o)]=1+$names[[KnZ]::Of($o)]
 $vehicle.AddObject([object]$o,$false)}}
"seat objects $ids : $(@($names.Keys|sort|%{"$_=$($names[$_])"}) -join ' ')";if($ids -gt 60){throw 'seat pulled in too much'}
$chs=[TreeIx]::Kind($before,'ChassisComponentData')[0];$chs.Components.Add((RpZ $bone));foreach($o in $logic){$entity.Components.Add((RpZ $o))}
$after=[TreeIx]::All($entity);$mv=[TreeIx]::Moved($before,$after,'PartComponentData');"seat tree $($before.Count) -> $($after.Count) parts moved $mv";if($mv -ne 0 -or $after.Count -ne $before.Count+13){throw 'seat tree'}
foreach($n in 'ClientRuntimeComponentCount','ServerRuntimeComponentCount','ClientRuntimeTransformationCount','ServerRuntimeTransformationCount'){$was=$entity.$n;$entity.$n=$was+$(if($n -like '*Component*'){8}else{6});if($entity.$n -ne @{ClientRuntimeComponentCount=209;ServerRuntimeComponentCount=190;ClientRuntimeTransformationCount=167;ServerRuntimeTransformationCount=147}[$n]){throw "seat count $n"};"$n $was -> $($entity.$n)"}
# wiring: stock connections whose both ends came along are taken as they are, vehicle ends go to the tiger
$mine=@($tree)+$logic;function Mine($o){foreach($z in $mine){if(SmZ $z $o){return $true}};$false}
function SetS($q,$o,$id){if($o){$q.Source=RpZ $o};if($null -ne $id){$q.SourceFieldId=[int]$id;$q.SourceField='0x{0:x8}' -f [int]$id}}
function SetT($q,$o,$id){if($o){$q.Target=RpZ $o};if($null -ne $id){$q.TargetFieldId=[int]$id;$q.TargetField='0x{0:x8}' -f [int]$id}}
function SetE($q,$side,$id){$a=[TreeIx]::Dup([Ry]::Get($q,$side));[Ry]::Set($a,'Id',[int]$id);if($a.GetType().GetProperty('Name')){$a.Name='0x{0:x8}' -f [int]$id;[Ry]::Set($a,'Id',[int]$id)};[Ry]::Set($q,$side,$a)}
$cnt=@{P=0;L=0;E=0;X=0};$fOn=Hx 0xfff52c2cL;$fRd=Hx 0x58e48c87L;$in1=Get-Id32 'In1';$in2=Get-Id32 'In2'
foreach($part in @(,@('P',$dp,$ppc))+@(,@('L',$dl,$lc))+@(,@('E',$de,$ec))){foreach($q in @($part[1]|%{$_})){$a=$q.Source.Internal;$b=$q.Target.Internal;$ma=Mine $a;$mb=Mine $b;if(!$ma -and !$mb){continue}
 if(($ma -or (SmZ $a $ae)) -and ($mb -or (SmZ $b $ae))){if(SmZ $a $ae){$q.Source=RpZ $entity};if(SmZ $b $ae){$q.Target=RpZ $entity};$part[2].Add($q);$cnt[$part[0]]++;continue}
 $done=$false
 if($part[0] -eq 'P'){$tf=[int]$q.TargetFieldId;$sf=[int]$q.SourceFieldId
  if((SmZ $b $zCq) -and [KnZ]::Of($a) -eq 'AndEntityData'){SetS $q $zStq $fRd;$done=$true}
  elseif((SmZ $b $An) -and $tf -eq $in1){SetS $q $zCq $fOn;$done=$true}
  elseif((SmZ $b $An) -and $tf -eq $in2){SetS $q $zStq $fRd;$done=$true}
  elseif((SmZ $b $Ol) -and $tf -eq $in2 -and !$script:orGun3){SetS $q $zCq $fOn;$script:orGun3=$true;$done=$true}
  elseif((SmZ $a $zAq) -and (Bp $b) -match '/VehicleInformationPrefab$'){SetT $q $zVq $null;$done=$true}}
 if($part[0] -eq 'E' -and (SmZ $a $zSq) -and (Bp $b) -match '/VehicleInformationPrefab$'){$sid=[int][Ry]::Get($q.SourceEvent,'Id');$q.Target=RpZ $zVq;if($sid -ne (Hx 0x5e053cffL) -and $sid -ne (Hx 0x02d92457L)){throw 'seat event'};$done=$true}
 if($done){$part[2].Add($q);$cnt.X++}else{"left out $($part[0]) $([KnZ]::Of($a)) $(Bp $a) $($q.SourceField) -> $([KnZ]::Of($b)) $(Bp $b) $($q.TargetField)"}}}
# status panel also shows for the gunner: old Or -> new Or.In1
$en=@($ppc|?{(SmZ $_.Target.Internal $zVq) -and [int]$_.TargetFieldId -eq (Get-Id32 'Enabled')});if($en.Count -ne 1 -or [KnZ]::Of($en[0].Source.Internal) -ne 'OrEntityData'){throw 'panel switch'}
$n=[TreeIx]::Dup(@($ppc|?{(SmZ $_.Target.Internal $Ol)})[0]);SetS $n $en[0].Source.Internal $en[0].SourceFieldId;SetT $n $Ol $in1;$ppc.Add($n);$en[0].Source=RpZ $Ol
$hd=@($ppc|?{(SmZ $_.Source.Internal $zVq) -and [int]$_.SourceFieldId -eq (Hx 0x476635e1L)});if($hd.Count -ne 1){throw 'panel seat'};foreach($p9 in @(0xf56ae538L,0x5f7f9616L),@(0xe785372eL,0x5d410ac0L),@(0x05f933ebL,0x05f933ebL),@(0x68046149L,0x68046149L)){$n=[TreeIx]::Dup($hd[0]);SetS $n $null (Hx $p9[0]);SetT $n $null (Hx $p9[1]);$ppc.Add($n)}
"seat wiring P$($cnt.P) L$($cnt.L) E$($cnt.E) X$($cnt.X)"
if(!$script:orGun3){throw 'panel or'}
$all=New-Object 'Collections.Generic.HashSet[int]';foreach($o in $vehicle.Objects){$null=$all.Add([Runtime.CompilerServices.RuntimeHelpers]::GetHashCode($o))}
foreach($l in $ppc,$lc,$ec){foreach($q in $l){foreach($e in $q.Source,$q.Target){if("$($e.Type)" -ne 'Internal' -or !$all.Contains([Runtime.CompilerServices.RuntimeHelpers]::GetHashCode($e.Internal))){throw "loose seat link $($e.Type)"}}}}
"observer seat done"
}
Add-Type 'public static class TypZ{public static object Prop(object o,string n){return o.GetType().GetProperty(n);}}'
