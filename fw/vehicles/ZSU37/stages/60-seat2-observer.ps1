# seat 2: hull machine gunner
# v0.64 second seat: hull machine gunner, front right, first person only. Built from the stock A7V front right gunner seat
& {
Add-Type -TypeDefinition @"
using System;using System.Reflection;using System.Collections;using System.Collections.Generic;
public static class Seat{
 class Rq:IEqualityComparer<object>{bool IEqualityComparer<object>.Equals(object a,object b){return ReferenceEquals(a,b);}int IEqualityComparer<object>.GetHashCode(object o){return System.Runtime.CompilerServices.RuntimeHelpers.GetHashCode(o);}}
 static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 static void W(object v,HashSet<object> s,List<object> l,int d){
  if(v==null||d>40)return;var t=v.GetType();if(t.IsPrimitive||t.IsEnum||v is string||v is Guid)return;
  if(t.Name=="PointerRef"){if(G(v,"Type").ToString()=="Internal"){var k=G(v,"Internal");if(s.Add(k)){l.Add(k);P(k,s,l,d+1);}}return;}
  if(v is IList){foreach(var x in (IList)v)W(x,s,l,d+1);return;}
  if(t.Namespace!=null&&t.Namespace.StartsWith("FrostySdk")&&t.Name!="CString"&&t.Name!="ResourceRef"&&t.Name!="AssetClassGuid"&&t.Name!="TypeRef"&&t.Name!="BoxedValueRef"&&t.Name!="FileRef")P(v,s,l,d+1);}
 static void P(object o,HashSet<object> s,List<object> l,int d){foreach(var p in o.GetType().GetProperties(BindingFlags.Public|BindingFlags.Instance))if(p.CanRead&&p.GetIndexParameters().Length==0&&!p.Name.StartsWith("__"))W(p.GetValue(o,null),s,l,d);}
 public static object[] Reach(object root){var s=new HashSet<object>(new Rq());var l=new List<object>();s.Add(root);l.Add(root);P(root,s,l,0);return l.ToArray();}
 public static void Id(object o,object g){foreach(var m in o.GetType().GetMethods())if(m.Name=="SetInstanceGuid"&&m.GetParameters().Length==1){m.Invoke(o,new object[]{g});return;}throw new Exception("no guid setter "+o.GetType().Name);}
 public static bool Flag(object o,uint add){var p=o.GetType().GetProperty("Flags");if(p==null||p.PropertyType!=typeof(uint))return false;p.SetValue(o,unchecked((uint)p.GetValue(o,null)+add),null);return true;}
 public static object Kid(object o,int i){return G(((IList)G(o,"Components"))[i],"Internal");}
 public static int Kids(object o){var c=G(o,"Components") as IList;return c==null?0:c.Count;}
 public static void Cut(object o,int i){((IList)G(o,"Components")).RemoveAt(i);}
}
"@ -ReferencedAssemblies 'System.Core'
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
 if([KnZ]::Of($o) -eq 'BFUnlockComponentData'){for($j=[Seat]::Kids($o)-1;$j -ge 0;$j--){$w=[Seat]::Kid($o,$j);if([KnZ]::Of($w) -eq 'WeaponComponentData' -and $am.GetEbxEntry($w.WeaponFiring.External.FileGuid).Name -match '/HMG_Firing_ArmoredCar$'){$zUq=$o;$Wp=$w;$keep=$true}elseif([KnZ]::Of($w) -eq 'PartComponentData'){$Pq=$w}else{[Seat]::Cut($o,$j)}}}
 if(!$keep){[Seat]::Cut($R2,$k)}}
if(!$zUq -or !$Wp -or [Seat]::Kids($R1) -ne 1 -or [Seat]::Kids($R2) -ne 1 -or [Seat]::Kids($zUq) -ne 2 -or !$Pq){throw 'donor gun'}
# the logic objects that belong to this seat
$dp=$sv.RootObject.PropertyConnections;$dl=$sv.RootObject.LinkConnections;$de=$sv.RootObject.EventConnections
function Bp($o){if([KnZ]::Of($o) -ne 'LogicPrefabReferenceObjectData'){return ''};$am.GetEbxEntry($o.Blueprint.External.FileGuid).Name}
$zAq=$null;$zSnq=$null;$zStq=$null;$zXq=$null;$An=$null;$Ol=$null
foreach($q in $dl){$a=$q.Source.Internal;$b=$q.Target.Internal;if((SmZ $a $zSq) -and (Bp $b) -match '/AimPrefab_PortGunner$'){$zAq=$b};if((SmZ $b $zSq) -and (Bp $a) -match '/AnimatableGameStateRead$'){$zStq=$a}}
foreach($q in $dp){$a=$q.Source.Internal;$b=$q.Target.Internal;if((SmZ $a $zSq) -and (Bp $b) -match '/VehicleSensitivityDefaultTurret$'){$zSnq=$b};if((Bp $b) -match '/SimpleCrosshair$' -and [int]$q.TargetFieldId -eq (Hx 0xa3d955f0L)){$zXq=$b;$An=$a}
 if((Bp $b) -match '/VehicleInformationPrefab$' -and [int]$q.TargetFieldId -eq (Get-Id32 'Enabled')){$Ol=$a}}
