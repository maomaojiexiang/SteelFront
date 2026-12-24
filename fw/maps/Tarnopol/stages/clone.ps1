
# resource they use is already in Galicia. Austro-Hungarian copy = German side (German speech), Russian copy = Soviet side (Russian speech).
#   -Teams Clone     : attackers (team 1) = German copy of AHU, defenders (team 2) = Soviet copy of RUS   (sides swapped, the goal)
#   -Teams CloneKeep : team 1 = copy of RUS, team 2 = copy of AHU (stock sides, only tests that the copies work)
#   -Teams CloneKits : like CloneKeep (slot data untouched) but the soldier kits swapped: team 1 gets the AHU kits, team 2 the RUS kits
#   -Teams CloneKitsFac : CloneKits + BFFaction swapped too (team 1 AHU, team 2 RUS)
function Clone-Team($src,$dst,$sid,$abbr){
 $se=$am.GetEbxEntry($src);$x=Copy-Ebx $src $dst
 $x.RootObject.FactionNameSID=$sid;$x.RootObject.AbbreviationSID=$abbr
 Add-NewAsset $x @($se.Bundles);Write-Host "clone: $dst <- $src  name $sid, bundles $(($se.Bundles|%{$am.GetBundleEntry($_).Name}) -join ';')";return ,$x}
if($Teams -like 'CloneKits*' -or $Teams -eq 'CloneIcons'){
 # slot data stays (team 1 = copy of RUS, team 2 = copy of AHU); only names and kits change
 $cG=Clone-Team 'Gameplay/Teams/BFTeamData_RUS' 'Gameplay/Teams/BFTeamData_Tarnopol_GER' 'ID_H_FACTION_TARNOPOL_GER' 'ID_H_FACTION_SHORT_TARNOPOL_GER'
 $cS=Clone-Team 'Gameplay/Teams/BFTeamData_AHU' 'Gameplay/Teams/BFTeamData_Tarnopol_SOV' 'ID_H_FACTION_TARNOPOL_SOV' 'ID_H_FACTION_SHORT_TARNOPOL_SOV'
 function Set-Kits($dst,$src){$sr=$am.GetEbx($src).RootObject;$sl=$sr.GetType().GetProperty('SoldierCustomization').GetValue($sr)
  $dl=$dst.RootObject.GetType().GetProperty('SoldierCustomization').GetValue($dst.RootObject);$dl.Clear()
  foreach($x in $sl){$im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$x.External.FileGuid;$im.ClassGuid=$x.External.ClassGuid;$dl.Add([FrostySdk.Ebx.PointerRef]::new($im))}
  $am.ModifyEbx($dst.RootObject.Name,$dst);Write-Host "kits: $($dst.RootObject.Name) <- kits of $src ($($dl.Count))"}
 Set-Kits $cG 'Gameplay/Teams/BFTeamData_AHU';Set-Kits $cS 'Gameplay/Teams/BFTeamData_RUS'
 # level binding (0.8032+): the Galicia level asset itself (not .../Description) carries DefaultTeam1/2Faction = RUS/AHU
 $facPair=@{'CloneKitsFac'=@('BFFactionId_FactionAHU','BFFactionId_FactionRUS');'CloneKitsFacLv'=@('BFFactionId_FactionAHU','BFFactionId_FactionRUS');'CloneKitsGB'=@('BFFactionId_FactionGER','BFFactionId_FactionBOL');'CloneKitsGBRes'=@('BFFactionId_FactionGER','BFFactionId_FactionBOL');'CloneIcons'=@('BFFactionId_FactionGER','BFFactionId_FactionBOL')}[$Teams]
 if($Teams -in 'CloneKitsFacLv','CloneKitsGB','CloneKitsGBRes','CloneIcons'){
  $ln='Xpack2/Levels/MP/MP_Valley/MP_Valley';$lx=$am.GetEbx($ln);$n0=@($lx.Objects).Count;$k=0
  foreach($o in $lx.Objects){if($o.GetType().Name -eq 'VeniceGameplayLevelDescriptionComponent'){$pp=$o.GetType().GetProperty('DefaultTeam1Faction');$a=$pp.GetValue($o);$pp.SetValue($o,[Enum]::Parse($pp.PropertyType,$facPair[0]));$pq=$o.GetType().GetProperty('DefaultTeam2Faction');$b=$pq.GetValue($o);$pq.SetValue($o,[Enum]::Parse($pq.PropertyType,$facPair[1]));$k++;Write-Host "level: $ln team1 $a -> $($facPair[0]), team2 $b -> $($facPair[1])"}}
  if($k -ne 1){throw "level component $k"};$am.ModifyEbx($ln,$lx);$n1=@($am.GetEbx($ln).Objects).Count;if($n1 -ne $n0){throw "level objects $n0 -> $n1"};Write-Host "level objects $n0 = $n1"
 }
 # 0.8034: UI icons/strings may key on ResourceName (copies still say Russia / AustroHungarianEmpire)
 if($Teams -eq 'CloneKitsGBRes'){foreach($pp in @(@($cG,'GermanEmpire'),@($cS,'Bolshevik'))){$ro=$pp[0].RootObject;$o=$ro.ResourceName;$ro.ResourceName=$pp[1];$am.ModifyEbx($ro.Name,$pp[0]);Write-Host "resource: $($ro.Name) $o -> $($pp[1])"}}
 if($Teams -eq 'CloneIcons'){. "$PSScriptRoot\icons.ps1"}
 if($Teams -in 'CloneKitsFac','CloneKitsFacLv','CloneKitsGB','CloneKitsGBRes','CloneIcons'){foreach($pp in @(@($cG,$facPair[0]),@($cS,$facPair[1]))){$ro=$pp[0].RootObject;$p=$ro.GetType().GetProperty('BFFaction');$o=$p.GetValue($ro);$p.SetValue($ro,[Enum]::Parse($p.PropertyType,$pp[1]));$am.ModifyEbx($ro.Name,$pp[0]);Write-Host "bffaction: $($ro.Name) $o -> $($pp[1])"}}
}else{
$cG=Clone-Team 'Gameplay/Teams/BFTeamData_AHU' 'Gameplay/Teams/BFTeamData_Tarnopol_GER' 'ID_H_FACTION_TARNOPOL_GER' 'ID_H_FACTION_SHORT_TARNOPOL_GER'
$cS=Clone-Team 'Gameplay/Teams/BFTeamData_RUS' 'Gameplay/Teams/BFTeamData_Tarnopol_SOV' 'ID_H_FACTION_TARNOPOL_SOV' 'ID_H_FACTION_SHORT_TARNOPOL_SOV'
}
# vehicles stay with the SIDE, not with the faction: Galicia's spawners give team 1 the Russian aircraft (Salmson/Camel/Caproni) and team 2

