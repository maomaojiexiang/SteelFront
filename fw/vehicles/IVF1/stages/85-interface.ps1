# interface: icons, rows, packages, slot 5, deploy preview, HUD root
# ---- interface
$uib=@($am.GetBundleId('win32/ui/static/uistaticbundle'))
$side="$dir\ui"
$paintTex='UI/Textures/Persistence/Fancy/FT_17U_FRA_FT-17_PAINT_01';$lineTex='UI/Textures/Icons/HudIcons/Vehicles/FRARenaultFt-17';$depTex='UI/Textures/Deploy/Vehicles/Tank-Light'
$null=New-Tex $lineTex 'UI/Textures/Icons/HudIcons/Vehicles/IVF1' "$side\IVF1-HUD.bc3" $uib $false
$pkTex='UI/Textures/Icons/HudIcons/VehiclePackages/light-close-support-tank';$null=New-Tex $pkTex 'UI/Textures/Icons/HudIcons/VehiclePackages/IVF1' "$dir\ui\IVF1-Package.bc3" $uib $false
$null=New-Tex $depTex 'UI/Textures/Deploy/Vehicles/Tank-IVF1' "$side\IVF1-Deploy.bc3" $uib $false
& {
 $se=$am.GetResEntry('xpack1/ui/textures/icons/hudicons/vehiclepackages/spotlight');if(!$se){throw 'spotlight icon res'}
 $sq=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($se,$null))
 $stmp=[IO.Path]::GetTempFileName();[IO.File]::WriteAllBytes($stmp,(Read-Chunk $sq.ChunkId))
 $null=New-Tex 'xpack1/ui/textures/icons/hudicons/vehiclepackages/spotlight' 'UI/Textures/Icons/HudIcons/VehiclePackages/IVF1_Spotlight' $stmp $uib $false
 Remove-Item $stmp
}
foreach($sk in $skins){$sk.Thumb='UI/Textures/Persistence/Fancy/'+$sk.Key;$null=New-Tex $paintTex $sk.Thumb "$dir\ui\$($sk.Key).bc3" $uib $false}
function Add-Item($asset,$sample,$edit){
 $fresh=$am.GetEbx($asset.RootObject.Name.ToString(),$true)
 $it=@($fresh.RootObject.Items|%{$_.Internal}|?{"$($_.Name)" -eq $sample});if($it.Count -ne 1){throw "item $sample"}
 if(@($asset.RootObject.Items|?{[object]::ReferenceEquals($_.Internal,$it[0])}).Count){throw 'shared item'}
 & $edit $it[0];$it[0].SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $asset.AddObject($it[0],$false);$asset.RootObject.Items.Add([FrostySdk.Ebx.PointerRef]::new([object]$it[0]))
}
$md='UI/Metadata/UICamoMetaData';$cm=$am.GetEbx($md)
foreach($sk in $skins){Add-Item $cm 'ID_P_SKIN_NAME_FT_01' {param($o) $o.Name='ID_IVF1_SKIN_'+$sk.Dir;$o.BaseName='ID_IVF1_VNAME_UP';$o.Description='ID_IVF1_SKIN_DESC_'+$sk.Dir;$o.TexturePath='UI/Textures/Deploy/Vehicles/Tank-IVF1';$o.IconTexturePath='UI/Textures/Deploy/Vehicles/Tank-IVF1';$o.UnlockTexturePath=$sk.Thumb;$o.__Id='U_'+$sk.Key;$o.ItemIds[0]=[uint32]$sk.Id}}
$cm.Update();$am.ModifyEbx($md,$cm)
$md='UI/Metadata/UIVehicleMetaData';$vm=$am.GetEbx($md)
Add-Item $vm 'ID_P_VNAME_UP_FT17' {param($o) $o.Name='ID_IVF1_VNAME_UP';$o.Description='ID_IVF1_VDESC';$o.TexturePath='UI/Textures/Icons/HudIcons/Vehicles/IVF1';$o.__Id='U_IVF1_VEHICLE';$o.ItemIds[0]=[uint32]$tigerItem}
$vm.Update();$am.ModifyEbx($md,$vm)
$md='UI/Metadata/UIVehicleAccessoryMetaData';$ac=$am.GetEbx($md)
$q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($am.GetResEntry('ui/textures/icons/hudicons/vehiclepackages/light-close-support-tank'),$null));"stock package icon $($q.Width)x$($q.Height)"
Add-Item $ac 'ID_P_VNAME_P_LIGHT_SUPPORT' {param($o) $o.Name='ID_IVF1_PKG_F1';$o.Description='ID_IVF1_PKG_F1_DESC';$ic=if($q.Width -eq 128){'UI/Textures/Deploy/Vehicles/Tank-IVF1'}else{'UI/Textures/Icons/HudIcons/VehiclePackages/IVF1'};$o.TexturePath=$ic;$o.IconTexturePath=$ic;$o.UnlockTexturePath=$ic;$o.__Id='U_IVF1_Package_F1';$o.ItemIds[0]=[uint32]$own.RootObject.Identifier}
Add-Item $ac 'ID_P_VNAME_P_LIGHT_SUPPORT' {param($o) $o.Name='ID_IVF1_PKG_F1B';$o.Description='ID_IVF1_PKG_F1B_DESC';$ic=if($q.Width -eq 128){'UI/Textures/Deploy/Vehicles/Tank-IVF1'}else{'UI/Textures/Icons/HudIcons/VehiclePackages/IVF1'};$o.TexturePath=$ic;$o.IconTexturePath=$ic;$o.UnlockTexturePath=$ic;$o.__Id='U_IVF1_Package_F1B';$o.ItemIds[0]=[uint32]$own2.RootObject.Identifier}
# v0.75 HE row with its own name; the stock Renault 37 mm row is left alone
$zh_id=[uint32]$am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Primary_37mm').RootObject.Identifier;$zh_row=@($am.GetEbx('UI/Metadata/UIVehicleAccessoryMetaData').RootObject.Items|%{$_.Internal}|?{$_ -and $_.ItemIds -contains $zh_id});if($zh_row.Count -ne 1){throw "he row $($zh_row.Count)"};$zh_nm="$($zh_row[0].Name)";"stock he row $zh_nm"
Add-Item $ac $zh_nm {param($o) $o.Name='ID_IVF1_ITEM_HE88';$o.Description='ID_IVF1_IDESC_HE88';$o.__Id='U_IVF1_KwK37_HE';$o.ItemIds[0]=[uint32]$zh_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){throw 'he item'}}
# Coax & Hull MG rows: Heavy MG icon matching St. Chamond HMG combat data
Add-Item $ac 'ID_P_VNAME_ITEM_COAX' {param($o) $o.Name='ID_IVF1_ITEM_COAXHMG';$o.Description='ID_IVF1_IDESC_COAXHMG';$o.__Id='U_IVF1_CoaxHMG';foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){$o.$k='UI/Textures/Icons/HudIcons/vehiclePackages/hmg'};$o.ItemIds[0]=[uint32]$zc_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){throw 'coax hmg item'}}
Add-Item $ac 'ID_P_VNAME_ITEM_COAX' {param($o) $o.Name='ID_IVF1_ITEM_HULLMG';$o.Description='ID_IVF1_IDESC_HULLMG';$o.__Id='U_IVF1_HullMG';foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){$o.$k='UI/Textures/Icons/HudIcons/vehiclePackages/hmg'};$o.ItemIds[0]=[uint32]$zm_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){throw 'hull mg item'}}
# v0.75 package rows describe the tiger: vehicle hash -> tiger text, seat list -> driver kit / hull MG / periscope
$fv_ids=@($own.RootObject.Unlocks|%{[uint32]$am.GetEbx($am.GetEbxEntry($_.External.FileGuid).Name).RootObject.Identifier});if($fv_ids.Count -ne 5 -or $fv_ids -notcontains [uint32]$zh_u.RootObject.Identifier){throw 'kit ids'}
$fv_n=0
foreach($it in $ac.RootObject.Items){$o=$it.Internal;if(!$o -or "$($o.Name)" -notin 'ID_IVF1_PKG_F1','ID_IVF1_PKG_F1B'){continue}
 $fl=$o.FactionVehicleInformation;if($fl.Count -ne 1){throw 'faction info'};$o.HudType='ivf1';$fi=$fl[0];$fi.VehicleHash=[uint32]$tigerItem
 $sl=$fi.SeatList;$ss=$sl.Seats;if($ss.Count -ne 1){throw 'seat list'};$s0=$ss[0]
 $ws=$s0.Weapons;$ws.Clear();foreach($id in $fv_ids){$ws.Add([uint32]$id)};$s0.Weapons=$ws;$ss[0]=$s0
 $p=1;foreach($w9 in ,@([uint32]$zm_u.RootObject.Identifier)){$sx=[TreeIx]::Dup($s0);$nl=[Activator]::CreateInstance($ws.GetType());foreach($id in $w9){$nl.Add([uint32]$id)};$sx.Weapons=$nl;$sx.PreferredOrder=$p++;$ss.Add($sx)}
 $sl.Seats=$ss;$fi.SeatList=$sl;$fl[0]=$fi
 if($o.FactionVehicleInformation[0].VehicleHash -ne [uint32]$tigerItem -or $o.FactionVehicleInformation[0].SeatList.Seats.Count -ne 2 -or $o.FactionVehicleInformation[0].SeatList.Seats[0].Weapons.Count -ne 5 -or $o.FactionVehicleInformation[0].SeatList.Seats[1].Weapons[0] -ne [uint32]$zm_u.RootObject.Identifier){throw 'faction info set'};$fv_n++}
