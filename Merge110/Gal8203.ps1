# v0.8203: Galicia gets the new planes and AA vehicles. Base = m2.fbmod (v0.8200), which is only read. Writes work8203\*.bin + changes.json for fuse8203.py
. "$PSScriptRoot\c110.ps1"
$out="$PSScriptRoot\work8203";$null=New-Item -ItemType Directory -Force $out;Get-ChildItem $out -File|Remove-Item
$PM=Open-Mod "$PSScriptRoot\m2.fbmod";$sha=[Security.Cryptography.SHA1]::Create();$rows=[Collections.Generic.List[object]]::new()
$SP='gameplay/vehiclespawnerprefabs/';$BK='xpack2/levels/mp/mp_valley/breakthrough0'
function Mod-Ebx($n){$n=$n.ToLower();if(!$PM.Ebx[$n]){throw "not in the mod: $n"};Read-ModEbx $PM.Rd $PM.Ebx[$n]}
function Put($name,$a,$new){$a.Update();$c0=@($a.Objects).Count;$b=To-Bytes $a;$z=From-Bytes $b;if(@($z.Objects).Count -ne $c0){throw "$name lost objects"}
 $c=[FrostySdk.Utils]::CompressFile($b);$f="$($rows.Count).bin";[IO.File]::WriteAllBytes("$out\$f",$c);$rows.Add([ordered]@{name=$name;file=$f;size=$b.Length;new=$new;sha1=([BitConverter]::ToString($sha.ComputeHash($c)) -replace '-','').ToLower()});$z}
function U($v){$x=[int64]"$v";if($x -lt 0){$x+=4294967296};$x}
function One($a,$t){$q=@($a.Objects|?{$_.GetType().Name -eq $t});if($q.Count -ne 1){throw "$($a.RootObject.Name): $t x$($q.Count)"};$q[0]}
function ExtRef($f,$c){$i=[FrostySdk.IO.EbxImportReference]::new();$i.FileGuid=$f;$i.ClassGuid=$c;[FrostySdk.Ebx.PointerRef]::new($i)}
$maps=@()
function Clone($a,$to){$f0=$a.FileGuid;$m=@{};$r0="$($a.RootInstanceGuid)";$a.SetFileGuid([guid]::NewGuid())
 foreach($o in $a.Objects){$g=$o.GetInstanceGuid();if(!$g.IsExported -or [object]::ReferenceEquals($o,$a.RootObject)){continue};$n=[guid]::NewGuid();$m["$($g.ExportedGuid)"]=$n;$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($n,$g.InternalId))}
 $a.RootObject.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),0));$a.RootObject.Name=$to;$a.Update();$m[$r0]=[guid]$a.RootInstanceGuid
 $script:maps+=,@("$f0",$a.FileGuid,$m,$to);$a}
function Caps($a,$n){$k=0;foreach($f in (One $a 'InterfaceDescriptorData').Fields){if("$($f.Name)" -in 'TotalCountSimultaneouslyOfTypeTeam1','TotalCountSimultaneouslyOfTypeTeam2','0x2f6cbdb5','0x2f6cbdb6'){$f.Value=[FrostySdk.Ebx.CString]::new("Int32 $n");$k++}};if($k -ne 2){throw "caps $k"}}
$T='Gameplay/VehicleSpawnerPrefabs/Tarnopol/'
# ---- planes: per side a copy of base + flying start; the stock two-seater row goes, only the side's own two planes stay of ours
$ours='planetest','stukad5','il2m','il2n';$pil=@{}
foreach($s in @(@('GER',@('planetest','stukad5')),@('SOV',@('il2m','il2n')))){
 $b=Clone (Mod-Ebx ($SP+'spawnerprefab_pilot_base')) "${T}SpawnerPrefab_Pilot_Base_$($s[0])";$g=(One $b 'SelectionMappingEntityData').SelectionItemGroups
 for($i=$g.Count-1;$i -ge 0;$i--){$n="$($g[$i].GroupName)";if($n -eq '2seater' -or ($n -in $ours -and $n -notin $s[1])){$g.RemoveAt($i)}}
 $got=(@($g|%{"$($_.GroupName)"}) -join ',');if($got -ne "bomber,scoutplane,heavybomber,$($s[1] -join ',')"){throw "plane rows $got"}
 $null=Put $b.RootObject.Name.ToString() $b $true
 $y=Clone (Stock ($SP+'spawnerprefab_pilot_flyingstart')) "${T}SpawnerPrefab_Pilot_FlyingStart_$($s[0])";$bg=$am.GetEbxEntry($SP+'spawnerprefab_pilot_base').Guid;$in=One $y 'SpatialPrefabReferenceObjectData';if($in.Blueprint.External.FileGuid -ne $bg){throw 'pilot inner'};$in.Blueprint=New-Ref $b
 $null=Put $y.RootObject.Name.ToString() $y $true;$pil[$s[0]]=$y;"planes $($s[0]): $got"}