if(!$zAq -or !$zStq -or !$zSnq -or !$zXq -or [KnZ]::Of($An) -ne 'AndEntityData' -or [KnZ]::Of($Ol) -ne 'OrEntityData'){throw 'donor logic'}
$logic=@($zAq,$zStq,$zSnq,$zXq,$An,$Ol);$tree=@($bone,$zSq,$zCq,$R1,$R2,$zUq,$Wp,$Pq)
# tiger side
$te=@{};foreach($o in $vehicle.Objects){if([KnZ]::Of($o) -eq 'LogicPrefabReferenceObjectData'){$te[(Bp $o).Split('/')[-1]]=$o}};$zVq=$te['VehicleInformationPrefab']
$before=[TreeIx]::All($entity);$cox=$null;foreach($o in [TreeIx]::Kind($before,'WeaponComponentData')){if($am.GetEbxEntry($o.WeaponFiring.External.FileGuid).Name -match '/MG34_Firing$'){if($cox){throw 'two coax'};$cox=$o}}
$cxu=[TreeIx]::Find($before,$cox);$cxu=$null;foreach($o in [TreeIx]::Kind($before,'BFUnlockComponentData')){if([Seat]::Kids($o) -and (SmZ ([Seat]::Kid($o,0)) $cox)){$cxu=$o}}
$tc1=@([TreeIx]::Kind($before,'CameraComponentData')|?{$_.IsFirstPerson})[0];if(!$zVq -or !$cox -or !$cxu -or !$tc1){throw 'tiger side'}
# place: ball mount at x -.588 y 1.553 z 2.28, front is +z
function Tr($o,$x,$y,$z,$pn='Transform'){$m=[Activator]::CreateInstance($tc1.Transform.GetType());$m.right.x=[single]1;$m.up.y=[single]1;$m.forward.z=[single]1;$m.right.y=$m.right.z=$m.up.x=$m.up.z=$m.forward.x=$m.forward.y=[single]0;$m.trans.x=[single]$x;$m.trans.y=[single]$y;$m.trans.z=[single]$z;[Ry]::Set($o,$pn,$m);$r=[Ry]::Get($o,$pn);if([Math]::Abs($r.trans.x-$x) -gt .001 -or [Math]::Abs($r.trans.y-$y) -gt .001 -or [Math]::Abs($r.trans.z-$z) -gt .001 -or $r.right.x -ne 1 -or $r.up.y -ne 1 -or $r.forward.z -ne 1 -or $r.forward.x -ne 0){throw 'seat transform'}}
# numbers in the 0.86 frame, scaled with everything else at the end. The eye is the entry point, the camera has to sit on the same spot
Tr $bone .473 0 0;Tr $zSq 0 2.537 -.946;Tr $zCq 0 2.537 -.946;Tr $R1 0 2.457 -1.092;Tr $R2 0 0 0;Tr $Wp 0 0 .372;Tr $Pq 0 0 0
# v0.66 the MG34 cut out of the hull (part 43) turns with the gunner; no more breaking off
foreach($h in $Pq.HealthStates){$h.Internal.PartIndex=[uint32]5};$Pq.PartLinks.Clear();$Pq.IsFragile=$false;if(@($Pq.HealthStates|?{$_.Internal.PartIndex -ne 5}).Count -or $Pq.HealthStates.Count -ne 2){throw 'mg part'}
# seat values
$e0=[Ry]::Get($zSq,'EntryOrderNumber');[Ry]::Set($zSq,'EntryOrderNumber',[Convert]::ChangeType(1,$e0.GetType()))
$h=[Ry]::Get($zSq,'HudData');[Ry]::Set($h,'Index',[Convert]::ChangeType(1,[Ry]::Get($h,'Index').GetType()));[Ry]::Set($zSq,'HudData',$h)
if([Ry]::Get($zSq,'EntryOrderNumber') -ne 1 -or [Ry]::Get([Ry]::Get($zSq,'HudData'),'Index') -ne 1 -or "$([Ry]::Get([Ry]::Get($zSq,'HudData'),'SeatType'))" -ne 'EST_Gunner'){throw 'seat number'}
# the stance sound of the donor only exists in the A7V levels
[Ry]::Set($zSq,'EntryComponentSound',[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef]));if("$([Ry]::Get($zSq,'EntryComponentSound').Type)" -ne 'Null'){throw 'stance sound'}
# view: no sight picture at all, the right button only narrows the view
$null0=[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef]);$v0=$zCq.RegularView;$v0.Mesh=$null0;$v0.FieldOfView=[single]55;$zCq.RegularView=$v0;$zCq.FieldOfView=[single]55;$zCq.EnableCameraMesh=$false
$v1=$zCq.AlternateView.Internal;$v1.Mesh=$null0;$v1.FieldOfView=[single]30;if(!$zCq.AlternateViewEnabled -or "$($zCq.RegularView.Mesh.Type)" -ne 'Null' -or "$($zCq.AlternateView.Internal.Mesh.Type)" -ne 'Null' -or $zCq.RegularView.FieldOfView -ne 55 -or $zCq.AlternateView.Internal.FieldOfView -ne 30 -or !$zCq.UseOverrideTransform){throw 'seat view'}
# gun: the coax MG34, a separate instance and therefore separate heat
$Wp.WeaponFiring=$cox.WeaponFiring;$Wp.DamageGiverName=$cox.DamageGiverName;$Wp.WeaponItemHash=$cox.WeaponItemHash;$Wp.SoundsEnabledTunguskaHack=$cox.SoundsEnabledTunguskaHack;$Wp.AIData=$cox.AIData
# v0.67 own firing data (the shot offset of v0.66 was ignored by the game); muzzle flash and heat effects shifted back onto the barrel
$hfx=Copy-Ebx 'Gameplay/Vehicles/common/WeaponData/LMG_Firing_FT-17' 'Gameplay/Vehicles/Custom_ZSU37/MG34_Hull_Firing';$hn=0
foreach($obj in $hfx.Objects){if($obj.GetType().Name -eq 'FiringFunctionData'){$obj.Shot.SpawnVisualAtWeaponBone=$true;$obj.Shot.ForceSpawnToCamera=$true;$obj.Shot.ActiveForceSpawnToCamera=$true;$hdy=[single]0;$hdz=[single]0;$obj.OverHeat.OverHeatEffect.Offset.y=[single](-.02+$hdy);$obj.OverHeat.OverHeatEffect.Offset.z=[single](.6+$hdz)
 foreach($zm_p in 'MaxRecoilAngleX','MinRecoilAngleX','MaxRecoilAngleY','MinRecoilAngleY','MaxRecoilAngleZ','MinRecoilAngleZ'){$obj.FireLogic.Recoil.$zm_p=0}
 foreach($l in $obj.FireEffects1p,$obj.FireEffects3p){for($i=$l.Count-1;$i -ge 0;$i--){if($am.GetEbxEntry($l[$i].Effect.External.FileGuid).Name -like '*ShellEjection*'){$l.RemoveAt($i)}}}
 foreach($l in $obj.FireEffects1p,$obj.FireEffects3p){foreach($zm_e in $l){$zm_e.Offset.x=0;$zm_e.Offset.y=[single](.03+$hdy);$zm_e.Offset.z=[single](.15+$hdz)}}
 $obj.FireEffects1p.Clear();if($obj.FireEffects1p.Count -or !$obj.FireEffects3p.Count){throw 'hull mg 1p flash'}
 if(!$obj.Shot.SpawnVisualAtWeaponBone -or !$obj.Shot.ForceSpawnToCamera -or $obj.Shot.InitialPosition.y -ne 0 -or $obj.Shot.InitialPosition.z -ne 0 -or [Math]::Abs($obj.FireEffects3p[0].Offset.y-.03) -gt .001 -or [Math]::Abs($obj.FireEffects3p[0].Offset.z-.15) -gt .001 -or [Math]::Abs($obj.OverHeat.OverHeatEffect.Offset.z-.6) -gt .001 -or $obj.FireLogic.Recoil.MaxRecoilAngleX -ne 0){throw 'hull mg fire'};$hn++}}
