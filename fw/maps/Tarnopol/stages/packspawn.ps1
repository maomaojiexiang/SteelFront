# (0.8128) merged build only (-Pack): the operation's tank points give our own cars instead of the Renault
#   attackers: 4 points with Tiger E + both Pz IV, 6 points with the Pz IV only; defenders (0.8146): 2 points with IS-2 + both T-34, 3 points with the T-34 only
#   (0.8129) the deploy screen lists the cars of ONE point only, the first free one (stock points come before our copies). 0.8128 had the Tiger on
#   points of its own behind them and it never showed. So the first 4 points of a sector carry the full list; a Pz IV taken there uses a Tiger place
#   limits: heavies by their own vehicle type 102 (attackers 4, defenders 2), mediums type 101, all tanks together 10/5 on the selection menu (SpawnType tank)
$pkGrp=@{};foreach($o in $am.GetEbx('Gameplay/VehicleSpawnerPrefabs/SpawnerPrefab_Tanker').Objects){if($o.GetType().Name -eq 'SelectionMappingEntityData'){foreach($g in $o.SelectionItemGroups){$pkGrp["$($g.GroupName)"]=$g}}}
$pkTc=$am.GetEbx('Gameplay/BlueprintBundles/Vehicles_Tank_Class');$pkBn=@{}
foreach($c in @(@('tigere','Vehicle_Custom_Tiger_E'),@('ivf1','Vehicle_Custom_IVF1'),@('ivj','Vehicle_Custom_IVJ'),@('t3485','Vehicle_Custom_T3485'),@('t3457','Vehicle_Custom_T3457'),@('is2','Vehicle_Custom_IS2'))){
 $g=$pkGrp[$c[0]];if(!$g -or $g.Variations.Count -ne 1){throw "packspawn: group $($c[0])"};$bn="$($pkTc.RootObject.Bundles[[int]$g.Variations[0].MappedIndex].Name)"
 if($bn -notlike "*/$($c[1])"){throw "packspawn: $($c[0]) points at $bn"};$pkBn[$c[0]]=$bn;"packspawn: $($c[0]) = tank class $($g.Variations[0].MappedIndex) $bn"}
function Pk-Caps($asset,$a,$b){$k=0;foreach($o in $asset.Objects){if($o.GetType().Name -ne 'InterfaceDescriptorData'){continue};foreach($f in $o.Fields){$nm="$($f.Name)"
  if($nm -in 'TotalCountSimultaneouslyOfTypeTeam1','0x2f6cbdb5'){$f.Value=[FrostySdk.Ebx.CString]::new("Int32 $a");$k++};if($nm -in 'TotalCountSimultaneouslyOfTypeTeam2','0x2f6cbdb6'){$f.Value=[FrostySdk.Ebx.CString]::new("Int32 $b");$k++}}};if($k -ne 2){throw "packspawn: interface caps $k"}}
$pkMaps=@()   # stock file guid, copy file guid, class guid map
function Pk-Multi($leaf,$type,$a,$b,$max){
 $x=Copy-Ebx $baseN "Gameplay/VehicleSpawnerPrefabs/Tarnopol/$leaf";$m=Fresh-Guids $x;$m[$baseRoot0]=[guid]$x.RootInstanceGuid
 $v=@($x.Objects|?{$_.GetType().Name -eq 'VehicleSpawnReferenceObjectData'});if($v.Count -ne 1 -or [int]$v[0].VehicleType -ne -1 -or [int]$v[0].MaxCountSimultaneously -ne 1){throw "packspawn: $leaf stock values"};$v=$v[0]
 $v.VehicleType=$type;$v.TotalCountSimultaneouslyOfTypeTeam1=$a;$v.TotalCountSimultaneouslyOfTypeTeam2=$b;$v.MaxCountSimultaneously=$max;$v.AbandonVehiclesOutOfCombatArea=$true
 Pk-Caps $x $a $b;Add-NewAsset $x @($ftBid)|Out-Null
 $r=@($am.GetEbx($x.RootObject.Name.ToString()).Objects|?{$_.GetType().Name -eq 'VehicleSpawnReferenceObjectData'})[0];if([int]$r.VehicleType -ne $type -or [int]$r.TotalCountSimultaneouslyOfTypeTeam1 -ne $a -or [int]$r.TotalCountSimultaneouslyOfTypeTeam2 -ne $b -or [int]$r.MaxCountSimultaneously -ne $max){throw "packspawn: $leaf re-read"}
 $script:pkMaps+=,@($baseE.Guid,$x.FileGuid,$m);Write-Host "packspawn: $leaf type $type caps $a/$b, $max per point";$x}
