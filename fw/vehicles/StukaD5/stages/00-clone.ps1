# own copy of the Halberstadt in its own blueprint bundle. The hash of the last part of its name is the item number (VehicleItemHash):
# 70-identity writes it into the vehicle and gives it its own menu rows (a number without rows crashes the customize screen)
$zb_d='Gameplay/BlueprintBundles/Vehicle_Air_Fighter_GER_Halberstadt_CLII'
$zb_k='win32/'+$bn.ToLowerInvariant()
if($newName.Split('/')[-1] -eq $name.Split('/')[-1]){throw 'own item name'}
if($am.GetBundleId($zb_k) -ge 0){throw 'own bundle exists already'}
$null=$am.AddBundle($zb_k,[FrostySdk.Managers.BundleType]::BlueprintBundle,$src.SuperBundleId)
$bid=$am.GetBundleId($zb_k);if($bid -lt 0){throw 'bundle add'}
$pkDir='Gameplay/Vehicles/common/Unlocks/Aircraft/2Seater/'
$pkOld=@('2Seater_Packages','2Seater_Packages_Bristol','2Seater_Packages_Rumpler','2Seater_Packages_Salmson'|%{$am.GetEbxEntry($pkDir+$_)})
if(@($pkOld|?{$_}).Count -ne 4){throw 'loadout lists'}
$pkOldGuid=$pkOld[0].Guid;$pkOldRoot=$am.GetEbx($pkOld[0].Name).RootInstanceGuid
# loadout list: same content, own class, so the plane gets its own entry on the deploy screen
$pk=Copy-Ebx $pkOld[0].Name 'Gameplay/Vehicles/Custom_StukaD5/StukaD5_Packages'
if("$($pk.RootObject.VehicleClassId)" -ne '2seater'){throw 'class id'}
$pk.RootObject.VehicleClassId='stukad5';$pk.RootObject.NameSid='ID_STUKAD5_VNAME'
function Get-PlainHash([string]$str){[long]$h=5381;foreach($ch in $str.ToCharArray()){$h=(($h*33) -bxor [int]$ch) -band 4294967295L};return [uint32]$h}
# one own loadout: 20 mm wing guns, one SC 1800 (the 50 kg slot), rear gun, zoom, recon flares; no bomb sight (it needs the bomb in hand, here key 2 drops it at once)
$ug='Gameplay/Vehicles/common/Unlocks/Aircraft/2Seater/';$own=Copy-Ebx ($ug+'U_2Seater_Package_GroundSupport') 'Gameplay/Vehicles/Custom_StukaD5/U_StukaD5_Package_SC1800'
$own.RootObject.DebugUnlockId='U_StukaD5_Package_SC1800';$own.RootObject.Identifier=Get-PlainHash 'U_StukaD5_Package_SC1800';$own.RootObject.AutoAvailable=$true
$n=0;for($i=$own.RootObject.Unlocks.Count-1;$i -ge 0;$i--){$q=$am.GetEbxEntry($own.RootObject.Unlocks[$i].External.FileGuid).Name
 if($q -like '*Ability_BombSight'){$own.RootObject.Unlocks.RemoveAt($i);$n++}elseif($q -like '*Secondary_10kg_Bomb'){$own.RootObject.Unlocks[$i]=New-Ref $am.GetEbx($ug+'U_2Seat_Secondary_50kg_Bomb');$n++}}
if($n -ne 2 -or $own.RootObject.Unlocks.Count -ne 5){throw "loadout content $n $($own.RootObject.Unlocks.Count)"}
$pkP=@($pk.Objects|?{"$($_.UICategorySid)" -eq 'ID_P_CAT_PACKAGE'});if($pkP.Count -ne 1 -or $pkP[0].SelectableUnlocks.Count -ne 3){throw 'loadout rows'}
$pkP[0].SelectableUnlocks.Clear();$pkP[0].SelectableUnlocks.Add((New-Ref $own));$pk.Update()
$pkB=@(@($pkOld|%{$_.Bundles})+@($bid)|select -Unique);Add-NewAsset $own $pkB;Add-NewAsset $pk $pkB
"loadout list in $($pkB.Count) bundles"
$vehicle=Copy-Ebx $name $newName
$entity=$vehicle.RootObject.Object.Internal;if($entity.GetType().Name -ne 'VehicleEntityData'){throw 'entity'}
if($entity.HudData.Customization.External.FileGuid -ne $pkOldGuid){throw 'loadout reference'}
$zh=$entity.HudData;$zh.Customization=New-Ref $pk;$entity.HudData=$zh
if($entity.HudData.Customization.External.FileGuid -ne $pk.FileGuid){throw 'loadout write'}
Add-NewAsset $vehicle @($bid)
$zb_b=Copy-Ebx $zb_d $bn;$zb_b.RootObject.Blueprint=New-Ref $vehicle;Add-NewAsset $zb_b @($bid)
# both plane lists get one more row at the end
$rowAt=@{}
foreach($q in @('Gameplay/BlueprintBundles/Vehicles_Spawnable_All',22),@('Gameplay/BlueprintBundles/Vehicles_Pilot_Class',13)){
 $x=$am.GetEbx($q[0]);$l=$x.RootObject.Bundles;if($l.Count -ne $q[1]){throw "$($q[0]) has $($l.Count) rows"}
 $r=@($am.GetEbx($q[0],$true).RootObject.Bundles|?{"$($_.Name)" -eq $zb_d});if($r.Count -ne 1){throw 'donor row'}
 $r[0].Name=$bn;$l.Add($r[0]);$am.ModifyEbx($q[0],$x)
 $l=$am.GetEbx($q[0]).RootObject.Bundles;if($l.Count -ne $q[1]+1 -or "$($l[$q[1]].Name)" -ne $bn -or @($l|?{"$($_.Name)" -eq $zb_d}).Count -ne 1){throw 'row write'}
 $rowAt[$q[0].Split('/')[-1]]=$q[1]}
"clone: bundle $bid $zb_k vehicle $($vehicle.FileGuid) rows $($rowAt.Vehicles_Spawnable_All) $($rowAt.Vehicles_Pilot_Class)"
$th=[uint32]$am.GetEbx($ug+'U_2Seater_Package_TankHunter').RootObject.Identifier