$m1n=0;foreach($obj in $hfx.Objects){if($obj.GetType().Name -eq 'FiringFunctionData'){$obj.Sound=New-Ref $script:mg1pSpc;$m1n++}};if($m1n -ne 1){throw 'hull 1p sound'}
if($hn -ne 1){throw 'hull mg firing'};$null=Add-NewAsset $hfx @($bid);$hin=$hfx.RootObject.Data.Internal;if($hin.GetType().Name -ne 'WeaponFiringData'){throw 'hull inner'}
$hir=[FrostySdk.IO.EbxImportReference]::new();$hir.FileGuid=$hfx.FileGuid;$hir.ClassGuid=$hin.GetInstanceGuid().ExportedGuid;$Wp.WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($hir);$script:hullFire=$hfx
if($cxu.UnlockIdentifier -ne 1147974070){throw 'coax unlock'};# the observer has no gun: its lock is that of the idle 20 mm gun, which no package of this vehicle opens
$idU=$null;foreach($o in [TreeIx]::Kind($before,'BFUnlockComponentData')){if([Seat]::Kids($o)){$w=[Seat]::Kid($o,0);if([KnZ]::Of($w) -eq 'WeaponComponentData' -and $am.GetEbxEntry($w.WeaponFiring.External.FileGuid).Name -match '20mm_HE_Firing$'){$idU=$o}}};if(!$idU -or @($own.RootObject.Unlocks|?{$_.External.ClassGuid -eq $idU.UnlockAssetGuid}).Count){throw 'idle lock'}
$zUq.UnlockAssetGuid=$idU.UnlockAssetGuid;$zUq.UnlockIdentifier=$idU.UnlockIdentifier;if($zUq.UnlockIdentifier -ne $idU.UnlockIdentifier -or $zUq.UnlockIdentifier -eq $cxu.UnlockIdentifier){throw 'seat unlock'}
# own aim limits: 30 degrees to each side, 15 down, 25 up; the eye sits above the ball mount just outside the plate
$ap=Copy-Ebx 'Gameplay/Vehicles/Prefabs/Aiming/AimPrefab_PortGunner' 'Gameplay/Vehicles/Custom_ZSU37/AimPrefab_ZSU37_Hull';$n=0
foreach($o in $ap.Objects){$kn=[KnZ]::Of($o)
 if($kn -eq 'AimingConstraintEntityData'){$c=$o.AimingConstraints;if($c.MinYaw -ne -68 -or $c.MaxPitch -ne 38){throw 'aim limits'};$c.MinYaw=[single]-170;$c.MaxYaw=[single]170;$c.MinPitch=[single]-20;$c.MaxPitch=[single]60;$o.AimingConstraints=$c;if($o.AimingConstraints.MaxYaw -ne 170 -or $o.AimingConstraints.MinPitch -ne -20 -or $o.AimingConstraints.MaxPitch -ne 60){throw 'aim limits set'};$n++}
 if($kn -eq 'TransformMultiplierEntityData'){if([Math]::Abs($o.In1.trans.z+.2) -gt .001){throw 'eye offset'};Tr $o 0 0 (.146*$kz) 'In1';$n++}}
