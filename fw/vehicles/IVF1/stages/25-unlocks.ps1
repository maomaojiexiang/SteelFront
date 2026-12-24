# own unlocks: HE, Coax HMG, Quick Repair, Supplies, SpotLight, Hull HMG
# v0.75 own unlock for the KwK37 HE (copy of the Renault 37 mm primary unlock), so the loadout lists can name it
$zh_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Primary_37mm') ($tg+'Unlocks/U_IVF1_KwK37_HE')
$zh_u.RootObject.DebugUnlockId='U_IVF1_KwK37_HE';$zh_u.RootObject.Identifier=Get-PlainHash 'U_IVF1_KwK37_HE';$zh_u.RootObject.AutoAvailable=$true
Add-NewAsset $zh_u ($paintBundles+@($bid))
$zh_g=$am.GetEbxEntry($ft+'Unlocks/U_FRA_FT-17_Primary_37mm').Guid;$zh_n=0;for($i=0;$i -lt 4;$i++){if($own.RootObject.Unlocks[$i].External.FileGuid -eq $zh_g){$own.RootObject.Unlocks[$i]=New-Ref $zh_u;$zh_n++}};if($zh_n -ne 1){throw 'he slot'}
# Slot 2: Coax Heavy MG (St. Chamond HMG stats & icon)
$zc_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Secondary_LMG') ($tg+'Unlocks/U_IVF1_CoaxHMG')
$zc_u.RootObject.DebugUnlockId='U_IVF1_CoaxHMG';$zc_u.RootObject.Identifier=Get-PlainHash 'U_IVF1_CoaxHMG';$zc_u.RootObject.AutoAvailable=$true
Add-NewAsset $zc_u ($paintBundles+@($bid))
$zc_g=$am.GetEbxEntry($ft+'Unlocks/U_FRA_FT-17_Secondary_LMG').Guid;$zc_n=0;for($i=0;$i -lt 4;$i++){if($own.RootObject.Unlocks[$i].External.FileGuid -eq $zc_g){$own.RootObject.Unlocks[$i]=New-Ref $zc_u;$zc_n++}};if($zc_n -ne 1){throw 'coax slot'}
# Slot 3: Quick Repair (EmergencyRepair, heals 10% = 100 HP like T-34-85)
$xk=0;for($i=0;$i -lt 4;$i++){if($am.GetEbxEntry($own.RootObject.Unlocks[$i].External.FileGuid).Name -like '*Equipment_TrackRepair'){$own.RootObject.Unlocks[$i]=New-Ref ($am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Equipment_EmergencyRepair'));$xk++}};if($xk -ne 1){throw 'track repair slot'}
# Slot 4: Keep stock Renault Close-Support Supplies (Ammo Crate + Medical Crate)
$xu=0;for($i=0;$i -lt 4;$i++){if($am.GetEbxEntry($own.RootObject.Unlocks[$i].External.FileGuid).Name -like '*Equipment_Supplies'){$xu++}};if($xu -ne 1){throw 'supplies slot'}
# Slot 5: St. Chamond Searchlight (SpotLight + blinding glare + active spot)
$zp_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Secondary_LMG') ($tg+'Unlocks/U_IVF1_SpotLight')
$zp_u.RootObject.DebugUnlockId='U_IVF1_SpotLight';$zp_u.RootObject.Identifier=Get-PlainHash 'U_IVF1_SpotLight';$zp_u.RootObject.AutoAvailable=$true
Add-NewAsset $zp_u ($paintBundles+@($bid))
$own.RootObject.Unlocks.Add((New-Ref $zp_u));if($own.RootObject.Unlocks.Count -ne 5){throw 'spotlight package'}
Add-NewAsset $own ($paintBundles+@($bid))
# placeholder second package (same content as the F1 package): with a single package the game hides the package row and its description
$own2=Copy-Ebx $pack0 ($tg+'Unlocks/U_IVF1_Package_F1B')
$own2.RootObject.DebugUnlockId='U_IVF1_Package_F1B';$own2.RootObject.Identifier=Get-PlainHash 'U_IVF1_Package_F1B';$own2.RootObject.AutoAvailable=$true
$own2.RootObject.Unlocks.Clear();foreach($u9 in $own.RootObject.Unlocks){$own2.RootObject.Unlocks.Add($u9)}
if($own2.RootObject.Unlocks.Count -ne 5 -or $own2.RootObject.Identifier -eq $own.RootObject.Identifier){throw 'second package'}
Add-NewAsset $own2 ($paintBundles+@($bid))
# hull MG seat unlock: its own name/HMG icon in the seat list
$zm_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Secondary_LMG') ($tg+'Unlocks/U_IVF1_HullMG')
$zm_u.RootObject.DebugUnlockId='U_IVF1_HullMG';$zm_u.RootObject.Identifier=Get-PlainHash 'U_IVF1_HullMG';$zm_u.RootObject.AutoAvailable=$true
Add-NewAsset $zm_u ($paintBundles+@($bid))
$extra=@($skins|%{$_.Unlock})+@($own,$zp_u,$own2,$zh_u,$zc_u,$zm_u)
