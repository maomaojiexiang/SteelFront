# interface: icons, rows, packages, slot 5, deploy preview, HUD root
# ---- interface
$uib=@($am.GetBundleId('win32/ui/static/uistaticbundle'))
$side="$dir\ui"
$paintTex='UI/Textures/Persistence/Fancy/FT_17U_FRA_FT-17_PAINT_01';$lineTex='UI/Textures/Icons/HudIcons/Vehicles/FRARenaultFt-17';$depTex='UI/Textures/Deploy/Vehicles/Tank-Light'
$null=New-Tex $lineTex 'UI/Textures/Icons/HudIcons/Vehicles/T3485' "$side\T3485-HUD.bc3" $uib $false
$pkTex='UI/Textures/Icons/HudIcons/VehiclePackages/light-close-support-tank';$null=New-Tex $pkTex 'UI/Textures/Icons/HudIcons/VehiclePackages/T3485' "$dir\ui\T3485-Package.bc3" $uib $false
$null=New-Tex $depTex 'UI/Textures/Deploy/Vehicles/Tank-T3485' "$side\T3485-Deploy.bc3" $uib $false
foreach($sk in $skins){$sk.Thumb='UI/Textures/Persistence/Fancy/'+$sk.Key;$null=New-Tex $paintTex $sk.Thumb "$dir\ui\$($sk.Key).bc3" $uib $false}
function Add-Item($asset,$sample,$edit){
 $fresh=$am.GetEbx($asset.RootObject.Name.ToString(),$true)
 $it=@($fresh.RootObject.Items|%{$_.Internal}|?{"$($_.Name)" -eq $sample});if($it.Count -ne 1){throw "item $sample"}
 if(@($asset.RootObject.Items|?{[object]::ReferenceEquals($_.Internal,$it[0])}).Count){throw 'shared item'}
 & $edit $it[0];$it[0].SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $asset.AddObject($it[0],$false);$asset.RootObject.Items.Add([FrostySdk.Ebx.PointerRef]::new([object]$it[0]))
}
$md='UI/Metadata/UICamoMetaData';$cm=$am.GetEbx($md)
foreach($sk in $skins){Add-Item $cm 'ID_P_SKIN_NAME_FT_01' {param($o) $o.Name='ID_T3485_SKIN_'+$sk.Dir;$o.BaseName='ID_T3485_VNAME_UP';$o.Description='ID_T3485_SKIN_DESC_'+$sk.Dir;$o.TexturePath='UI/Textures/Deploy/Vehicles/Tank-T3485';$o.IconTexturePath='UI/Textures/Deploy/Vehicles/Tank-T3485';$o.UnlockTexturePath=$sk.Thumb;$o.__Id='U_'+$sk.Key;$o.ItemIds[0]=[uint32]$sk.Id}}
$cm.Update();$am.ModifyEbx($md,$cm)
$md='UI/Metadata/UIVehicleMetaData';$vm=$am.GetEbx($md)
Add-Item $vm 'ID_P_VNAME_UP_FT17' {param($o) $o.Name='ID_T3485_VNAME_UP';$o.Description='ID_T3485_VDESC';$o.TexturePath='UI/Textures/Icons/HudIcons/Vehicles/T3485';$o.__Id='U_T3485_VEHICLE';$o.ItemIds[0]=[uint32]$tigerItem}
$vm.Update();$am.ModifyEbx($md,$vm)
$md='UI/Metadata/UIVehicleAccessoryMetaData';$ac=$am.GetEbx($md)
$q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($am.GetResEntry('ui/textures/icons/hudicons/vehiclepackages/light-close-support-tank'),$null));"stock package icon $($q.Width)x$($q.Height)"
Add-Item $ac 'ID_P_VNAME_P_LIGHT_SUPPORT' {param($o) $o.Name='ID_T3485_PKG_88';$o.Description='ID_T3485_PKG_88_DESC';$ic=if($q.Width -eq 128){'UI/Textures/Deploy/Vehicles/Tank-T3485'}else{'UI/Textures/Icons/HudIcons/VehiclePackages/T3485'};$o.TexturePath=$ic;$o.IconTexturePath=$ic;$o.UnlockTexturePath=$ic;$o.__Id='U_T3485_Package_88';$o.ItemIds[0]=[uint32]$own.RootObject.Identifier}
Add-Item $ac 'ID_P_VNAME_P_LIGHT_SUPPORT' {param($o) $o.Name='ID_T3485_PKG_88B';$o.Description='ID_T3485_PKG_88B_DESC';$ic=if($q.Width -eq 128){'UI/Textures/Deploy/Vehicles/Tank-T3485'}else{'UI/Textures/Icons/HudIcons/VehiclePackages/T3485'};$o.TexturePath=$ic;$o.IconTexturePath=$ic;$o.UnlockTexturePath=$ic;$o.__Id='U_T3485_Package_88B';$o.ItemIds[0]=[uint32]$own2.RootObject.Identifier}
# v0.75 HE row with its own name; the stock Renault 37 mm row is left alone
$zh_id=[uint32]$am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Primary_37mm').RootObject.Identifier;$zh_row=@($am.GetEbx('UI/Metadata/UIVehicleAccessoryMetaData').RootObject.Items|%{$_.Internal}|?{$_ -and $_.ItemIds -contains $zh_id});if($zh_row.Count -ne 1){throw "he row $($zh_row.Count)"};$zh_nm="$($zh_row[0].Name)";"stock he row $zh_nm"
Add-Item $ac $zh_nm {param($o) $o.Name='ID_T3485_ITEM_HE88';$o.Description='ID_T3485_IDESC_HE88';$o.__Id='U_T3485_HE88';$o.ItemIds[0]=[uint32]$zh_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){throw 'he item'}}
# v0.76 hull MG row: the coax row's copy with its own name
Add-Item $ac 'ID_P_VNAME_ITEM_COAX' {param($o) $o.Name='ID_T3485_ITEM_HULLMG';$o.Description='ID_T3485_IDESC_HULLMG';$o.__Id='U_T3485_HullMG';$o.ItemIds[0]=[uint32]$zm_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){throw 'hull mg item'}}
# v0.72 F3 weapon row: the trench periscope line art and its own name; same category as the coax row it replaces
$zq_t=$am.GetEbxEntry('UI/Textures/Persistence/Gadgets/Lineart/GadgetTrenchPeriscope');if(!$zq_t){throw 'periscope icon'};"periscope icon bundles $(@($zq_t.Bundles).Count)"
Add-Item $ac 'ID_P_VNAME_ITEM_COAX' {param($o) $o.Name='ID_T3485_ITEM_PERISCOPE';$o.Description='ID_T3485_IDESC_PERISCOPE';foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){$o.$k='UI/Textures/Persistence/Gadgets/Lineart/GadgetTrenchPeriscope'};$o.__Id='U_T3485_Periscope';$o.ItemIds[0]=[uint32]$zq_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1 -or "$($o.Category)" -ne 'ID_P_CAT_SECONDARY'){throw 'periscope item'}}
# v0.75 package rows describe the tiger: vehicle hash -> tiger text, seat list -> driver kit / hull MG / periscope
$fv_ids=@($own.RootObject.Unlocks|%{[uint32]$am.GetEbx($am.GetEbxEntry($_.External.FileGuid).Name).RootObject.Identifier});if($fv_ids.Count -ne 5 -or $fv_ids -notcontains [uint32]$zh_u.RootObject.Identifier){throw 'kit ids'}
$fv_n=0
foreach($it in $ac.RootObject.Items){$o=$it.Internal;if(!$o -or "$($o.Name)" -notin 'ID_T3485_PKG_88','ID_T3485_PKG_88B'){continue}
 $fl=$o.FactionVehicleInformation;if($fl.Count -ne 1){throw 'faction info'};$o.HudType='t3485';$fi=$fl[0];$fi.VehicleHash=[uint32]$tigerItem
 $sl=$fi.SeatList;$ss=$sl.Seats;if($ss.Count -ne 1){throw 'seat list'};$s0=$ss[0]
 $ws=$s0.Weapons;$ws.Clear();foreach($id in $fv_ids){$ws.Add([uint32]$id)};$s0.Weapons=$ws;$ss[0]=$s0
 $p=1;foreach($w9 in ,@([uint32]$zm_u.RootObject.Identifier)){$sx=[TreeIx]::Dup($s0);$nl=[Activator]::CreateInstance($ws.GetType());foreach($id in $w9){$nl.Add([uint32]$id)};$sx.Weapons=$nl;$sx.PreferredOrder=$p++;$ss.Add($sx)}
 $sl.Seats=$ss;$fi.SeatList=$sl;$fl[0]=$fi
 if($o.FactionVehicleInformation[0].VehicleHash -ne [uint32]$tigerItem -or $o.FactionVehicleInformation[0].SeatList.Seats.Count -ne 2 -or $o.FactionVehicleInformation[0].SeatList.Seats[0].Weapons.Count -ne 5 -or $o.FactionVehicleInformation[0].SeatList.Seats[1].Weapons[0] -ne [uint32]$zm_u.RootObject.Identifier){throw 'faction info set'};$fv_n++}