# ---- AA: copy of our medium tank point, own vehicle type 103, one alive per side, listed in the slot below the HQ (SpawnType Boat)
$tk=Mod-Ebx ($SP+'spawnerprefab_tanker');$rowsT=@{};foreach($q in (One $tk 'SelectionMappingEntityData').SelectionItemGroups){$rowsT["$($q.GroupName)"]=$q}
$tc=(Mod-Ebx 'gameplay/blueprintbundles/vehicles_tank_class').RootObject.Bundles
$mm=Mod-Ebx ($SP+'tarnopol/spawnerprefab_multi_medium');$mmG=$mm.FileGuid;$mi=Clone $mm "${T}SpawnerPrefab_Multi_AA";$v=One $mi 'VehicleSpawnReferenceObjectData';if([int]$v.VehicleType -ne 101){throw 'medium type'}
$v.VehicleType=103;$v.TotalCountSimultaneouslyOfTypeTeam1=1;$v.TotalCountSimultaneouslyOfTypeTeam2=1;$v.MaxCountSimultaneously=1;Caps $mi 1;$null=Put $mi.RootObject.Name.ToString() $mi $true
$aa=@{}
foreach($s in @(@('GER','kugel','Vehicle_Custom_Kugel'),@('SOV','zsu37','Vehicle_Custom_ZSU37'))){
 $row=$rowsT[$s[1]];if(!$row -or $row.Variations.Count -ne 1){throw "row $($s[1])"};$bn="$($tc[[int]$row.Variations[0].MappedIndex].Name)";if($bn -notlike "*/$($s[2])"){throw "$($s[1]) -> $bn"}
 $x=Clone (Mod-Ebx ($SP+'tarnopol/spawnerprefab_tanker_ger_medium')) "${T}SpawnerPrefab_AA_$($s[0])"
 $q=One $x 'SelectionMappingEntityData';$q.SelectionItemGroups.Clear();$q.SelectionItemGroups.Add($row);$q.TotalCountSimultaneouslyOfSpawnTypeTeam1=1;$q.TotalCountSimultaneouslyOfSpawnTypeTeam2=1
 $p=$q.GetType().GetProperty('SpawnType');$p.SetValue($q,[Enum]::Parse($p.PropertyType,'SelectionMappingSpawnType_Boat'))
 $w=One $x 'BlueprintBundleEntityData';$z=$w.Bundle;$z.Name=$bn;$w.Bundle=$z;$in=One $x 'SpatialPrefabReferenceObjectData';if($in.Blueprint.External.FileGuid -ne $mmG){throw 'AA inner'};$in.Blueprint=New-Ref $mi;Caps $x 1
 $back=Put $x.RootObject.Name.ToString() $x $true;$bq=One $back 'SelectionMappingEntityData';"AA $($s[0]): $($bq.SpawnType) $($bq.SelectionItemGroups[0].GroupName)@$($bq.SelectionItemGroups[0].Variations[0].MappedIndex) $bn, cap $($bq.TotalCountSimultaneouslyOfSpawnTypeTeam1)/$($bq.TotalCountSimultaneouslyOfSpawnTypeTeam2)"
 "   parts: "+((@($back.Objects)|%{$_.GetType().Name -replace 'EntityData|ObjectData',''}|group|%{"$($_.Name)x$($_.Count)"}) -join ' ');$aa[$s[0]]=$x}
