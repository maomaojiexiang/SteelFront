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
 public static string T(object o){return o.GetType().Name;}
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
$xr_n=[TreeIx]::Dup($xr_f);$xr_n.Id=Get-Id32 'IVF1TrackRepairHealth';$xr_s='0x{0:x8}' -f $xr_n.Id;$xr_n.Name=$xr_s;if($xr_n.Id -ne (Get-Id32 'IVF1TrackRepairHealth')){throw 'repair id'};$xr_n.Value='Float32 200';$xr_i.Fields.Add($xr_n);$xr_c=0
foreach($q in $pc){if($q.SourceFieldId -eq (Hx 0xf79143d7L) -and $q.TargetFieldId -eq (Hx 0xb5380fbfL)){$q.SourceFieldId=$xr_n.Id;$q.SourceField=$xr_s;if($q.SourceFieldId -ne $xr_n.Id){throw 'repair source'};$xr_c++}}
if($xr_c -ne 1 -or $xr_f.Value -ne 'Float32 200'){throw 'repair wiring'}
function XaFire($w,$name,$block){
 $x=Copy-Ebx $am.GetEbxEntry($w.WeaponFiring.External.FileGuid).Name ('Gameplay/Vehicles/Custom_IVF1/'+$name);$n=0
 foreach($o in $x.Objects){if($o.GetType().Name -eq 'FiringFunctionData'){& $block $o;$n++}};if($n -ne 1){throw "fire $name"}
 $in=$x.RootObject.Data.Internal;if($in.GetType().Name -ne 'WeaponFiringData' -or $in.GetInstanceGuid().ExportedGuid -ne $w.WeaponFiring.External.ClassGuid){throw "inner $name"}
 $null=Add-NewAsset $x @($bid);$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$x.FileGuid;$r.ClassGuid=$w.WeaponFiring.External.ClassGuid;$w.WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($r)}
XaFire $xb_w['Vehicle_Equipment_1_TrackRepair_Trigger'] 'TrackRepair_Trigger_IVF1' {param($o) $a=$o.FireLogic.ReloadInfoArray;if($a.Count -ne 1 -or $a[0].ReloadTime -ne 15){throw 'repair time'};$q=$a[0];$q.ReloadTime=30;$a[0]=$q}
# Key 2: Coax Heavy MG (St. Chamond HMG unlock & icon)
$zc_cw=XaUnlock 'MG34_Firing';$zc_cg=$am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Secondary_LMG')
if($zc_cw.UnlockAssetGuid -ne $zc_cg.RootInstanceGuid -or $zc_cw.UnlockIdentifier -ne $zc_cg.RootObject.Identifier){throw 'coax unlock guid'}
$zc_cw.UnlockAssetGuid=$zc_u.RootInstanceGuid;$zc_cw.UnlockIdentifier=$zc_u.RootObject.Identifier
$xb_w['MG34_Firing'].WeaponItemHash=[uint32]4133640209

# Key 3: Quick Repair (EmergencyRepair, heals 10% = 100 HP like T-34-85, 30 s cooldown)
$xq_f=$null;foreach($f in $xr_i.Fields){if([int]$f.Id -eq (Hx 0xe9b9be40L)){$xq_f=$f}};if(!$xq_f){throw 'quick repair field'};"quick repair stock heal $($xq_f.Value)"
$xq_n=[TreeIx]::Dup($xq_f);$xq_n.Id=Get-Id32 'IVF1QuickRepairHealth';$xq_s='0x{0:x8}' -f $xq_n.Id;$xq_n.Name=$xq_s;$xq_n.Value='Float32 100';$xr_i.Fields.Add($xq_n);$xq_c=0
foreach($q in $pc){if($q.SourceFieldId -eq (Hx 0xe9b9be40L) -and $q.TargetFieldId -eq (Hx 0xb5380fbfL)){$q.SourceFieldId=$xq_n.Id;$q.SourceField=$xq_s;$xq_c++}};if($xq_c -ne 1){throw "quick repair wiring $xq_c"}
if(!$xb_w['Vehicle_Equipment_1_EmergencyRepair_Trigger']){throw 'quick repair weapon'}
XaFire $xb_w['Vehicle_Equipment_1_EmergencyRepair_Trigger'] 'EmergencyRepair_Trigger_IVF1' {param($o) $a=$o.FireLogic.ReloadInfoArray;$q=$a[0];$q.ReloadTime=30;$a[0]=$q;if($o.FireLogic.ReloadInfoArray[0].ReloadTime -ne 30){throw 'quick repair time'}}