"package rows $fv_n";if($fv_n -ne 2 -or @($ac.RootObject.Items|%{$_.Internal}|?{$_ -and "$($_.HudType)" -eq 'ivf1'}).Count -ne 2){throw 'package rows'}
& {
$cat5='ID_P_CAT_SLOT5'
Add-Item $ac 'ID_P_VNAME_ITEM_37MM_AIR' {param($o) $o.Name='ID_IVF1_ITEM_SPOTLIGHT';$o.Description='ID_IVF1_IDESC_SPOTLIGHT';$o.Category=$cat5;$o.__Id='U_IVF1_SpotLight';foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){$o.$k='UI/Textures/Icons/HudIcons/VehiclePackages/IVF1_Spotlight'};$o.ItemIds[0]=[uint32]$zp_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){throw 'spotlight item'}}
$n='UI/Ingame/Customization/Logic/VehicleInventoryLoadoutConfiguration';if($am.GetEbx($n).RootObject.Slots.Count -ne 5){throw 'slot 5 from the base mod'}
# Gate TigerE Slot 5 HUD highlight & bottom-right ammo override on !(Primary.Active || Secondary.Active)
# (matching T3457 v0.5710): keep passive Slot 5 gadgets (SpotLight) dark-grey on Row 5 and Primary HE ammo on HUD.
function Set-MathOps($m,$code){
 $m.Assembly.FunctionCalls.Clear();$l=$m.Assembly.Instructions;$ty=$l[0].GetType();$et=$l[0].Code.GetType();$l.Clear()
 foreach($c in $code){$x=[Activator]::CreateInstance($ty);$x.Code=[Enum]::Parse($et,'MathOpCode_'+$c[0]);$x.Result=$c[1];$x.Param1=$c[2];$x.Param2=$c[3];$l.Add($x)}
}
function Add-Pc($eb,$like,$s,$sf,$t,$tf){
 $q=[TreeIx]::Dup($like);$q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$s);$q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$t)
 $q.SourceFieldId=[int]$sf;$q.SourceField=('0x{0:x8}' -f [int]$sf);$q.TargetFieldId=[int]$tf;$q.TargetField=('0x{0:x8}' -f [int]$tf)
 $eb.RootObject.PropertyConnections.Add($q)
}
$mIa=Get-Id32 'Slot5A';$mIb=Get-Id32 'Slot5B';$mIc=Get-Id32 'Slot5C';$mId=Get-Id32 'Slot5D'
$mEx=Hx 0x6b7ccce7L;$mAc=Hx 0x7dfe5451L;$mOut=Hx 0x0b87df4bL;$mSlotAc=Get-Id32 'Slot5IsActive'