# ---- the points
$sw=Mod-Ebx $BK;$swr=$sw.RootObject;$ifv=@{};foreach($f in (One $sw 'InterfaceDescriptorData').Fields){$ifv["$($f.Name)".ToLower()]=$f}
$cap=$ifv['0xe9b9be4d'];if("$($cap.Value)" -ne 'Int32 2'){throw "plane cap $($cap.Value)"};$cu=@($swr.PropertyConnections|?{(U $_.SourceFieldId) -eq 0xe9b9be4dL});"plane cap feeds $($cu.Count) wires";foreach($c in $cu){$e=if("$($c.Target.Type)" -eq 'External'){$am.GetEbxEntry($c.Target.External.FileGuid).Name.Split('/')[-1]+' '+"$($c.Target.External.ClassGuid)".Substring(0,8)}else{'own '+$c.Target.Internal.GetType().Name};"   -> $e {0:x8}" -f (U $c.TargetFieldId)}
$cap.Value=[FrostySdk.Ebx.CString]::new('Int32 3')
function P-Of($fg,$cg){@($swr.PropertyConnections|?{"$($_.Target.Type)" -eq 'External' -and $_.Target.External.FileGuid -eq $fg -and "$($_.Target.External.ClassGuid)" -eq $cg})}
function Team-Of($fg,$cg){$c=@(P-Of $fg $cg|?{(U $_.TargetFieldId) -eq 0x7c885558L});if(!$c.Count){return 1};$q="$($ifv[('0x{0:x8}' -f (U $c[0].SourceFieldId))].Value)";if($q -match 'Team2'){2}elseif($q -match 'Team1'){1}else{throw "team $q"}}
function DupObj($o){$n=[Activator]::CreateInstance($o.GetType());foreach($p in $o.GetType().GetProperties()){if($p.CanWrite){$p.SetValue($n,$p.GetValue($o))}};$n}
$skip=0x6d6b3ac6L,0x2f6cbdb5L,0x2f6cbdb6L;$reg=@();$log=@()
function Add-Point($lay,$donor,$bp,$pos,$dropCaps){
 $mx=0;foreach($o in $lay.Objects){$g=$o.GetInstanceGuid();if($g.InternalId -gt $mx){$mx=$g.InternalId}}
 $dg="$($donor.GetInstanceGuid().ExportedGuid)";$n=DupObj $donor;$ng=[guid]::NewGuid();$n.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($ng,$mx+1));$n.Flags=[uint32](($donor.Flags -band 0xfe000000L) -bor ([BitConverter]::ToUInt32($ng.ToByteArray(),0) -band 0x01ffffff));$n.Blueprint=New-Ref $bp
 $bt=$donor.BlueprintTransform;$nt=[Activator]::CreateInstance($bt.GetType());foreach($a in 'right','up','forward','trans'){$nt.$a=$bt.$a};if($pos){$w=$nt.trans;$w.x=[single]$pos[0];$w.y=[single]$pos[1];$w.z=[single]$pos[2];$nt.trans=$w};$n.BlueprintTransform=$nt
 $lay.AddObject($n);$lay.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($n));$r=ExtRef $lay.FileGuid $ng;$f=@()
 foreach($c in (P-Of $lay.FileGuid $dg)){if($dropCaps -and (U $c.TargetFieldId) -in $skip){continue};$d=DupObj $c;$d.Target=$r;$swr.PropertyConnections.Add($d);$f+=('{0:x8}' -f (U $c.TargetFieldId))}
 $k=0;foreach($c in @($swr.LinkConnections|?{"$($_.Target.Type)" -eq 'External' -and $_.Target.External.FileGuid -eq $lay.FileGuid -and "$($_.Target.External.ClassGuid)" -eq $dg})){$d=DupObj $c;$d.Target=$r;$swr.LinkConnections.Add($d);$k++}
 $script:reg+=,@($lay.FileGuid,$dg,$ng);"    at ($([math]::Round($nt.trans.x)),$([math]::Round($nt.trans.y)),$([math]::Round($nt.trans.z))) wires $($f -join ' ') links $k"}
