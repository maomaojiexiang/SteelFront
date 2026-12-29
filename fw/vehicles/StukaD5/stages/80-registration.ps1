# variable names ignore case: 24-bomb once overwrote the bundle name, so v0.2004-2006 carried registry and paint table under the bomb's name
if($bn -cne $StdCfg.Bundle){throw "bundle name was overwritten: $bn"}
# no component may go missing from the plane: every build that had fewer than the stock plane lost wing parts for good after a bump
Add-Type -TypeDefinition 'using System;using System.Collections;public static class TreeN{static object P(object o,string n){if(o==null)return null;var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
public static int C(object o){int n=1;var c=P(o,"Components") as IList;if(c!=null)foreach(var q in c){var k=P(q,"Internal");if(k==null)throw new Exception("empty component");n+=C(k);}return n;}public static int Of(object root){return C(P(P(root,"Object"),"Internal"));}}'
$tn=[TreeN]::Of($vehicle.RootObject);$ts=[TreeN]::Of($am.GetEbx($name,$true).RootObject);if($tn -ne $ts){throw "components $tn, stock plane $ts"};"components $tn, same as the stock plane"
# menus, teams, maps, network registry, bundle content
function Add-Group($asset,$ix){
 $x=$am.GetEbx($asset);$h=@($x.Objects|?{$_.SelectionItemGroups});if($h.Count -ne 1){throw "$asset holders $($h.Count)"}
 $g=@(@($am.GetEbx($asset,$true).Objects|?{$_.SelectionItemGroups})[0].SelectionItemGroups|?{"$($_.GroupName)" -eq '2seater'})
 if($g.Count -ne 1){"no two-seater menu in $asset, skipped";return}
 $was=$h[0].SelectionItemGroups.Count;$g[0].GroupName='stukad5';foreach($v in $g[0].Variations){$v.ItemId='stukad5';$v.MappedIndex=$ix}
 $h[0].SelectionItemGroups.Add($g[0]);$x.Update();$am.ModifyEbx($asset,$x)
 $c=@($am.GetEbx($asset).Objects|?{$_.SelectionItemGroups})[0].SelectionItemGroups
 if($c.Count -ne $was+1 -or "$($c[$was].GroupName)" -ne 'stukad5' -or @($c[$was].Variations|?{$_.MappedIndex -ne $ix}).Count -or @($c[0].Variations|?{"$($_.ItemId)" -eq 'stukad5'}).Count){throw "$asset group"}
 "menu $asset : $was -> $($c.Count)"}
foreach($n in 'Base','NoBombers','NoHeavyBomber','FightersOnly'){Add-Group "Gameplay/VehicleSpawnerPrefabs/SpawnerPrefab_Pilot_$n" $rowAt.Vehicles_Pilot_Class}
Add-Group 'UI/Ingame/Deploy/Logic/VehiclePresentationPrefab' $rowAt.Vehicles_Spawnable_All
$pkG=@($pkOld|%{$_.Guid});$nt=0;$nr=0;$maps=@()
foreach($e in @($am.EnumerateEbx())){
 $team=$e.Name -like 'Gameplay/Teams/BFTeamData_*';$reg=$e.Type -eq 'NetworkRegistryAsset' -and $e.Name -match '(^|/)levels/(mp|frontend)'
 if(!$team -and !$reg){continue};if(!@($pkG|?{$e.ContainsDependency($_)}).Count){continue}
 $x=$am.GetEbx($e.Name)
 if($team){$x.RootObject.VehicleCustomization.Add((New-Ref $pk));$nt++}else{$x.RootObject.Objects.Add((New-Ref $pk));foreach($un in $extra){$x.RootObject.Objects.Add((New-Ref $un))};$nr++;$maps+=$e.Name}
 $x.Update();$am.ModifyEbx($e.Name,$x)}
