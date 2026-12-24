# (0.8060) Galicia operation: extra FK96 field guns on the Soviet side (always there, anyone can use, like the stock MGs/AA in layer0)
# Galicia Conquest already uses SpawnerPrefab_Stationary_FieldGun; the operation only lacks it in its bundle + registry
# (0.8061) an object's Flags low 24 bits must equal the low 24 bits of its instance guid (136/136 stock objects); 0.8060 copied the template's flags -> guns never appeared
# each gun stands 4 m beside a Soviet (Team2) soldier spawn point of that sector (ground height known), muzzle east (toward the German push)
$fgN='Gameplay/VehicleSpawnerPrefabs/SpawnerPrefab_Stationary_FieldGun';$fgE=$am.GetEbxEntry($fgN)
$btB=$am.GetBundleId('win32/xpack2/levels/mp/mp_valley/breakthrough0');if($btB -lt 0){throw 'fieldguns: bundle'}
$ld=[Collections.Generic.HashSet[int]]::new();foreach($b in $am.EnumerateBundles()){if($b.Name -match '^win32/xpack2/levels/mp/mp_valley/(mp_valley|breakthrough0)' -or "$($b.Type)" -eq 'SharedBundle'){$null=$ld.Add($am.GetBundleId($b.Name))}}
function FgLoaded($e){foreach($b in $e.Bundles){if($ld.Contains($b)){return $true}};foreach($b in $e.AddedBundles){if($ld.Contains($b)){return $true}};$false}
# (0.8065) adding the stock prefab to the operation bundles did nothing (0.8060-0.8064, even a swapped stock AA vanished);
# use our own copy as a new asset, exactly like the Renault spawner copy that works
$fgRoot0=[string]$am.GetEbx($fgN).RootInstanceGuid
$fgc=Copy-Ebx $fgN 'Gameplay/VehicleSpawnerPrefabs/Tarnopol/SpawnerPrefab_Stationary_FieldGun';$fgMap=@{}
foreach($o in $fgc.Objects){$g=$o.GetInstanceGuid();if(-not $g.IsExported){continue};if([object]::ReferenceEquals($o,$fgc.RootObject)){continue};$nn=[guid]::NewGuid();$fgMap[[string]$g.ExportedGuid]=$nn;$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($nn,$g.InternalId))}
$fgMap[$fgRoot0]=[guid]$fgc.RootInstanceGuid
Add-NewAsset $fgc @($btB);"fieldguns: own prefab copy $($fgc.RootObject.Name)  guids $($fgMap.Count)"
# registry: the prefab's own entries, taken from Galicia Conquest's registry
$rgB='xpack2/levels/mp/mp_valley/breakthrough0_networkregistry_Win32';$rgC='xpack2/levels/mp/mp_valley/conquest0_networkregistry_Win32'
$rb=$am.GetEbx($rgB);$have=@{};foreach($r in $rb.RootObject.Objects){$have["$($r.External.FileGuid)/$($r.External.ClassGuid)"]=1}
$nr=0;foreach($r in $am.GetEbx($rgC).RootObject.Objects){if($r.External.FileGuid -ne $fgE.Guid){continue};$cg=[string]$r.External.ClassGuid;if(-not $fgMap.ContainsKey($cg)){throw "fieldguns: registry class $cg not in copy"}
 $i=[FrostySdk.IO.EbxImportReference]::new();$i.FileGuid=$fgc.FileGuid;$i.ClassGuid=$fgMap[$cg];$rb.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($i));$nr++}
if($nr -ne 4){throw "fieldguns: prefab registry entries $nr (expected 4)"}
# template instance: a Conquest field gun
$tplL=$am.GetEbx('xpack2/levels/mp/mp_valley/conquest0/layer0_conquest0_layer');$tpl=$null;foreach($o in $tplL.Objects){if("$($o.GetInstanceGuid().ExportedGuid)" -eq 'cfc0fa51-01f5-4ee3-b463-35eea00a59c0'){$tpl=$o}}
if(!$tpl -or $tpl.Blueprint.External.FileGuid -ne $fgE.Guid){throw 'fieldguns: template'}

