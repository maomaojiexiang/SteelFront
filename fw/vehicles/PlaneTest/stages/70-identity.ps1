# v0.1038: the plane's own identity in the menus: item number, own unlocks for both weapons, own paint, menu rows, icons
$ui="$StdRoot\PlaneTest\ui";$uib=@($am.GetBundleId('win32/ui/static/uistaticbundle'));$uiChunks=@()
function New-UiTex($old,$new,$file){
 $x=Copy-Ebx $old $new;$e=$am.GetResEntry($old)
 $q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($e,$null))
 $d=[IO.File]::ReadAllBytes($file);if($d.Length -ne $q.ChunkSize){throw "texture size $new $($d.Length) $($q.ChunkSize)"}
 $q.AssetNameHash=Get-Hash32 $new;$q.SetData($d);$q.ChunkId=$am.AddChunk($d,$null,$q,[int[]]@())
 $z=$am.AddRes($new.ToLowerInvariant(),[FrostySdk.Managers.ResourceType]$e.ResType,$e.ResMeta,$q.SaveBytes(),[int[]]$uib)
 $x.RootObject.Resource=[FrostySdk.Ebx.ResourceRef]::new($z.ResRid);$null=Add-NewAsset $x $uib
 $am.GetChunkEntry($q.ChunkId).IsTocChunk=$true;$script:uiChunks+=$q.ChunkId}
$tDep='UI/Textures/Deploy/Vehicles/Plane-JU87G2';$tHud='UI/Textures/Icons/HudIcons/Vehicles/JU87G2';$tPkg='UI/Textures/Icons/HudIcons/vehiclePackages/JU87G2';$tSkin='UI/Textures/Persistence/Fancy/JU87G2_PAINT_01'
New-UiTex 'UI/Textures/Deploy/Vehicles/Plane-2Seater' $tDep "$ui\JU87G2-Deploy.bc3"
New-UiTex 'UI/Textures/Icons/HudIcons/Vehicles/GERHalberstadtCLII' $tHud "$ui\JU87G2-HUD.bc3"
New-UiTex 'UI/Textures/Icons/HudIcons/vehiclePackages/tank-hunter-2-seater' $tPkg "$ui\JU87G2-Package.bc3"
New-UiTex 'UI/Textures/Persistence/Fancy/HALBERSTADTU_2SEAT_PAINT_01' $tSkin "$ui\JU87G2_PAINT_01.bc3"
# own unlocks: same content as the stock ones, own id, so names and icons can differ from the stock planes
$extra=@($own);$extraFrom=@{'U_PlaneTest_Package_37'=$th}
function New-Unlock($from,$id,$auto){
 $u=Copy-Ebx $from ('Gameplay/Vehicles/Custom_PlaneTest/'+$id);$old=[uint32]$u.RootObject.Identifier
 $u.RootObject.DebugUnlockId=$id;$u.RootObject.Identifier=Get-PlainHash $id;$u.RootObject.AutoAvailable=$auto
 $null=Add-NewAsset $u $pkB;$script:extra+=$u;$script:extraFrom[$id]=$old;return $u}