# Key 4: Stock Renault Close-Support Supplies (Ammo Crate + Medical Crate, both active under U_FRA_FT-17_Equipment_Supplies)
# Key 1: HE stays in stance 0 (2 stances total: 0 = HE, 1 = Coax HMG)
$zp_h=$xb_w['KwK37_HE_Firing'];if(!$zp_h){throw 'he weapon'}
$zp_c=XaUnlock 'KwK37_HE_Firing';$zp_z=$am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Primary_37mm');if($zp_c.UnlockAssetGuid -ne $zp_z.RootInstanceGuid -or $zp_c.UnlockIdentifier -ne $zp_z.RootObject.Identifier){throw 'unlock guid convention'}
$zp_c.UnlockAssetGuid=$zh_u.RootInstanceGuid;$zp_c.UnlockIdentifier=$zh_u.RootObject.Identifier;if($zp_c.UnlockIdentifier -ne $zh_u.RootObject.Identifier){throw 'he unlock'}

# Own key table: Key 5 -> ConceptThrowGrenade (ActionIdentifier 1537985632) -> triggers SpotLight_Trigger_IVF1 directly without changing stance
$zi_n='Gameplay/Input/InputConcepts_Tank';$zi=Copy-Ebx $zi_n 'Gameplay/Input/InputConcepts_IVF1_Tank5';$zi.RootObject.Identifier=Get-PlainHash 'InputConcepts_IVF1_Tank5';$zi_x=$am.GetEbx($zi_n)
if([object]::ReferenceEquals($zi.RootObject,$zi_x.RootObject)){throw 'shared key table'}
$zi_a=@($zi_x.Objects|?{$_.GetType().Name -eq 'InputActionsData' -and "$($_.ConceptIdentifier)" -eq 'ConceptSelectInventoryItem2'});if($zi_a.Count -ne 1){throw 'key template'};$zi_a=$zi_a[0]
$zi_k=$zi_a.InputActions[0].Internal;if($zi_k.GetType().Name -ne 'KeyboardInputActionData' -or "$($zi_k.Key)" -ne 'IDK_2'){throw 'key row'}
if(@($zi.Objects|?{$_.GetType().Name -eq 'KeyboardInputActionData' -and "$($_.Key)" -eq 'IDK_5'}).Count){throw 'key 5 taken'}
$zi_k.Key=[Enum]::Parse($zi_k.Key.GetType(),'IDK_5');$zi_a.ConceptIdentifier=[Enum]::Parse($zi_a.ConceptIdentifier.GetType(),'ConceptThrowGrenade')
while($zi_a.InputActions.Count -gt 1){$zi_a.InputActions.RemoveAt(1)}
# Keep ConceptSelectInventoryItem5 -> IDK_5 (UI-only: excluded from VehicleInputMapping) so HUD Row 5 shows [5]
$zi_k2=[TreeIx]::Dup($zi_k);$zi_a2=[TreeIx]::Dup($zi_a)
$zi_a2.ConceptIdentifier=[Enum]::Parse($zi_a2.ConceptIdentifier.GetType(),'ConceptSelectInventoryItem5');$zi_a2.HideInKeyBindings=$true
$zi_a2.InputActions=[Activator]::CreateInstance($zi_a.InputActions.GetType());$zi_a2.InputActions.Add([FrostySdk.Ebx.PointerRef]::new([object]$zi_k2))
$zi_m=@($zi.Objects|?{$_.GetType().Name -eq 'EntryInputActionMapData'}|?{@($_.Actions|?{"$($_.Internal.ConceptIdentifier)" -eq 'ConceptSelectInventoryItem2'}).Count});if($zi_m.Count -ne 25){throw 'key map'}
foreach($o in $zi_k,$zi_a,$zi_k2,$zi_a2){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$zi.AddObject($o,$false)}
foreach($o in $zi_m){$o.Actions.Add([FrostySdk.Ebx.PointerRef]::new([object]$zi_a));$o.Actions.Add([FrostySdk.Ebx.PointerRef]::new([object]$zi_a2));if($o.Actions.Count -ne 42){throw 'key rows'}};Add-NewAsset $zi @($bid)
$zj_n='Gameplay/Input/DefaultVehicleInputMapping';$zj=Copy-Ebx $zj_n 'Gameplay/Input/VehicleInputMapping_IVF1_Tank5';$zj_x=$am.GetEbx($zj_n)
$zj_a=@($zj_x.Objects|?{"$($_.ConceptIdentifier)" -eq 'ConceptSelectInventoryItem2'});if($zj_a.Count -ne 1 -or $zj_a[0].ActionIdentifier -ne 871087120){throw 'mapping row'};$zj_a=$zj_a[0]
$zj_a.ConceptIdentifier=[Enum]::Parse($zj_a.ConceptIdentifier.GetType(),'ConceptThrowGrenade');$zj_a.ActionIdentifier=1537985632
$zj_l=$zj.RootObject.Data.Internal.Mappings;if($zj_l.Count -ne 47){throw 'mapping list'}
$zj_a.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$zj_l.Add([FrostySdk.Ebx.PointerRef]::new([object]$zj_a));$zj.AddObject($zj_a,$false);Add-NewAsset $zj @($bid)