$guns=@()
$l0N='xpack2/levels/mp/mp_valley/breakthrough0/layer0_breakthrough0_layer';$l0E=$am.GetEbxEntry($l0N);$l0=$am.GetEbx($l0N);$n0=@($l0.Objects).Count
$maxId=0;foreach($o in $l0.Objects){$g=$o.GetInstanceGuid();if($g.InternalId -gt $maxId){$maxId=$g.InternalId}}
$yaw=[math]::PI/2   # muzzle toward +x (east)
$gunIds=New-Object Collections.ArrayList
foreach($gp in $guns){$n=[Activator]::CreateInstance($tpl.GetType());foreach($p in $tpl.GetType().GetProperties()){if($p.CanWrite -and $p.Name -ne 'BlueprintTransform'){$p.SetValue($n,$p.GetValue($tpl))}}
 $bt=$tpl.BlueprintTransform;$nt=[Activator]::CreateInstance($bt.GetType())
 $r=$bt.right;$r.x=[single][math]::Cos($yaw);$r.y=0;$r.z=[single](-[math]::Sin($yaw));$nt.right=$r
 $u=$bt.up;$u.x=0;$u.y=1;$u.z=0;$nt.up=$u
 $f=$bt.forward;$f.x=[single][math]::Sin($yaw);$f.y=0;$f.z=[single][math]::Cos($yaw);$nt.forward=$f
 $v=$bt.trans;$v.x=[single]$gp[0];$v.y=[single]($gp[1]+1.5);$v.z=[single]($gp[2]+2);$nt.trans=$v;$n.BlueprintTransform=$nt;$n.Blueprint=New-Ref $fgc
 $maxId++;$ng=[guid]::NewGuid();$n.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($ng,$maxId));$g0=[BitConverter]::ToUInt32($ng.ToByteArray(),0);$n.Flags=[uint32](([uint32]$tpl.Flags -band 0xff000000) -bor ($g0 -band 0x00ffffff));$l0.AddObject($n);$l0.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($n));$null=$gunIds.Add(@($ng,$gp[3]))
 $i=[FrostySdk.IO.EbxImportReference]::new();$i.FileGuid=$l0E.Guid;$i.ClassGuid=$ng;$rb.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($i))
 "fieldguns: flags 0x{0:x8} guid0 0x{1:x8}  " -f [uint32]$n.Flags,$g0
 "fieldguns: $($gp[3]) gun at ($($gp[0]),$($gp[1]+1.5),$($gp[2]+2)) facing east"}
$exp=@($l0.Objects).Count;$l0.Update();$am.ModifyEbx($l0N,$l0);$got=@($am.GetEbx($l0N).Objects|?{$_.GetType().Name -eq 'SpatialPrefabReferenceObjectData' -and "$($_.Blueprint.Type)" -eq 'External' -and $_.Blueprint.External.FileGuid -eq $fgc.FileGuid}).Count
if($got -ne $guns.Count){throw "fieldguns: layer0 re-read $got guns"};"fieldguns: layer0 objects $n0 -> $exp, field guns $got"
$rb.Update();$am.ModifyEbx($rgB,$rb);$rc=@($am.GetEbx($rgB).RootObject.Objects|?{$_.External.FileGuid -eq $fgc.FileGuid -or $_.External.FileGuid -eq $l0E.Guid}).Count;"fieldguns: registry +$($nr+$guns.Count) (re-read prefab+layer0 refs $rc)"

# (0.8067) no BREAKTHROUGH0 Enabled/Team wiring: with it (0.8063-0.8066) the new guns never showed; stock MGs/AA in layer0 have none and are always there

# keep each MG's position, turn the gun to face east (+x, where the Germans come from), same axes as the new guns
$mgIds='08d55920-026b-4559-8906-76f8e9b7d4f0','821bb828-cb51-4ba9-9fc5-57ddc2bddbea','50a7ab35-b34f-4f62-a197-1ed632bc1bb5','03bf848a-41d9-4e34-bd11-99aa1724bbaf'
$swL=$am.GetEbx($l0N);$sw=0
foreach($o in $swL.Objects){if([string]$o.GetInstanceGuid().ExportedGuid -notin $mgIds){continue}
 $o.Blueprint=New-Ref $fgc;$t=$o.BlueprintTransform
 $r=$t.right;$r.x=[single]0;$r.y=[single]0;$r.z=[single]-1;$t.right=$r;$u=$t.up;$u.x=[single]0;$u.y=[single]1;$u.z=[single]0;$t.up=$u;$f=$t.forward;$f.x=[single]1;$f.y=[single]0;$f.z=[single]0;$t.forward=$f
 $o.BlueprintTransform=$t;$sw++;"fieldguns: MG -> field gun at ($($t.trans.x),$($t.trans.y),$($t.trans.z)) facing east"}
if($sw -ne 4){throw "fieldguns: MG swap $sw/4"}
$swL.Update();$am.ModifyEbx($l0N,$swL)
$chk=@($am.GetEbx($l0N).Objects|?{$_.GetType().Name -eq 'SpatialPrefabReferenceObjectData' -and $_.Blueprint.External.FileGuid -eq $fgc.FileGuid}).Count
if($chk -ne 4){throw "fieldguns: field guns in layer0 $chk (expected 4)"};"fieldguns: layer0 field guns 4 (hill MGs), no added guns, west trench MG pair and AA untouched"