$n37=$ug+'U_2Seat_Primary_37mmEngineCannon';$nMg='Gameplay/Vehicles/common/Unlocks/AutoAvailable/U_AutoAvailable_Aircraft_Gunner_MG'
$u37=New-Unlock $n37 'U_JU87G2_BK37' $true;$uMg=New-Unlock $nMg 'U_JU87G2_MG81Z' $true;$nFl=$ug+'U_2Seat_Equipment_HoltFlares';$uFl=New-Unlock $nFl 'U_JU87G2_FLARE' $true;$uP1=New-Unlock ($ug+'U_2Seat_Paint_01') 'U_JU87G2_PAINT_01' $false
$swap=@{};foreach($q in @($n37,$u37),@($nMg,$uMg),@($nFl,$uFl)){$z=$am.GetEbx($q[0]);$swap[[uint32]$z.RootObject.Identifier]=@($z.RootInstanceGuid,$q[1],$z.FileGuid)}
$n=0;for($i=0;$i -lt $own.RootObject.Unlocks.Count;$i++){foreach($s in $swap.Values){if($own.RootObject.Unlocks[$i].External.FileGuid -eq $s[2]){$own.RootObject.Unlocks[$i]=New-Ref $s[1];$n++}}};if($n -ne 2){throw "loadout weapons $n"}
$own.RootObject.Unlocks.Add((New-Ref $uFl))
$own.Update();$am.ModifyEbx($own.RootObject.Name.ToString(),$own)
# with a single loadout the game hides its row and text (learned on the Tiger): a second, identical one
$own2=Copy-Ebx ($ug+'U_2Seater_Package_TankHunter') 'Gameplay/Vehicles/Custom_PlaneTest/U_PlaneTest_Package_37B'
$own2.RootObject.DebugUnlockId='U_PlaneTest_Package_37B';$own2.RootObject.Identifier=Get-PlainHash 'U_PlaneTest_Package_37B';$own2.RootObject.AutoAvailable=$true
$own2.RootObject.Unlocks.Clear();foreach($q in $own.RootObject.Unlocks){$own2.RootObject.Unlocks.Add($q)};if($own2.RootObject.Unlocks.Count -ne 5){throw 'second loadout'}
Add-NewAsset $own2 $pkB;$extra+=$own2;$extraFrom['U_PlaneTest_Package_37B']=$th
# loadout list: both loadouts, no paint + own paint
$pkP[0].SelectableUnlocks.Add((New-Ref $own2))
$pt=@($pk.Objects|?{"$($_.UICategorySid)" -eq 'ID_P_CAT_PAINT'});if($pt.Count -ne 1){throw 'paint list'};$li=$pt[0].SelectableUnlocks
if($am.GetEbxEntry($li[0].External.FileGuid).Name -ne 'Gameplay/Camo/U_NoCamo'){throw 'paint list start'};while($li.Count -gt 1){$li.RemoveAt(1)};$li.Add((New-Ref $uP1))
$pk.RootObject.ResourceName='JU87G2';$pk.Update();$am.ModifyEbx($pk.RootObject.Name.ToString(),$pk)
# vehicle: item number, icon, prompt name, weapon switches, paint table
$item=Get-PlainHash ($newName.Split('/')[-1]);$h=$entity.HudData;$h.VehicleItemHash=$item;$h.IconName='vehicles.JU87G2';$entity.HudData=$h;$entity.NameSid='ID_PLANETEST_VNAME'

foreach($z in 'FrontHealthZone','RearHealthZone','LeftHealthZone','RightHealthZone'){$hz=$entity.$z;if($hz.MaxHealth -ne 1000){throw "health $z"};$hz.MaxHealth=[single]1250;$entity.$z=$hz;if($entity.$z.MaxHealth -ne 1250){throw "health write $z"}}
$entity.LowHealthThreshold=[single]187.5;"airframe health 1250"
if([uint32]$entity.HudData.VehicleItemHash -ne $item -or "$($entity.HudData.IconName)" -ne 'vehicles.JU87G2'){throw 'item number'}
$n=@{};foreach($o in $vehicle.Objects){try{$k=$o.GetType().Name}catch{continue}
 if($k -eq 'BFUnlockComponentData'){$s=$swap[[uint32]$o.UnlockIdentifier];if($s){if([string]$o.UnlockAssetGuid -ne [string]$s[0]){throw "switch guid $($o.UnlockAssetGuid)"};$o.UnlockIdentifier=$s[1].RootObject.Identifier;$o.UnlockAssetGuid=[guid]$s[1].RootInstanceGuid;$n["$($s[1].RootObject.DebugUnlockId)"]++}}}
if($n['U_JU87G2_FLARE'] -ne 2 -or $n['U_JU87G2_BK37'] -ne 3 -or $n['U_JU87G2_MG81Z'] -ne 1){throw "weapon switches $($n['U_JU87G2_BK37']) $($n['U_JU87G2_MG81Z'])"}

# their fire input becomes the key-2 action (871087120, ConceptSelectInventoryItem2 -> IDK_2 in the aircraft key table). The pilot keeps a single stance, so key 2 cannot put the 37 mm away
$fw=$null;$fu=$null
foreach($o in $vehicle.Objects){try{$k=$o.GetType().Name}catch{continue}
 if($k -eq 'WeaponComponentData' -and "$($o.WeaponItemHash)" -eq '1166639539'){$fw=$o}
 if($k -eq 'BFUnlockComponentData' -and [uint32]$o.UnlockIdentifier -eq [uint32]$uFl.RootObject.Identifier -and $o.Components.Count -eq 1){$fu=$o}}