"teams $nt map registries $nr";if($nt -ne 13 -or $nr -lt 20){throw 'teams or maps'}
$maps|%{"  map $_"}
# the new unlock ids: sorted id table of every map that knows the stock loadout, and the multiplayer profile
$zids=@($extra|%{[uint32]$_.RootObject.Identifier});if(@($zids|select -Unique).Count -ne $extra.Count){throw 'new ids'};$zn=0
foreach($e in @($am.EnumerateEbx())){if($e.Type -ne 'LevelData' -or $e.Name -notmatch '(^|/)levels/(mp|frontend)'){continue}
 $lv=$am.GetEbx($e.Name);$tb=$lv.RootObject.UnlockIdTable.Identifiers;if(!$tb -or !$tb.Contains($th)){continue}
 $was=$tb.Count;foreach($zid in $zids){$at=$tb.BinarySearch($zid);if($at -ge 0){throw 'id taken'};$tb.Insert(-$at-1,$zid)}
 if($lv.RootObject.UnlockIdTable.Identifiers.Count -ne $was+$zids.Count){throw 'id table'};for($k=1;$k -lt $tb.Count;$k++){if($tb[$k-1] -ge $tb[$k]){throw "id order $($e.Name)"}}
 $lv.Update();$am.ModifyEbx($e.Name,$lv);$zn++}
"unlock tables $zn";if($zn -lt 10){throw 'unlock tables'}
$pf='Persistence/PlayerTypeProfiles/MPProfile';$pr9=$am.GetEbx($pf)
foreach($un in $extra){$zid=[uint32]$un.RootObject.Identifier;$zs="$($un.RootObject.DebugUnlockId)";$zd=[uint32]$extraFrom[$zs]
 if(@($pr9.RootObject.UnlockInfos|?{[uint32]$_.Identifier -eq $zid}).Count){throw 'profile id taken'}
 $info=@($am.GetEbx($pf,$true).RootObject.UnlockInfos|?{[uint32]$_.Identifier -eq $zd});
 # single weapons have no row of their own in the stock profile: the paint row is the pattern, as on the tanks
 if(!$info.Count){$info=@($am.GetEbx($pf,$true).RootObject.UnlockInfos|?{[uint32]$_.Identifier -eq [uint32]$extraFrom['U_JU87D5_PAINT_01']})}
 if($info.Count -ne 1){throw "profile row $zs $($info.Count)"}
 $info=$info[0];$info.UnlockGuid=$un.RootInstanceGuid;$info.Identifier=$zid;$info.StringId=$zs
 $pr9.RootObject.UnlockInfos.Add($info);$pr9.RootObject.OrderedUnlockNames.Add($pr9.RootObject.OrderedUnlockNames[0].GetType()::new($zs))}
