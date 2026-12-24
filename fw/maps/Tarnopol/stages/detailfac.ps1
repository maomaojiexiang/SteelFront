# (0.8042) operation detail page shows OUR factions (eagle in the attack arrows, the German Empire / Red Army names, the star strip).
# The global widgets pick name and icon through UI/Shared/Logic/UIOperationFactionStrings, whose interface defaults hold one resource
# name and one name SID per faction. We copy that prefab with GermanEmpire -> TarnopolGerman and Bolshevik -> TarnopolSoviet, copy the
# chain of global widgets that use it (attack arrow; operation root -> defender item -> defenders layout -> zone widget), and point only
# OperationDetailProgressOperation7 at the copies. Stock widgets and every other operation are untouched.
$fsMap=@{'GermanEmpire'='TarnopolGerman';'Bolshevik'='TarnopolSoviet';'ID_H_FACTION_GER_UPPER'='ID_H_FACTION_TGR_UPPER';'ID_H_FACTION_BOL_UPPER'='ID_H_FACTION_TSV_UPPER'}   # (0.8046) same length as stock: the 31-char SID overran a fixed buffer when a battle was clicked on the operation map
$uiNew=@{}   # stock file guid -> our copy
function Repoint-Ui($x){$n=0;foreach($o in $x.Objects){foreach($p in $o.GetType().GetProperties()){
  if($p.PropertyType -ne [FrostySdk.Ebx.PointerRef] -or -not $p.CanWrite -or $p.GetIndexParameters().Count){continue}
  $v=$p.GetValue($o);if("$($v.Type)" -eq 'External' -and $uiNew.ContainsKey($v.External.FileGuid)){$p.SetValue($o,(New-Ref $uiNew[$v.External.FileGuid]));$n++}}};return $n}
function Copy-Ui($src,$dst,[scriptblock]$edit){
 $se=$am.GetEbxEntry($src);if(-not $se){throw "detailfac: no $src"};$x=Copy-Ebx $src $dst
 if($edit){& $edit $x};$n=Repoint-Ui $x
 Add-NewAsset $x @($se.Bundles);$uiNew[$se.Guid]=$x;Write-Host "detailfac: $dst <- $src ($n refs to our copies, $(@($se.Bundles).Count) bundles)"}
Copy-Ui 'UI/Shared/Logic/UIOperationFactionStrings' 'UI/Tarnopol/TarnopolFactionStrings' {param($x)
 $k=0;foreach($f in $x.RootObject.Interface.Internal.Fields){$s="$($f.Value)";if($s -match '"([^"]*)"'){$s=$Matches[1]};if($f.Value -is [FrostySdk.Ebx.CString] -and $fsMap.ContainsKey($s)){$f.Value=[FrostySdk.Ebx.CString]::new('CString "'+$fsMap[$s]+'"')   <# (0.8051) the value is a typed literal string like stock; the bare id crashed the operation map #>;$k++}}
 if($k -ne 4){throw "detailfac: changed $k faction defaults, expected 4"}}
Copy-Ui 'UI/Frontend/Widgets/FrontendOperationZoneWidget' 'UI/Tarnopol/TarnopolOperationZoneWidget' $null
Copy-Ui 'UI/FrontEnd/Widgets/FrontendOperationDefendersLayout' 'UI/Tarnopol/TarnopolOperationDefendersLayout' $null
Copy-Ui 'UI/FrontEnd/Widgets/FrontendOperationDefenderItem' 'UI/Tarnopol/TarnopolOperationDefenderItem' $null
Copy-Ui 'UI/FrontEnd/Widgets/FrontendMenuItemOperationRoot' 'UI/Tarnopol/TarnopolMenuItemOperationRoot' $null
Copy-Ui 'ui/FrontEnd/Widgets/FrontendOperationAttackWidget' 'UI/Tarnopol/TarnopolOperationAttackWidget' $null
$dn='UI/Frontend/Widgets/OperationDetailProgressOperation7';$dx=$am.GetEbx($dn);$n=Repoint-Ui $dx
if($n -lt 8){throw "detailfac: detail page repointed $n refs, expected 8 (faction strings, 5 attack arrows, 2 maps)"}
$am.ModifyEbx($dn,$dx);Write-Host "detailfac: $dn now uses our copies ($n refs)"