Add-Type -TypeDefinition 'using System;using System.Reflection;public static class Ry{public static object Get(object o,string n){return o.GetType().GetProperty(n,BindingFlags.Public|BindingFlags.Instance).GetValue(o,null);}public static System.Collections.IList Direct(System.Collections.IEnumerable l){foreach(var o in l)if(o.GetType().Name.EndsWith("EntryComponentData")){var p=o.GetType().GetProperty("DirectStanceSwitches");if(p==null)continue;var q=p.GetValue(o,null) as System.Collections.IList;if(q!=null&&q.Count==2)return q;}return null;}public static void Set(object o,string n,object v){var p=o.GetType().GetProperty(n,BindingFlags.Public|BindingFlags.Instance);p.SetValue(o,v,null);}}'
$zk=[TreeIx]::Kind($xb_before,'DiceShooterVehicleEntryComponentData')[0]
if([Ry]::Get($zk,'NumberOfStances') -ne 2){throw 'stances'}
[Ry]::Set($zk,'InputConceptDefinition',(New-Ref $zi))
$zj_r=[FrostySdk.IO.EbxImportReference]::new();$zj_r.FileGuid=$zj.FileGuid;$zj_r.ClassGuid=$zj.RootObject.Data.Internal.GetInstanceGuid().ExportedGuid
if($zj_r.ClassGuid -ne [Ry]::Get($zk,'InputMapping').External.ClassGuid -or $zj_r.ClassGuid -eq $zj.RootInstanceGuid){throw 'mapping inner data'}
[Ry]::Set($zk,'InputMapping',[FrostySdk.Ebx.PointerRef]::new($zj_r))

