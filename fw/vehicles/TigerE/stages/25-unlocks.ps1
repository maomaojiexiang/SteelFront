# own unlocks: HE, AP, placeholder package, periscope, hull MG
# v0.75 own unlock for the 88 HE (copy of the Renault 37 mm primary unlock), so the loadout lists can name it
$zh_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Primary_37mm') ($tg+'Unlocks/U_TigerE_HE88')
$zh_u.RootObject.DebugUnlockId='U_TigerE_HE88';$zh_u.RootObject.Identifier=Get-PlainHash 'U_TigerE_HE88';$zh_u.RootObject.AutoAvailable=$true
Add-NewAsset $zh_u ($paintBundles+@($bid))
$zh_g=$am.GetEbxEntry($ft+'Unlocks/U_FRA_FT-17_Primary_37mm').Guid;$zh_n=0;for($i=0;$i -lt 4;$i++){if($own.RootObject.Unlocks[$i].External.FileGuid -eq $zh_g){$own.RootObject.Unlocks[$i]=New-Ref $zh_u;$zh_n++}};if($zh_n -ne 1){throw 'he slot'}
$xu=0;for($i=0;$i -lt 4;$i++){if($am.GetEbxEntry($own.RootObject.Unlocks[$i].External.FileGuid).Name -like '*Equipment_Supplies'){$own.RootObject.Unlocks[$i]=New-Ref ($am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Equipment_Smoke'));$xu++}};if($xu -ne 1){throw 'supplies slot'}
# v0.51 unlock of the AP shell, the fifth item of the 88 package
$zp_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Secondary_LMG') ($tg+'Unlocks/U_TigerE_AP88')
$zp_u.RootObject.DebugUnlockId='U_TigerE_AP88';$zp_u.RootObject.Identifier=Get-PlainHash 'U_TigerE_AP88';$zp_u.RootObject.AutoAvailable=$true
Add-NewAsset $zp_u ($paintBundles+@($bid))
$own.RootObject.Unlocks.Add((New-Ref $zp_u));if($own.RootObject.Unlocks.Count -ne 5){throw 'ap package'}
Add-NewAsset $own ($paintBundles+@($bid))
# v0.73 placeholder second package (same content as the 88 package): with a single package the game hides the package row and its description
$own2=Copy-Ebx $pack0 ($tg+'Unlocks/U_TigerE_Package_88B')
$own2.RootObject.DebugUnlockId='U_TigerE_Package_88B';$own2.RootObject.Identifier=Get-PlainHash 'U_TigerE_Package_88B';$own2.RootObject.AutoAvailable=$true
$own2.RootObject.Unlocks.Clear();foreach($u9 in $own.RootObject.Unlocks){$own2.RootObject.Unlocks.Add($u9)}
if($own2.RootObject.Unlocks.Count -ne 5 -or $own2.RootObject.Identifier -eq $own.RootObject.Identifier){throw 'second package'}
Add-NewAsset $own2 ($paintBundles+@($bid))
# v0.72 unlock of the observer's trench periscope: gives the F3 weapon its own name and icon
$zq_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Secondary_LMG') ($tg+'Unlocks/U_TigerE_Periscope')
$zq_u.RootObject.DebugUnlockId='U_TigerE_Periscope';$zq_u.RootObject.Identifier=Get-PlainHash 'U_TigerE_Periscope';$zq_u.RootObject.AutoAvailable=$true
Add-NewAsset $zq_u ($paintBundles+@($bid))
# v0.76 unlock of the hull MG seat: its own name in the seat list (the coax row keeps its name)
$zm_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Secondary_LMG') ($tg+'Unlocks/U_TigerE_HullMG')
$zm_u.RootObject.DebugUnlockId='U_TigerE_HullMG';$zm_u.RootObject.Identifier=Get-PlainHash 'U_TigerE_HullMG';$zm_u.RootObject.AutoAvailable=$true
Add-NewAsset $zm_u ($paintBundles+@($bid))
$extra=@($skins|%{$_.Unlock})+@($own,$zp_u,$zq_u,$own2,$zh_u,$zm_u)