function Set-Vehicles($dst,$src){$sr=$am.GetEbx($src).RootObject;$sl=$sr.GetType().GetProperty('VehicleCustomization').GetValue($sr)
 $dl=$dst.RootObject.GetType().GetProperty('VehicleCustomization').GetValue($dst.RootObject);$dl.Clear()
 foreach($x in $sl){$im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$x.External.FileGuid;$im.ClassGuid=$x.External.ClassGuid;$dl.Add([FrostySdk.Ebx.PointerRef]::new($im))}
 $n=$dst.RootObject.Name;$am.ModifyEbx($n,$dst);Write-Host "vehicles: $n <- packages of $src ($($dl.Count))"}
if($Teams -eq 'Clone'){Set-Vehicles $cG 'Gameplay/Teams/BFTeamData_RUS';Set-Vehicles $cS 'Gameplay/Teams/BFTeamData_AHU'}
# the legacy Faction field marks the team SLOT (stock: team-1 data = FactionUS, team-2 data = FactionRUS; Galicia RUS=US, AHU=RUS,
#   Tsaritsyn BOL=US, German=Invalid). Every crash at SelectedLoadoutIndex so far had a team in a slot its Faction did not match.
function Set-Slot($x,$v){$ro=$x.RootObject;$p=$ro.GetType().GetProperty('Faction');$old=$p.GetValue($ro);$p.SetValue($ro,[Enum]::Parse($p.PropertyType,$v));$am.ModifyEbx($ro.Name,$x);Write-Host "slot faction: $($ro.Name) $old -> $v"}
if($Teams -eq 'Clone'){Set-Slot $cG 'FactionUS';Set-Slot $cS 'FactionRUS'}
# team prefab: the two slots point at the copies
$tmName='Gameplay/GameModes/Teams/Teams_RUSvsAUH';$tm=$am.GetEbx($tmName)
$map=if($Teams -eq 'Clone' -or $Teams -like 'CloneKits*' -or $Teams -eq 'CloneIcons'){@{'Gameplay/Teams/BFTeamData_RUS'=$cG;'Gameplay/Teams/BFTeamData_AHU'=$cS}}else{@{'Gameplay/Teams/BFTeamData_RUS'=$cS;'Gameplay/Teams/BFTeamData_AHU'=$cG}}
$done=0
foreach($o in $tm.Objects){if($o.GetType().Name -ne 'BFTeamEntityData'){continue}
 $lst=$o.GetType().GetProperty('AvailableTeams').GetValue($o);$it=$lst.GetType().GetMethod('get_Item');$st=$lst.GetType().GetMethod('set_Item')
 for($i=0;$i -lt $lst.Count;$i++){$cur=$am.GetEbxEntry($it.Invoke($lst,@($i)).External.FileGuid).Name
  if($map.ContainsKey($cur)){$st.Invoke($lst,@($i,(New-Ref $map[$cur])));"team slot: $cur -> $($map[$cur].RootObject.Name)";$done++}}}
if($done -ne 2){throw "team slots $done"}
$n0=@($tm.Objects).Count;$am.ModifyEbx($tmName,$tm);if(@($am.GetEbx($tmName).Objects).Count -ne $n0){throw 'team prefab objects'}
# network registry: register the copies next to the stock team data (only if the stock ones are registered there)
$vrN='xpack2/levels/mp/mp_valley/mp_valley_networkregistry_Win32';$vr=$am.GetEbx($vrN);$vrl=$vr.RootObject.GetType().GetProperty('Objects').GetValue($vr.RootObject);$nr=0
foreach($p in @(@('Gameplay/Teams/BFTeamData_AHU',$cG),@('Gameplay/Teams/BFTeamData_RUS',$cS))){$g=$am.GetEbxEntry($p[0]).Guid
 if(@($vrl|?{$_.External.FileGuid -eq $g}).Count){$vrl.Add((New-Ref $p[1]));$nr++}}
if($nr){$vr.Update();$am.ModifyEbx($vrN,$vr)};"registry: $nr copies registered"