$vil=$am.GetEbx('UI/Ingame/Hud/Widgets/VehicleInventoryLayoutWidget')
$vP=@($vil.Objects|?{$_.GetType().Name -eq 'BFUIVehicleSeatWeaponStatusInfoEntityData' -and "$($_.WeaponCategory)" -eq 'ID_P_CAT_PRIMARY'})[0]
$vS=@($vil.Objects|?{$_.GetType().Name -eq 'BFUIVehicleSeatWeaponStatusInfoEntityData' -and "$($_.WeaponCategory)" -eq 'ID_P_CAT_SECONDARY'})[0]
$vT=@($vil.Objects|?{$_.GetType().Name -eq 'BFUIVehicleSeatWeaponStatusInfoEntityData' -and "$($_.WeaponCategory)" -eq 'ID_P_CAT_SLOT5'})[0]
$vRowLk=@($vil.RootObject.PropertyConnections|?{$_.Source.Internal -and [object]::ReferenceEquals($_.Source.Internal,$vT) -and [int]$_.SourceFieldId -eq [int]$mAc -and [int]$_.TargetFieldId -eq [int]$mSlotAc -and $_.Target.Internal.GetType().Name -eq 'UIElementWidgetReferenceEntityData'})
$vB1=@($vil.RootObject.PropertyConnections|?{$_.Target.Internal -and $_.Target.Internal.GetType().Name -eq 'UIElementWidgetReferenceEntityData' -and "$($_.Target.Internal.InstanceName)" -eq 'VehiclePrimarySecondary' -and $_.TargetFieldId -eq (Hx 0x62ad32e2L)})[0].Source.Internal
$vFresh=$am.GetEbx('UI/Ingame/Hud/Widgets/VehicleInventoryLayoutWidget',$true)
if([object]::ReferenceEquals($vFresh.RootObject,$vil.RootObject)){throw 'fresh VIL'}
$vRow=@($vFresh.Objects|?{$_.GetType().Name -eq 'MathEntityData'})[0]
if(!$vP -or !$vS -or !$vT -or $vRowLk.Count -ne 1 -or !$vB1 -or !$vRow){throw 'VIL slot5 gate'}
$vRowLk=$vRowLk[0]
$vRow.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
try{$vRow.Flags=[uint32]($vRow.Flags+7919)}catch{}
$vil.AddObject($vRow,$false);$vil.RootObject.Object.Internal.Components.Add([FrostySdk.Ebx.PointerRef]::new([object]$vRow))
Set-MathOps $vRow @(@('InputB',0,$mIa,0),@('InputB',1,$mIb,0),@('InputB',2,$mIc,0),@('NotB',1,1,0),@('NotB',2,2,0),@('AndB',0,0,1),@('AndB',0,0,2),@('Return',0,1,0))
Add-Pc $vil $vRowLk $vT $mAc $vRow $mIa;Add-Pc $vil $vRowLk $vP $mAc $vRow $mIb;Add-Pc $vil $vRowLk $vS $mAc $vRow $mIc
$vRowLk.Source=[FrostySdk.Ebx.PointerRef]::new([object]$vRow);$vRowLk.SourceFieldId=[int]$mOut;$vRowLk.SourceField=('0x{0:x8}' -f [int]$mOut)
$b1Old=@($vil.RootObject.PropertyConnections|?{[object]::ReferenceEquals($_.Target.Internal,$vB1) -and $_.TargetFieldId -ne $mIa})
foreach($r in $b1Old){$null=$vil.RootObject.PropertyConnections.Remove($r)}
$vLogicLk=@($vil.RootObject.PropertyConnections|?{$_.Flags -eq 2 -and $_.Target.Internal -and $_.Target.Internal.GetType().Name -eq 'MathEntityData'})[0]
Set-MathOps $vB1 @(@('InputB',0,$mIa,0),@('InputB',1,$mIb,0),@('NotB',1,1,0),@('AndB',0,0,1),@('Return',0,1,0))
Add-Pc $vil $vLogicLk $vRow $mOut $vB1 $mIb
$vil.Update();$am.ModifyEbx('UI/Ingame/Hud/Widgets/VehicleInventoryLayoutWidget',$vil)

