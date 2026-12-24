# vehicle points at its art, gun parts, unlock tables
# ---- v0.29 vehicle points at its own art
$entity.HudData.IconName='vehicles.IS2'
$tigerItem=Get-PlainHash ($newName.Split('/')[-1]);$entity.HudData.VehicleItemHash=$tigerItem
$n9=0;$n8=0;$n7=0
foreach($obj in $vehicle.Objects){try{$k9=$obj.GetType().Name}catch{continue}
 if($k9 -eq 'HealthStateData' -and $obj.SpawnedBangerBlueprint.Type.ToString() -eq 'External' -and $obj.SpawnedBangerBlueprint.External.FileGuid -eq $wbGuid){$obj.SpawnedBangerBlueprint=New-Ref $wbp;$n9++}
 if($k9 -eq 'ObjectVariationComponentData'){$inner=$ovd.RootObject.Data.Internal;if($inner.GetType().Name -ne 'ObjectVariationComponentAsset' -or $obj.ObjectVariationAsset.External.ClassGuid -ne $inner.GetInstanceGuid().ExportedGuid){throw 'variation level'};$im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$ovd.FileGuid;$im.ClassGuid=$inner.GetInstanceGuid().ExportedGuid;$obj.ObjectVariationAsset=[FrostySdk.Ebx.PointerRef]::new($im);$n8++}
 if($k9 -match 'MeshComponentData$' -and "$($obj.Mesh.Type)" -eq 'External' -and $blank[$obj.Mesh.External.FileGuid]){$obj.Mesh=New-Ref $blank[$obj.Mesh.External.FileGuid];$n7++}}
if($n9 -ne 1 -or $n8 -ne 1 -or $n7 -ne 3){throw "wreck/variation refs $n9 $n8 $n7"}
# v0.32 the gun parts are switched by the package id; damaged turret/hull keep the intact tiger part
# v0.73 gun parts follow the main gun unlock, which both packages carry
$gp_z=$zh_u;foreach($pq in $own,$own2){if(!@($pq.RootObject.Unlocks|?{$_.External.FileGuid -eq $zh_u.FileGuid}).Count){throw 'package without main gun'}}
$oldId=[uint32]$am.GetEbx($pack0).RootObject.Identifier;$idn=0;$hpn=0
foreach($obj in $vehicle.Objects){try{$k9=$obj.GetType().Name}catch{continue}
 if($k9 -eq 'BFUnlockComponentData' -and [uint32]$obj.UnlockIdentifier -eq $oldId){if([string]$obj.UnlockAssetGuid -ne [string]$am.GetEbx($pack0).RootInstanceGuid){throw 'package guid'};$obj.UnlockIdentifier=$gp_z.RootObject.Identifier;$obj.UnlockAssetGuid=[guid]$gp_z.RootInstanceGuid;$idn++}
 if($k9 -eq 'PartComponentData' -and $obj.HealthStates.Count -eq 2){
  $hs0=$obj.HealthStates[0].Internal;$hs1=$obj.HealthStates[1].Internal
  if("$($hs0.PartIndex)" -in '29','37','6','11','27'){if([int]$hs1.PartIndex -ne [int]$hs0.PartIndex+1){throw 'damage part'};$hs1.PartIndex=$hs0.PartIndex;$hpn++}}}
"gun ids $idn damage parts $hpn";if($idn -ne 2 -or $hpn -ne 5){throw 'gun id or damage part'}

foreach($dx in 5,9){$dn=0;foreach($o in [TreeIx]::Kind([TreeIx]::All($entity),'PartComponentData')){foreach($h in $o.HealthStates){if($h.Internal.PartIndex -eq $dx){$dn++}}};if($dn -ne 1){throw "DShK part $dx has $dn owners"}}
$chassis=[TreeIx]::Kind([TreeIx]::All($entity),'ChassisComponentData')[0]
# after scaling, the DShK bones must sit exactly on the pivots cut into the mesh
foreach($dx in 5,9){foreach($b0 in $chassis.Components){$b1=$b0.Internal;if($b1 -isnot [FrostySdk.Ebx.AimRotationBoneComponentData] -or $b1.IsAimRotationBoneRoot){continue};$b2=$b1.Components[0].Internal;$sum=@($b1,$b2);if($dx -eq 9){$sum+=$b2.Components[1].Internal};$j=0;foreach($ax in 'x','y','z'){$v=0;foreach($o in $sum){$v+=$o.Transform.trans.$ax};if([Math]::Abs($v-$is2Dshk.pivots."$dx"[$j]) -gt .001){throw "DShK pivot $dx $ax $v"};$j++};"DShK pivot $dx ok"}}
$vehicle.Update()
$am.ModifyEbx($newName,$vehicle)
"vehicle saved"