if($n -ne 2){throw 'aim objects'};$null=Add-NewAsset $ap @($bid);$zAq.Blueprint=New-Ref $ap
$sb=$am.GetEbxEntry('Gameplay/Vehicles/Prefabs/Aiming/Sensitivity/VehicleSensitivityDefaultTurret');[void]$sb.AddToBundle($bid)
# bring the objects over
$ids=0;$seen=New-Object Collections.ArrayList;$names=@{}
foreach($root in @($bone)+$logic){foreach($o in [Seat]::Reach($root)){$dupe=$false;foreach($z in $seen){if(SmZ $z $o){$dupe=$true;break}};if($dupe){continue};$null=$seen.Add($o);$ids++
 [Seat]::Id($o,[FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$null=[Seat]::Flag($o,[uint32](15485*$ids));$names[[KnZ]::Of($o)]=1+$names[[KnZ]::Of($o)]
 $vehicle.AddObject([object]$o,$false)}}
"seat objects $ids : $(@($names.Keys|sort|%{"$_=$($names[$_])"}) -join ' ')";if($ids -gt 60){throw 'seat pulled in too much'}
$chs=[TreeIx]::Kind($before,'ChassisComponentData')[0];$chs.Components.Add((RpZ $bone));foreach($o in $logic){$entity.Components.Add((RpZ $o))}
$after=[TreeIx]::All($entity);$mv=[TreeIx]::Moved($before,$after,'PartComponentData');"seat tree $($before.Count) -> $($after.Count) parts moved $mv";if($mv -ne 0 -or $after.Count -ne $before.Count+15){throw 'seat tree'}
foreach($n in 'ClientRuntimeComponentCount','ServerRuntimeComponentCount','ClientRuntimeTransformationCount','ServerRuntimeTransformationCount'){$was=$entity.$n;$entity.$n=$was+$(if($n -like '*Component*'){9}else{7});if($entity.$n -ne @{ClientRuntimeComponentCount=203;ServerRuntimeComponentCount=184;ClientRuntimeTransformationCount=163;ServerRuntimeTransformationCount=143}[$n]){throw "seat count $n"};"$n $was -> $($entity.$n)"}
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
  elseif((SmZ $b $An) -and $tf -eq $in1){continue}   # no gun, no crosshair
  elseif((SmZ $b $An) -and $tf -eq $in2){SetS $q $zStq $fRd;$done=$true}
  elseif((SmZ $b $Ol) -and $tf -eq $in2 -and !$script:orGun){SetS $q $zCq $fOn;$script:orGun=$true;$done=$true}
  elseif((SmZ $a $zAq) -and (Bp $b) -match '/VehicleInformationPrefab$'){SetT $q $zVq (Hx 0x3d3b3143L);$done=$true}}
 if($part[0] -eq 'E' -and (SmZ $a $zSq) -and (Bp $b) -match '/VehicleInformationPrefab$'){$sid=[int][Ry]::Get($q.SourceEvent,'Id');$q.Target=RpZ $zVq;if($sid -eq (Hx 0x5e053cffL)){SetE $q 'TargetEvent' (Hx 0xd0428c4fL)}elseif($sid -eq (Hx 0x02d92457L)){SetE $q 'TargetEvent' (Hx 0x2bf6639bL)}else{throw 'seat event'};$done=$true}
 if($done){$part[2].Add($q);$cnt.X++}else{"left out $($part[0]) $([KnZ]::Of($a)) $(Bp $a) $($q.SourceField) -> $([KnZ]::Of($b)) $(Bp $b) $($q.TargetField)"}}}
