# crew kit: AP main gun, track repair, stock engine smoke, direct key-5 AT grenade throw, turret durability
# ---- v0.45 crew kit: track repair, own fire data; v0.5708 AP main gun on slot 1 and a direct key-5 AT grenade throw on slot 5
Add-Type -TypeDefinition @"
using System;using System.Collections;
using System.Collections.Generic;
using System.Reflection;
public static class TreeIx{
 static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 public static object Get(object o,string n){return G(o,n);}
 public static void Set(object o,string n,object v){var bf=BindingFlags.Public|BindingFlags.Instance;var p=o.GetType().GetProperty(n,bf);if(p!=null&&p.CanWrite){p.SetValue(o,v,null);return;}var f=o.GetType().GetField(n,bf);if(f!=null)f.SetValue(o,v);}
 public static object Pick(object eb,string t,int id){var l=G(eb,"Objects") as IEnumerable;if(l==null)return null;foreach(var o in l){if(o.GetType().Name!=t)continue;var g=o.GetType().GetMethod("GetInstanceGuid").Invoke(o,null);var ii=(int)G(g,"InternalId");if(id<0||ii==id)return o;}return null;}
 static void W(object o,List<object> l){var c=G(o,"Components") as IList;if(c==null)return;foreach(var x in c)if(G(x,"Type").ToString()=="Internal"){var k=G(x,"Internal");l.Add(k);W(k,l);}}
 public static List<object> All(object r){var l=new List<object>();W(r,l);return l;}
 public static object[] Kind(List<object> a,string t){return a.FindAll(x=>x.GetType().Name==t).ToArray();}
 public static object[] Find(List<object> a,object o){foreach(var h in a){var c=G(h,"Components") as IList;if(c!=null)for(int i=0;i<c.Count;i++)if(ReferenceEquals(G(c[i],"Internal"),o))return new object[]{c,i};}return null;}
 public static int Moved(List<object> a,List<object> b,string t){int n=0;for(int i=0;i<a.Count;i++)if(a[i].GetType().Name==t&&!(i<b.Count&&ReferenceEquals(a[i],b[i])))n++;return n;}
 public static object Dup(object s){var d=Activator.CreateInstance(s.GetType());foreach(var p in s.GetType().GetProperties())if(p.CanWrite&&p.GetIndexParameters().Length==0&&!p.Name.StartsWith("__"))p.SetValue(d,p.GetValue(s,null),null);return d;}
}
"@
& {
$xb_before=[TreeIx]::All($entity)
function XaParent($o){$f=[TreeIx]::Find($xb_before,$o);if(!$f){throw 'no parent'};return ,$f}
$xb_w=@{}
foreach($o in [TreeIx]::Kind($xb_before,'WeaponComponentData')){$xb_w[$am.GetEbxEntry($o.WeaponFiring.External.FileGuid).Name.Split('/')[-1]]=$o}
function XaUnlock($n){$w=$xb_w[$n];if(!$w){throw "weapon $n"};foreach($h in [TreeIx]::Kind($xb_before,'BFUnlockComponentData')){foreach($r in $h.Components){if([object]::ReferenceEquals($r.Internal,$w)){return $h}}};throw "unlock $n"}
# repair: 30 s, 200 hp (20% of 1000) through its own interface field
$xr_i=$vehicle.RootObject.Interface.Internal;$xr_f=$null;foreach($f in $xr_i.Fields){if([int]$f.Id -eq (Hx 0xf79143d7L)){$xr_f=$f}}
if($xr_f.Value -ne 'Float32 200'){throw 'repair field'}
$xr_n=[TreeIx]::Dup($xr_f);$xr_n.Id=Get-Id32 'T3457TrackRepairHealth';$xr_s='0x{0:x8}' -f $xr_n.Id;$xr_n.Name=$xr_s;if($xr_n.Id -ne (Get-Id32 'T3457TrackRepairHealth')){throw 'repair id'};$xr_n.Value='Float32 200';$xr_i.Fields.Add($xr_n);$xr_c=0
foreach($q in $pc){if($q.SourceFieldId -eq (Hx 0xf79143d7L) -and $q.TargetFieldId -eq (Hx 0xb5380fbfL)){$q.SourceFieldId=$xr_n.Id;$q.SourceField=$xr_s;if($q.SourceFieldId -ne $xr_n.Id){throw 'repair source'};$xr_c++}}
if($xr_c -ne 1 -or $xr_f.Value -ne 'Float32 200'){throw 'repair wiring'}
function XaFire($w,$name,$block){
 $x=Copy-Ebx $am.GetEbxEntry($w.WeaponFiring.External.FileGuid).Name ('Gameplay/Vehicles/Custom_T3457/'+$name);$n=0
 foreach($o in $x.Objects){if($o.GetType().Name -eq 'FiringFunctionData'){& $block $o;$n++}};if($n -ne 1){throw "fire $name"}
 $in=$x.RootObject.Data.Internal;if($in.GetType().Name -ne 'WeaponFiringData' -or $in.GetInstanceGuid().ExportedGuid -ne $w.WeaponFiring.External.ClassGuid){throw "inner $name"}
 $null=Add-NewAsset $x @($bid);$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$x.FileGuid;$r.ClassGuid=$w.WeaponFiring.External.ClassGuid;$w.WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($r)}
XaFire $xb_w['Vehicle_Equipment_1_TrackRepair_Trigger'] 'TrackRepair_Trigger_T3457' {param($o) $a=$o.FireLogic.ReloadInfoArray;if($a.Count -ne 1 -or $a[0].ReloadTime -ne 15){throw 'repair time'};$q=$a[0];$q.ReloadTime=30;$a[0]=$q}
# the four unused stock FT17 weapons (20 mm CA/HE, 75 mm HE, HMG) leave the stance filters and stay in the chassis as inactive gear
$xt_idle=@('FRA_FT-17_20mm_CA_Firing','FRA_FT-17_20mm_HE_Firing','FRA_FT-17_75mm_HE_Firing','HMG_Firing_FT-17'|%{XaUnlock $_});$xt_mv=0;$xt_ch=[TreeIx]::Kind($xb_before,'ChassisComponentData')[0]
foreach($u in $xt_idle){if($u.Components.Count -ne 1){throw 'idle pair'};$p=XaParent $u;$h=$p[0][$p[1]];$p[0].RemoveAt($p[1]);$xt_ch.Components.Add($h);$xt_mv++}
if($xt_mv -ne 4){throw 'idle weapons'}
# v0.5714 slot 1 uses ZiS4_HE_Firing tuned directly as 57mm AP (no AP clone or Putilov reskin)
$zp_b=[TreeIx]::All($entity);$zp_h=$xb_w['ZiS4_HE_Firing'];$zp_w=$xb_w['ZiS4_CA_Firing'];if(!$zp_h -or !$zp_w){throw 'ap weapons'}
if($zp_h.ImpulseStrength -ne 2600){throw 'ap recoil'};if($zp_h.SoundsEnabledTunguskaHack -ne $false){throw 'ap sound flag'}
# the old secondary cannon component becomes the key-5 AT grenade skill: drop all old FT-17 OnFire events (gunfire sound, cannon recoil timeline, ammo delay) and the main-gun AimPrefab enable gate
$ze=$vehicle.RootObject.EventConnections;$zp_e=0;$zp_x=0
for($k=$ze.Count-1;$k -ge 0;$k--){$q=$ze[$k];if([object]::ReferenceEquals($q.Source.Internal,$zp_w) -and $q.SourceEvent.Id -eq -1308977461){$ze.RemoveAt($k);$zp_x++}}
foreach($q in $ze){if([object]::ReferenceEquals($q.Source.Internal,$zp_h) -and $q.SourceEvent.Id -eq -1308977461 -and $q.TargetEvent.Id -eq $ids9['T3457GunFire']){$zp_e++}}
if($zp_e -ne 1 -or $zp_x -lt 3){throw "gunfire/recoil detach $zp_e $zp_x"}
$zp_ap=0;for($k=$pc.Count-1;$k -ge 0;$k--){$q=$pc[$k];if([object]::ReferenceEquals($q.Target.Internal,$zp_w) -and [int]$q.TargetFieldId -eq (Hx 0x000817e0L)){$pc.RemoveAt($k);$zp_ap++}}
if($zp_ap -ne 1){throw "trigger aim gate $zp_ap"}
# v0.5710 slot 5: the stock Putilov trigger emits GunFire; an event splitter feeds two delays, heavy AT grenade at 0 s and light AT grenade at 0.25 s
# both grenade projectiles are own copies in the T-3457 bundle, the Putilov grenade mesh asset and resource join the bundle as well; 10 s cooldown
function ZG-Find($eb,$tn){$r=@($eb.Objects|?{$_.GetType().Name -eq $tn});if($r.Count -ne 1){throw "grenade $tn $($r.Count)"};return $r[0]}
function ZG-Ptr($p){if("$($p.Type)" -ne 'External'){throw 'grenade ptr'};$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$p.External.FileGuid;$r.ClassGuid=$p.External.ClassGuid;return [FrostySdk.Ebx.PointerRef]::new($r)}
function ZG-Clone($src,$dst){
 $eb=Copy-Ebx $src $dst
 foreach($o in $eb.Objects){
  if([object]::ReferenceEquals($o,$eb.RootObject)){continue}
  $gh=$o.GetInstanceGuid();if($gh.ExportedGuid -ne [guid]::Empty){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),[int]$gh.InternalId))}
 }
 return $eb
}
# v0.5715 slot 5 uses stock ATGrenade_Projectile_Putilov (heavy, 5s, grenade5) and No2grenade (light, 2.5s, grenade8) directly so server+client grenade sim & warning icons replicate identically to Putilov
$zg_h=$am.GetEbx('Gameplay/Gadgets/Assault/ATGrenade/ATGrenade_Projectile_Putilov')
$gh_g=ZG-Find $zg_h 'GrenadeEntityData';$gh_e=ZG-Find $zg_h 'VeniceExplosionEntityData'
if($gh_g.HudIndicatorIcon -ne 'grenade5' -or !$gh_g.ShowHudIndicator -or $gh_g.TimeToLive -ne 5 -or $gh_e.BlastDamage -ne 100 -or $gh_e.BlastRadius -ne 6){throw 'heavy at projectile'}
$gh_rt=$zg_h.RootObject.GetInstanceGuid().ExportedGuid
[void]$am.GetEbxEntry('Gameplay/Gadgets/Assault/ATGrenade/ATGrenade_Projectile_Putilov').AddToBundle($bid)
$script:zg_h=$zg_h
$zg_m='gameplay/gadgets/assault/atgrenade/atgrenade_projectile_putilov_Mesh'
$gm_e=$am.GetEbxEntry($zg_m);$gm_r=$am.GetResEntry($zg_m)
if(!$gm_e -or !$gm_r){throw 'heavy at mesh'}
[void]$gm_e.AddToBundle($bid);[void]$gm_r.AddToBundle($bid)
$zg_l=$am.GetEbx('Gameplay/Gadgets/Grenades/No2Grenade_AT/No2grenade')
$gl_g=ZG-Find $zg_l 'GrenadeEntityData';$gl_e=ZG-Find $zg_l 'VeniceExplosionEntityData'
if(!$gl_g.ShowHudIndicator -or $gl_g.TimeToLive -ne 2.5 -or $gl_e.BlastDamage -ne 80 -or [Math]::Abs($gl_e.BlastRadius-5.4) -gt 1e-4){throw 'light at projectile'}
$gl_rt=$zg_l.RootObject.GetInstanceGuid().ExportedGuid
[void]$am.GetEbxEntry('Gameplay/Gadgets/Grenades/No2Grenade_AT/No2grenade').AddToBundle($bid)
$script:zg_l=$zg_l
function ToWRef($x,$wf){$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$x.FileGuid;$r.ClassGuid=$wf.GetInstanceGuid().ExportedGuid;return [FrostySdk.Ebx.PointerRef]::new($r)}
$zu_src='Gameplay/Vehicles/common/EquipmentData/Vehicle_Equipment_1_Universal_Trigger'
$zu=Copy-Ebx $zu_src 'Gameplay/Vehicles/Custom_T3457/T3457_ATGrenade_Trigger_Firing'
foreach($o in $zu.Objects){
 if([object]::ReferenceEquals($o,$zu.RootObject)){continue}
 $gh=$o.GetInstanceGuid();if($gh.ExportedGuid -ne [guid]::Empty){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),[int]$gh.InternalId))}
}
$zu_f=@($zu.Objects|?{$_.GetType().Name -eq 'FiringFunctionData'});$zu_wf=$zu.RootObject.Data.Internal
if($zu_f.Count -ne 1 -or $zu_wf.GetType().Name -ne 'WeaponFiringData'){throw 'at trigger'}
$zu_ff=$zu_f[0]
if(!$zu_ff.IsPassiveWeapon -or [uint32]$zu_ff.FireLogic.FireInputAction -ne 1942541400L -or $zu_ff.FireLogic.ReloadInfoArray[0].ReloadTime -ne 10 -or $zu_ff.Ammo.MagazineCapacity -ne 1){throw 'trigger stock'}
$zu_ff.FireLogic.FireInputAction=[uint32]871087121
if([uint32]$zu_ff.FireLogic.FireInputAction -ne 871087121 -or $zu_ff.FireLogic.ReloadInfoArray[0].ReloadTime -ne 10 -or $zu_ff.Ammo.MagazineCapacity -ne 1 -or !$zu_ff.IsPassiveWeapon){throw 'trigger values'}
$null=Add-NewAsset $zu @($bid)
$script:zu=$zu
$zp_w.WeaponFiring=ToWRef $zu $zu_wf
$zp_w.DamageGiverName='Impact';$zp_w.ImpulseStrength=[single]0;$zp_w.SoundsEnabledTunguskaHack=$true
# throw point: above the turret roof on the gun pitch bone, along the sight line (numbers in the 0.86 frame, scaled with the car)
function Set-Throw($w){
 $m=[Activator]::CreateInstance($w.Transform.GetType())
 $m.right.x=[single]1;$m.right.y=[single]0;$m.right.z=[single]0
 $m.up.x=[single]0;$m.up.y=[single]1;$m.up.z=[single]0
 $m.forward.x=[single]0;$m.forward.y=[single]0;$m.forward.z=[single]1
 $m.trans.x=[single]0.15;$m.trans.y=[single]0.71165;$m.trans.z=[single](-0.3895)
 $w.Transform=$m
 if([Math]::Abs($w.Transform.trans.x-0.15) -gt 1e-4 -or [Math]::Abs($w.Transform.trans.y-0.71165) -gt 1e-4 -or [Math]::Abs($w.Transform.trans.z+0.3895) -gt 1e-4 -or $w.Transform.forward.y -ne 0 -or $w.Transform.forward.z -ne 1 -or $w.Transform.up.y -ne 1 -or $w.Transform.up.z -ne 0){throw 'throw transform'}
}
Set-Throw $zp_w
$pu=$am.GetEbx('Gameplay/Vehicles/RU_PutilovGarford/RU_PutilovGarford')
$pu_sp=[TreeIx]::Pick($pu,'EventSplitterEntityData',578)
$pu_dl=[TreeIx]::Pick($pu,'DelayEntityData',548)
$pu_fp=[TreeIx]::Pick($pu,'FireProjectileEntityData',160)
$pu_tq=[TreeIx]::Pick($pu,'TransformQueryEntityData',381)
$pu_tm=@($pu.Objects|?{try{$_.GetType().Name -eq 'TransformMultiplierEntityData' -and "$($_.Realm)" -eq 'Realm_ClientAndServer'}catch{$false}})[0]
if(!$pu_sp -or !$pu_dl -or !$pu_fp -or !$pu_tq -or !$pu_tm){throw 'putilov chain templates'}
function ZG-Node($src,$k){
 $o=[TreeIx]::Dup($src)
 $o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $o.Flags=[uint32]($o.Flags+7919*$k)
 $vehicle.AddObject($o,$false)
 $entity.Components.Add([FrostySdk.Ebx.PointerRef]::new([object]$o))
 return $o
}
$zg_k=0
$zg_sp=ZG-Node $pu_sp (++$zg_k)
$zg_dh=ZG-Node $pu_dl (++$zg_k);$zg_dl=ZG-Node $pu_dl (++$zg_k)
$zg_fh=ZG-Node $pu_fp (++$zg_k);$zg_fl=ZG-Node $pu_fp (++$zg_k)
$zg_tq=ZG-Node $pu_tq (++$zg_k)
$zg_tm=ZG-Node $pu_tm (++$zg_k)
$zg_dh.Delay=[single]0.15;$zg_dl.Delay=[single]0.35
foreach($d in $zg_dh,$zg_dl){$d.Realm='Realm_ClientAndServer';$d.TimeDeltaType='TimeDeltaType_World';$d.RemoveDuplicateEvents=$true}
$zg_tq.Realm='Realm_ClientAndServer';$zg_tq.UseCachedWorldTransform=$true;$zg_tq.AlwaysEnabled=$true
$zg_tm.Realm='Realm_ClientAndServer'
# throw transform follows live crosshair aim from AimPrefab_T3457 (unclamped yaw+pitch on ClientAndServer) at Speed=24 m/s with +4 deg loft so grenades land near the crosshair
$tm_s=[single]0.0697565;$tm_c=[single]0.9975641
$tm_m=[Activator]::CreateInstance($zg_tm.In1.GetType())
$tm_m.right.x=[single]1;$tm_m.right.y=[single]0;$tm_m.right.z=[single]0
$tm_m.up.x=[single]0;$tm_m.up.y=$tm_c;$tm_m.up.z=[single](-$tm_s)
$tm_m.forward.x=[single]0;$tm_m.forward.y=$tm_s;$tm_m.forward.z=$tm_c
$tm_m.trans.x=[single]0;$tm_m.trans.y=[single](0.80*$kz);$tm_m.trans.z=[single](-0.35*$kz)
$zg_tm.In1=$tm_m
if([Math]::Abs($zg_tm.In1.trans.y-0.80*$kz) -gt 1e-4 -or [Math]::Abs($zg_tm.In1.forward.y-$tm_s) -gt 1e-4 -or !$zg_tq.AlwaysEnabled){throw 'grenade throw transform'}
function ZG-Param($fp,$file,$root){
 $fp.Realm='Realm_ClientAndServer'
 $pd=[TreeIx]::Dup($fp.FireProjectileData)
 $pd.Speed=[single]24
 $r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$file;$r.ClassGuid=$root
 $pd.ProjectileBlueprint=[FrostySdk.Ebx.PointerRef]::new($r)
 $pd.ProjectileData=[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef])
 $pd.UnlockAssetGuid=[guid]::Empty;$pd.HasUnlockAssetGuid=$false;$pd.SpawnVisualAtWeaponBone=$false
 $list=[Activator]::CreateInstance($fp.FireProjectileDataList.GetType())
 $fp.FireProjectileDataList=$list
 $fp.FireProjectileData=$pd
 $fp.Index=-1
 if($fp.FireProjectileDataList.Count -ne 0 -or $fp.Index -ne -1 -or $fp.FireProjectileData.Speed -ne 24 -or "$($fp.FireProjectileData.ProjectileBlueprint.Type)" -ne 'External' -or $fp.FireProjectileData.ProjectileBlueprint.External.FileGuid -ne $file -or $fp.FireProjectileData.ProjectileBlueprint.External.ClassGuid -ne $root -or "$($fp.FireProjectileData.ProjectileData.Type)" -ne 'Null'){throw 'fire projectile param'}
}
ZG-Param $zg_fh $zg_h.FileGuid $gh_rt
ZG-Param $zg_fl $zg_l.FileGuid $gl_rt
$zg_zk=$null
foreach($o in [TreeIx]::Kind([TreeIx]::All($entity),'DiceShooterVehicleEntryComponentData')){$v=[TreeIx]::Get($o,'NumberOfStances');if($v -ne $null -and [int]$v -eq 2){$zg_zk=$o;break}}
if(!$zg_zk){throw 'grenade owner entry'}
$pu_lc=$null;$pu_pc=$null;$pu_ec=$null;$pu_glc=$null
foreach($q in $pu.RootObject.LinkConnections){
 if([int]$q.SourceFieldId -eq 1924866442 -and $q.Source.Internal.GetType().Name -eq 'TransformQueryEntityData' -and $q.Target.Internal.GetType().Name -eq 'BoneComponentData'){$pu_lc=$q}
 if([int]$q.SourceFieldId -eq -2085142687 -and $q.Source.Internal.GetType().Name -eq 'FireProjectileEntityData'){$pu_glc=$q}
}
foreach($q in $pu.RootObject.PropertyConnections){
 if([int]$q.SourceFieldId -eq 1849681172 -and $q.Source.Internal.GetType().Name -eq 'TransformQueryEntityData' -and $q.Target.Internal.GetType().Name -eq 'TransformMultiplierEntityData' -and $q.Flags -eq 1){$pu_pc=$q;break}
}
if(!$pu_pc -or $pu_pc.Flags -ne 1){throw 'pu_pc ClientAndServer flag'}
foreach($q in $pu.RootObject.EventConnections){
 if([int]$q.SourceEvent.Id -eq -1308977461 -and [int]$q.TargetEvent.Id -eq 1723395486 -and $q.Source.Internal.GetType().Name -eq 'WeaponComponentData'){$pu_ec=$q}
}
if(!$pu_lc -or !$pu_pc -or !$pu_ec -or !$pu_glc){throw 'putilov connection templates'}
$apGuid=$am.GetEbxEntry('Gameplay/Vehicles/Custom_T3457/AimPrefab_T3457').Guid
$apRef=@($vehicle.Objects|?{try{$_.GetType().Name -eq 'LogicPrefabReferenceObjectData' -and $_.Blueprint.External.FileGuid -eq $apGuid}catch{$false}})
if($apRef.Count -ne 1){throw "aim prefab $($apRef.Count)"};$apRef=$apRef[0]
$zc_cam0=$null;foreach($r in $zc_pit.Components){if($r.Type -eq 'Internal' -and $r.Internal.GetType().Name -eq 'CameraComponentData'){$zc_cam0=$r.Internal;break}}
if(!$zc_cam0 -or [Math]::Abs($zc_cam0.Transform.trans.z-0.40) -gt 0.01){throw 'pitch camera'}
$zlc=[TreeIx]::Dup($pu_lc)
$zlc.Source=[FrostySdk.Ebx.PointerRef]::new([object]$zg_tq);$zlc.Target=[FrostySdk.Ebx.PointerRef]::new([object]$zc_cam0)
$zlc.SourceFieldId=[int]1924866442;$zlc.TargetFieldId=0
$zlc.SourceField='0x72bb218a'
$zlc.TargetField='0x00000000'
$vehicle.RootObject.LinkConnections.Add($zlc)
function ZG-PC($src,$sf,$target,$tf){
 $q=[TreeIx]::Dup($pu_pc)
 $q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$src);$q.SourceFieldId=[int]$sf;$q.SourceField='0x{0:x8}' -f [int]$sf
 $q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$target);$q.TargetFieldId=[int]$tf;$q.TargetField='0x{0:x8}' -f [int]$tf
 $vehicle.RootObject.PropertyConnections.Add($q)
}
ZG-PC $apRef 0x3d411ae9 $zg_tm 0x0b87d370
foreach($fp in $zg_fh,$zg_fl){ZG-PC $zg_tm 0x0b87df4b $fp 0x249d951a;ZG-PC $zg_tm 0x0b87df4b $fp 0x31b1e36e}
foreach($fp in $zg_fh,$zg_fl){
 $q=[TreeIx]::Dup($pu_glc)
 $q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$fp)
 $q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$zg_zk)
 $q.SourceFieldId=[int](-2085142687);$q.TargetFieldId=0
 $q.SourceField='0x83b73f61'
 $q.TargetField='0x00000000'
 $vehicle.RootObject.LinkConnections.Add($q)
}
function ZG-EC($src,$se,$tgt,$te){
 $q=[TreeIx]::Dup($pu_ec)
 $q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$src)
 $q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$tgt)
 foreach($z in @(,@('SourceEvent',$se))+@(,@('TargetEvent',$te))){
  $a=[TreeIx]::Dup([TreeIx]::Get($q,$z[0]))
  [TreeIx]::Set($a,'Id',([int]$z[1]))
  if($a.GetType().GetProperty('Name')){$a.Name='0x{0:x8}' -f [int]$z[1]}
  [TreeIx]::Set($q,$z[0],$a)
  if([int][TreeIx]::Get([TreeIx]::Get($q,$z[0]),'Id') -ne [int]$z[1]){throw 'event spec'}
 }
 if("$($q.TargetType)" -ne 'EventConnectionTargetType_ClientAndServer'){throw 'event replay'}
 $vehicle.RootObject.EventConnections.Add($q)
}
ZG-EC $zp_w -1308977461 $zg_sp 1723395486
ZG-EC $zg_sp -137490305 $zg_tq 1019440090
ZG-EC $zg_sp -137490305 $zg_dh 5862146
ZG-EC $zg_sp -137490305 $zg_dl 5862146
ZG-EC $zg_dh 193453899 $zg_fh 2088671869
ZG-EC $zg_dl 193453899 $zg_fl 2088671869
$zg_sfTpl=@($ze|?{[object]::ReferenceEquals($_.Source.Internal,$zp_h) -and $_.SourceEvent.Id -eq -1308977461 -and $_.TargetEvent.Id -eq $ids9['T3457GunFire']})
if($zg_sfTpl.Count -ne 1){throw 'grenade sound template'}
$sq=[TreeIx]::Dup($zg_sfTpl[0]);$sq.Source=[FrostySdk.Ebx.PointerRef]::new([object]$zg_sp);$sa=[TreeIx]::Dup($sq.SourceEvent);$sa.Id=[int](-137490305);$sa.Name='0xf7ce107f';$sq.SourceEvent=$sa;$ta=[TreeIx]::Dup($sq.TargetEvent);$ta.Id=[int]$ids9['T3457GrenadeThrow'];$ta.Name='0x{0:x8}' -f [int]$ids9['T3457GrenadeThrow'];$sq.TargetEvent=$ta;$ze.Add($sq)
# the skill's unlock holder leaves the stance filter and hangs on the gun pitch bone, so key 5 works in both stances and follows the sight line
$zp_g=XaUnlock 'ZiS4_CA_Firing';$zp_c=XaUnlock 'ZiS4_HE_Firing'
$zp_fl=@([TreeIx]::Kind($zp_b,'StanceFilterComponentData'));$zp_mg=$null;$zp_heflt=$null
foreach($f in $zp_fl){foreach($c in $f.Components){
 if([object]::ReferenceEquals($c.Internal,$zp_g)){$zp_mg=$f}
 if([object]::ReferenceEquals($c.Internal,$zp_c)){$zp_heflt=$f}}}