"package rows $fv_n";if($fv_n -ne 2 -or @($ac.RootObject.Items|%{$_.Internal}|?{$_ -and "$($_.HudType)" -eq 't3485'}).Count -ne 2){throw 'package rows'}
# slot 5: the shared machinery (fifth loadout slot, status rows, loading bar) comes with the tiger base mod; the T-34 only adds its AP row
& {
$cat5='ID_P_CAT_SLOT5'
Add-Item $ac 'ID_P_VNAME_ITEM_37MM_AIR' {param($o) $o.Name='ID_T3485_ITEM_AP88';$o.Description='ID_T3485_IDESC_AP88';$o.Category=$cat5;$o.__Id='U_T3485_AP88';foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){$o.$k='UI/Textures/Icons/HudIcons/Putilov_Antitank'};$b1=@($am.GetEbxEntry('UI/Textures/Icons/HudIcons/vehiclePackages/medium-AT-shell').Bundles|sort);$b2=@($am.GetEbxEntry('UI/Textures/Icons/HudIcons/Putilov_Antitank').Bundles|sort);$miss=@($b1|?{$b2 -notcontains $_}).Count;"slot5 icon bundles $($b1.Count) $($b2.Count) missing $miss";if($miss -and $b2.Count -eq 0){throw 'icon bundle'};$o.ItemIds[0]=[uint32]$zp_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){throw 'ap item'}}
$n='UI/Ingame/Customization/Logic/VehicleInventoryLoadoutConfiguration';if($am.GetEbx($n).RootObject.Slots.Count -ne 5){throw 'slot 5 from the base mod'}
}
$ac.Update();$am.ModifyEbx($md,$ac)
# three shared atlases: only empty pixels are used, every stock icon keeps its bytes
function Set-Atlas($res,$file){
 $q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($am.GetResEntry($res),$null))
 $d=[IO.File]::ReadAllBytes($file);if($d.Length -ne $q.ChunkSize){throw "atlas $res"};if(!$am.ModifyChunk($q.ChunkId,$d,$null)){"atlas note $res"}
}
function Set-Uv($o,$u0,$v0,$u1,$v1,$a,$b){$o.$a.x=[single]$u0;$o.$a.y=[single]$v0;$o.$b.x=[single]$u1;$o.$b.y=[single]$v1}
Set-Atlas 'ui/textures/uivehicleiconswin32' "$dir\ui\uiveh.bc3"
Set-Atlas 'ui/shared/texturemappings/vehicledeploytexturestinywin32' "$dir\ui\tiny.bc3"
Set-Atlas 'ui/static/sharediconswin32' "$dir\ui\shared.rgba"
foreach($mp9 in @('UI/Textures/UIVehicleIcons','LightTank','T3485',0.5234375,0.3984375,0.7734375,0.5234375),@('UI/Shared/TextureMappings/VehicleDeployTexturesTiny','vehicles.Renault','vehicles.T3485',0.1875,0.0,0.25,0.125)){
 $x9=$am.GetEbx($mp9[0]);$y9=@($am.GetEbx($mp9[0],$true).RootObject.Output|?{"$($_.Id)" -eq $mp9[1]});if($y9.Count -ne 1){throw 'map row'}
 $y9[0].Id=$mp9[2];Set-Uv $y9[0] $mp9[3] $mp9[4] $mp9[5] $mp9[6] 'Min' 'Max';$x9.RootObject.Output.Add($y9[0]);$x9.Update();$am.ModifyEbx($mp9[0],$x9)
}
$x9=$am.GetEbx('UI/Static/SharedIcons');$y9=@($am.GetEbx('UI/Static/SharedIcons',$true).RootObject.Icons|?{"$($_.Name)" -eq 'vehicles.Renault'});if($y9.Count -ne 1){throw 'hud icon'}
$y9[0].Name='vehicles.T3485';Set-Uv $y9[0].States[0].TextureInfos[0] 0.95703125 0.0 0.97265625 0.015625 'MinUv' 'MaxUv'
$x9.RootObject.Icons.Add($y9[0]);$x9.Update();$am.ModifyEbx('UI/Static/SharedIcons',$x9)
# deploy screen preview: the tiger is entry 22 of the shared vehicle list
if("$($all.RootObject.Bundles.Count)" -ne '24'){throw "vehicle list $($all.RootObject.Bundles.Count)"}
$vp='UI/Ingame/Deploy/Logic/VehiclePresentationPrefab';$x9=$am.GetEbx($vp)
$h9=@($x9.Objects|?{$_.SelectionItemGroups});if($h9.Count -ne 1){throw 'preview map'};$m9=$h9[0].SelectionItemGroups;$g9=@(@($am.GetEbx($vp,$true).Objects|?{$_.SelectionItemGroups}).SelectionItemGroups|?{"$($_.GroupName)" -eq 'lighttank'});if($g9.Count -ne 1){throw 'preview group'}
$g9[0].GroupName='t3485';foreach($z9 in $g9[0].Variations){$z9.ItemId='t3485';$z9.MappedIndex=23}
$m9.Add($g9[0]);$x9.Update();$am.ModifyEbx($vp,$x9)
"interface ready ui textures $($uiChunks.Count)"
$oldbn='Gameplay/BlueprintBundles/Vehicle_LightTank_FRA-FT17'
$oldmid=$am.GetEbxEntry($name+'_Mesh').Guid
$oldvid=$am.GetEbxEntry($name).Guid;$tkRows=0
foreach($suf in '/MeshVariationDb_Win32','_networkregistry_Win32'){
 $db=Copy-Ebx ($oldbn+$suf) ($bn+$suf)
 if($suf -like '*Mesh*'){
  # v0.29 stock paints of the Renault become the six tiger skins, the rest is dropped
  $ents=$db.RootObject.Entries;$si=0;$bl=0
  foreach($row in $ents){$nb=$blank[$row.Mesh.External.FileGuid];if($nb){$was=$row.Mesh.External.FileGuid;$row.Mesh=New-Ref $nb;foreach($mat in $row.Materials){$old=$mat.Material.External;if($old.FileGuid -ne $was){throw 'blank row'};$old.FileGuid=$nb.FileGuid;$mat.Material=[FrostySdk.Ebx.PointerRef]::new($old)};$bl++}}
  if($bl -ne 3){throw "blank rows $bl"};$oldw=$am.GetEbxEntry($wo).Guid;$wr9=0
  $stockVar=$am.GetEbxEntry($ft+'FRA_Renault-FT17_variation_01').Guid
  $tpl=@($ents|?{$_.Mesh.External.FileGuid -eq $oldmid -and $_.VariationAssetNameHash -eq $am.GetEbx($ft+'FRA_Renault-FT17_variation_01').RootObject.NameHash})[0]
  $tplVar=@($tpl.Materials|%{$_.MaterialVariation.External.ClassGuid});if($tplVar.Count -ne 5 -or $tpl.Materials[1].MaterialVariation.External.FileGuid -ne $stockVar){throw 'variation template'}
  for($r9=$ents.Count-1;$r9 -ge 0;$r9--){$row=$ents[$r9]
   if($row.Mesh.External.FileGuid -eq $oldw){$row.Mesh=New-Ref $wm;foreach($mat in $row.Materials){$old=$mat.Material.External;if($old.FileGuid -ne $oldw){throw 'wreck row'};$old.FileGuid=$wm.FileGuid;$mat.Material=[FrostySdk.Ebx.PointerRef]::new($old)};$wr9++;continue}
   if($row.Mesh.External.FileGuid -ne $oldmid -or $row.VariationAssetNameHash -eq 0){continue}
   if($si -ge $skins.Count){$ents.RemoveAt($r9);continue}
   $row.VariationAssetNameHash=$skins[$si].Hash
   for($k9=0;$k9 -lt 5;$k9++){$im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$skins[$si].Var.FileGuid;$im.ClassGuid=$tplVar[$k9];$row.Materials[$k9].MaterialVariation=[FrostySdk.Ebx.PointerRef]::new($im)}
   $si++
  }
  "skin rows $si wreck rows $wr9 entries $($ents.Count)";if($si -ne $skins.Count -or $wr9 -ne 1){throw 'variation rows'}
  # v0.36 rows for the right track and the gunner sight
  $zv_n=0
  foreach($zv_s in @(($oldbn+$suf),$tkOld,$zr_m),@('Gameplay/BlueprintBundles/Vehicle_Air_Fighter_GBR_Bristol_F2B/MeshVariationDb_Win32','gameplay/vehicles/general_ironsights/tankscope/tankscope_mesh',$zs_m)){
   $zv_g=$am.GetEbxEntry($zv_s[1]).Guid;$zv_d=$am.GetEbx($zv_s[0]);if([object]::ReferenceEquals($zv_d.RootObject,$db.RootObject)){throw 'shared variation db'}
   $zv_r=@($zv_d.RootObject.Entries|?{$_.Mesh.External.FileGuid -eq $zv_g});if($zv_r.Count -ne 1 -or $zv_r[0].VariationAssetNameHash -ne 0){throw "variation source rows $($zv_r.Count)"}
   $zv_r[0].Mesh=New-Ref $zv_s[2]
   foreach($mat in $zv_r[0].Materials){$old=$mat.Material.External;if($old.FileGuid -ne $zv_g){throw 'variation source material'};$old.FileGuid=$zv_s[2].FileGuid;$mat.Material=[FrostySdk.Ebx.PointerRef]::new($old)}
   $db.RootObject.Entries.Add($zv_r[0]);$zv_n++
  }
  "right track and sight rows $zv_n"
  foreach($row in $db.RootObject.Entries){
   if($row.Mesh.External.FileGuid -eq $am.GetEbxEntry($tkOld).Guid){
    $oldtk=$row.Mesh.External.FileGuid;$row.Mesh=New-Ref $tkm;$tkRows++
    foreach($mat in $row.Materials){$old=$mat.Material.External;if($old.FileGuid -eq $oldtk){$old.FileGuid=$tkm.FileGuid;$mat.Material=[FrostySdk.Ebx.PointerRef]::new($old)}}
   }
   if($row.Mesh.External.FileGuid -eq $oldmid){
    $row.Mesh=New-Ref $ma
    foreach($mat in $row.Materials){
     $old=$mat.Material.External
     if($old.FileGuid -eq $oldmid){$old.FileGuid=$ma.FileGuid;$mat.Material=[FrostySdk.Ebx.PointerRef]::new($old)}
    }
   }
  }
 }else{
  $arr=$db.RootObject.Objects
  foreach($un in $extra){$arr.Add((New-Ref $un))};$n9=0
  for($k=0;$k -lt $arr.Count;$k++){
   $imp=$arr[$k].External
   if($imp.FileGuid -eq $wbGuid){$imp.FileGuid=$wbp.FileGuid;if($imp.ClassGuid -eq $wbRoot){$imp.ClassGuid=$wbp.RootInstanceGuid};$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp);"registry wreck $((++$n9))"}
   if($imp.FileGuid -eq $am.GetEbxEntry($sd+'Prefab').Guid){
    $isRoot=$imp.ClassGuid -eq $am.GetEbx($sd+'Prefab').RootInstanceGuid;$imp.FileGuid=$sfab.FileGuid
    if($isRoot){$imp.ClassGuid=$sfab.RootInstanceGuid};$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp);"registry sound entry $isRoot"
   }
   if($imp.FileGuid -eq $xs_g){$imp.FileGuid=$xs.FileGuid;if($imp.ClassGuid -eq $xs_rt){$imp.ClassGuid=$xs.RootInstanceGuid}elseif($imp.ClassGuid -eq $xs_og){$imp.ClassGuid=$xs_ig}else{throw 'registry smoke'};$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp);"registry smoke"}
   if($imp.FileGuid -eq $zh_g){$imp.FileGuid=$zh.FileGuid;if($imp.ClassGuid -eq $zh_rt){$imp.ClassGuid=$zh.RootInstanceGuid};$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp);"registry crosshair"}
   if($imp.FileGuid -eq $pe.Guid){$arr[$k]=New-Ref $pk}
   if($imp.FileGuid -eq $oldvid){
    $imp.FileGuid=$vehicle.FileGuid
    if($imp.ClassGuid -eq $am.GetEbx($name).RootInstanceGuid){$imp.ClassGuid=$vehicle.RootInstanceGuid}
    $arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp)
   }
  }
 }
 Add-NewAsset $db @($bid)
}
foreach($item in @($am.EnumerateEbx($src))+@($am.EnumerateRes($src))+@($am.EnumerateChunks($src))){
 if($item.Name -like "$oldbn*" -or $item.Name -eq $name -or $item.Name -eq ($name+'_Mesh')){continue}
 if($item.Name -eq 'fx/mesh/meshemitters/meshemitter_ft17wreck_asset'){continue}
 [void]$item.AddToBundle($bid)
}