$gm=(Mod-Ebx ($SP+'tarnopol/spawnerprefab_tanker_ger_medium')).FileGuid;$sm=(Mod-Ebx ($SP+'tarnopol/spawnerprefab_tanker_sov_medium')).FileGuid;$fsG=$am.GetEbxEntry($SP+'spawnerprefab_pilot_flyingstart').Guid;$cnt=@{}
$p0=$swr.PropertyConnections.Count;$l0=$swr.LinkConnections.Count
foreach($ln in 'layer1_breakthrough0_attackerhq','layer3_breakthrough0_sector1','layer4_breakthrough0_sector2','layer5_breakthrough0_sector3','layer6_breakthrough0_sector4'){
 $l=Mod-Ebx "$BK/$ln";$pts=@($l.Objects|?{$_.GetType().Name -eq 'SpatialPrefabReferenceObjectData' -and "$($_.Blueprint.Type)" -eq 'External'})
 foreach($s in @(@('GER',$gm,1),@('SOV',$sm,2))){$d=@($pts|?{$_.Blueprint.External.FileGuid -eq $s[1]});if(!$d.Count){continue};$d=$d[0];if((Team-Of $l.FileGuid "$($d.GetInstanceGuid().ExportedGuid)") -ne $s[2]){throw "$ln side $($s[0])"};"$ln AA $($s[0])";Add-Point $l $d $aa[$s[0]] $null $true;$cnt["AA$($s[0])"]++}
 $pp=@($pts|?{$_.Blueprint.External.FileGuid -eq $fsG});if($pp.Count){if($pp.Count -ne 4){throw "pilots $($pp.Count)"};$by=@{1=@();2=@()};foreach($o in $pp){$k=Team-Of $l.FileGuid "$($o.GetInstanceGuid().ExportedGuid)";$by[$k]+=$o}
  if($by[1].Count -ne 2 -or $by[2].Count -ne 2){throw 'pilot sides'};$one=@($by[1]|?{$_.BlueprintTransform.trans.z -gt -100})[0];$two=@($by[2]|?{$_.BlueprintTransform.trans.x -gt -600})[0]
  foreach($o in $by[1]){$o.Blueprint=New-Ref $pil.GER};foreach($o in $by[2]){$o.Blueprint=New-Ref $pil.SOV}
  $planeLay=$l.FileGuid;$planePts=@{};foreach($k in 1,2){foreach($o in $by[$k]){$planePts["$($o.GetInstanceGuid().ExportedGuid)"]=$k}}
  "$ln third plane point GER";Add-Point $l $one $pil.GER @(330,100,-335) $false;$planePts["$($reg[-1][2])"]=1;"$ln third plane point SOV";Add-Point $l $two $pil.SOV @(-600,100,20) $false;$planePts["$($reg[-1][2])"]=2;$cnt.plane+=2}
 $null=Put "$BK/$ln" $l $false}