# status panel also shows for the gunner: old Or -> new Or.In1
$en=@($ppc|?{(SmZ $_.Target.Internal $zVq) -and [int]$_.TargetFieldId -eq (Get-Id32 'Enabled')});if($en.Count -ne 1 -or [KnZ]::Of($en[0].Source.Internal) -ne 'OrEntityData'){throw 'panel switch'}
$n=[TreeIx]::Dup(@($ppc|?{(SmZ $_.Target.Internal $Ol)})[0]);SetS $n $en[0].Source.Internal $en[0].SourceFieldId;SetT $n $Ol $in1;$ppc.Add($n);$en[0].Source=RpZ $Ol
$hd=@($ppc|?{(SmZ $_.Source.Internal $zVq) -and [int]$_.SourceFieldId -eq (Hx 0x476635e1L)});if($hd.Count -ne 1){throw 'panel seat'};$n=[TreeIx]::Dup($hd[0]);SetS $n $null (Hx 0x925f7a4dL);SetT $n $null (Hx 0x3d3b3143L);$ppc.Add($n)
# gun sound like the coax, first person flag from the gunner camera
$ws=@($ec|?{(SmZ $_.Source.Internal $cox) -and [int][Ry]::Get($_.TargetEvent,'Id') -eq $ids9['ZSU37MgFire']});if($ws.Count -ne 1){throw 'mg sound'};$n=[TreeIx]::Dup($ws[0]);$n.Source=RpZ $Wp;$ec.Add($n)
$wf=@($ppc|?{(SmZ $_.Target.Internal $cox) -and [int]$_.TargetFieldId -eq (Hx 0xaac95f39L)});if($wf.Count -ne 1){throw 'mg view flag'};$n=[TreeIx]::Dup($wf[0]);$n.Source=RpZ $zCq;$n.Target=RpZ $Wp;$ppc.Add($n)
"seat wiring P$($cnt.P) L$($cnt.L) E$($cnt.E) X$($cnt.X)"
if(!$script:orGun){throw 'panel or'}
$all=New-Object 'Collections.Generic.HashSet[int]';foreach($o in $vehicle.Objects){$null=$all.Add([Runtime.CompilerServices.RuntimeHelpers]::GetHashCode($o))}
foreach($l in $ppc,$lc,$ec){foreach($q in $l){foreach($e in $q.Source,$q.Target){if("$($e.Type)" -ne 'Internal' -or !$all.Contains([Runtime.CompilerServices.RuntimeHelpers]::GetHashCode($e.Internal))){throw "loose seat link $($e.Type)"}}}}
"hull gunner seat done"
}
