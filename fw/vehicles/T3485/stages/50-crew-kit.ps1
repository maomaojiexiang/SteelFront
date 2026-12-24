# crew kit: HE, track repair, smoke, AP on key 5, reload rules, turret durability
# ---- v0.45 crew kit: stronger slower HE, own track repair, four smoke grenades thrown from the turret
Add-Type -TypeDefinition @"
using System;using System.Collections;using System.Collections.Generic;using System.Reflection;
public static class TreeIx{
 static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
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
$xb_w=@{};$xb_cb=$null
foreach($o in [TreeIx]::Kind($xb_before,'WeaponComponentData')){$xb_w[$am.GetEbxEntry($o.WeaponFiring.External.FileGuid).Name.Split('/')[-1]]=$o};$xb_cb=[TreeIx]::Kind($xb_before,'ChildBarrelComponentData')[0]
function XaUnlock($n){$w=$xb_w[$n];if(!$w){throw "weapon $n"};foreach($h in [TreeIx]::Kind($xb_before,'BFUnlockComponentData')){foreach($r in $h.Components){if([object]::ReferenceEquals($r.Internal,$w)){return $h}}};throw "unlock $n"}
# repair: 30 s, 320 hp through its own interface field (the driver repair keeps 200)
$xr_i=$vehicle.RootObject.Interface.Internal;$xr_f=$null;foreach($f in $xr_i.Fields){if([int]$f.Id -eq (Hx 0xf79143d7L)){$xr_f=$f}}
if($xr_f.Value -ne 'Float32 200'){throw 'repair field'}
$xr_n=[TreeIx]::Dup($xr_f);$xr_n.Id=Get-Id32 'T3485TrackRepairHealth';$xr_s='0x{0:x8}' -f $xr_n.Id;$xr_n.Name=$xr_s;if($xr_n.Id -ne (Get-Id32 'T3485TrackRepairHealth')){throw 'repair id'};$xr_n.Value='Float32 320';$xr_i.Fields.Add($xr_n);$xr_c=0
foreach($q in $pc){if($q.SourceFieldId -eq (Hx 0xf79143d7L) -and $q.TargetFieldId -eq (Hx 0xb5380fbfL)){$q.SourceFieldId=$xr_n.Id;$q.SourceField=$xr_s;if($q.SourceFieldId -ne $xr_n.Id){throw 'repair source'};$xr_c++}}
if($xr_c -ne 1 -or $xr_f.Value -ne 'Float32 200'){throw 'repair wiring'}
function XaFire($w,$name,$block){
 $x=Copy-Ebx $am.GetEbxEntry($w.WeaponFiring.External.FileGuid).Name ('Gameplay/Vehicles/Custom_T3485/'+$name);$n=0
 foreach($o in $x.Objects){if($o.GetType().Name -eq 'FiringFunctionData'){& $block $o;$n++}};if($n -ne 1){throw "fire $name"}
 $in=$x.RootObject.Data.Internal;if($in.GetType().Name -ne 'WeaponFiringData' -or $in.GetInstanceGuid().ExportedGuid -ne $w.WeaponFiring.External.ClassGuid){throw "inner $name"}
 $null=Add-NewAsset $x @($bid);$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$x.FileGuid;$r.ClassGuid=$w.WeaponFiring.External.ClassGuid;$w.WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($r)}
XaFire $xb_w['Vehicle_Equipment_1_TrackRepair_Trigger'] 'TrackRepair_Trigger_T3485' {param($o) $a=$o.FireLogic.ReloadInfoArray;if($a.Count -ne 1 -or $a[0].ReloadTime -ne 15){throw 'repair time'};$q=$a[0];$q.ReloadTime=30;$a[0]=$q}
# v0.47 the projectile is a copy of the stock hand smoke grenade: its own bounce logic sets it off on the first contact
$xs_o='Gameplay/Vehicles/common/EquipmentData/SmokeDeployer_Projectile';$xs_g=$am.GetEbxEntry($xs_o).Guid;$xs_rt=$am.GetEbx($xs_o).RootInstanceGuid
$xs_og=$null;foreach($o in $am.GetEbx($xs_o).Objects){if($o.GetType().Name -eq 'GrenadeEntityData'){$xs_og=$o.GetInstanceGuid().ExportedGuid}}
$xs=Copy-Ebx 'Gameplay/Gadgets/Grenades/Smoke/SmokeGrenade_Projectile' 'Gameplay/Vehicles/Custom_T3485/SmokeGrenade_T3485';$xs_e=$null;$xs_d=$null
foreach($o in $xs.Objects){if($o.GetType().Name -eq 'GrenadeEntityData'){$xs_e=$o};if($o.GetType().Name -eq 'InterfaceDescriptorData'){$xs_d=$o}}
if($xs_e.TimeToLive -ne 20 -or $xs_d.Fields.Count -ne 1 -or $xs_d.Fields[0].Value -ne 'Float32 0.15'){throw 'smoke grenade'}
$xs_e.TimeToLive=4;$xs_e.CollisionSpeedMultiplier=.1;$xs_d.Fields[0].Value='Float32 0';if($xs_d.Fields[0].Value -ne 'Float32 0'){throw 'smoke delay'}
$null=Add-NewAsset $xs @($bid)
$xs_ig=$xs_e.GetInstanceGuid().ExportedGuid
XaFire $xb_w['Vehicle_Equipment_2_Smoke_Deploy'] 'Smoke_Launcher_T3485' {param($o)
 $s=$o.Shot;if($s.ProjectileData.External.ClassGuid -ne $xs_og -or $s.Projectile.External.ClassGuid -ne $xs_rt){throw 'smoke shot'}
 $r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$xs.FileGuid;$r.ClassGuid=$xs_ig;$s.ProjectileData=[FrostySdk.Ebx.PointerRef]::new($r);$s.Projectile=New-Ref $xs
 $s.InitialSpeed.x=0;$s.InitialSpeed.y=0;$s.InitialSpeed.z=15;$s.NumberOfBulletsPerBurst=4;$o.Ammo.MagazineCapacity=4
 $o.Sound=[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef]);if("$($o.Sound.Type)" -ne 'Null'){throw 'smoke sound'}
 $l=$o.FireLogic;$l.FireLogicType=[Enum]::Parse($l.FireLogicType.GetType(),'fltBurstFire');$l.RateOfFire=900;$l.RateOfFireForBurst=900;$l.HoldAndRelease.MaxPowerModifier=1;$l.HoldAndRelease.PowerIncreasePerSecond=0
 if($o.Shot.InitialSpeed.z -ne 15 -or $o.Ammo.MagazineCapacity -ne 4 -or "$($o.FireLogic.FireLogicType)" -ne 'fltBurstFire' -or $l.ReloadInfoArray[0].ReloadTime -ne 32){throw 'smoke values'}}