# every plane point of a side belongs to that side's HQ in all four stages (stock: one point in the first and last stage, two in between)
$pf=@{1=@{};2=@{}};foreach($c in $swr.LinkConnections){if("$($c.Target.Type)" -eq 'External' -and "$($c.Source.Type)" -eq 'External'){$src='{0:x8}' -f (U $c.SourceFieldId);$sd=@{'76266c79'=1;'1a50f379'=2}[$src];$tg="$($c.Target.External.ClassGuid)";if($sd -and ('{0:x8}' -f (U $c.TargetFieldId)) -eq '2e0c36fd' -and $planePts[$tg] -eq $sd){$pf[$sd]["$($c.Source.External.ClassGuid)/$tg"]=$c}}}
$chn=@($pf[1].Keys|%{$_.Split('/')[0]}|sort -Unique);if($chn.Count -ne 4 -or (@($pf[2].Keys|%{$_.Split('/')[0]}|sort -Unique) -join ',') -ne ($chn -join ',')){throw "stages $($chn.Count)"}
$nl=0;foreach($sd in 1,2){$pt=@($planePts.Keys|?{$planePts[$_] -eq $sd});if($pt.Count -ne 3){throw "plane points $($pt.Count)"};foreach($h in $chn){$any=@($pf[$sd].Keys|?{$_ -like "$h/*"})[0];foreach($t in $pt){if(!$pf[$sd].ContainsKey("$h/$t")){$d=DupObj $pf[$sd][$any];$d.Target=ExtRef $planeLay ([guid]$t);$swr.LinkConnections.Add($d);$pf[$sd]["$h/$t"]=$d;$nl++}}}
 "side $sd plane points per stage: "+(($chn|%{$h=$_;@($pf[$sd].Keys|?{$_ -like "$h/*"}).Count}) -join ' ')}
"plane stage links +$nl"
"points: "+(($cnt.GetEnumerator()|sort Name|%{"$($_.Name)=$($_.Value)"}) -join ' ')+", wires P+$($swr.PropertyConnections.Count-$p0) L+$($swr.LinkConnections.Count-$l0)"
$null=Put $BK $sw $false
# ---- network registry: the copies get the entries of their originals, the new points the entry of their donor
$rn="${BK}_networkregistry_win32";$rg=Mod-Ebx $rn;$ro=$rg.RootObject.Objects;$r0=$ro.Count;$add=@();$per=@{}
foreach($r in @($ro)){foreach($m in $maps){if("$($r.External.FileGuid)" -ne $m[0]){continue};$cg="$($r.External.ClassGuid)";if(!$m[2].ContainsKey($cg)){throw "registry class $cg of $($m[3])"};$add+=ExtRef $m[1] $m[2][$cg];$per[$m[3].Split('/')[-1]]++}}
foreach($q in $reg){if(!@($ro|?{$_.External.FileGuid -eq $q[0] -and "$($_.External.ClassGuid)" -eq $q[1]}).Count){throw "donor $($q[1]) is not registered"};$add+=ExtRef $q[0] $q[2]}
foreach($m in $maps){if(!$per[$m[3].Split('/')[-1]]){throw "no registry entry for $($m[3])"}}
foreach($a in $add){$ro.Add($a)};$null=Put $rn $rg $false;"registry $r0 +$($add.Count): "+(($per.GetEnumerator()|sort Name|%{"$($_.Name)=$($_.Value)"}) -join ' ')
# ---- both sides' vehicle lists: same six entries and order as the other nations
$ref=(Mod-Ebx 'gameplay/teams/bfteamdata_ukg').RootObject.VehicleCustomization
foreach($t in 'ger','sov'){$n="gameplay/teams/bfteamdata_tarnopol_$t";$a=Mod-Ebx $n;$vl=$a.RootObject.VehicleCustomization;if($vl.Count -ne 20 -or $ref.Count -ne 26){throw 'vehicle lists'}
 for($i=14;$i -lt 20;$i++){if($vl[$i].External.FileGuid -ne $ref[$i].External.FileGuid){throw "$t row $i"}};for($i=20;$i -lt 26;$i++){$vl.Add($ref[$i])};$null=Put $n $a $false;"$n list $($vl.Count)"}
$PM.St.Close();,$rows.ToArray()|ConvertTo-Json -Depth 4|Set-Content "$out\changes.json" -Encoding UTF8;"READY $($rows.Count)"