# Key 5: St. Chamond Searchlight (SpotLight + Blinding Glare + Active Spot) mounted on IVF1 cupola lamp
& {
$sc=$am.GetEbx('XPack1/Gameplay/Vehicles/FRA_Saint-Chamond/FRA_Saint-Chamond')
$scByF=@{}; foreach($o in $sc.Objects){ try{ $fl=[uint32]$o.Flags; if(!$scByF.ContainsKey($fl)){$scByF[$fl]=$o} }catch{} }
$usedSl=[Collections.Generic.HashSet[uint32]]::new()
foreach($o in @($vehicle.Objects)){ try{ $null=$usedSl.Add([uint32]$o.Flags) }catch{} }
function Next-SlFlag([uint32]$b){
  $hi=$b -band [uint32]0xff000000L; $lo=$b -band [uint32]0x00ffffffL
  for($i=0;$i -lt 512;$i++){ $lo=($lo + 8191L) -band [uint32]0x00ffffffL; $c=[uint32]($hi -bor $lo); if(!$usedSl.Contains($c)){$null=$usedSl.Add($c);return $c} }
  throw 'sl flag'
}
function Clone-Sl($src){
  $n=[TreeIx]::Dup($src)
  foreach($pr in $n.GetType().GetProperties()){
    if($pr.CanRead -and $pr.CanWrite -and $pr.GetIndexParameters().Length -eq 0){
      $val=$pr.GetValue($n)
      if($val -is [Collections.IList] -and $val -isnot [Array]){
        $lst=[Activator]::CreateInstance($val.GetType())
        foreach($it in $val){[void]$lst.Add($it)}
        $pr.SetValue($n,$lst)
      }
    }
  }
  $n.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
  try{ if($n.GetType().GetProperty('Flags')){$n.Flags=Next-SlFlag ([uint32]$src.Flags)} }catch{}
  $vehicle.AddObject($n,$false)
  return $n
}

# 1. SpotLight trigger weapon data (FireInputAction = 1537985632 -> Key 5 ConceptThrowGrenade)
$slF=Copy-Ebx 'Gameplay/Vehicles/common/EquipmentData/Vehicle_Equipment_1_SpottingCamera_Trigger' 'Gameplay/Vehicles/Custom_IVF1/SpotLight_Trigger_IVF1'
$slFn=0
foreach($o in $slF.Objects){
  if($o.GetType().Name -eq 'FiringFunctionData'){
    $o.FireLogic.FireInputAction=1537985632
    $slFn++
  }
}
if($slFn -ne 1){throw 'spotlight trigger fire'}
$slIn=$slF.RootObject.Data.Internal
Add-NewAsset $slF @($bid)
$slWRef=[FrostySdk.IO.EbxImportReference]::new();$slWRef.FileGuid=$slF.FileGuid;$slWRef.ClassGuid=$slIn.GetInstanceGuid().ExportedGuid

# 2. Equipment_TankSpottingCamera copy + collect all Xpack1 dependencies into bundle $bid
$eqOrig='Xpack1/Gameplay/Vehicles/Prefabs/Equipment_TankSpottingCamera'
$eqCp=Copy-Ebx $eqOrig 'Gameplay/Vehicles/Custom_IVF1/Equipment_TankSpottingCamera_IVF1'
foreach($o in $eqCp.Objects){
  if($o.GetType().Name -eq 'InterfaceDescriptorData'){
    foreach($f in $o.Fields){
      if(([BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$f.Id),0)) -eq 0xf79143d1L){
        $f.Value='InputConceptIdentifiers ConceptThrowGrenade'
      }
    }
  }
}
Add-NewAsset $eqCp @($bid)
$script:slEqAsset=$eqCp