# v0.50 back to one launcher, four barrels side by side 1.4 m apart (barrel angle has no effect in game)
$xs_w=$xb_w['Vehicle_Equipment_2_Smoke_Deploy'];$xs_u=XaUnlock 'Vehicle_Equipment_2_Smoke_Deploy';$xs_k=0
if($xs_w.Components.Count -ne 0 -or !$xs_w.SequentialFiring){throw 'smoke barrels'}
foreach($v in @(@(1,0,0,0,1,0,0,0,1,-2.1,.55,.45),@(1,0,0,0,1,0,0,0,1,-.7,.55,.45),@(1,0,0,0,1,0,0,0,1,.7,.55,.45),@(1,0,0,0,1,0,0,0,1,2.1,.55,.45))){
 $b=[TreeIx]::Dup($xb_cb);$m=[Activator]::CreateInstance($xb_cb.Transform.GetType());$k=0
 foreach($ax in 'right','up','forward','trans'){foreach($xyz in 'x','y','z'){$m.$ax.$xyz=[single]$v[$k++]}}
 $b.Transform=$m;$b.AlignTransform=[TreeIx]::Dup($xb_cb.AlignTransform);$b.Flags=[uint32]($xb_cb.Flags+7919*(++$xs_k))
 $b.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$vehicle.AddObject($b,$false);$xs_w.Components.Add([FrostySdk.Ebx.PointerRef]::new([object]$b))}