$pr9.Update();$am.ModifyEbx($pf,$pr9);"profile rows $($extra.Count)"
$oldv=$am.GetEbxEntry($name).Guid;$oldvr=$am.GetEbx($name).RootInstanceGuid
foreach($suf in '/MeshVariationDb_Win32','_networkregistry_Win32'){
 $db=Copy-Ebx ($zb_d+$suf) ($bn+$suf)
 if($suf -like '*registry*'){$arr=$db.RootObject.Objects;$n=0
  for($k=0;$k -lt $arr.Count;$k++){$i=$arr[$k].External;if($i.FileGuid -eq $oldv){$j=[FrostySdk.IO.EbxImportReference]::new();$j.FileGuid=$vehicle.FileGuid;$j.ClassGuid=$(if($i.ClassGuid -eq $oldvr){$vehicle.RootInstanceGuid}else{$i.ClassGuid});$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($j);$n++}}
  $arr.Add((New-Ref $pk));foreach($un in $extra){$arr.Add((New-Ref $un))};$pn=0
  for($k=0;$k -lt $arr.Count;$k++){$i=$arr[$k].External;if($i.FileGuid -eq $enOld.FileGuid){$j=[FrostySdk.IO.EbxImportReference]::new();$j.FileGuid=$enP.FileGuid;$j.ClassGuid=$(if($i.ClassGuid -eq $enOld.RootInstanceGuid){$enP.RootInstanceGuid}else{$i.ClassGuid});$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($j);$pn++}}
  if($juNetBomb.Count -ne 2){throw 'bomb registry'};foreach($g in $juNetBomb){$ok=$false;foreach($o in $sbP.Objects){if("$($o.GetInstanceGuid().ExportedGuid)" -eq "$g"){$ok=$true}};if(!$ok){throw 'bomb registry guid'};$j=[FrostySdk.IO.EbxImportReference]::new();$j.FileGuid=$sbP.FileGuid;$j.ClassGuid=$g;$arr.Add([FrostySdk.Ebx.PointerRef]::new($j))};'registry: SC 1800 added (body and blueprint)'
  $wn=0;$wi=@{};foreach($o in $wbp.Objects){$wi["$($o.GetInstanceGuid().ExportedGuid)"]=1}
  for($k=0;$k -lt $arr.Count;$k++){$i=$arr[$k].External;if($i.FileGuid -eq $wOldGuid){$j=[FrostySdk.IO.EbxImportReference]::new();$j.FileGuid=$wbp.FileGuid;$j.ClassGuid=$(if($i.ClassGuid -eq $wOldRoot){$wbp.RootInstanceGuid}else{$i.ClassGuid});if(!$wi["$($j.ClassGuid)"]){throw 'wreck registry entry points nowhere'};$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($j);$wn++}}
  "registry: wreck entries moved $wn";if($wn -ne 2){throw 'wreck in registry'}
  "registry: engine prefab entries moved $pn";if($pn -lt 1){throw 'engine prefab in registry'};"registry: $n plane parts moved, $($arr.Count) entries";if($n -ne 14 -or $arr.Count -ne 73+$extra.Count){throw 'registry'}
  # every entry that points into the new plane must exist there
  $ids=@{};foreach($o in $vehicle.Objects){try{$ids["$($o.GetInstanceGuid().ExportedGuid)"]=1}catch{}}
  foreach($r in $arr){if($r.External.FileGuid -eq $vehicle.FileGuid -and !$ids["$($r.External.ClassGuid)"]){throw "registry entry $($r.External.ClassGuid) points nowhere"}}}
 if($suf -like '*Mesh*'){ # rows of both models: our file, and the stock paints show the Ju 87 textures
  $n=0;foreach($row in $db.RootObject.Entries){$nm=$newMesh[$row.Mesh.External.FileGuid];if(!$nm){continue};$was=$row.Mesh.External.FileGuid;$row.Mesh=New-Ref $nm
   foreach($mat in $row.Materials){$o=$mat.Material.External;if($o.FileGuid -ne $was){throw 'material row'};$o.FileGuid=$nm.FileGuid;$mat.Material=[FrostySdk.Ebx.PointerRef]::new($o);$mat.MaterialVariation=[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef])};$n++}
  "paint rows moved $n";if($n -lt 20){throw 'paint rows'}}
 Add-NewAsset $db @($bid)}
$n=@{};foreach($k in 'Ebx','Res','Chunk'){$n[$k]=0}
foreach($k in 'Ebx','Res','Chunk'){$list=switch($k){'Ebx'{@($am.EnumerateEbx($src))}'Res'{@($am.EnumerateRes($src))}'Chunk'{@($am.EnumerateChunks($src))}}
 foreach($item in $list){if($k -ne 'Chunk' -and ($item.Name -like "$zb_d*" -or $item.Name -eq $name)){"own version instead of $k $($item.Name)";continue}
  [void]$item.AddToBundle($bid);$n[$k]++}}
"bundle content: ebx $($n.Ebx) res $($n.Res) chunks $($n.Chunk)"
$nc=0;foreach($line in Get-Content "$dir\chunkmap.tsv"){$row=$line.Split([char]9);$c=$am.GetChunkEntry([guid]$row[0]);if(!$c){throw "chunk $($row[0])"}
 $c.H32=[int]$row[1];$c.FirstMip=[int]$row[2];if($c.FirstMip -ge 0){$c.RangeStart=[uint32]$row[3];$c.RangeEnd=[uint32]$row[4]};$nc++}
"chunk table $nc";if($nc -ne $n.Chunk){throw "chunk table $nc for $($n.Chunk) chunks"}
foreach($q in $juChunks){$c=$am.GetChunkEntry($q[0]);$c.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$q[1]),0);$c.ModifiedEntry.H32=$c.H32}
"own chunks $($juChunks.Count)";if($juChunks.Count -ne 28){throw 'own chunks'}