$tank='Gameplay/BlueprintBundles/Vehicles_Tank_Class'
$tc=$am.GetEbx($tank)
if($tc.RootObject.Bundles.Count -ne 7){throw 'tank class count'}
$all=$am.GetEbx('Gameplay/BlueprintBundles/Vehicles_Spawnable_All')
$tc.RootObject.Bundles.Add($all.RootObject.Bundles[23])
$am.ModifyEbx($tank,$tc)
$spn='Gameplay/VehicleSpawnerPrefabs/SpawnerPrefab_Tanker'
$sp=$am.GetEbx($spn)
$map=($sp.Objects|Where-Object SelectionItemGroups).SelectionItemGroups
$group=($am.GetEbx($spn,$true).Objects|Where-Object SelectionItemGroups).SelectionItemGroups[2]
$group.GroupName='is2'
$group.Variations[0].ItemId='is2'
$group.Variations[0].MappedIndex=7
$map.Add($group)
$am.ModifyEbx($spn,$sp)
$pkg='Gameplay/Vehicles/FRA_Renault-FT17/Unlocks/FT_Packages'
$pe=$am.GetEbxEntry($pkg)
$pn='Gameplay/Vehicles/Custom_IS2/IS2_Packages'
$pk=Copy-Ebx $pkg $pn
$pk.RootObject.VehicleClassId='is2'
$pk.RootObject.ResourceName='IS2'
$pk.RootObject.NameSid='ID_IS2_VNAME'
$kept=0
foreach($obj in $pk.Objects){if($obj.GetType().Name -eq 'CustomizationUnlockParts' -and $obj.UICategorySid.ToString() -eq 'ID_P_CAT_PACKAGE'){
 while($obj.SelectableUnlocks.Count -gt 1){$obj.SelectableUnlocks.RemoveAt(1)}
 if($am.GetEbxEntry($obj.SelectableUnlocks[0].External.FileGuid).Name -notlike '*Package_37mm'){throw 'package'};$kept++}}
if($kept -ne 1){throw 'package list'}
$n9=0;foreach($obj in $pk.Objects){if($obj.GetType().Name -eq 'CustomizationUnlockParts' -and $obj.UICategorySid.ToString() -eq 'ID_P_CAT_PAINT'){
 $li=$obj.SelectableUnlocks;if($am.GetEbxEntry($li[0].External.FileGuid).Name -ne 'Gameplay/Camo/U_NoCamo'){throw 'paint list'}
 while($li.Count -gt 1){$li.RemoveAt(1)};foreach($sk in $skins){$li.Add((New-Ref $sk.Unlock))};$n9++}}
if($n9 -ne 1){throw 'paint part'}
foreach($obj in $pk.Objects){if($obj.GetType().Name -eq 'CustomizationUnlockParts' -and $obj.UICategorySid.ToString() -eq 'ID_P_CAT_PACKAGE'){$obj.SelectableUnlocks[0]=New-Ref $own;$obj.SelectableUnlocks.Add((New-Ref $own2));if($obj.SelectableUnlocks.Count -ne 2){throw 'package row'}}}
Add-NewAsset $pk (@($pe.Bundles)+@($bid))
$teams=@()
foreach($e in $am.EnumerateEbx()){
 if($e.Name -like 'Gameplay/Teams/BFTeamData_*' -and $e.DependentAssets.Contains($pe.Guid)){
  $team=$am.GetEbx($e.Name)
  $team.RootObject.VehicleCustomization.Add((New-Ref $pk))
  $team.Update()
  $am.ModifyEbx($e.Name,$team)
  $teams+=$e.Name
 }
}
"teams $($teams.Count)"