# Bundle Xpack1 / non-common dependencies (Ebx + Res + Chunks) for SpotLight prefab and 1P/3P FX (skip global/common bundles!)
$bSeen=[Collections.Generic.HashSet[guid]]::new()
$bq=New-Object Collections.Queue
foreach($rn in 'Gameplay/Vehicles/common/EquipmentData/Vehicle_Equipment_1_SpottingCamera_Trigger',$eqOrig,'Xpack1/FX/Vehicles/Weapons/FX_SpotLight_1P_Chamond','Xpack1/FX/Vehicles/Weapons/FX_SpotLight_3P_Chamond'){
  $en=$am.GetEbxEntry($rn); if($en){$bq.Enqueue($en.Guid)}
}
$slBdlCount=0
while($bq.Count -gt 0){
  $g=$bq.Dequeue(); if(!$bSeen.Add($g)){continue}
  $en=$am.GetEbxEntry($g); if(!$en){continue}
  $isRoot=$en.Name -eq $eqOrig -or $en.Name -eq 'Gameplay/Vehicles/common/EquipmentData/Vehicle_Equipment_1_SpottingCamera_Trigger'
  if(!$isRoot){
    $inCommon=$false
    foreach($bix in $en.Bundles){
      $bnm=$am.GetBundleEntry($bix).Name
      if($bnm -match 'gameconfigurations/warsaw|ui/static/uistaticbundle|weaponsbundlecommon|vehiclescommonbundle|levels/frontend'){$inCommon=$true;break}
    }
    if($inCommon -or $null -eq $am.GetRawStream($en)){continue}
    if(@($en.Bundles) -notcontains $bid -and @($en.AddedBundles) -notcontains $bid){ [void]$en.AddToBundle($bid); $slBdlCount++ }
    $re=$am.GetResEntry($en.Name.ToLowerInvariant())
    if($re -and $null -ne $am.GetRawStream($re)){
      if(@($re.Bundles) -notcontains $bid -and @($re.AddedBundles) -notcontains $bid){ [void]$re.AddToBundle($bid); $slBdlCount++ }
      if($re.ResType -eq [uint32][FrostySdk.Managers.ResourceType]::MeshSet){
        $ms=$am.GetType().GetMethod('GetResAs').MakeGenericMethod($mt).Invoke($am,@($re,$null))
        foreach($ld in $ms.Lods){ if($ld.ChunkId -ne [guid]::Empty){ $ce=$am.GetChunkEntry($ld.ChunkId); if($ce -and $null -ne $am.GetRawStream($ce)){ if(@($ce.Bundles) -notcontains $bid -and @($ce.AddedBundles) -notcontains $bid){[void]$ce.AddToBundle($bid);$slBdlCount++}; $script:trackChunks+=,@($ld.ChunkId,[uint32]$ms.NameHash) } } }
      } elseif($re.ResType -eq [uint32][FrostySdk.Managers.ResourceType]::Texture){
        $tx=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($re,$null))
        if($tx.ChunkId -ne [guid]::Empty){ $ce=$am.GetChunkEntry($tx.ChunkId); if($ce -and $null -ne $am.GetRawStream($ce) -and @($ce.Bundles) -notcontains $bid -and @($ce.AddedBundles) -notcontains $bid){[void]$ce.AddToBundle($bid);$slBdlCount++} }
      }
    }
    if($en.Type -eq 'SoundWaveAsset'){
      $sw=$am.GetEbx($en.Name)
      foreach($c in $sw.RootObject.Chunks){ if($c.ChunkId -ne [guid]::Empty){ $ce=$am.GetChunkEntry($c.ChunkId); if($ce -and $null -ne $am.GetRawStream($ce) -and @($ce.Bundles) -notcontains $bid -and @($ce.AddedBundles) -notcontains $bid){[void]$ce.AddToBundle($bid);$slBdlCount++} } }
    }
  }
  foreach($dg in $en.DependentAssets){ $bq.Enqueue($dg) }
}
"spotlight xpack1 bundle items added: $slBdlCount"

# 3. Clone Unlock + WeaponComponentData at END of Chassis.Components
$slW=Clone-Sl $scByF[[uint32]0x01606489L]
$slW.WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($slWRef)
$slW.WeaponItemHash=[uint32]4264184399
$slU=Clone-Sl $scByF[[uint32]0x01f72b32L]
$slU.Components.Clear()
$slU.Components.Add([FrostySdk.Ebx.PointerRef]::new([object]$slW))
$slU.UnlockAssetGuid=$zp_u.RootInstanceGuid
$slU.UnlockIdentifier=$zp_u.RootObject.Identifier
$slU.DeactivateCheckOnEnteringEntry=$false
$xt_ch=[TreeIx]::Kind($xb_before,'ChassisComponentData')[0]
$xt_ch.Components.Add([FrostySdk.Ebx.PointerRef]::new([object]$slU))

# 4. Clone 1P Effect, 3P Effect, LensFlareComponentData + inner LensFlareEntityData at right cupola lamp (+X yellow circle, 0.86x relative to $zc_yaw)
$fx1P=Clone-Sl $scByF[[uint32]0x03b2292dL]
$fx3P=Clone-Sl $scByF[[uint32]0x0315b349L]
$lfc=Clone-Sl $scByF[[uint32]0x036ecf4dL]
$lfeSrc=$scByF[[uint32]0x036ecf4dL].LensFlare.Internal
$lfe=Clone-Sl $lfeSrc
$lfe.Visible=$false
$lfc.LensFlare=[FrostySdk.Ebx.PointerRef]::new([object]$lfe)

