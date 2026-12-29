param([string]$Pack)
. "$PSScriptRoot\c110.ps1"
$pk=Open-Mod $Pack;$TK=Open-Mod $TANK;$NW=Open-Mod $NEWV;$bad=0;$cn=0
function No-Uv($d){$r=[Collections.Generic.Dictionary[string,int]]::new();foreach($k in $d.Keys){$x=[regex]::Replace($k,'M(in|ax)(Uv)?=\{[^}]*\}','uv');$c=0;$null=$r.TryGetValue($x,[ref]$c);$r[$x]=$c+$d[$k]};return $r}
foreach($p in @($NW.Ebx.Keys|?{$TK.Ebx[$_] -and !$NW.Ebx[$_].HasHandler}|sort)){if($p -match 'layoutwidget$|statusinfowidget$|loadoutconfiguration$'){continue};$cn++
 $st=[Check]::Entries((Stock $p));$a=[Check]::Entries((Read-ModEbx $TK.Rd $TK.Ebx[$p]));$b=[Check]::Entries((Read-ModEbx $NW.Rd $NW.Ebx[$p]));$g=[Check]::Minus($st,$b);if($g.Count){$bad++;"TABLE $p v7517 took $($g.Count) stock entries"}
 [Check]::Plus($a,([Check]::Minus($b,$st)));$x=No-Uv $a;$m=No-Uv ([Check]::Entries((Read-ModEbx $pk.Rd $pk.Ebx[$p])));$l=[Check]::Minus($x,$m);$e=[Check]::Minus($m,$x);if($l.Count -or $e.Count){$bad++;"TABLE $p lost $($l.Count) extra $($e.Count): $(@($l.Keys)+@($e.Keys)|select -First 2|%{$_.Substring(0,[Math]::Min(260,$_.Length))})"}
 if($p -like '*vehiclehudroot'){"hud numbers: $([Check]::Hud((Read-ModEbx $pk.Rd $pk.Ebx[$p])))"}}
"tables compared $cn"
foreach($q in @('gameplay/vehiclespawnerprefabs/spawnerprefab_tanker','gameplay/blueprintbundles/vehicles_tank_class'),@('gameplay/vehiclespawnerprefabs/spawnerprefab_pilot_base','gameplay/blueprintbundles/vehicles_pilot_class'),@('gameplay/vehiclespawnerprefabs/spawnerprefab_pilot_nobombers','gameplay/blueprintbundles/vehicles_pilot_class'),@('gameplay/vehiclespawnerprefabs/spawnerprefab_pilot_noheavybomber','gameplay/blueprintbundles/vehicles_pilot_class'),@('ui/ingame/deploy/logic/vehiclepresentationprefab','gameplay/blueprintbundles/vehicles_spawnable_all')){
 $x=Read-ModEbx $pk.Rd $pk.Ebx[$q[0]];$l=(Read-ModEbx $pk.Rd $pk.Ebx[$q[1]]).RootObject.Bundles;$g=@($x.Objects|?{$_.SelectionItemGroups})[0].SelectionItemGroups;$r=@()
 foreach($z in $g){$ix=@($z.Variations|%{$_.MappedIndex}|select -Unique);$row=@($ix|%{"$($l[[int]$_].Name)".Split('/')[-1]}) -join '+';if($row -match 'custom|behemoth'){$r+="$($z.GroupName)=$($ix -join '/') $row"}}
 "positions $($q[0].Split('/')[-1]) of $($l.Count): $($r -join ', ')"}
# ids
$r=[Collections.Generic.HashSet[string]]::new();$ids=[Collections.Generic.HashSet[string]]::new();$sh=0;$fg=@{};$ul=@{};$wh=@{}
foreach($p in $pk.Ebx.Keys){if($pk.Ebx[$p].HasHandler){continue};$a=Read-ModEbx $pk.Rd $pk.Ebx[$p];[Check]::Refs($a,$r);[Check]::Ids($a,$ids);if([Layout]::Shuffled((Read-Raw $pk.Rd $pk.Ebx[$p])).Count){$sh++;"  shuffled $p"}
 $f="$($a.FileGuid)";if($fg[$f]){$bad++;"SAME FILE ID $p $($fg[$f])"};$fg[$f]=$p
 if($pk.Ebx[$p].IsAdded -and $a.RootObject.PSObject.Properties['Identifier']){$k="$($a.RootObject.Identifier)";if($k -ne '0' -and $ul[$k]){$wh["$k $p $($ul[$k])"]=1}else{$ul[$k]=$p}}}
"identifiers of own files $($ul.Count), twice $($wh.Count)";$wh.Keys|select -First 8|%{"  $_"}
$own=@{};foreach($i in $ids){$own[$i.Split('/')[0]]=1};$dead=@($r|?{!$ids.Contains($_) -and ($own[$_.Split('/')[0]] -or !$am.GetEbxEntry([guid]$_.Split('/')[0]))})
$kd=@($dead|?{$cfg.KnownDead -contains $_});$dead=@($dead|?{$cfg.KnownDead -notcontains $_});"references $($r.Count), known dead $($kd.Count), other dead $($dead.Count)";$dead|select -First 8|%{"  $_"}
if($sh){$bad++};"TABLES $(if($bad){"FAILED $bad"}else{'ok'}), shuffled $sh"
$TK.St.Close();$NW.St.Close();$pk.St.Close()