$vsw=$am.GetEbx('UI/InGame/Hud/Widgets/VehicleStatusInfoWidget')
$sP=@($vsw.Objects|?{$_.GetType().Name -eq 'BFUIVehicleSeatWeaponStatusInfoEntityData' -and "$($_.WeaponCategory)" -eq 'ID_P_CAT_PRIMARY'})[0]
$sS=@($vsw.Objects|?{$_.GetType().Name -eq 'BFUIVehicleSeatWeaponStatusInfoEntityData' -and "$($_.WeaponCategory)" -eq 'ID_P_CAT_SECONDARY'})[0]
$sT=@($vsw.Objects|?{$_.GetType().Name -eq 'BFUIVehicleSeatWeaponStatusInfoEntityData' -and "$($_.WeaponCategory)" -eq 'ID_P_CAT_SLOT5'})[0]
$sSelLk=@($vsw.RootObject.PropertyConnections|?{$_.Source.Internal -and [object]::ReferenceEquals($_.Source.Internal,$sT) -and [int]$_.SourceFieldId -eq [int]$mEx -and [int]$_.TargetFieldId -eq [int]$mIa -and $_.Target.Internal.GetType().Name -eq 'MathEntityData'})
if(!$sP -or !$sS -or !$sT -or $sSelLk.Count -ne 1){throw "VSW slot5 selector $($sSelLk.Count)"}
$sSelLk=$sSelLk[0];$sSel=$sSelLk.Target.Internal
Set-MathOps $sSel @(@('InputB',0,$mIa,0),@('InputB',1,$mIb,0),@('InputB',2,$mIc,0),@('InputB',3,$mId,0),@('AndB',0,0,1),@('NotB',2,2,0),@('NotB',3,3,0),@('AndB',0,0,2),@('AndB',0,0,3),@('Return',0,1,0))
Add-Pc $vsw $sSelLk $sP $mAc $sSel $mIc;Add-Pc $vsw $sSelLk $sS $mAc $sSel $mId
$vsw.Update();$am.ModifyEbx('UI/InGame/Hud/Widgets/VehicleStatusInfoWidget',$vsw)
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
foreach($mp9 in @('UI/Textures/UIVehicleIcons','LightTank','IVF1',0.4921875,0.59375,0.7421875,0.71875),@('UI/Shared/TextureMappings/VehicleDeployTexturesTiny','vehicles.Renault','vehicles.IVF1',0.265625,0.0,0.328125,0.125)){
 $x9=$am.GetEbx($mp9[0]);$y9=@($am.GetEbx($mp9[0],$true).RootObject.Output|?{"$($_.Id)" -eq $mp9[1]});if($y9.Count -ne 1){throw 'map row'}
 $y9[0].Id=$mp9[2];Set-Uv $y9[0] $mp9[3] $mp9[4] $mp9[5] $mp9[6] 'Min' 'Max';$x9.RootObject.Output.Add($y9[0]);$x9.Update();$am.ModifyEbx($mp9[0],$x9)
}
$x9=$am.GetEbx('UI/Static/SharedIcons');$y9=@($am.GetEbx('UI/Static/SharedIcons',$true).RootObject.Icons|?{"$($_.Name)" -eq 'vehicles.Renault'});if($y9.Count -ne 1){throw 'hud icon'}
$y9[0].Name='vehicles.IVF1';Set-Uv $y9[0].States[0].TextureInfos[0] 0.01953125 0.0 0.03515625 0.015625 'MinUv' 'MaxUv'
$x9.RootObject.Icons.Add($y9[0]);$x9.Update();$am.ModifyEbx('UI/Static/SharedIcons',$x9)
# deploy screen preview: the tiger is entry 22 of the shared vehicle list
if("$($all.RootObject.Bundles.Count)" -ne '24'){throw "vehicle list $($all.RootObject.Bundles.Count)"}
$vp='UI/Ingame/Deploy/Logic/VehiclePresentationPrefab';$x9=$am.GetEbx($vp)
$h9=@($x9.Objects|?{$_.SelectionItemGroups});if($h9.Count -ne 1){throw 'preview map'};$m9=$h9[0].SelectionItemGroups;$g9=@(@($am.GetEbx($vp,$true).Objects|?{$_.SelectionItemGroups}).SelectionItemGroups|?{"$($_.GroupName)" -eq 'lighttank'});if($g9.Count -ne 1){throw 'preview group'}
$g9[0].GroupName='ivf1';foreach($z9 in $g9[0].Variations){$z9.ItemId='ivf1';$z9.MappedIndex=23}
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
  $slConeG=$am.GetEbxEntry('xpack1/fx/meshes/meshp_searchlight_cone_fresnelfade_Mesh').Guid
  $slDb=$am.GetEbx('Xpack1/Gameplay/BlueprintBundles/Vehicle_AssaultTank_FRA_StChamond/MeshVariationDb_Win32',$true)
  $slMvr=@($slDb.RootObject.Entries|?{$_.Mesh.External.FileGuid -eq $slConeG})
  if($slMvr.Count -ne 2){throw "spotlight mvdb rows $($slMvr.Count)"}
  foreach($sr in $slMvr){$db.RootObject.Entries.Add($sr)}
  "spotlight cone variation rows $($slMvr.Count)"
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
   if($imp.FileGuid -eq $zh_g){$imp.FileGuid=$zh.FileGuid;if($imp.ClassGuid -eq $zh_rt){$imp.ClassGuid=$zh.RootInstanceGuid};$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp);"registry crosshair"}
   if($imp.FileGuid -eq $pe.Guid){$arr[$k]=New-Ref $pk}
   if($imp.FileGuid -eq $oldvid){
    $imp.FileGuid=$vehicle.FileGuid
    if($imp.ClassGuid -eq $am.GetEbx($name).RootInstanceGuid){$imp.ClassGuid=$vehicle.RootInstanceGuid}
    $arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp)
   }
  }
  $slNet=0
  foreach($so in $script:slEqAsset.Objects){
   if($so.GetType().Name -eq 'SyncedBoolEntityData'){
    $si_r=[FrostySdk.IO.EbxImportReference]::new();$si_r.FileGuid=$script:slEqAsset.FileGuid;$si_r.ClassGuid=$so.GetInstanceGuid().ExportedGuid
    $arr.Add([FrostySdk.Ebx.PointerRef]::new($si_r));$slNet++
   }
  }
  if($slNet -ne 2){throw "spotlight netreg $slNet"};"registry spotlight $slNet"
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
foreach($q in $trackChunks){$c=$am.GetChunkEntry($q[0]);$c.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$q[1]),0);if($c.ModifiedEntry){$c.ModifiedEntry.H32=$c.H32}}
$proj.ModSettings.Title='IVF1 - Panzer IV'
$nc=$am.GetChunkEntry($nt.ChunkId)
$nc.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$nt.AssetNameHash),0)
$nc.ModifiedEntry.H32=$nc.H32
$proj.ModSettings.Version='0.4103'
$proj.ModSettings.Description='Panzer IV Ausf. F1 (short 75mm KwK 37 L/24 close-support, experimental slot on Tiger v0.87).'
