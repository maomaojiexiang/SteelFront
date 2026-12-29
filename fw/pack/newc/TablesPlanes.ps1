# plane pack, step 4: look inside the merged tables of the finished file. usage: TablesPlanes.ps1 <file.fbmod>
param([string]$Pack)
. "$PSScriptRoot\common.ps1"
$pk=Open-Mod $Pack;$F=@($use|%{Open-Mod "$StdRoot\$($_.Mod)"});$bad=0;$ne=0;$who=Get-Who $F;$names=@($who.Keys)
function No-Uv($d){$r=[Collections.Generic.Dictionary[string,int]]::new();foreach($k in $d.Keys){$x=[regex]::Replace($k,'M(in|ax)(Uv)?=\{[^}]*\}','uv');$c=0;$null=$r.TryGetValue($x,[ref]$c);$r[$x]=$c+$d[$k]};return $r}
foreach($n in $names){$m=[Check]::Entries((Read-ModEbx $pk.Rd $pk.Ebx[$n]));$b=[Check]::Entries((Stock $n));$sum=[Check]::Entries((Stock $n))
 $cars=if($once.ContainsKey($n)){@($once[$n])}else{@($who[$n])}
 foreach($i in $cars){$e=[Check]::Entries((Read-ModEbx $F[$i].Rd $F[$i].Ebx[$n]));$bi=[Check]::Entries((Base-Ebx $i $n));$add=[Check]::Minus($e,$bi);$gone=[Check]::Minus($bi,$e);$ne+=$add.Count;[Check]::Plus($sum,$add);if($once.ContainsKey($n)){$sum=$e}elseif($gone.Count){$bad++;"TABLE $n : $($use[$i].Id) took $($gone.Count) stock entries away"}}
 $sum=No-Uv $sum;$m=No-Uv $m # coordinates of moved icons: the pixels are compared below
 $lost=[Check]::Minus($sum,$m);$more=[Check]::Minus($m,$sum);if($lost.Count -or $more.Count){$bad++;"TABLE $n lost $($lost.Count) extra $($more.Count): $(@($lost.Keys)+@($more.Keys)|select -First 2|%{$_.Substring(0,[Math]::Min(260,$_.Length))})"}}
"tables $($names.Count), entries added by the planes $ne, tables with a difference $bad"
# positions: every plane's menu number must be the row of its own bundle
foreach($q in @('gameplay/vehiclespawnerprefabs/spawnerprefab_tanker','gameplay/blueprintbundles/vehicles_tank_class'),@('gameplay/vehiclespawnerprefabs/spawnerprefab_pilot_base','gameplay/blueprintbundles/vehicles_pilot_class'),@('gameplay/vehiclespawnerprefabs/spawnerprefab_pilot_nobombers','gameplay/blueprintbundles/vehicles_pilot_class'),@('gameplay/vehiclespawnerprefabs/spawnerprefab_pilot_noheavybomber','gameplay/blueprintbundles/vehicles_pilot_class'),@('ui/ingame/deploy/logic/vehiclepresentationprefab','gameplay/blueprintbundles/vehicles_spawnable_all')){
 $a=Read-ModEbx $pk.Rd $pk.Ebx[$q[0]];$l=(Read-ModEbx $pk.Rd $pk.Ebx[$q[1]]).RootObject.Bundles;$g=@($a.Objects|?{$_.SelectionItemGroups})[0].SelectionItemGroups;$r=@()
 $wq=@($who[$q[0]]);for($i7=0;$i7 -lt $wq.Count;$i7++){$i=$wq[$i7];$z=$g[$g.Count-$wq.Count+$i7];$ix=@($z.Variations|%{$_.MappedIndex}|select -Unique);$row="$($l[[int]$ix[0]].Name)".Split('/')[-1];$r+="$($z.GroupName)=$($ix -join '/') $row";if($ix.Count -ne 1 -or $row -ne "Vehicle_Custom_$($use[$i].Car)"){$bad++}}
 "positions $($q[0].Split('/')[-1]): $($r -join ', ') of $($l.Count)"}
