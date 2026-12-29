# ZSU-37 main gun, smoke, packages and hull MG
# v0.75 own unlock for the 88 HE (copy of the Renault 37 mm primary unlock), so the loadout lists can name it
$zh_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Primary_37mm') ($tg+'Unlocks/U_ZSU37_M61K')
$zh_u.RootObject.DebugUnlockId='U_ZSU37_M61K';$zh_u.RootObject.Identifier=Get-PlainHash 'U_ZSU37_M61K';$zh_u.RootObject.AutoAvailable=$true
Add-NewAsset $zh_u ($paintBundles+@($bid))
$zh_g=$am.GetEbxEntry($ft+'Unlocks/U_FRA_FT-17_Primary_37mm').Guid;$zh_n=0;for($i=0;$i -lt 4;$i++){if($own.RootObject.Unlocks[$i].External.FileGuid -eq $zh_g){$own.RootObject.Unlocks[$i]=New-Ref $zh_u;$zh_n++}};if($zh_n -ne 1){throw 'he slot'}
# turret smoke with its own unlock, equipment slot (key 4) as on our other tanks
$ks_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Equipment_Smoke') ($tg+'Unlocks/U_ZSU37_Smoke')
$ks_u.RootObject.DebugUnlockId='U_ZSU37_Smoke';$ks_u.RootObject.Identifier=Get-PlainHash 'U_ZSU37_Smoke';$ks_u.RootObject.AutoAvailable=$true
Add-NewAsset $ks_u ($paintBundles+@($bid))
$xu=0;for($i=0;$i -lt 4;$i++){if($am.GetEbxEntry($own.RootObject.Unlocks[$i].External.FileGuid).Name -like '*Equipment_Supplies'){$own.RootObject.Unlocks[$i]=New-Ref $ks_u;$xu++}};if($xu -ne 1){throw 'supplies slot'}
# key 3: the stock quick repair instead of the track repair
$xk=0;for($i=0;$i -lt 4;$i++){if($am.GetEbxEntry($own.RootObject.Unlocks[$i].External.FileGuid).Name -like '*Equipment_TrackRepair'){$own.RootObject.Unlocks[$i]=New-Ref ($am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Equipment_EmergencyRepair'));$xk++}};if($xk -ne 1){throw 'track repair slot'}
# key 2: armour piercing rounds with their own unlock take the place of the coaxial machine gun
$ap_u=Copy-Ebx ($ft+'Unlocks/U_FRA_FT-17_Secondary_LMG') ($tg+'Unlocks/U_ZSU37_AP');$ap_u.RootObject.DebugUnlockId='U_ZSU37_AP';$ap_u.RootObject.Identifier=Get-PlainHash 'U_ZSU37_AP';$ap_u.RootObject.AutoAvailable=$true;Add-NewAsset $ap_u ($paintBundles+@($bid))
$xl=0;for($i=0;$i -lt $own.RootObject.Unlocks.Count;$i++){if($am.GetEbxEntry($own.RootObject.Unlocks[$i].External.FileGuid).Name -like '*Secondary_LMG'){$own.RootObject.Unlocks[$i]=New-Ref $ap_u;$xl++}};if($xl -ne 1 -or $own.RootObject.Unlocks.Count -ne 4){throw 'ap slot'}
Add-NewAsset $own ($paintBundles+@($bid))
# v0.73 placeholder second package (same content as the 88 package): with a single package the game hides the package row and its description
$own2=Copy-Ebx $pack0 ($tg+'Unlocks/U_ZSU37_Package_JB')
$own2.RootObject.DebugUnlockId='U_ZSU37_Package_JB';$own2.RootObject.Identifier=Get-PlainHash 'U_ZSU37_Package_JB';$own2.RootObject.AutoAvailable=$true
$own2.RootObject.Unlocks.Clear();foreach($u9 in $own.RootObject.Unlocks){$own2.RootObject.Unlocks.Add($u9)}
if($own2.RootObject.Unlocks.Count -ne 4 -or $own2.RootObject.Identifier -eq $own.RootObject.Identifier){throw 'second package'}
Add-NewAsset $own2 ($paintBundles+@($bid))
# v0.72 unlock of the observer's trench periscope: gives the F3 weapon its own name and icon
$extra=@($skins|%{$_.Unlock})+@($own,$ks_u,$own2,$zh_u,$ap_u)
