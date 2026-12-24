# (0.8055) test: Galicia operation tank spawners -> Renault FT, attacker cap 10 / defender cap 5 at once
# own copies only: stock SpawnerPrefab / SpawnerPrefab_Tanker_Putilov stay untouched (other maps use them)
$ftBid=@($am.EnumerateBundles()|?{$_.Name -eq 'win32/xpack2/levels/mp/mp_valley/breakthrough0'});if($ftBid.Count -ne 1){throw 'valley breakthrough bundle'}
$ftBid=$am.GetBundleId($ftBid[0])
function Fresh-Guids($x){$m=@{}
 foreach($o in $x.Objects){$g=$o.GetInstanceGuid();if(-not $g.IsExported){continue};if([object]::ReferenceEquals($o,$x.RootObject)){continue}
  $n=[guid]::NewGuid();$m[[string]$g.ExportedGuid]=$n;$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($n,$g.InternalId))};return $m}
# 1) base spawner copy: several vehicles at once from one point
$baseN='Gameplay/VehicleSpawnerPrefabs/SpawnerPrefab';$baseE=$am.GetEbxEntry($baseN);$baseRoot0=[string]$am.GetEbx($baseN).RootInstanceGuid
$mb=Copy-Ebx $baseN 'Gameplay/VehicleSpawnerPrefabs/Tarnopol/SpawnerPrefab_Multi';$mbMap=Fresh-Guids $mb;$mbMap[$baseRoot0]=[guid]$mb.RootInstanceGuid
$vs=@($mb.Objects|?{$_.GetType().Name -eq 'VehicleSpawnReferenceObjectData'});if($vs.Count -ne 1){throw 'vehicle spawn obj'}
if([int]$vs[0].MaxCountSimultaneously -ne 1){throw 'stock MaxCountSimultaneously'}
# (0.8102) one vehicle per point (10 was left from 0.8055, when an HQ had 3 points) and the team caps 10/5 on the spawn itself, not only on the selection menu
$vs[0].TotalCountSimultaneouslyOfTypeTeam1=10;$vs[0].TotalCountSimultaneouslyOfTypeTeam2=5
# (0.8124 test) own vehicle type number: every stock spawner is -1 (no type), so the "of type" caps had nothing to count across sectors. 101 = our medium tanks, 102 kept for heavies
if([int]$vs[0].VehicleType -ne -1){throw 'stock VehicleType'};$vs[0].VehicleType=101;if([int]$vs[0].VehicleType -ne 101){throw 'VehicleType not set'};"ftspawn: vehicle type $($vs[0].VehicleType)";if($vs[0].AbandonVehiclesOutOfCombatArea){throw 'stock abandon flag'};$vs[0].AbandonVehiclesOutOfCombatArea=$true;"ftspawn: (0.8125) out-of-area tanks count as abandoned $($vs[0].AbandonVehiclesOutOfCombatArea), $($vs[0].TimeUntilAbandoned) s then $($vs[0].TimeUntilAbandonedIsDestroyed) s, damage $($vs[0].ApplyDamageToAbandonedVehicles)"
$mi=@($mb.Objects|?{$_.GetType().Name -eq 'InterfaceDescriptorData'});$k=0;foreach($f in $mi[0].Fields){if("$($f.Name)" -in 'TotalCountSimultaneouslyOfTypeTeam1','0x2f6cbdb5'){$f.Value=[FrostySdk.Ebx.CString]::new('Int32 10');$k++};if("$($f.Name)" -in 'TotalCountSimultaneouslyOfTypeTeam2','0x2f6cbdb6'){$f.Value=[FrostySdk.Ebx.CString]::new('Int32 5');$k++}}
if($mi.Count -ne 1 -or $k -ne 2){throw "base interface caps $k"}
Add-NewAsset $mb @($ftBid);if([int]@($am.GetEbx($mb.RootObject.Name.ToString()).Objects|?{$_.GetType().Name -eq "VehicleSpawnReferenceObjectData"})[0].VehicleType -ne 101){throw "VehicleType re-read"};if(-not @($am.GetEbx($mb.RootObject.Name.ToString()).Objects|?{$_.GetType().Name -eq "VehicleSpawnReferenceObjectData"})[0].AbandonVehiclesOutOfCombatArea){throw "abandon flag re-read"};"ftspawn: base copy $($mb.RootObject.Name)  MaxCountSimultaneously $($vs[0].MaxCountSimultaneously), team caps $($vs[0].TotalCountSimultaneouslyOfTypeTeam1)/$($vs[0].TotalCountSimultaneouslyOfTypeTeam2)  guids $($mbMap.Count)"
# 2) tank spawner copy: Renault instead of Putilov, per-team caps
$putN='Gameplay/VehicleSpawnerPrefabs/SpawnerPrefab_Tanker_Putilov';$putE=$am.GetEbxEntry($putN);$putRoot0=[string]$am.GetEbx($putN).RootInstanceGuid
$ft=Copy-Ebx $putN 'Gameplay/VehicleSpawnerPrefabs/Tarnopol/SpawnerPrefab_Tanker_FT';$ftMap=Fresh-Guids $ft;$ftMap[$putRoot0]=[guid]$ft.RootInstanceGuid
$tcN='Gameplay/BlueprintBundles/Vehicles_Tank_Class';$tc=$am.GetEbx($tcN);if("$($tc.RootObject.Bundles[2].Name)" -ne 'Gameplay/BlueprintBundles/Vehicle_LightTank_FRA-FT17'){throw "tank class [2] = $($tc.RootObject.Bundles[2].Name)"}
$n=0;foreach($o in $ft.Objects){switch($o.GetType().Name){
 'BlueprintBundleCollectionEntityData'{$o.Collection=New-Ref $tc;$n++}
 'SelectionMappingEntityData'{if($o.SelectionItemGroups.Count -ne 1){throw 'groups'};$g=$o.SelectionItemGroups[0];$g.GroupName='lighttank';$g.Variations[0].ItemId='lighttank';$g.Variations[0].MappedIndex=2
   $o.TotalCountSimultaneouslyOfSpawnTypeTeam1=10;$o.TotalCountSimultaneouslyOfSpawnTypeTeam2=5;$n++}
 'BlueprintBundleEntityData'{$b=$o.Bundle;$b.Name='Gameplay/BlueprintBundles/Vehicle_LightTank_FRA-FT17';$o.Bundle=$b;$n++}
 'SpatialPrefabReferenceObjectData'{if($o.Blueprint.External.FileGuid -ne $baseE.Guid){throw 'inner prefab'};$o.Blueprint=New-Ref $mb;$n++}
 'InterfaceDescriptorData'{$k=0;foreach($f in $o.Fields){$nm="$($f.Name)"
   if($nm -in 'TotalCountSimultaneouslyOfTypeTeam1','0x2f6cbdb5'){$f.Value=[FrostySdk.Ebx.CString]::new('Int32 10');$k++}
   if($nm -in 'TotalCountSimultaneouslyOfTypeTeam2','0x2f6cbdb6'){$f.Value=[FrostySdk.Ebx.CString]::new('Int32 5');$k++}
   "ftspawn: interface $nm = $($f.Value)"};if($k -ne 2){throw "interface caps $k"};$n++}}}