foreach($line in Get-Content "$dir\chunkmap.tsv"){
 $row=$line.Split([char]9)
 $c=$am.GetChunkEntry([guid]$row[0])
 $c.H32=[int]$row[1];$c.FirstMip=[int]$row[2]
 if($c.FirstMip -ge 0){$c.RangeStart=[uint32]$row[3];$c.RangeEnd=[uint32]$row[4]}
}
foreach($id in @($m.Lods.ChunkId)+@($t.ChunkId)){
 $c=$am.GetChunkEntry($id)
 $c.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$(if($id -eq $t.ChunkId){$t.AssetNameHash}else{$m.NameHash})),0)
 $c.ModifiedEntry.H32=$c.H32
}
"track rows $tkRows"
if($tkRows -lt 1){throw 'no track variation row'}
foreach($q in $trackChunks){$c=$am.GetChunkEntry($q[0]);$c.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$q[1]),0);$c.ModifiedEntry.H32=$c.H32}
$proj.ModSettings.Title='Tiger E - independent vehicle test'
$nc=$am.GetChunkEntry($nt.ChunkId)
$nc.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$nt.AssetNameHash),0)
$nc.ModifiedEntry.H32=$nc.H32
$proj.ModSettings.Version='0.76'
$proj.ModSettings.Description='Offline prototype. Experimental seventh tank slot.'
