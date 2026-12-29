# Kugelblitz main gun, smoke, packages and hull MG
# v0.75 own unlock for the 88 HE (copy of the Renault 37 mm primary unlock), so the loadout lists can name it
$zh_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Primary_37mm') ($tg+'Unlocks/U_Kugel_MK103')
$zh_u.RootObject.DebugUnlockId='U_Kugel_MK103';$zh_u.RootObject.Identifier=Get-PlainHash 'U_Kugel_MK103';$zh_u.RootObject.AutoAvailable=$true
Add-NewAsset $zh_u ($paintBundles+@($bid))
$zh_g=$am.GetEbxEntry($ft+'Unlocks/U_FRA_FT-17_Primary_37mm').Guid;$zh_n=0;for($i=0;$i -lt 4;$i++){if($own.RootObject.Unlocks[$i].External.FileGuid -eq $zh_g){$own.RootObject.Unlocks[$i]=New-Ref $zh_u;$zh_n++}};if($zh_n -ne 1){throw 'he slot'}
# turret smoke with its own unlock, equipment slot (key 4) as on our other tanks
$ks_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Equipment_Smoke') ($tg+'Unlocks/U_Kugel_Smoke')
$ks_u.RootObject.DebugUnlockId='U_Kugel_Smoke';$ks_u.RootObject.Identifier=Get-PlainHash 'U_Kugel_Smoke';$ks_u.RootObject.AutoAvailable=$true
Add-NewAsset $ks_u ($paintBundles+@($bid))
$xu=0;for($i=0;$i -lt 4;$i++){if($am.GetEbxEntry($own.RootObject.Unlocks[$i].External.FileGuid).Name -like '*Equipment_Supplies'){$own.RootObject.Unlocks[$i]=New-Ref $ks_u;$xu++}};if($xu -ne 1){throw 'supplies slot'}
# key 3: the stock quick repair instead of the track repair
$xk=0;for($i=0;$i -lt 4;$i++){if($am.GetEbxEntry($own.RootObject.Unlocks[$i].External.FileGuid).Name -like '*Equipment_TrackRepair'){$own.RootObject.Unlocks[$i]=New-Ref ($am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Equipment_EmergencyRepair'));$xk++}};if($xk -ne 1){throw 'track repair slot'}
# key 2: S-mines take the place of the coaxial gun this turret does not have
$zp_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Secondary_LMG') ($tg+'Unlocks/U_Kugel_SMine')
$zp_u.RootObject.DebugUnlockId='U_Kugel_SMine';$zp_u.RootObject.Identifier=Get-PlainHash 'U_Kugel_SMine';$zp_u.RootObject.AutoAvailable=$true
Add-NewAsset $zp_u ($paintBundles+@($bid))
$xl=0;for($i=0;$i -lt $own.RootObject.Unlocks.Count;$i++){if($am.GetEbxEntry($own.RootObject.Unlocks[$i].External.FileGuid).Name -like '*Secondary_LMG'){$own.RootObject.Unlocks[$i]=New-Ref $zp_u;$xl++}};if($xl -ne 1 -or $own.RootObject.Unlocks.Count -ne 4){throw 'coax slot'}
Add-NewAsset $own ($paintBundles+@($bid))
# v0.73 placeholder second package (same content as the 88 package): with a single package the game hides the package row and its description
$own2=Copy-Ebx $pack0 ($tg+'Unlocks/U_Kugel_Package_JB')
$own2.RootObject.DebugUnlockId='U_Kugel_Package_JB';$own2.RootObject.Identifier=Get-PlainHash 'U_Kugel_Package_JB';$own2.RootObject.AutoAvailable=$true
$own2.RootObject.Unlocks.Clear();foreach($u9 in $own.RootObject.Unlocks){$own2.RootObject.Unlocks.Add($u9)}
if($own2.RootObject.Unlocks.Count -ne 4 -or $own2.RootObject.Identifier -eq $own.RootObject.Identifier){throw 'second package'}
Add-NewAsset $own2 ($paintBundles+@($bid))
# v0.72 unlock of the observer's trench periscope: gives the F3 weapon its own name and icon
# v0.76 unlock of the hull MG seat: its own name in the seat list (the coax row keeps its name)
$zm_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Secondary_LMG') ($tg+'Unlocks/U_Kugel_HullMG')
$zm_u.RootObject.DebugUnlockId='U_Kugel_HullMG';$zm_u.RootObject.Identifier=Get-PlainHash 'U_Kugel_HullMG';$zm_u.RootObject.AutoAvailable=$true
Add-NewAsset $zm_u ($paintBundles+@($bid))
$extra=@($skins|%{$_.Unlock})+@($own,$zp_u,$ks_u,$own2,$zh_u,$zm_u)