if(!$fw -or !$fu -or ![object]::ReferenceEquals($fu.Components[0].Internal,$fw)){throw 'flare parts'}
# the entry component has two properties differing only in case, so PowerShell cannot touch it: reflection in C#
Add-Type -TypeDefinition 'using System;using System.Collections;public static class PilotStance{
static object G(object o,string n){return o.GetType().GetProperty(n).GetValue(o,null);}static void S(object o,string n,object v){var p=o.GetType().GetProperty(n);p.SetValue(o,Convert.ChangeType(v,p.PropertyType),null);}
public static string One(IEnumerable objs,int key){object e=null;int c=0;foreach(var o in objs)if(o.GetType().Name=="DiceShooterVehicleEntryComponentData"&&Convert.ToInt32(G(o,"NumberOfStances"))==3){e=o;c++;}
if(c!=1)throw new Exception("pilot seats "+c);var l=(IList)G(e,"DirectStanceSwitches");if(l.Count!=0)throw new Exception("pilot switches "+l.Count);
var t=l.GetType().GetGenericArguments()[0];var s=Activator.CreateInstance(t);var i=(IList)G(s,"Inputs");if(i==null){i=(IList)Activator.CreateInstance(t.GetProperty("Inputs").PropertyType);}
i.Add(Convert.ChangeType(key,i.GetType().GetGenericArguments()[0]));t.GetProperty("Inputs").SetValue(s,i,null);S(s,"Stance",0);l.Add(s);S(e,"NumberOfStances",1);
var b=((IList)G(e,"DirectStanceSwitches"))[0];return G(e,"NumberOfStances")+"/"+((IList)G(b,"Inputs"))[0]+"->"+G(b,"Stance");}}'
$ps=[PilotStance]::One($vehicle.Objects,871087123);if($ps -ne '1/871087123->0'){throw "pilot stance write $ps"}
$fd=Copy-Ebx 'Gameplay/Vehicles/common/EquipmentData/Vehicle_Equipment_1_Flare_Deploy' 'Gameplay/Vehicles/Custom_PlaneTest/JU87G2_Flare_Firing';$fD0=$fd.RootObject.Data.Internal
if($fw.WeaponFiring.External.ClassGuid -ne $fD0.GetInstanceGuid().ExportedGuid){throw 'flare data'}
$fF=$null;foreach($o in $fd.Objects){if($o.GetType().Name -eq 'FiringFunctionData'){$fF=$o}};$l=$fF.FireLogic;if($l.FireInputAction -ne 1942541400 -or $fF.Ammo.MagazineCapacity -ne 2){throw 'flare logic'};$l.FireInputAction=871087120;$fF.FireLogic=$l
if($fF.FireLogic.FireInputAction -ne 871087120){throw 'flare key'}
foreach($o in $fd.Objects){if([object]::ReferenceEquals($o,$fd.RootObject)){continue};$gh=$o.GetInstanceGuid();if($gh.ExportedGuid -ne [guid]::Empty){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),[int]$gh.InternalId))}}
$null=Add-NewAsset $fd @($bid);$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$fd.FileGuid;$r.ClassGuid=$fD0.GetInstanceGuid().ExportedGuid;$fw.WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($r)
"slot 2: recon flares on key 2, $($fF.Ammo.MagazineCapacity) per drop, reload $($fF.FireLogic.ReloadInfoArray[0].ReloadTime) s"
$ov=Copy-Ebx 'Gameplay/Vehicles/GER_Halberstadt_CLII/Halberstadt_CLII_ObjectVariation' 'Gameplay/Vehicles/Custom_PlaneTest/JU87G2_ObjectVariation'
$ol=$ov.RootObject.Data.Internal.ObjectVariations;if($ol.Count -ne 11 -or $am.GetEbxEntry($ol[1].UnlockAsset.External.FileGuid).Name -notlike '*U_2Seat_Paint_01'){throw 'paint table'}
while($ol.Count -gt 2){$ol.RemoveAt(2)};$ol[1].UnlockAsset=New-Ref $uP1;$ov.Update();Add-NewAsset $ov @($bid);$n=0;$in=$ov.RootObject.Data.Internal.GetInstanceGuid().ExportedGuid
foreach($o in $vehicle.Objects){try{$k=$o.GetType().Name}catch{continue};if($k -ne 'ObjectVariationComponentData'){continue}
 if($o.ObjectVariationAsset.External.ClassGuid -ne $in){throw 'paint table guid'};$im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$ov.FileGuid;$im.ClassGuid=$in;$o.ObjectVariationAsset=[FrostySdk.Ebx.PointerRef]::new($im);$n++};if($n -ne 1){throw "paint component $n"}