if($n -ne 5){throw "ft copy edits $n"}
Add-NewAsset $ft @($ftBid);"ftspawn: tank copy $($ft.RootObject.Name)  guids $($ftMap.Count)"
# 3) the operation layers use the copy
$ftR=New-Ref $ft;$nl=0
foreach($ln in 'layer1_breakthrough0_attackerhq','layer3_breakthrough0_sector1','layer4_breakthrough0_sector2','layer5_breakthrough0_sector3','layer6_breakthrough0_sector4'){
 $lnF="xpack2/levels/mp/mp_valley/breakthrough0/$ln";$lx=$am.GetEbx($lnF);$c=0
 foreach($o in $lx.Objects){if($o.GetType().Name -eq 'SpatialPrefabReferenceObjectData' -and "$($o.Blueprint.Type)" -eq 'External' -and $o.Blueprint.External.FileGuid -eq $putE.Guid){$o.Blueprint=New-Ref $ft;$c++}}
 $lx.Update();$am.ModifyEbx($lnF,$lx);$chk=@($am.GetEbx($lnF).Objects|?{$_.GetType().Name -eq "SpatialPrefabReferenceObjectData" -and "$($_.Blueprint.Type)" -eq "External" -and $_.Blueprint.External.FileGuid -eq $ft.FileGuid}).Count;if($chk -ne $c){throw "layer $ln saved $chk of $c"};"ftspawn: $ln  spawners $c (re-read $chk)";$nl+=$c}