if(!$zp_mg -or !$zp_heflt -or $zp_mg.Components.Count -ne 2 -or $zp_heflt.Components.Count -ne 1){throw 'stance filters'}
if($zp_mg.ValidStances.Count -ne 1 -or $zp_mg.ValidStances[0] -ne 1 -or $zp_heflt.ValidStances.Count -ne 1 -or $zp_heflt.ValidStances[0] -ne 0){throw 'stance values'}
$zp_gr=$null;for($k=0;$k -lt $zp_mg.Components.Count;$k++){if([object]::ReferenceEquals($zp_mg.Components[$k].Internal,$zp_g)){$zp_gr=$zp_mg.Components[$k];$zp_mg.Components.RemoveAt($k);break}}
if(!$zp_gr){throw 'skill holder'}
$xt_ch.Components.Add($zp_gr)
$zp_g.UnlockIdentifier=$zp_u.RootObject.Identifier;$zp_g.UnlockAssetGuid=$zp_u.RootInstanceGuid
if($zp_g.UnlockIdentifier -ne $zp_u.RootObject.Identifier -or $zp_g.Components.Count -ne 1 -or $zp_mg.Components.Count -ne 1){throw 'skill holder set'}
$m=[Activator]::CreateInstance($zp_g.Transform.GetType());$m.right.x=[single]1;$m.up.y=[single]1;$m.forward.z=[single]1;$zp_g.Transform=$m
$zp_a=[TreeIx]::All($entity);$zp_m=[TreeIx]::Moved($zp_b,$zp_a,'PartComponentData');"ap tree $($zp_b.Count) -> $($zp_a.Count) parts moved $zp_m";if($zp_a.Count -ne $zp_b.Count+7 -or @([TreeIx]::Kind($zp_b,'PartComponentData')).Count -ne @([TreeIx]::Kind($zp_a,'PartComponentData')).Count){throw 'ap tree'}
foreach($n in 'ClientRuntimeComponentCount','ServerRuntimeComponentCount','ClientRuntimeTransformationCount','ServerRuntimeTransformationCount'){$was=$entity.$n;if($was -ne @{ClientRuntimeComponentCount=188;ServerRuntimeComponentCount=169;ClientRuntimeTransformationCount=150;ServerRuntimeTransformationCount=130}[$n]){throw "count $n $was"};"$n stays $was"}
# own key tables (stock tables stay as they are): key 5 -> select item 5 -> action 871087121, the skill's direct fire action
Add-Type -TypeDefinition 'using System;using System.Reflection;public static class Ry{public static object Get(object o,string n){return o.GetType().GetProperty(n,BindingFlags.Public|BindingFlags.Instance).GetValue(o,null);}public static System.Collections.IList Direct(System.Collections.IEnumerable l){foreach(var o in l)if(o.GetType().Name.EndsWith("EntryComponentData")){var p=o.GetType().GetProperty("DirectStanceSwitches");if(p==null)continue;var q=p.GetValue(o,null) as System.Collections.IList;if(q!=null&&q.Count==2)return q;}return null;}public static void Set(object o,string n,object v){var p=o.GetType().GetProperty(n,BindingFlags.Public|BindingFlags.Instance);p.SetValue(o,v,null);}}'
$zi_n='Gameplay/Input/InputConcepts_Tank';$zi=Copy-Ebx $zi_n 'Gameplay/Input/InputConcepts_T3457_Tank5';$zi.RootObject.Identifier=Get-PlainHash 'InputConcepts_T3457_Tank5';$zi_x=$am.GetEbx($zi_n)
if([object]::ReferenceEquals($zi.RootObject,$zi_x.RootObject)){throw 'shared key table'}
$zi_a=@($zi_x.Objects|?{$_.GetType().Name -eq 'InputActionsData' -and "$($_.ConceptIdentifier)" -eq 'ConceptSelectInventoryItem2'});if($zi_a.Count -ne 1){throw 'key template'};$zi_a=$zi_a[0]
$zi_k=$zi_a.InputActions[0].Internal;if($zi_k.GetType().Name -ne 'KeyboardInputActionData' -or "$($zi_k.Key)" -ne 'IDK_2'){throw 'key row'}
if(@($zi.Objects|?{$_.GetType().Name -eq 'KeyboardInputActionData' -and "$($_.Key)" -eq 'IDK_5'}).Count){throw 'key 5 taken'}
$zi_k.Key=[Enum]::Parse($zi_k.Key.GetType(),'IDK_5');$zi_a.ConceptIdentifier=[Enum]::Parse($zi_a.ConceptIdentifier.GetType(),'ConceptSelectInventoryItem5')
while($zi_a.InputActions.Count -gt 1){$zi_a.InputActions.RemoveAt(1)}
$zi_m=@($zi.Objects|?{$_.GetType().Name -eq 'EntryInputActionMapData'}|?{@($_.Actions|?{"$($_.Internal.ConceptIdentifier)" -eq 'ConceptSelectInventoryItem2'}).Count});if($zi_m.Count -ne 25){throw 'key map'}
foreach($o in $zi_k,$zi_a){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$zi.AddObject($o,$false)}
foreach($o in $zi_m){$o.Actions.Add([FrostySdk.Ebx.PointerRef]::new([object]$zi_a));if($o.Actions.Count -ne 41){throw 'key rows'}};Add-NewAsset $zi @($bid)
$zj_n='Gameplay/Input/DefaultVehicleInputMapping';$zj=Copy-Ebx $zj_n 'Gameplay/Input/VehicleInputMapping_T3457_Tank5';$zj_x=$am.GetEbx($zj_n)
$zj_a=@($zj_x.Objects|?{"$($_.ConceptIdentifier)" -eq 'ConceptSelectInventoryItem2'});if($zj_a.Count -ne 1 -or $zj_a[0].ActionIdentifier -ne 871087120){throw 'mapping row'};$zj_a=$zj_a[0]
$zj_a.ConceptIdentifier=[Enum]::Parse($zj_a.ConceptIdentifier.GetType(),'ConceptSelectInventoryItem5');$zj_a.ActionIdentifier=871087121
$zj_l=$zj.RootObject.Data.Internal.Mappings;if($zj_l.Count -ne 47){throw 'mapping list'}
$zj_a.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$zj.AddObject($zj_a,$false);$zj_l.Add([FrostySdk.Ebx.PointerRef]::new([object]$zj_a));if($zj_l.Count -ne 48){throw 'mapping added'};Add-NewAsset $zj @($bid)
$zk=$zg_zk;if([object]::ReferenceEquals($zk,$null) -or [Ry]::Get($zk,'NumberOfStances') -ne 2){throw 'stances'}
[Ry]::Set($zk,'InputConceptDefinition',(New-Ref $zi));$zj_r=[FrostySdk.IO.EbxImportReference]::new();$zj_r.FileGuid=$zj.FileGuid;$zj_r.ClassGuid=$zj.RootObject.Data.Internal.GetInstanceGuid().ExportedGuid
$zj_w=[Ry]::Get($zk,'InputMapping').External.ClassGuid;if($zj_r.ClassGuid -ne $zj_w -or $zj_r.ClassGuid -eq $zj.RootInstanceGuid){throw 'mapping must point at the inner data'}
[Ry]::Set($zk,'InputMapping',[FrostySdk.Ebx.PointerRef]::new($zj_r))
$zp_z=$am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Primary_37mm');if($zp_c.UnlockAssetGuid -ne $zp_z.RootInstanceGuid -or $zp_c.UnlockIdentifier -ne $zp_z.RootObject.Identifier){throw 'unlock guid convention'}
$zp_c.UnlockAssetGuid=$zh_u.RootInstanceGuid;$zp_c.UnlockIdentifier=$zh_u.RootObject.Identifier;if($zp_c.UnlockIdentifier -ne $zh_u.RootObject.Identifier){throw 'main unlock'}
# explicit key actions -> the two stances, same layout as the stock horse seat; key 5 no longer switches stance, it fires the skill
$zd_h=$null;foreach($e in @($am.EnumerateEbx()|?{$_.Type -eq 'VehicleBlueprint' -and $_.Name -match '/Horse$'})){$q=[Ry]::Direct($am.GetEbx($e.Name).Objects);if($q){$zd_h=$q;"stance template $($e.Name)"}};if(!$zd_h){throw 'stance template'}
$zd=[Ry]::Get($zk,'DirectStanceSwitches');if($zd.Count -ne 0){throw 'stance switches'}
$zd_s=@(@(871087123,0),@(871087120,1))
foreach($k in $zd_s){$x=[TreeIx]::Dup($zd_h[0]);$x.Inputs=[Activator]::CreateInstance($zd_h[0].Inputs.GetType());$x.Inputs.Add([Convert]::ChangeType($k[0],$zd_h[0].Inputs[0].GetType()));$x.Stance=$k[1];$zd.Add($x)}
$zd=[Ry]::Get($zk,'DirectStanceSwitches');if($zd.Count -ne 2){throw 'stance rows'};for($k=0;$k -lt 2;$k++){if($zd[$k].Inputs.Count -ne 1 -or $zd[$k].Inputs[0] -ne $zd_s[$k][0] -or $zd[$k].Stance -ne $zd_s[$k][1]){throw 'stance row'}}
if($zd_h[0].Inputs[0] -ne 871087123 -or $zd_h[1].Stance -ne 1){throw 'horse changed'}
# the old HE and case-shot guns no longer trade a round with each other; the skill has its own firing data and ammo
$ze=$vehicle.RootObject.EventConnections;$ze_n=0
for($k=$ze.Count-1;$k -ge 0;$k--){$s=$ze[$k].Source.Internal;$t=$ze[$k].Target.Internal;if((([object]::ReferenceEquals($s,$zp_h) -and [object]::ReferenceEquals($t,$zp_w)) -or ([object]::ReferenceEquals($s,$zp_w) -and [object]::ReferenceEquals($t,$zp_h))) -and $ze[$k].TargetEvent.Id -eq 1222033723){$ze.RemoveAt($k);$ze_n++}}
if($ze_n -ne 1){throw "shared ammo $ze_n"}
# v0.5708 crosshair: the never fitted 75 mm gate follows the slot 1 AP stance (stance 0) and the slot 1 main unlock
$zx_f=Hx 0x3c3b59d3L;$zx_u=Hx 0x0fd24d0eL;$zx_o=@();$zx_n=0
foreach($h in [TreeIx]::Kind($zp_a,'BFUnlockComponentData')){if([uint32]$h.UnlockIdentifier -eq 3910360921L){$zx_o+=$h}}
$zx_g=$null;foreach($q in $pc){if($q.SourceFieldId -eq $zx_u){foreach($h in $zx_o){if([object]::ReferenceEquals($q.Source.Internal,$h) -and $q.Target.Internal.GetType().Name -eq 'AndEntityData'){if($zx_g){throw 'two 75 gates'};$zx_g=$q.Target.Internal}}}}
if(!$zx_g){throw '75 gate'}
foreach($q in $pc){if([object]::ReferenceEquals($q.Target.Internal,$zx_g)){
 if($q.SourceFieldId -eq $zx_f -and [object]::ReferenceEquals($q.Source.Internal,$zp_mg)){$q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$zp_heflt);$zx_n++}
 elseif($q.SourceFieldId -eq $zx_u){$q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$zp_c);$zx_n+=10}else{throw 'gate input'}}}