$vehicle.Update();$am.ModifyEbx($newName,$vehicle)
# menu rows: copies of the stock rows, found by item id
function Add-Row($asset,[uint32]$id,$edit){
 $it=@($am.GetEbx($asset.RootObject.Name.ToString(),$true).RootObject.Items|%{$_.Internal}|?{$_ -and $_.ItemIds -contains $id});if($it.Count -ne 1){throw "row $id : $($it.Count)"}
 if(@($asset.RootObject.Items|?{[object]::ReferenceEquals($_.Internal,$it[0])}).Count){throw 'shared row'}
 & $edit $it[0];$it[0].SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$asset.AddObject($it[0],$false);$asset.RootObject.Items.Add([FrostySdk.Ebx.PointerRef]::new([object]$it[0]))}
function Set-Id($o,$u){while($o.ItemIds.Count -gt 1){$o.ItemIds.RemoveAt(1)};$o.ItemIds[0]=[uint32]$u}
$stockItem=[uint32]$am.GetEbx($name).RootObject.Object.Internal.HudData.VehicleItemHash
$md='UI/Metadata/UIVehicleMetaData';$x=$am.GetEbx($md);Add-Row $x $stockItem {param($o) $o.Name='ID_PLANETEST_VNAME_UP';$o.Description='ID_PLANETEST_VDESC';$o.TexturePath=$tHud;$o.__Id='U_JU87G2_VEHICLE';Set-Id $o $item};$x.Update();$am.ModifyEbx($md,$x)
$md='UI/Metadata/UICamoMetaData';$x=$am.GetEbx($md);Add-Row $x $extraFrom['U_JU87G2_PAINT_01'] {param($o) $o.Name='ID_PLANETEST_SKIN_01';$o.BaseName='ID_PLANETEST_VNAME_UP';$o.Description='ID_PLANETEST_SKIN_DESC_01';$o.TexturePath=$tDep;$o.IconTexturePath=$tDep;$o.UnlockTexturePath=$tSkin;$o.__Id='U_JU87G2_PAINT_01';Set-Id $o $uP1.RootObject.Identifier};$x.Update();$am.ModifyEbx($md,$x)
$md='UI/Metadata/UIVehicleAccessoryMetaData';$x=$am.GetEbx($md)
Add-Row $x $extraFrom['U_JU87G2_BK37'] {param($o) $o.Name='ID_PLANETEST_BK37';$o.Description='ID_PLANETEST_BK37_DESC';$o.__Id='U_JU87G2_BK37';Set-Id $o $u37.RootObject.Identifier}
Add-Row $x $extraFrom['U_JU87G2_MG81Z'] {param($o) $o.Name='ID_PLANETEST_MG81Z';$o.Description='ID_PLANETEST_MG81Z_DESC';$o.__Id='U_JU87G2_MG81Z';Set-Id $o $uMg.RootObject.Identifier}
# stock name, text and picture; shown in the second slot instead of the equipment slot (wing repair has that one)
Add-Row $x $extraFrom['U_JU87G2_FLARE'] {param($o) $o.Category='ID_P_CAT_SECONDARY';$o.__Id='U_JU87G2_FLARE';Set-Id $o $uFl.RootObject.Identifier}
$front=@($own.RootObject.Unlocks|%{$g=$_.External.FileGuid;if($g -eq $u37.FileGuid){[uint32]$u37.RootObject.Identifier}elseif($g -eq $uFl.FileGuid){[uint32]$uFl.RootObject.Identifier}elseif($g -ne $uMg.FileGuid){[uint32]$am.GetEbx($am.GetEbxEntry($g).Name).RootObject.Identifier}});if($front.Count -ne 4){throw "driver items $($front.Count)"}
foreach($q in @($own,''),@($own2,'B')){$un=$q[0];$sf=$q[1]
 Add-Row $x $th {param($o) $o.Name='ID_PLANETEST_PKG'+$sf;$o.Description='ID_PLANETEST_PKG'+$sf+'_DESC';$o.HudType='planetest';foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){$o.$k=$tPkg};$o.__Id="$($un.RootObject.DebugUnlockId)";Set-Id $o $un.RootObject.Identifier
  # every faction: this plane, pilot = 37 mm + zoom + wing repair, gunner = MG 81Z
  $fl=$o.FactionVehicleInformation;if($fl.Count -lt 10){throw 'faction rows'}
  for($i=0;$i -lt $fl.Count;$i++){$fi=$fl[$i];$fi.VehicleHash=[uint32]$item;$sl=$fi.SeatList;$ss=$sl.Seats;if($ss.Count -ne 2){throw 'faction seats'}
   $a=$ss[0];$w=$a.Weapons;$w.Clear();foreach($id in $front){$w.Add([uint32]$id)};$a.Weapons=$w;$ss[0]=$a;$a=$ss[1];$w=$a.Weapons;$w.Clear();$w.Add([uint32]$uMg.RootObject.Identifier);$a.Weapons=$w;$ss[1]=$a;$sl.Seats=$ss;$fi.SeatList=$sl;$fl[$i]=$fi}
  if($o.FactionVehicleInformation[0].VehicleHash -ne $item -or $o.FactionVehicleInformation[0].SeatList.Seats[0].Weapons.Count -ne 4 -or $o.FactionVehicleInformation[0].SeatList.Seats[1].Weapons[0] -ne [uint32]$uMg.RootObject.Identifier){throw 'faction write'}}}