function Pk-Tank($leaf,$cars,$inner,$a,$b){
 $x=Copy-Ebx $putN "Gameplay/VehicleSpawnerPrefabs/Tarnopol/$leaf";$m=Fresh-Guids $x;$m[$putRoot0]=[guid]$x.RootInstanceGuid;$n=0
 foreach($o in $x.Objects){switch($o.GetType().Name){
  'BlueprintBundleCollectionEntityData'{$o.Collection=New-Ref $pkTc;$n++}
  'SelectionMappingEntityData'{$o.SelectionItemGroups.Clear();foreach($c in $cars){$o.SelectionItemGroups.Add($pkGrp[$c])};$o.TotalCountSimultaneouslyOfSpawnTypeTeam1=$a;$o.TotalCountSimultaneouslyOfSpawnTypeTeam2=$b;$n++}
  'BlueprintBundleEntityData'{$q=$o.Bundle;$q.Name=$pkBn[$cars[0]];$o.Bundle=$q;$n++}
  'SpatialPrefabReferenceObjectData'{if($o.Blueprint.External.FileGuid -ne $baseE.Guid){throw 'packspawn: inner prefab'};$o.Blueprint=New-Ref $inner;$n++}}}
 if($n -ne 4){throw "packspawn: $leaf edits $n"};Pk-Caps $x $a $b;Add-NewAsset $x @($ftBid)|Out-Null
 $r=@($am.GetEbx($x.RootObject.Name.ToString()).Objects|?{$_.GetType().Name -eq 'SelectionMappingEntityData'})[0];if((@($r.SelectionItemGroups|%{"$($_.GroupName)"}) -join ',') -ne ($cars -join ',')){throw "packspawn: $leaf groups re-read"}
 $script:pkMaps+=,@($putE.Guid,$x.FileGuid,$m);Write-Host "packspawn: $leaf offers $($cars -join ', '), menu total $a/$b";$x}
$pkM=Pk-Multi 'SpawnerPrefab_Multi_Medium' 101 10 5 2
$pkH=Pk-Multi 'SpawnerPrefab_Multi_Heavy' 102 4 2 1
$pkGM=Pk-Tank 'SpawnerPrefab_Tanker_GER_Medium' @('ivj','ivf1') $pkM 10 5
$pkGH=Pk-Tank 'SpawnerPrefab_Tanker_GER_Heavy' @('tigere','ivj','ivf1') $pkH 10 5
$pkSM=Pk-Tank 'SpawnerPrefab_Tanker_SOV_Medium' @('t3485','t3457') $pkM 10 5
$pkSH=Pk-Tank 'SpawnerPrefab_Tanker_SOV_Heavy' @('is2','t3485','t3457') $pkH 10 5
# which team every point belongs to: same rule as ftspawn
$sw2=$am.GetEbx($swN).RootObject;$cnt=@{};$pkAll=0
foreach($ln in 'layer1_breakthrough0_attackerhq','layer3_breakthrough0_sector1','layer4_breakthrough0_sector2','layer5_breakthrough0_sector3','layer6_breakthrough0_sector4'){
 $lnF="xpack2/levels/mp/mp_valley/breakthrough0/$ln";$le=$am.GetEbxEntry($lnF);$lx=$am.GetEbx($lnF);$tq=@{1=@();2=@()}
 $team=@{};foreach($c in $sw2.PropertyConnections){$t=$c.Target;if("$($t.Type)" -eq 'External' -and $t.External.FileGuid -eq $le.Guid -and (U32 $c.TargetFieldId) -eq $hTeam){$sv=$ifv[('0x'+(U32 $c.SourceFieldId).ToString('x8'))];$team[[string]$t.External.ClassGuid]=if($sv -match 'Team2'){2}else{1}}}
 foreach($o in $lx.Objects){if($o.GetType().Name -eq 'SpatialPrefabReferenceObjectData' -and "$($o.Blueprint.Type)" -eq 'External' -and $o.Blueprint.External.FileGuid -eq $ft.FileGuid){$k=$team[[string]$o.GetInstanceGuid().ExportedGuid];if(!$k){$k=1};$tq[$k]+=$o}}
 $pos=@{};for($i=0;$i -lt $sw2.PropertyConnections.Count;$i++){$t=$sw2.PropertyConnections[$i].Target;if("$($t.Type)" -eq 'External' -and $t.External.FileGuid -eq $le.Guid){$q9=[string]$t.External.ClassGuid;if(!$pos.ContainsKey($q9)){$pos[$q9]=$i}}}
 $a=@($tq[1]|sort {[int]$pos[[string]$_.GetInstanceGuid().ExportedGuid]});if($a.Count -notin 0,10 -or $tq[2].Count -notin 0,5){throw "packspawn: $ln points $($a.Count)/$($tq[2].Count)"}
 for($i=0;$i -lt $a.Count;$i++){$a[$i].Blueprint=if($i -lt 4){New-Ref $pkGH}else{New-Ref $pkGM}};$b=@($tq[2]|sort {[int]$pos[[string]$_.GetInstanceGuid().ExportedGuid]});for($i=0;$i -lt $b.Count;$i++){$b[$i].Blueprint=if($i -lt 2){New-Ref $pkSH}else{New-Ref $pkSM}}
 $lx.Update();$am.ModifyEbx($lnF,$lx);$z=@{};foreach($o in $am.GetEbx($lnF).Objects){if($o.GetType().Name -eq 'SpatialPrefabReferenceObjectData' -and "$($o.Blueprint.Type)" -eq 'External'){$z["$($o.Blueprint.External.FileGuid)"]++}}
 $r="$([int]$z["$($pkGH.FileGuid)"])/$([int]$z["$($pkGM.FileGuid)"])/$([int]$z["$($pkSH.FileGuid)"])/$([int]$z["$($pkSM.FileGuid)"])";$w="$(if($a.Count){'4/6'}else{'0/0'})/$(if($b.Count){'2/3'}else{'0/0'})";if($r -ne $w -or $z["$($ft.FileGuid)"]){throw "packspawn: $ln re-read $r"}
 "packspawn: $ln full list first: $(@($a|select -First 4|%{"$($_.GetInstanceGuid().ExportedGuid)".Substring(0,8)+"@"+$pos[[string]$_.GetInstanceGuid().ExportedGuid]}) -join ' ')";"packspawn: $ln German mixed/medium, Soviet mixed/medium points $r";$pkAll+=$a.Count+$tq[2].Count}