# Right cupola searchlight front lens (+X) exact center in 0.86x space relative to $zc_yaw: (+0.1584, +1.2951, -0.0312) -> 1.0x (+0.1842, +1.5059, -0.0363)
foreach($vc in $fx1P,$fx3P,$lfc){
  $m=[Activator]::CreateInstance($vc.Transform.GetType())
  $m.right.x=[single]1;$m.up.y=[single]1;$m.forward.z=[single]1
  $m.trans.x=[single](0.1584);$m.trans.y=[single](1.2951);$m.trans.z=[single](-0.0312)
  $vc.Transform=$m
}

# Swap out 1 isolated 3-object StanceFilter(HMG_Firing_FT-17) from $zc_pit -> end of $chassis, and insert 3 visual components into $zc_yaw so ZERO parts shift!
$hmgU=XaUnlock 'HMG_Firing_FT-17'
$sfHmg=$null
foreach($sf in [TreeIx]::Kind($xb_before,'StanceFilterComponentData')){
  if($sf.Components.Count -eq 1 -and [object]::ReferenceEquals($sf.Components[0].Internal,$hmgU)){$sfHmg=$sf;break}
}
if(!$sfHmg){throw 'missing isolated HMG StanceFilter'}
$pSf=XaParent $sfHmg; $sfRef=$pSf[0][$pSf[1]]; $pSf[0].RemoveAt($pSf[1])
$pPit=XaParent $zc_pit; if(![object]::ReferenceEquals($pPit[0],$zc_yaw.Components)){throw 'yaw bone'}
$pPit[0].Insert($pPit[1]+1,[FrostySdk.Ebx.PointerRef]::new([object]$lfc))
$pPit[0].Insert($pPit[1]+1,[FrostySdk.Ebx.PointerRef]::new([object]$fx3P))
$pPit[0].Insert($pPit[1]+1,[FrostySdk.Ebx.PointerRef]::new([object]$fx1P))
$xt_ch.Components.Add($sfRef)

# 5. Clone helper logic objects into $entity.Components + reuse FT17 SpottingComponentData
$slPref=Clone-Sl $scByF[[uint32]0x0e074273L]; $slPref.Blueprint=New-Ref $eqCp
$dl0=Clone-Sl $scByF[[uint32]0x0059dc69L]
$dlPre=Clone-Sl $scByF[[uint32]0x03f58388L]
$dlEnd=Clone-Sl $scByF[[uint32]0x031e6b17L]
$cb1P=Clone-Sl $scByF[[uint32]0x0a1690f7L]
$cb3P=Clone-Sl $scByF[[uint32]0x0a18144bL]
foreach($h in $slPref,$dl0,$dlPre,$dlEnd,$cb1P,$cb3P){ $entity.Components.Add([FrostySdk.Ebx.PointerRef]::new([object]$h)) }

$spotC=[TreeIx]::Kind($xb_before,'SpottingComponentData')
if($spotC.Count -ne 1){throw "expected 1 SpottingComponentData, got $($spotC.Count)"}
$spotC=$spotC[0]
$spotC.Flags=[uint32]($spotC.Flags -bor 0x18000000)
$spotC.AutoSpottingTimeInterval=[single]0.2

# Locate IVF1 camera, aim/transform prefab, and VehicleInformationPrefab
$cam1P=@([TreeIx]::Kind($xb_before,'CameraComponentData') | ?{$_.IsFirstPerson})
if($cam1P.Count -ne 1){throw 'driver 1P camera'}; $cam1P=$cam1P[0]
$vehInfo=$null
foreach($o in $vehicle.Objects){
  if([TreeIx]::T($o) -eq 'LogicPrefabReferenceObjectData' -and $am.GetEbxEntry($o.Blueprint.External.FileGuid).Name -like '*VehicleInformationPrefab*'){$vehInfo=$o;break}
}
if(!$vehInfo){throw 'missing VehicleInformationPrefab'}