if($xs_w.Components.Count -ne 4 -or $xs_w.Components[0].Internal.Transform.trans.x -eq $xs_w.Components[3].Internal.Transform.trans.x){throw 'smoke barrel copies'}
# hang the smoke group on the yaw bone; four unused gun pairs swap places with it so that no PartComponent changes its position in the tree
$xt_idle=@('FRA_FT-17_20mm_CA_Firing','FRA_FT-17_20mm_HE_Firing','FRA_FT-17_75mm_HE_Firing','HMG_Firing_FT-17'|%{XaUnlock $_});$xt_r=@()
foreach($u in $xt_idle){if($u.Components.Count -ne 1){throw 'idle pair'};$p=XaParent $u;$xt_r+=$p[0][$p[1]];$p[0].RemoveAt($p[1])}
$p=XaParent $xs_u;$xt_s=$p[0][$p[1]];$p[0].RemoveAt($p[1]);$p[0].Insert($p[1],$xt_r[1]);$p[0].Insert($p[1],$xt_r[0])
$p=XaParent $zc_pit;if(![object]::ReferenceEquals($p[0],$zc_yaw.Components)){throw 'yaw bone'};$p[0].Insert($p[1]+1,$xt_s)
$xt_ch=[TreeIx]::Kind($xb_before,'ChassisComponentData')[0];$xt_ch.Components.Add($xt_r[2]);$xt_ch.Components.Add($xt_r[3])
$xb_after=[TreeIx]::All($entity);$xt_m=[TreeIx]::Moved($xb_before,$xb_after,'PartComponentData')
"tree $($xb_before.Count) -> $($xb_after.Count) parts moved $xt_m";if($xt_m -ne 0 -or $xb_after.Count -ne $xb_before.Count+4){throw 'component tree'}
foreach($n in 'ClientRuntimeComponentCount','ServerRuntimeComponentCount','ClientRuntimeTransformationCount','ServerRuntimeTransformationCount'){$was=$entity.$n;$entity.$n=$was+$(4);if($entity.$n -ne @{ClientRuntimeComponentCount=192;ServerRuntimeComponentCount=173;ClientRuntimeTransformationCount=154;ServerRuntimeTransformationCount=134}[$n]){throw "count $n"};"$n $was -> $($entity.$n)"}
# the hull smoke effects of the stock generator stay off
$xe=$vehicle.RootObject.EventConnections;$xe_n=0
for($k=$xe.Count-1;$k -ge 0;$k--){if([object]::ReferenceEquals($xe[$k].Source.Internal,$xs_w)){$xe.RemoveAt($k);$xe_n++}};if($xe_n -ne 3){throw "smoke events $xe_n"}
$cx=$null;foreach($q in $am.GetEbx($name).RootObject.EventConnections){if($q.SourceEvent.Id -eq -60255164 -and $q.TargetEvent.Id -eq $startId){$cx=$q;break}};if(!$cx){throw 'smoke event template'}
$cx.Source=[FrostySdk.Ebx.PointerRef]::new([object]$xs_w);$cx.Target=[FrostySdk.Ebx.PointerRef]::new([object]$fabRef);$cx.SourceEvent.Id=-1308977461;$cx.TargetEvent.Id=$ids9['T3485SmokeFire'];$xe.Add($cx)
# v0.51 AP shell on key 5: the idle case-shot weapon becomes a third weapon stance, no component is added
Add-Type -TypeDefinition 'using System;using System.Reflection;public static class Ry{public static object Get(object o,string n){return o.GetType().GetProperty(n,BindingFlags.Public|BindingFlags.Instance).GetValue(o,null);}public static System.Collections.IList Direct(System.Collections.IEnumerable l){foreach(var o in l)if(o.GetType().Name.EndsWith("EntryComponentData")){var p=o.GetType().GetProperty("DirectStanceSwitches");if(p==null)continue;var q=p.GetValue(o,null) as System.Collections.IList;if(q!=null&&q.Count==2)return q;}return null;}public static void Set(object o,string n,object v){var p=o.GetType().GetProperty(n,BindingFlags.Public|BindingFlags.Instance);p.SetValue(o,v,null);}}'
$zp_b=[TreeIx]::All($entity);$zp_h=$xb_w['ZiS53_HE_Firing'];$zp_w=$xb_w['ZiS53_CA_Firing'];if(!$zp_h -or !$zp_w){throw 'ap weapons'}
$zp_f=$script:xa_ap;$zp_o=$script:xa_he;if(!$zp_f -or !$zp_o -or $zp_o.FileGuid -eq $zp_f.FileGuid -or [object]::ReferenceEquals($zp_o.RootObject,$zp_f.RootObject) -or $zp_o.FileGuid -ne $zp_h.WeaponFiring.External.FileGuid){throw 'ap copy shares the HE asset'}
$zp_s=$am.GetEbx('Gameplay/Vehicles/common/WeaponData/MarkV/GBR_MarkV_Sponson_Firing_AT');$zp_sb=$null;foreach($o in $zp_s.Objects){if($o.GetType().Name -eq 'BulletEntityData'){$zp_sb=$o}}
$zp_n=0
foreach($o in $zp_f.Objects){
 if($o.GetType().Name -eq 'FiringFunctionData'){
  $o.Shot.InitialSpeed.z=450;$o.Ammo.MagazineCapacity=1;$o.Ammo.AutoReplenishDelay=0;$zp_a1=$o.FireLogic.ReloadInfoArray;$zp_q=$zp_a1[0];$zp_q.ReloadTime=5;$zp_a1[0]=$zp_q
  if($o.Shot.InitialSpeed.z -ne 450 -or $o.Ammo.MagazineCapacity -ne 1 -or $o.Ammo.AutoReplenishDelay -ne 0 -or $o.FireLogic.ReloadInfoArray[0].ReloadTime -ne 5 -or $o.Shot.NumberOfBulletsPerShell -ne 1){throw 'ap fire'};$zp_n++}
 if($o.GetType().Name -eq 'BulletEntityData'){
  $o.Drag=.005;$o.StartDamage=450;$o.EndDamage=450;$o.MaterialPair=$zp_sb.MaterialPair;$x=$o.Explosion.Internal;$y=$zp_sb.Explosion.Internal
  $x.BlastDamage=10;$x.InnerBlastRadius=.1;$x.BlastRadius=1;$x.MaterialPair=$y.MaterialPair;$x.BlastImpulse=$y.BlastImpulse
  if($o.Drag -lt .0049 -or $o.Drag -gt .0051 -or $o.MaterialPair.Packed -ne 1007714304 -or $x.BlastDamage -ne 10){throw 'ap shell'};$zp_n++}}