$updatedRegistries=0
foreach($e in $am.EnumerateEbx()){
 if($e.Type -ne 'NetworkRegistryAsset' -or $e.Name -notmatch '(^|/)levels/(mp|frontend)' -or !$e.DependentAssets.Contains($pe.Guid)){continue}
 $level=$am.GetEbx($e.Name)
 $refs=$level.RootObject.Objects
 if(@($refs|Where-Object {$_.External.FileGuid -eq $pe.Guid -and $_.External.ClassGuid -eq $am.GetEbx($pkg).RootInstanceGuid}).Count -ne 1){throw $e.Name}
 $refs.Add((New-Ref $pk))
 $level.Update()
 $am.ModifyEbx($e.Name,$level)
 $updatedRegistries++
}
"updated registries $updatedRegistries"
$n9=0
foreach($e in $am.EnumerateEbx()){
 if($e.Type -ne 'NetworkRegistryAsset' -or $e.Name -notmatch '(^|/)levels/(mp|frontend)' -or !$e.ContainsDependency($paintGuid)){continue}
 $level=$am.GetEbx($e.Name);$refs=$level.RootObject.Objects
 if(@($refs|?{$_.External.FileGuid -eq $paintGuid -and $_.External.ClassGuid -eq $paintRoot}).Count -ne 1){throw $e.Name}
 foreach($un in $extra){$refs.Add((New-Ref $un))}
 $level.Update();$am.ModifyEbx($e.Name,$level);$n9++
}
"skin registries $n9"
if($n9 -lt 30){throw 'skin registries'}
# v0.33 every map has a sorted table of all unlock ids; the new ids are registered there too
$zz_ids=@($extra|%{[uint32]$_.RootObject.Identifier});$zz_ref=[uint32]$am.GetEbx($pack0).RootObject.Identifier;$zz_n=0;$zz_names=@()
if($zz_ids.Count -ne $extra.Count){throw 'new ids'}
foreach($zz_e in @($am.EnumerateEbx())){
 if($zz_e.Type -ne 'LevelData' -or $zz_e.Name -notmatch '(^|/)levels/(mp|frontend)'){continue}
 $zz_lv=$am.GetEbx($zz_e.Name);$zz_tb=$zz_lv.RootObject.UnlockIdTable.Identifiers
 if(!$zz_tb -or !$zz_tb.Contains($zz_ref)){continue}
 $zz_was=$zz_tb.Count;for($zz_k=1;$zz_k -lt $zz_was;$zz_k++){if($zz_tb[$zz_k-1] -ge $zz_tb[$zz_k]){throw "unsorted $($zz_e.Name)"}}
 foreach($zz_id in $zz_ids){$zz_at=$zz_tb.BinarySearch($zz_id);if($zz_at -ge 0){throw 'id taken'};$zz_tb.Insert(-$zz_at-1,$zz_id)}
 if($zz_tb.Count -ne $zz_was+$($zz_ids.Count) -or $zz_lv.RootObject.UnlockIdTable.Identifiers.Count -ne $zz_tb.Count){throw 'id table'}
 for($zz_k=1;$zz_k -lt $zz_tb.Count;$zz_k++){if($zz_tb[$zz_k-1] -ge $zz_tb[$zz_k]){throw 'id order'}}
 $zz_lv.Update();$am.ModifyEbx($zz_e.Name,$zz_lv);$zz_n++;$zz_names+=$zz_e.Name
}
"unlock tables $zz_n $($zz_names -join ' ')";if($zz_n -lt 10){throw 'unlock tables'}
# unlock catalogue of the multiplayer profile
$pf='Persistence/PlayerTypeProfiles/MPProfile';$pr9=$am.GetEbx($pf)
$taken=@{};foreach($x9 in $pr9.RootObject.UnlockInfos){$taken[[uint32]$x9.Identifier]=1}
foreach($un in $extra){
 $ui=[uint32]$un.RootObject.Identifier;$un9="$($un.RootObject.DebugUnlockId)"
 if($taken[$ui]){throw 'unlock id taken'}
 $info=@($am.GetEbx($pf,$true).RootObject.UnlockInfos|?{"$($_.StringId)" -eq 'U_FRA_FT-17_Paint_01'});if($info.Count -ne 1){throw 'profile row'}
 $info=$info[0];$info.UnlockGuid=$un.RootInstanceGuid;$info.Identifier=$ui;$info.StringId=$un9
 $pr9.RootObject.UnlockInfos.Add($info);$pr9.RootObject.OrderedUnlockNames.Add($pr9.RootObject.OrderedUnlockNames[0].GetType()::new($un9))
}
$pr9.Update();$am.ModifyEbx($pf,$pr9)