# Wire EventConnections & PropertyConnections (templates from St. Chamond so Realm/TargetType/Flags match)
$ecTplCl=$null; $ecTplNet=$null; $ecTplCS=$null; $pcTpl=$null; $pcTpl1=$null; $pcTpl18=$null
foreach($q in $sc.RootObject.EventConnections){
  if([object]::ReferenceEquals($q.Source.Internal,$scByF[[uint32]0x03f58388L]) -and [object]::ReferenceEquals($q.Target.Internal,$scByF[[uint32]0x036ecf4dL])){$ecTplCl=$q}
  if([object]::ReferenceEquals($q.Source.Internal,$sc.RootObject.Object.Internal) -and [object]::ReferenceEquals($q.Target.Internal,$scByF[[uint32]0x036ecf4dL])){$ecTplNet=$q}
  if([object]::ReferenceEquals($q.Source.Internal,$scByF[[uint32]0x01606489L]) -and [object]::ReferenceEquals($q.Target.Internal,$scByF[[uint32]0x0e074273L])){$ecTplCS=$q}
}
foreach($q in $sc.RootObject.PropertyConnections){
  if([object]::ReferenceEquals($q.Source.Internal,$scByF[[uint32]0x0e074273L]) -and [object]::ReferenceEquals($q.Target.Internal,$scByF[[uint32]0x19038280L])){
    if($q.Flags -eq 1){$pcTpl1=$q}else{$pcTpl=$q}
  }
  if([object]::ReferenceEquals($q.Source.Internal,$scByF[[uint32]0x01f72b32L]) -and [object]::ReferenceEquals($q.Target.Internal,$scByF[[uint32]0x0e074273L])){$pcTpl18=$q}
}
if(!$ecTplCl -or !$ecTplNet -or !$ecTplCS -or !$pcTpl -or !$pcTpl1 -or !$pcTpl18){throw 'missing spotlight connection templates'}

function Add-SlEv($tpl,$s,$sid,$t,$tid){
  $q=[TreeIx]::Dup($tpl)
  $q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$s)
  $q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$t)
  $se=[TreeIx]::Dup($q.SourceEvent); [Ry]::Set($se,'Id',[int]$sid); if($se.GetType().GetProperty('Name')){$se.Name='0x{0:x8}' -f [int]$sid}; $q.SourceEvent=$se
  $te=[TreeIx]::Dup($q.TargetEvent); [Ry]::Set($te,'Id',[int]$tid); if($te.GetType().GetProperty('Name')){$te.Name='0x{0:x8}' -f [int]$tid}; $q.TargetEvent=$te
  $vehicle.RootObject.EventConnections.Add($q)
}
function Add-SlPc($tpl,$s,$sf,$t,$tf){
  $q=[TreeIx]::Dup($tpl)
  $q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$s); $q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$t)
  $q.SourceFieldId=[int]$sf; $q.SourceField='0x{0:x8}' -f [int]$sf
  $q.TargetFieldId=[int]$tf; $q.TargetField='0x{0:x8}' -f [int]$tf
  $pc.Add($q)
}