if($zp_n -ne 2){throw 'ap objects'};$zp_f.Update();$null=Add-NewAsset $zp_f @($bid)
foreach($o in $zp_o.Objects){if(($o.GetType().Name -eq 'BulletEntityData' -and ($o.StartDamage -ne 85 -or $o.Explosion.Internal.BlastDamage -ne 125)) -or ($o.GetType().Name -eq 'FiringFunctionData' -and ($o.Shot.InitialSpeed.z -ne 222 -or $o.Ammo.MagazineCapacity -ne 5))){throw 'HE shell changed'}}
$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$zp_f.FileGuid;$r.ClassGuid=$zp_h.WeaponFiring.External.ClassGuid;$zp_w.WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($r)
foreach($v in 'x','y','z'){if($zp_w.Transform.trans.$v -ne $zp_h.Transform.trans.$v){throw 'ap muzzle'}};if($zp_w.SoundsEnabledTunguskaHack -ne $zp_h.SoundsEnabledTunguskaHack){throw 'ap sound flag'}
if($zp_h.ImpulseStrength -ne 4000){throw 'ap recoil'};$zp_w.ImpulseStrength=$zp_h.ImpulseStrength
$zp_e=0;foreach($q in $vehicle.RootObject.EventConnections){if([object]::ReferenceEquals($q.Source.Internal,$zp_w) -and $q.SourceEvent.Id -eq -1308977461 -and $q.TargetEvent.Id -eq $ids9['T3485GunFire']){$zp_e++}};if($zp_e -ne 1){throw "ap sound $zp_e"}
# stance 2 uses the empty filter left behind by the old 20 mm mount
$zp_g=XaUnlock 'ZiS53_CA_Firing';$zp_fl=@([TreeIx]::Kind($zp_b,'StanceFilterComponentData'));$zp_mg=$null;$zp_em=$null
foreach($f in $zp_fl){foreach($c in $f.Components){if([object]::ReferenceEquals($c.Internal,$zp_g)){$zp_mg=$f}};if($f.Components.Count -eq 0 -and !$zp_em){$zp_em=$f}}
if(!$zp_mg -or !$zp_em -or $zp_mg.Components.Count -ne 2 -or $zp_em.ValidStances.Count -ne 1){throw 'ap filters'}
$p=[TreeIx]::Find($zp_b,$zp_em);$zp_er=$p[0][$p[1]];$p[0].RemoveAt($p[1])
for($k=0;$k -lt $zp_mg.Components.Count;$k++){if([object]::ReferenceEquals($zp_mg.Components[$k].Internal,$zp_g)){$zp_gr=$zp_mg.Components[$k];$zp_mg.Components.RemoveAt($k);break}}
$zp_em.Components.Add($zp_gr);$zp_em.ValidStances[0]=2;if($zp_em.ValidStances[0] -ne 2){throw 'ap stance'}
$p=[TreeIx]::Find($zp_b,$zp_mg);$p[0].Insert($p[1]+1,$zp_er)
$zp_g.UnlockIdentifier=$zp_u.RootObject.Identifier;$zp_g.UnlockAssetGuid=$zp_u.RootInstanceGuid
$zp_a=[TreeIx]::All($entity);$zp_m=[TreeIx]::Moved($zp_b,$zp_a,'PartComponentData');"ap tree $($zp_b.Count) -> $($zp_a.Count) parts moved $zp_m";if($zp_m -ne 0 -or $zp_a.Count -ne $zp_b.Count){throw 'ap tree'}
# own key tables (stock tables stay as they are): key 5 -> select item 5 -> weapon slot 3
$zi_n='Gameplay/Input/InputConcepts_Tank';$zi=Copy-Ebx $zi_n 'Gameplay/Input/InputConcepts_T3485_Tank5';$zi.RootObject.Identifier=Get-PlainHash 'InputConcepts_T3485_Tank5';$zi_x=$am.GetEbx($zi_n)
if([object]::ReferenceEquals($zi.RootObject,$zi_x.RootObject)){throw 'shared key table'}
$zi_a=@($zi_x.Objects|?{$_.GetType().Name -eq 'InputActionsData' -and "$($_.ConceptIdentifier)" -eq 'ConceptSelectInventoryItem2'});if($zi_a.Count -ne 1){throw 'key template'};$zi_a=$zi_a[0]
$zi_k=$zi_a.InputActions[0].Internal;if($zi_k.GetType().Name -ne 'KeyboardInputActionData' -or "$($zi_k.Key)" -ne 'IDK_2'){throw 'key row'}
if(@($zi.Objects|?{$_.GetType().Name -eq 'KeyboardInputActionData' -and "$($_.Key)" -eq 'IDK_5'}).Count){throw 'key 5 taken'}
$zi_k.Key=[Enum]::Parse($zi_k.Key.GetType(),'IDK_5');$zi_a.ConceptIdentifier=[Enum]::Parse($zi_a.ConceptIdentifier.GetType(),'ConceptSelectInventoryItem5')
while($zi_a.InputActions.Count -gt 1){$zi_a.InputActions.RemoveAt(1)}
$zi_m=@($zi.Objects|?{$_.GetType().Name -eq 'EntryInputActionMapData'}|?{@($_.Actions|?{"$($_.Internal.ConceptIdentifier)" -eq 'ConceptSelectInventoryItem2'}).Count});if($zi_m.Count -ne 25){throw 'key map'}
foreach($o in $zi_k,$zi_a){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$zi.AddObject($o,$false)}
foreach($o in $zi_m){$o.Actions.Add([FrostySdk.Ebx.PointerRef]::new([object]$zi_a));if($o.Actions.Count -ne 41){throw 'key rows'}};Add-NewAsset $zi @($bid)
$zj_n='Gameplay/Input/DefaultVehicleInputMapping';$zj=Copy-Ebx $zj_n 'Gameplay/Input/VehicleInputMapping_T3485_Tank5';$zj_x=$am.GetEbx($zj_n)
$zj_a=@($zj_x.Objects|?{"$($_.ConceptIdentifier)" -eq 'ConceptSelectInventoryItem2'});if($zj_a.Count -ne 1 -or $zj_a[0].ActionIdentifier -ne 871087120){throw 'mapping row'};$zj_a=$zj_a[0]
$zj_a.ConceptIdentifier=[Enum]::Parse($zj_a.ConceptIdentifier.GetType(),'ConceptSelectInventoryItem5');$zj_a.ActionIdentifier=871087121
$zj_l=$zj.RootObject.Data.Internal.Mappings;if($zj_l.Count -ne 47){throw 'mapping list'}
$zj_a.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$zj.AddObject($zj_a,$false);$zj_l.Add([FrostySdk.Ebx.PointerRef]::new([object]$zj_a));Add-NewAsset $zj @($bid)
$zk=[TreeIx]::Kind($zp_a,'DiceShooterVehicleEntryComponentData')[0];if([Ry]::Get($zk,'NumberOfStances') -ne 2){throw 'stances'}
[Ry]::Set($zk,'NumberOfStances',[Convert]::ChangeType(3,[Ry]::Get($zk,'NumberOfStances').GetType()));[Ry]::Set($zk,'InputConceptDefinition',(New-Ref $zi));$zj_r=[FrostySdk.IO.EbxImportReference]::new();$zj_r.FileGuid=$zj.FileGuid;$zj_r.ClassGuid=$zj.RootObject.Data.Internal.GetInstanceGuid().ExportedGuid
$zj_w=[Ry]::Get($zk,'InputMapping').External.ClassGuid;if($zj_r.ClassGuid -ne $zj_w -or $zj_r.ClassGuid -eq $zj.RootInstanceGuid){throw 'mapping must point at the inner data'}
$zi_w=[Ry]::Get($zk,'InputConceptDefinition')
[Ry]::Set($zk,'InputMapping',[FrostySdk.Ebx.PointerRef]::new($zj_r))
$zp_c=XaUnlock 'ZiS53_HE_Firing';$zp_z=$am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Primary_37mm');if($zp_c.UnlockAssetGuid -ne $zp_z.RootInstanceGuid -or $zp_c.UnlockIdentifier -ne $zp_z.RootObject.Identifier){throw 'unlock guid convention'}
# v0.75 the HE gun now answers to the tiger HE unlock
$zp_c.UnlockAssetGuid=$zh_u.RootInstanceGuid;$zp_c.UnlockIdentifier=$zh_u.RootObject.Identifier;if($zp_c.UnlockIdentifier -ne $zh_u.RootObject.Identifier){throw 'he unlock'}
# explicit key actions -> stances, same layout as the stock horse seat; both cameras accept stance 2
$zd_h=$null;foreach($e in @($am.EnumerateEbx()|?{$_.Type -eq 'VehicleBlueprint' -and $_.Name -match '/Horse$'})){$q=[Ry]::Direct($am.GetEbx($e.Name).Objects);if($q){$zd_h=$q;"stance template $($e.Name)"}};if(!$zd_h){throw 'stance template'}
$zd=[Ry]::Get($zk,'DirectStanceSwitches');if($zd.Count -ne 0){throw 'stance switches'}
$zd_s=@(@(871087123,0),@(871087120,1),@(871087121,2))
foreach($k in $zd_s){$x=[TreeIx]::Dup($zd_h[0]);$x.Inputs=[Activator]::CreateInstance($zd_h[0].Inputs.GetType());$x.Inputs.Add([Convert]::ChangeType($k[0],$zd_h[0].Inputs[0].GetType()));$x.Stance=$k[1];$zd.Add($x)}
$zd=[Ry]::Get($zk,'DirectStanceSwitches');if($zd.Count -ne 3){throw 'stance rows'};for($k=0;$k -lt 3;$k++){if($zd[$k].Inputs.Count -ne 1 -or $zd[$k].Inputs[0] -ne $zd_s[$k][0] -or $zd[$k].Stance -ne $zd_s[$k][1]){throw 'stance row'}}
if($zd_h[0].Inputs[0] -ne 871087123 -or $zd_h[1].Stance -ne 1){throw 'horse changed'}
$zc_n=0;foreach($o in [TreeIx]::Kind($zp_a,'CameraComponentData')){$q=$o.StanceData;if($q.ValidStances.Count -eq 2 -and $q.DefaultCameraForStances.Count -eq 2){$q.ValidStances.Add(2);$q.DefaultCameraForStances.Add(2)};if($o.StanceData.ValidStances.Count -ne 3 -or $o.StanceData.DefaultCameraForStances[2] -ne 2){throw 'camera stance'};$zc_n++}
if($zc_n -lt 2){throw "cameras $zc_n"}
# v0.54 separate ammo: the stock HE and case shot take a round from each other on every shot
$ze=$vehicle.RootObject.EventConnections;$ze_n=0
for($k=$ze.Count-1;$k -ge 0;$k--){$s=$ze[$k].Source.Internal;$t=$ze[$k].Target.Internal;if((([object]::ReferenceEquals($s,$zp_h) -and [object]::ReferenceEquals($t,$zp_w)) -or ([object]::ReferenceEquals($s,$zp_w) -and [object]::ReferenceEquals($t,$zp_h))) -and $ze[$k].TargetEvent.Id -eq 1222033723){$ze.RemoveAt($k);$ze_n++}}
if($ze_n -ne 2){throw "shared ammo $ze_n"}
# v0.54 crosshair: the gate of the never fitted 75 mm gun now follows the AP stance and the AP unlock
$zx_f=Hx 0x3c3b59d3L;$zx_u=Hx 0x0fd24d0eL;$zx_o=@();$zx_n=0
foreach($h in [TreeIx]::Kind($zp_a,'BFUnlockComponentData')){if([uint32]$h.UnlockIdentifier -eq 3910360921L){$zx_o+=$h}}
$zx_g=$null;foreach($q in $pc){if($q.SourceFieldId -eq $zx_u){foreach($h in $zx_o){if([object]::ReferenceEquals($q.Source.Internal,$h) -and $q.Target.Internal.GetType().Name -eq 'AndEntityData'){if($zx_g){throw 'two 75 gates'};$zx_g=$q.Target.Internal}}}}
if(!$zx_g){throw '75 gate'}
foreach($q in $pc){if([object]::ReferenceEquals($q.Target.Internal,$zx_g)){
 if($q.SourceFieldId -eq $zx_f -and [object]::ReferenceEquals($q.Source.Internal,$zp_mg)){$q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$zp_em);$zx_n++}
 elseif($q.SourceFieldId -eq $zx_u){$q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$zp_g);$zx_n+=10}else{throw 'gate input'}}}