$x.Update();$am.ModifyEbx($md,$x)
# small icons: three shared sheets, only empty pixels were painted
$uv=Get-Content "$ui\uv.json" -Raw|ConvertFrom-Json
function Set-Sheet($res,$file){$q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($am.GetResEntry($res),$null));$d=[IO.File]::ReadAllBytes($file);if($d.Length -ne $q.ChunkSize){throw "sheet $res"};if(!$am.ModifyChunk($q.ChunkId,$d,$null)){"sheet note $res"}}
function Set-Uv($o,$r,$a,$b){$o.$a.x=[single]$r[0];$o.$a.y=[single]$r[1];$o.$b.x=[single]$r[2];$o.$b.y=[single]$r[3]}
Set-Sheet 'ui/textures/uivehicleiconswin32' "$ui\uiveh.bin";Set-Sheet 'ui/shared/texturemappings/vehicledeploytexturestinywin32' "$ui\tiny.bin";Set-Sheet 'ui/static/sharediconswin32' "$ui\shared.bin"
foreach($q in @('UI/Textures/UIVehicleIcons','2Seater','JU87G2',$uv.uiveh),@('UI/Shared/TextureMappings/VehicleDeployTexturesTiny','vehicles.Halberstadt','vehicles.JU87G2',$uv.tiny)){
 $x=$am.GetEbx($q[0]);$y=@($am.GetEbx($q[0],$true).RootObject.Output|?{"$($_.Id)" -eq $q[1]});if($y.Count -ne 1){throw "sheet row $($q[1])"};$y[0].Id=$q[2];Set-Uv $y[0] $q[3] 'Min' 'Max';$x.RootObject.Output.Add($y[0]);$x.Update();$am.ModifyEbx($q[0],$x)}
$x=$am.GetEbx('UI/Static/SharedIcons');$y=@($am.GetEbx('UI/Static/SharedIcons',$true).RootObject.Icons|?{"$($_.Name)" -eq 'vehicles.Halberstadt'});if($y.Count -ne 1){throw 'map icon'}
$y[0].Name='vehicles.JU87G2';Set-Uv $y[0].States[0].TextureInfos[0] $uv.shared 'MinUv' 'MaxUv';$x.RootObject.Icons.Add($y[0]);$x.Update();$am.ModifyEbx('UI/Static/SharedIcons',$x)
"identity: item $item, unlocks $(@($extra|%{"$($_.RootObject.DebugUnlockId)=$($_.RootObject.Identifier)"}) -join ' '), ui textures $($uiChunks.Count)"