$zx_t=@();foreach($q in $pc){if([object]::ReferenceEquals($q.Source.Internal,$zx_g)){$zx_t+=$q.Target.Internal.GetType().Name}}
if($zx_n -ne 11 -or "$zx_t" -ne 'OrEntityData'){throw "ap crosshair $zx_n $zx_t"}
"ap kit: stances $([Ry]::Get($zk,'NumberOfStances')) mapping $($zj_l.Count) weapons 1 cooldown 10"
# turret durability 400 -> 425
$xd=@();foreach($o in $vehicle.Objects){try{if($o.GetType().Name -eq 'AngleDamageEntityData' -and $o.MaxHealth -eq 400){$xd+=$o}}catch{}};if($xd.Count -ne 1){throw 'turret durability'}
$xd_t=@();foreach($q in $vehicle.RootObject.LinkConnections){if([object]::ReferenceEquals($q.Source.Internal,$xd[0])){$o=$q.Target.Internal;if($o.GetType().Name -eq 'PartComponentData'){$xd_t+=[int]$o.HealthStates[0].Internal.PartIndex}}}
"turret damage parts $($xd_t -join ',')";if($xd_t -notcontains 31){throw 'not the turret'};$xd[0].MaxHealth=425
$xaft=[TreeIx]::All($entity);"v0.5708 kit tree $($xb_before.Count) -> $($xaft.Count) parts moved $([TreeIx]::Moved($xb_before,$xaft,'PartComponentData'))"
"v0.5708 kit done"
}