$zx_t=@();foreach($q in $pc){if([object]::ReferenceEquals($q.Source.Internal,$zx_g)){$zx_t+=$q.Target.Internal.GetType().Name}}
if($zx_n -ne 11 -or "$zx_t" -ne 'OrEntityData'){throw "ap crosshair $zx_n $zx_t"}
# v0.56 reload rules by logic: the AP shell starts over when it was left half loaded, the HE rack gains nothing while the AP shell is in hand
& {
$pr=@{};foreach($n in 'Gameplay/Characters/Soldiers/Gasmask','Gameplay/Characters/Soldiers/MpSoldier_SpecializationPrefab_SmokeOnAllyDeath','Gameplay/Vehicles/Prefabs/VehicleSelfRepair','Gameplay/Characters/Soldiers/MPSoldier_GameplayPrefab','Gameplay/Gadgets/Common/GrenadeBounce','Gameplay/Characters/Soldiers/MPSoldier_AnimationPrefab'){$a=$am.GetEbx($n);if(!$a){continue};foreach($o in $a.Objects){$k="$($o.GetType().Name) $($o.Realm)";if(!$pr.ContainsKey($k)){$pr[$k]=$o}}}
$script:put6=0;$list=$entity.Components;$was=$list.Count
function Mk($type,$realm,$set){$t=$pr["${type}EntityData Realm_$realm"];if(!$t){throw "logic template $type $realm"};$o=[TreeIx]::Dup($t);$script:put6++;$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$o.Flags=[uint32]($o.Flags+7919*$script:put6);foreach($k in $set.Keys){$o.$k=$set[$k]};$vehicle.AddObject($o,$false);$list.Add([FrostySdk.Ebx.PointerRef]::new([object]$o));$o}
$hp=$null;foreach($q in $pc){if($q.SourceFieldId -eq 1864307444 -and $q.TargetFieldId -eq (Get-Id32 'Bool') -and $q.Flags -eq 1){$hp=$q;break}}
$he=$null;foreach($q in $vehicle.RootObject.EventConnections){if($q.TargetEvent.Id -eq (Get-Id32 'ForceUnloadAmmo') -and $q.SourceEvent.Id -eq (Get-Id32 'OnTrue')){$he=$q;break}};if(!$hp -or !$he -or "$($he.TargetType)" -ne 'EventConnectionTargetType_Server'){throw 'logic link templates'}
function P6($s,$sf,$t,$tf){$q=[TreeIx]::Dup($hp);$q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$s);$q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$t);$q.SourceFieldId=Get-Id32 $sf;$q.TargetFieldId=Get-Id32 $tf;$q.SourceField='0x{0:x8}' -f [int]$q.SourceFieldId;$q.TargetField='0x{0:x8}' -f [int]$q.TargetFieldId;$vehicle.RootObject.PropertyConnections.Add($q)}
function E6($s,$se,$t,$te){$q=[TreeIx]::Dup($he);$q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$s);$q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$t);$w1=[int](Get-Id32 $se);if($te -is [int]){$w2=$te}else{$w2=[int](Get-Id32 $te)}
 foreach($z in @(,@('SourceEvent',$w1))+@(,@('TargetEvent',$w2))){$a=[TreeIx]::Dup([Ry]::Get($q,$z[0]));[Ry]::Set($a,'Id',[int]$z[1]);if($a.GetType().GetProperty('Name')){$a.Name='0x{0:x8}' -f [int]$z[1]};[Ry]::Set($a,'Id',[int]$z[1]);[Ry]::Set($q,$z[0],$a);if([Ry]::Get([Ry]::Get($q,$z[0]),'Id') -ne $z[1]){throw "event id $($z[0])"}}
 $vehicle.RootObject.EventConnections.Add($q)}