if($pkAll -ne 60){throw "packspawn: points $pkAll"}
$rn='xpack2/levels/mp/mp_valley/breakthrough0_networkregistry_Win32';$rg=$am.GetEbx($rn);$add=@();foreach($r in $rg.RootObject.Objects){foreach($m in $pkMaps){if($r.External.FileGuid -ne $m[0]){continue};$cg=[string]$r.External.ClassGuid;if(!$m[2].ContainsKey($cg)){throw "packspawn: registry class $cg"}
  $i=[FrostySdk.IO.EbxImportReference]::new();$i.FileGuid=$m[1];$i.ClassGuid=$m[2][$cg];$add+=[FrostySdk.Ebx.PointerRef]::new($i)}}
foreach($a in $add){$rg.RootObject.Objects.Add($a)};$rg.Update();$am.ModifyEbx($rn,$rg)
$own=@($pkMaps|%{$_[1]});$rc=@($am.GetEbx($rn).RootObject.Objects|?{$_.External.FileGuid -in $own}).Count;if($rc -ne $add.Count -or $rc -lt 15){throw "packspawn: registry $rc"};"packspawn: registry +$rc"
# stock maps whose only tank is the Mark V: our cars are offered there too. The other tank maps use SpawnerPrefab_Tanker, which the pack extends itself
$mkN='Gameplay/VehicleSpawnerPrefabs/SpawnerPrefab_Tanker_MarkV';$mlN='Gameplay/BlueprintBundles/Vehicles_MarkV';$ml=$am.GetEbx($mlN);$mk=$am.GetEbx($mkN)
$n0=$ml.RootObject.Bundles.Count;"packspawn: Mark V list $(@($ml.RootObject.Bundles|%{"$($_.Name)"}) -join ', ')";if($n0 -ne 1){throw "packspawn: Mark V list $n0"}
$sm=@($mk.Objects|?{$_.GetType().Name -eq 'SelectionMappingEntityData'})[0];if($sm.SelectionItemGroups.Count -ne 1){throw 'packspawn: Mark V groups'}
$gx=@(@($am.GetEbx('Gameplay/VehicleSpawnerPrefabs/SpawnerPrefab_Tanker',$true).Objects|?{$_.GetType().Name -eq 'SelectionMappingEntityData'})[0].SelectionItemGroups)
$i=0;foreach($c in 'tigere','t3485','t3457','ivf1','ivj','is2'){$ml.RootObject.Bundles.Add($pkTc.RootObject.Bundles[[int]$pkGrp[$c].Variations[0].MappedIndex])
 $g=if($i -lt $gx.Count){$gx[$i]}else{@(@($am.GetEbx('Gameplay/VehicleSpawnerPrefabs/SpawnerPrefab_Tanker',$true).Objects|?{$_.GetType().Name -eq 'SelectionMappingEntityData'})[0].SelectionItemGroups)[0]};$g.GroupName=$c;$g.Variations[0].ItemId=$c;$g.Variations[0].MappedIndex=$n0+$i;$sm.SelectionItemGroups.Add($g);$i++}
$ml.Update();$am.ModifyEbx($mlN,$ml);$mk.Update();$am.ModifyEbx($mkN,$mk)
$l=$am.GetEbx($mlN).RootObject.Bundles;$t=@(@($am.GetEbx($mkN).Objects|?{$_.GetType().Name -eq 'SelectionMappingEntityData'})[0].SelectionItemGroups|%{"$($_.GroupName)=$("$($l[[int]$_.Variations[0].MappedIndex].Name)".Split('/')[-1])"})
"packspawn: Mark V maps offer $($t -join ', ')";if(($t -join ',') -notmatch '^landship=Vehicle_HeavyTank_GBR_MarkV,tigere=Vehicle_Custom_Tiger_E,t3485=Vehicle_Custom_T3485,t3457=Vehicle_Custom_T3457,ivf1=Vehicle_Custom_IVF1,ivj=Vehicle_Custom_IVJ,is2=Vehicle_Custom_IS2$'){throw 'packspawn: Mark V maps'}
if("$(@($pkTc.RootObject.Bundles)[2].Name)" -ne 'Gameplay/BlueprintBundles/Vehicle_LightTank_FRA-FT17'){throw 'packspawn: tank class changed'}