if($nl -ne 12){throw "layer spawners $nl (expected 12)"}
# 4) network registry: same entries for the copies
$rn='xpack2/levels/mp/mp_valley/breakthrough0_networkregistry_Win32';$rg=$am.GetEbx($rn);$rl=$rg.RootObject.Objects;$add=New-Object Collections.ArrayList
foreach($r in $rl){$fg=$r.External.FileGuid;$cg=[string]$r.External.ClassGuid
 if($fg -eq $putE.Guid){$nf=$ft.FileGuid;$mp=$ftMap}elseif($fg -eq $baseE.Guid){$nf=$mb.FileGuid;$mp=$mbMap}else{continue}
 if(-not $mp.ContainsKey($cg)){throw "registry class $cg not in copy"};$i=[FrostySdk.IO.EbxImportReference]::new();$i.FileGuid=$nf;$i.ClassGuid=$mp[$cg];$null=$add.Add([FrostySdk.Ebx.PointerRef]::new($i))}
foreach($a in $add){$rl.Add($a)};$rg.Update();$am.ModifyEbx($rn,$rg);$rc=@($am.GetEbx($rn).RootObject.Objects|?{$_.External.FileGuid -in $ft.FileGuid,$mb.FileGuid}).Count;if($rc -ne 8){throw "registry re-read $rc"};"ftspawn: registry +$($add.Count)";if($add.Count -ne 8){throw 'registry entries'}
# 5) (0.8057) more spawn points: copy each tank spawner next to itself so every phase has 10 attacker / 5 defender points.
#    a copy = layer object + layer object list + breakthrough0 registry entry + every BREAKTHROUGH0 connection that targets the original
$swN='Xpack2/Levels/MP/MP_Valley/BREAKTHROUGH0';$sw=$am.GetEbx($swN);$swr=$sw.RootObject
$hTeam=0x7c885558
$ifo=@($sw.Objects|?{$_.GetType().Name -eq 'InterfaceDescriptorData'});if($ifo.Count -ne 1){throw 'subworld interface'};$ifv=@{};foreach($f in $ifo[0].Fields){$ifv["$($f.Name)".ToLower()]="$($f.Value)"}
function U32($v){$x=[int64]"$v";if($x -lt 0){$x+=4294967296};$x}
# (0.8058) placement in world axes: front = -x for team1 (attackers push west), +x for team2; rows toward the front and sideways along z, never behind.
# inside the sector strip of that layer (y=0 VolumeVectorShape) with 12 m margin when the original is in it; 9 m from any spawner
$cand=@(@(0,10),@(0,-10),@(12,0),@(12,10),@(12,-10),@(0,20),@(0,-20),@(24,0),@(24,10),@(24,-10),@(12,20),@(12,-20),@(36,0),@(24,20),@(24,-20),@(36,10),@(36,-10))
function PIn($px,$pz,$poly){$in=$false;$n=$poly.Count;$j=$n-1;for($i=0;$i -lt $n;$i++){$a=$poly[$i];$b=$poly[$j];if((($a[1] -gt $pz) -ne ($b[1] -gt $pz)) -and ($px -lt ($b[0]-$a[0])*($pz-$a[1])/($b[1]-$a[1])+$a[0])){$in=-not $in};$j=$i};$in}
function PDist($px,$pz,$poly){$m=1e9;$n=$poly.Count;$j=$n-1;for($i=0;$i -lt $n;$i++){$a=$poly[$i];$b=$poly[$j];$dx=$b[0]-$a[0];$dz=$b[1]-$a[1];$l=$dx*$dx+$dz*$dz;$t=if($l -gt 0){[math]::Max(0,[math]::Min(1,(($px-$a[0])*$dx+($pz-$a[1])*$dz)/$l))}else{0};$qx=$a[0]+$t*$dx-$px;$qz=$a[1]+$t*$dz-$pz;$d=[math]::Sqrt($qx*$qx+$qz*$qz);if($d -lt $m){$m=$d};$j=$i};$m}
$strip=@{};foreach($sl in 'layer3_breakthrough0_sector1','layer4_breakthrough0_sector2','layer5_breakthrough0_sector3','layer6_breakthrough0_sector4'){$sx=$am.GetEbx("xpack2/levels/mp/mp_valley/breakthrough0/$sl")
 $big=@($sx.Objects|?{$_.GetType().Name -eq 'VolumeVectorShapeData' -and [math]::Abs($_.Points[0].y) -lt 1});if($big.Count -ne 1){throw "strip $sl $($big.Count)"};$strip[$sl]=,@($big[0].Points|%{,@([double]$_.x,[double]$_.z)})}