foreach($at in $cfg.Atlases){$p=Read-Raw $pk.Rd $pk.Chunk[$at.Chunk];$bw=$at.Width/4;$rs=[Collections.Generic.List[double[]]]::new();$res=@();$ma=Read-ModEbx $pk.Rd $pk.Ebx[$at.Asset]
 for($i=0;$i -lt $F.Count;$i++){$ru=Get-Uv (Get-Icon $ma ($i-$F.Count));$cu=Get-Uv (Get-Icon (Read-ModEbx $F[$i].Rd $F[$i].Ebx[$at.Asset]) (-1));$rs.Add($ru);$d=[Check]::Icon((Read-Raw $F[(Src-Of $at $i)].Rd $F[(Src-Of $at $i)].Chunk[$at.Chunk]),$cu,$p,$ru,$bw,$bw);if($d){$bad++};$res+="$($use[$i].Id) $d"}
 for($i=0;$i -lt $rs.Count;$i++){for($j=0;$j -lt $i;$j++){if((Src-Of $at $i) -ne (Src-Of $at $j) -and $rs[$i][0] -lt $rs[$j][2]-1e-6 -and $rs[$j][0] -lt $rs[$i][2]-1e-6 -and $rs[$i][1] -lt $rs[$j][3]-1e-6 -and $rs[$j][1] -lt $rs[$i][3]-1e-6){$bad++;"ICONS OVERLAP $i $j"}}}
 $o=[Check]::Outside((Stock-Chunk $at.Chunk),$p,$rs,$bw);if($o){$bad++};"icons $($at.Asset.Split('/')[-1]): different blocks $($res -join ', '), rest of the picture $o"}
$r=[Collections.Generic.HashSet[string]]::new();$ids=[Collections.Generic.HashSet[string]]::new();$sh=0;$nl=0
foreach($n in $pk.Ebx.Keys){if($pk.Ebx[$n].HasHandler){continue};$a=Read-ModEbx $pk.Rd $pk.Ebx[$n];[Check]::Refs($a,$r);[Check]::Ids($a,$ids);$nl++;$q=[Layout]::Shuffled((Read-Raw $pk.Rd $pk.Ebx[$n]));if($q.Count){$sh++;"  shuffled fields in $n : $($q -join ',')"}}
$own=[Collections.Generic.HashSet[string]]::new();foreach($i in $ids){$null=$own.Add($i.Split('/')[0])}
$dead=@($r|?{!$ids.Contains($_) -and ($own.Contains($_.Split('/')[0]) -or !$am.GetEbxEntry([guid]$_.Split('/')[0]))})
$known=@($dead|?{$cfg.KnownDead -contains $_});if($known.Count -ne @($cfg.KnownDead).Count){$bad++;"known list is out of date"};$dead=@($dead|?{$cfg.KnownDead -notcontains $_});"already in the single D-5 pack: $($known.Count)"
"references $($r.Count), pointing nowhere $($dead.Count)";$dead|select -First 6|%{"  $_"};if($dead.Count){$bad++}
$fan=0;$np=0;foreach($n in $pk.Ebx.Keys){if($pk.Ebx[$n].HasHandler -or !$pk.Ebx[$n].IsAdded){continue};$a=Read-ModEbx $pk.Rd $pk.Ebx[$n];if($a.RootObject.GetType().Name -ne 'LogicPrefabBlueprint'){continue};$np++;$h=@{}
 foreach($c in $a.RootObject.PropertyConnections){$t=$c.Target.Internal;$q=$c.Source.Internal;if(!$t -or !$q -or $t.GetType().Name -ne 'InterfaceDescriptorData' -or $q.GetType().Name -eq 'InterfaceDescriptorData'){continue}
  $k="$([Runtime.CompilerServices.RuntimeHelpers]::GetHashCode($q))/$($c.SourceFieldId)";if($h[$k]){$fan++;"  one node on two outputs in $n"};$h[$k]=1}}
"own logic prefabs $np, nodes wired to two outputs $fan";if($fan){$bad++}
"field order: $nl files, shuffled $sh";if($sh){$bad++}
"RESULT $(if($bad){"FAILED $bad"}else{'ok'})";exit [int]($bad -gt 0)