$cb=@{Bool=$false;TriggerOnPropertyChange=$true;TriggerOnStart=$false;AlwaysSend=$false};$dl=@{AutoStart=$false;RunOnce=$false;RemoveDuplicateEvents=$true}
$ap=$zp_w;$gun=$zp_h;if(!$ap -or !$gun -or !$zp_em -or $zp_em.ValidStances[0] -ne 2){throw 'reload parts'}
$cA=Mk 'CompareBool' 'ClientAndServer' $cb;$cR=Mk 'CompareBool' 'ClientAndServer' $cb;$cH=Mk 'CompareBool' 'ClientAndServer' $cb;$cD=Mk 'CompareBool' 'ClientAndServer' $cb
$nA=Mk 'Not' 'ClientAndServer' @{In=$false};$aD=Mk 'And' 'ClientAndServer' @{InputCount=[uint32]2}
$g1=Mk 'EventGate' 'Server' @{Default=$false};$g2=Mk 'EventGate' 'Server' @{Default=$false};$g3=Mk 'EventGate' 'Server' @{Default=$false}
$dArm=Mk 'Delay' 'Server' ($dl+@{Delay=[float]0.1});$dOk=Mk 'Delay' 'Server' ($dl+@{Delay=[float]4.5});$aH=Mk 'And' 'ClientAndServer' @{InputCount=[uint32]2};$cHold=Mk 'CompareBool' 'ClientAndServer' $cb;$dHe=Mk 'Delay' 'Server' ($dl+@{Delay=[float]5.3});$dNx=Mk 'Delay' 'Server' ($dl+@{Delay=[float]4.9});$dLp=Mk 'Delay' 'Server' ($dl+@{Delay=[float]0.1});$dTk=Mk 'Delay' 'Server' ($dl+@{Delay=[float]0.1});$dRe=Mk 'Delay' 'Server' ($dl+@{Delay=[float]0.5})
P6 $zp_em 'IsActive' $cA 'Bool';P6 $zp_em 'IsActive' $nA 'In';P6 $ap 'Reloading' $cR 'Bool';P6 $gun 'Reloading' $cH 'Bool';P6 $nA 'Out' $aD 'In1';P6 $ap 'Reloading' $aD 'In2';P6 $aD 'Out' $cD 'Bool';P6 $zp_em 'IsActive' $aH 'In1';P6 $gun 'Reloading' $aH 'In2';P6 $aH 'Out' $cHold 'Bool'
# AP: left half loaded -> remembered; next time in hand the round comes out and the five seconds start again
E6 $cD 'OnTrue' $g1 'Open';E6 $cA 'OnTrue' $g1 'In';E6 $g1 'Out' $ap 'ForceUnloadAmmo';E6 $g1 'Out' $dArm 'In';E6 $g1 'Out' $dOk 'In';E6 $g1 'Out' $g1 'Close'
E6 $dArm 'Out' $g2 'Open';E6 $dOk 'Out' $g2 'Close';E6 $cR 'OnFalse' $g2 'In';E6 $g2 'Out' $ap 'ForceUnloadAmmo'
# HE: while the AP shell is in hand every round that comes in goes out again
E6 $cA 'OnTrue' $g3 'Open';E6 $cA 'OnFalse' $g3 'Close';E6 $cH 'OnFalse' $g3 'In';E6 $g3 'Out' $dTk 'In';E6 $dTk 'Out' $gun 1222033723
E6 $cHold 'OnTrue' $dHe 'In';E6 $dHe 'Out' $gun 1222033723;E6 $dHe 'Out' $dNx 'In';E6 $dNx 'Out' $gun 1222033723;E6 $dNx 'Out' $dLp 'In';E6 $dLp 'Out' $dNx 'In'
foreach($d in $dHe,$dNx,$dLp){E6 $cHold 'OnFalse' $d 'Reset'}
# one withdrawal must not trigger the next one
foreach($d in $dHe,$dNx,$g3){E6 $d 'Out' $g3 'Close';E6 $d 'Out' $dRe 'In'};E6 $dRe 'Out' $g3 'Open'
foreach($d in $dRe,$dArm,$dOk){E6 $cA 'OnFalse' $d 'Reset'};E6 $cA 'OnFalse' $g2 'Close'
$ids6=@($vehicle.RootObject.EventConnections|select -Last 40|%{"$($_.SourceEvent.Id):$($_.TargetEvent.Id)"}|select -Unique).Count;if($ids6 -lt 9){throw "event ids $ids6"};if($list.Count -ne $was+18 -or $script:put6 -ne 18){throw 'logic count'};"reload logic +$($script:put6) objects"
}
"ap kit: stances $([Ry]::Get($zk,'NumberOfStances')) mapping $($zj_l.Count)"
# turret durability 400 -> 1000
$xd=@();foreach($o in $vehicle.Objects){try{if($o.GetType().Name -eq 'AngleDamageEntityData' -and $o.MaxHealth -eq 400){$xd+=$o}}catch{}};if($xd.Count -ne 1){throw 'turret durability'}
$xd_t=@();foreach($q in $vehicle.RootObject.LinkConnections){if([object]::ReferenceEquals($q.Source.Internal,$xd[0])){$o=$q.Target.Internal;if($o.GetType().Name -eq 'PartComponentData'){$xd_t+=[int]$o.HealthStates[0].Internal.PartIndex}}}
"turret damage parts $($xd_t -join ',')";if($xd_t -notcontains 31){throw 'not the turret'};$xd[0].MaxHealth=1000
$script:xs=$xs;$script:xs_g=$xs_g;$script:xs_rt=$xs_rt;$script:xs_ig=$xs_ig;$script:xs_og=$xs_og
"v0.45 kit done"
}
if(!$xs -or !$xs_g -or !$xs_rt){throw 'smoke handover'}