$strip['layer1_breakthrough0_attackerhq']=$strip['layer3_breakthrough0_sector1']
$taken=New-Object Collections.ArrayList;foreach($sl in 'layer1_breakthrough0_attackerhq','layer3_breakthrough0_sector1','layer4_breakthrough0_sector2','layer5_breakthrough0_sector3','layer6_breakthrough0_sector4'){foreach($o in $am.GetEbx("xpack2/levels/mp/mp_valley/breakthrough0/$sl").Objects){if($o.GetType().Name -eq 'SpatialPrefabReferenceObjectData'){$null=$taken.Add(@([double]$o.BlueprintTransform.trans.x,[double]$o.BlueprintTransform.trans.z))}}}
$hCapA=0x2f6cbdb5;$hCapB=0x2f6cbdb6;$capDrop=New-Object Collections.ArrayList
$want=@{1=10;2=5};$addReg=New-Object Collections.ArrayList;$tot=0
foreach($ln in 'layer1_breakthrough0_attackerhq','layer3_breakthrough0_sector1','layer4_breakthrough0_sector2','layer5_breakthrough0_sector3','layer6_breakthrough0_sector4'){
 $lnF="xpack2/levels/mp/mp_valley/breakthrough0/$ln";$le=$am.GetEbxEntry($lnF);$lx=$am.GetEbx($lnF);$n0=@($lx.Objects).Count
 $sps=@($lx.Objects|?{$_.GetType().Name -eq 'SpatialPrefabReferenceObjectData' -and "$($_.Blueprint.Type)" -eq 'External' -and $_.Blueprint.External.FileGuid -eq $ft.FileGuid})
 $maxId=0;foreach($o in $lx.Objects){$g=$o.GetInstanceGuid();if($g.InternalId -gt $maxId){$maxId=$g.InternalId}}
 # team of each original from BREAKTHROUGH0 (interface field feeding .Team), default Team1
 $info=@();foreach($s in $sps){$sg=[string]$s.GetInstanceGuid().ExportedGuid;$team=1;$cons=New-Object Collections.ArrayList
  foreach($c in $swr.PropertyConnections){$t=$c.Target;if("$($t.Type)" -eq 'External' -and $t.External.FileGuid -eq $le.Guid -and [string]$t.External.ClassGuid -eq $sg){$null=$cons.Add(@('P',$c))
    if((U32 $c.TargetFieldId) -eq $hTeam){$sv=$ifv[('0x'+(U32 $c.SourceFieldId).ToString('x8'))];if($sv -match 'Team2'){$team=2}elseif($sv -notmatch 'Team1'){throw "team value '$sv' for $sg"}}}}
  foreach($c in $swr.LinkConnections){$t=$c.Target;if("$($t.Type)" -eq 'External' -and $t.External.FileGuid -eq $le.Guid -and [string]$t.External.ClassGuid -eq $sg){$null=$cons.Add(@('L',$c))}}
  if($cons.Count -lt 3){throw "only $($cons.Count) connections for $sg"};foreach($cc in $cons){if($cc[0] -eq 'P' -and (U32 $cc[1].TargetFieldId) -in $hCapA,$hCapB){$null=$capDrop.Add($cc[1])}};$info+=,@($s,$team,$cons)}
 foreach($tm in 1,2){$mine=@($info|?{$_[1] -eq $tm});if(!$mine.Count){continue};$need=$want[$tm]-$mine.Count;if($need -le 0){continue}
  $per=@(0)*$mine.Count;for($i=0;$i -lt $need;$i++){$per[$i % $mine.Count]++};$fs=if($tm -eq 1){-1}else{1};$poly=$strip[$ln][0]
  for($j=0;$j -lt $mine.Count;$j++){$s=$mine[$j][0];$cons=$mine[$j][2];$bt=$s.BlueprintTransform;$ox=[double]$bt.trans.x;$oz=[double]$bt.trans.z;$inStrip=PIn $ox $oz $poly;$ci=0
   for($k=0;$k -lt $per[$j];$k++){$ok=$false
    while($ci -lt $cand.Count){$c2=$cand[$ci];$ci++;$px=$ox+$fs*$c2[0];$pz=$oz+$c2[1]
     if($inStrip -and (-not (PIn $px $pz $poly) -or (PDist $px $pz $poly) -lt 12)){continue}
     $near=$false;foreach($q in $taken){$dx=$q[0]-$px;$dz=$q[1]-$pz;if($dx*$dx+$dz*$dz -lt 81){$near=$true;break}};if($near){continue};$ok=$true;break}
    if(-not $ok){throw "no room near spawner in $ln team$tm"};$null=$taken.Add(@($px,$pz))
    $n=[Activator]::CreateInstance($s.GetType());foreach($p in $s.GetType().GetProperties()){if($p.CanWrite -and $p.Name -ne 'BlueprintTransform'){$p.SetValue($n,$p.GetValue($s))}}
    $nt=[Activator]::CreateInstance($bt.GetType());foreach($a in 'right','up','forward'){$nt.$a=$bt.$a}
    $v=$bt.trans;$v.x=[single]$px;$v.y=$bt.trans.y;$v.z=[single]$pz;$nt.trans=$v;$n.BlueprintTransform=$nt
    "ftspawn+ pos: $ln team$tm from ($([math]::Round($ox,1)),$([math]::Round($oz,1))) to ($([math]::Round($px,1)),$([math]::Round($pz,1))) strip=$inStrip"
    $maxId++;$ng=[guid]::NewGuid();$n.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($ng,$maxId));$lx.AddObject($n);$lx.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($n))
    $ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$le.Guid;$ir.ClassGuid=$ng
    foreach($cc in $cons){$c=$cc[1];if($cc[0] -eq 'P' -and (U32 $c.TargetFieldId) -in $hCapA,$hCapB){continue};$d=[Activator]::CreateInstance($c.GetType());foreach($p in $c.GetType().GetProperties()){if($p.CanWrite){$p.SetValue($d,$p.GetValue($c))}};$d.Target=[FrostySdk.Ebx.PointerRef]::new($ir)
     if($cc[0] -eq 'P'){$swr.PropertyConnections.Add($d)}else{$swr.LinkConnections.Add($d)}}
    $null=$addReg.Add([FrostySdk.Ebx.PointerRef]::new($ir));$tot++}}
  "ftspawn+: $ln team$tm  originals $($mine.Count)  copies $need"}
 $exp=@($lx.Objects).Count;$lx.Update();$am.ModifyEbx($lnF,$lx);$got=@($am.GetEbx($lnF).Objects).Count;if($got -ne $exp){throw "layer $ln objects $exp -> $got"};"ftspawn+: $ln objects $n0 -> $got"}
foreach($c in $capDrop){$null=$swr.PropertyConnections.Remove($c)};"ftspawn+: removed $($capDrop.Count) per-spawner team caps (3/1) so the prefab caps 10/5 apply";if($capDrop.Count -ne 13){throw "cap connections $($capDrop.Count)"};$pc0=$swr.PropertyConnections.Count;$sw.Update();$am.ModifyEbx($swN,$sw);"ftspawn+: BREAKTHROUGH0 connections now P$($swr.PropertyConnections.Count) L$($swr.LinkConnections.Count)"
$rg=$am.GetEbx($rn);foreach($a in $addReg){$rg.RootObject.Objects.Add($a)};$rg.Update();$am.ModifyEbx($rn,$rg);"ftspawn+: registry +$($addReg.Count)"
if($tot -ne 48){throw "copies $tot (expected 48)"}