# Initial OFF + OnDestroyed OFF
Add-SlEv $ecTplCl $dl0 (Hx 0x0b87df4bL) $fx1P (Hx 0x7c89bb7dL)
Add-SlEv $ecTplCl $dl0 (Hx 0x0b87df4bL) $fx3P (Hx 0x7c89bb7dL)
Add-SlEv $ecTplCl $dl0 (Hx 0x0b87df4bL) $lfc  (Hx 0xf90216b1L)
Add-SlEv $ecTplNet $entity (Hx 0xa96f26e7L) $fx1P (Hx 0x7c89bb7dL)
Add-SlEv $ecTplNet $entity (Hx 0xa96f26e7L) $fx3P (Hx 0x7c89bb7dL)
Add-SlEv $ecTplNet $entity (Hx 0xa96f26e7L) $lfc  (Hx 0xf90216b1L)
# Trigger -> Spotting Prefab + Delays
Add-SlEv $ecTplCS $slW (Hx 0xb1fa96cbL) $slPref (Hx 0xec6eccb7L)
Add-SlEv $ecTplCl $slW (Hx 0xb1fa96cbL) $dlPre  (Hx 0x00597302L)
Add-SlEv $ecTplCl $slW (Hx 0xb1fa96cbL) $dlEnd  (Hx 0x00597302L)
# Light ON after 0.777s (LensFlare + 1P/3P compare) & OFF at 5.38s
Add-SlEv $ecTplCl $dlPre (Hx 0x0b87df4bL) $lfc  (Hx 0x8ba423e4L)
Add-SlEv $ecTplCl $dlPre (Hx 0x0b87df4bL) $cb1P (Hx 0x00597302L)
Add-SlEv $ecTplCl $dlPre (Hx 0x0b87df4bL) $cb3P (Hx 0x00597302L)
Add-SlEv $ecTplCl $cb1P  (Hx 0xaa8e5552L) $fx1P (Hx 0x0dc0efa5L)
Add-SlEv $ecTplCl $cb3P  (Hx 0xfb1e95d9L) $fx3P (Hx 0x0dc0efa5L)
Add-SlEv $ecTplCl $dlEnd (Hx 0x0b87df4bL) $lfc  (Hx 0xf90216b1L)
Add-SlEv $ecTplCl $dlEnd (Hx 0x0b87df4bL) $fx3P (Hx 0x7c89bb7dL)
Add-SlEv $ecTplCl $dlEnd (Hx 0x0b87df4bL) $fx1P (Hx 0x7c89bb7dL)
# Properties: 1P camera -> CompareBool + VE flash; Unlock & Info & SpottingComponent
Add-SlPc $pcTpl   $cam1P   (Hx 0xfff52c2cL) $cb1P   (Hx 0x7c80c0cbL)
Add-SlPc $pcTpl   $cam1P   (Hx 0xfff52c2cL) $cb3P   (Hx 0x7c80c0cbL)
Add-SlPc $pcTpl18 $cam1P   (Hx 0xfff52c2cL) $slPref (Hx 0x2c5352b4L)
Add-SlPc $pcTpl18 $slU     (Hx 0x0fd24d0eL) $slPref (Hx 0xa1bdbd08L)
Add-SlPc $pcTpl18 $vehInfo (Hx 0x27a6ea1eL) $slPref (Hx 0xbc5dfd3cL)
Add-SlPc $pcTpl   $slPref  (Hx 0x17b610f6L) $spotC  (Hx 0x17b60cf6L)
Add-SlPc $pcTpl1  $slPref  (Hx 0x4c1bd623L) $spotC  (Hx 0xa0ac5743L)
}

$xb_after=[TreeIx]::All($entity);$xt_m=[TreeIx]::Moved($xb_before,$xb_after,'PartComponentData')
"tree $($xb_before.Count) -> $($xb_after.Count) parts moved $xt_m";if($xt_m -ne 0 -or $xb_after.Count -ne $xb_before.Count+11){throw 'component tree'}
foreach($row in @('ClientRuntimeComponentCount',5),@('ServerRuntimeComponentCount',2),@('ClientRuntimeTransformationCount',4),@('ServerRuntimeTransformationCount',1)){
  $n=$row[0];$was=$entity.$n;$entity.$n=$was+$row[1]
  if($entity.$n -ne @{ClientRuntimeComponentCount=193;ServerRuntimeComponentCount=171;ClientRuntimeTransformationCount=154;ServerRuntimeTransformationCount=131}[$n]){throw "count $n"}
  "$n $was -> $($entity.$n)"
}

# Turret durability 400 -> 425
$xd=@();foreach($o in $vehicle.Objects){if([TreeIx]::T($o) -eq 'AngleDamageEntityData' -and $o.MaxHealth -eq 400){$xd+=$o}};if($xd.Count -ne 1){throw 'turret durability'}
$xd_t=@();foreach($q in $vehicle.RootObject.LinkConnections){if([object]::ReferenceEquals($q.Source.Internal,$xd[0])){$o=$q.Target.Internal;if([TreeIx]::T($o) -eq 'PartComponentData'){$xd_t+=[int]$o.HealthStates[0].Internal.PartIndex}}}
"turret damage parts $($xd_t -join ',')";if($xd_t -notcontains 31){throw 'not the turret'};$xd[0].MaxHealth=425
"crew kit + spotlight done"
}
