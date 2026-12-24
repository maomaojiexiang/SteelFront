# faction swap experiments (v0.8002-0.8011, all crashed on Galicia; kept for later). Dot-sourced by Build.ps1 when -Teams is not None.
# in-game teams: the level loads Teams_RUSvsAUH (only MP_Valley and MP_Bridge use it) -> German Empire vs Red Army
# own German team data for Galicia: stock German soldiers, but the vehicle packages of the Russian team (Galicia only carries those
#   vehicles; the stock German list asks for German aircraft that are not in the level -> server crash on spawn)
$gtN='Gameplay/Teams/BFTeamData_GER_Tarnopol';$vbId=$am.GetBundleId('win32/xpack2/levels/mp/mp_valley/mp_valley')
$gt=Copy-Ebx 'Gameplay/Teams/BFTeamData_GER' $gtN
$gv=$gt.RootObject.GetType().GetProperty('VehicleCustomization').GetValue($gt.RootObject);$gv.Clear()
$rusT=$am.GetEbx('Gameplay/Teams/BFTeamData_RUS').RootObject;foreach($x in $rusT.GetType().GetProperty('VehicleCustomization').GetValue($rusT)){$im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$x.External.FileGuid;$im.ClassGuid=$x.External.ClassGuid;$gv.Add([FrostySdk.Ebx.PointerRef]::new($im))}
Add-NewAsset $gt @($vbId)
"german team data: $gtN, vehicle packages $($gv.Count) (from the Russian team)"
$tmName='Gameplay/GameModes/Teams/Teams_RUSvsAUH'

$tm=$am.GetEbx($tmName);$swap=@{};if($Teams -like 'GER-*'){$swap['Gameplay/Teams/BFTeamData_RUS']=$gtN};if($Teams -like '*-BOL'){$swap['Gameplay/Teams/BFTeamData_AHU']='Gameplay/Teams/BFTeamData_BOL'}
# AHU-RUS: only the two stock Galicia teams change places (attackers Austro-Hungarian = German speaking, shown as German; defenders Russian, shown as Red Army)
if($Teams -eq 'AHU-RUS'){$swap['Gameplay/Teams/BFTeamData_RUS']='Gameplay/Teams/BFTeamData_AHU';$swap['Gameplay/Teams/BFTeamData_AHU']='Gameplay/Teams/BFTeamData_RUS'};$done=0;"teams variant $Teams"
foreach($o in $tm.Objects){if($o.GetType().Name -ne 'BFTeamEntityData'){continue}
 $lst=$o.GetType().GetProperty('AvailableTeams').GetValue($o);$it=$lst.GetType().GetMethod('get_Item');$st=$lst.GetType().GetMethod('set_Item')
 for($i=0;$i -lt $lst.Count;$i++){$pr=$it.Invoke($lst,@($i));$cur=$am.GetEbxEntry($pr.External.FileGuid).Name
  if($swap.ContainsKey($cur)){$st.Invoke($lst,@($i,(New-Ref $am.GetEbx($swap[$cur]))));"team: $cur -> $($swap[$cur])";$done++}}}
if($done -ne $swap.Count){throw "teams swapped $done"}
$am.ModifyEbx($tmName,$tm)
# the German and Red Army soldiers are not in Galicia's bundles: add what the two team data assets need and Galicia lacks
#   (ebx closure minus everything already in a Galicia sublevel bundle or a shared bundle), with their res and chunks, to the main level bundle
$vb=$am.GetBundleId('win32/xpack2/levels/mp/mp_valley/mp_valley');if($vb -lt 0){throw 'valley bundle'}
$have=[Collections.Generic.HashSet[int]]::new();foreach($b in $am.EnumerateBundles()){if($b.Name -match '^win32/xpack2/levels/mp/mp_valley/' -or "$($b.Type)" -eq 'SharedBundle'){$null=$have.Add($am.GetBundleId($b.Name))}}
function Avail($e){foreach($b in $e.Bundles){if($have.Contains($b)){return $true}};foreach($b in $e.AddedBundles){if($have.Contains($b)){return $true}};return $false}
function Closure($roots){$seen=@{};$q=[Collections.Generic.Queue[object]]::new();foreach($r in $roots){$q.Enqueue($am.GetEbxEntry($r))}
 while($q.Count){$e=$q.Dequeue();if(!$e -or $seen.ContainsKey($e.Guid)){continue};$seen[$e.Guid]=$e;foreach($g in $e.EnumerateDependencies()){if(!$seen.ContainsKey($g)){$q.Enqueue($am.GetEbxEntry($g))}}};return $seen.Values}
$gRes=([FrostySdk.Managers.AssetManager].GetMethods()|?{$_.Name -eq 'GetResAs'})[0]
function ResAs($r,$t){$m=$gRes.MakeGenericMethod($t);$a=[object[]]::new($m.GetParameters().Count);$a[0]=$r;return $m.Invoke($am,$a)}
function ResRefs($o,$acc,$seen,$d){if($null -eq $o -or $d -gt 20){return};$k=[Runtime.CompilerServices.RuntimeHelpers]::GetHashCode($o);if($seen.ContainsKey($k)){return};$seen[$k]=1
 foreach($pp in $o.GetType().GetProperties()){if($pp.GetIndexParameters().Count){continue};try{$v=$pp.GetValue($o)}catch{continue};if($null -eq $v){continue};$t=$v.GetType()
  if($t.Name -eq 'ResourceRef'){$id=[uint64]$v;if($id){$null=$acc.Add($id)};continue}
  if($t.Name -eq 'PointerRef'){if("$($v.Type)" -eq 'Internal'){ResRefs $v.Internal $acc $seen ($d+1)};continue}
  if($v -is [Collections.IList] -and $v -isnot [string]){foreach($x in $v){if($null -eq $x){continue};$xt=$x.GetType();if($xt.Name -eq 'ResourceRef'){$id=[uint64]$x;if($id){$null=$acc.Add($id)}}elseif($xt.Name -eq 'PointerRef'){if("$($x.Type)" -eq 'Internal'){ResRefs $x.Internal $acc $seen ($d+1)}}elseif($xt.Namespace -like 'FrostySdk.Ebx*' -and -not $xt.IsEnum){ResRefs $x $acc $seen ($d+1)}};continue}
  if($t.Namespace -like 'FrostySdk.Ebx*' -and -not $t.IsEnum -and -not $t.IsPrimitive){ResRefs $v $acc $seen ($d+1)}}}
# the packer cannot read some original ebx (patched xpack2 files): carry their original bytes in the mod, untouched
#   (v0.8003-0.8007 re-wrote them with Frosty's writer -> the Red Army kits broke the loadout)
function Embed-Raw($e){$d=$rm.GetResourceData($e.Sha1);if($d -is [IO.Stream]){$ms=[IO.MemoryStream]::new();$d.CopyTo($ms);$b=$ms.ToArray()}else{$b=[byte[]]$d};if(!$b -or $b.Length -ne $e.OriginalSize){throw "raw $($e.Name)"}
 $c=[FrostySdk.Utils]::CompressFile($b,$null,[FrostySdk.Managers.ResourceType]::Invalid,[FrostySdk.CompressionType]::Default,0)
 $deps=[Collections.Generic.List[guid]]::new();foreach($g in $e.EnumerateDependencies()){$deps.Add($g)};$me=[FrostySdk.Managers.ModifiedAssetEntry]::new();$me.DependentAssets=$deps;$me.Data=$c;$me.Sha1=[FrostySdk.Utils]::GenerateSha1($c);$me.OriginalSize=$b.Length;$e.ModifiedEntry=$me;$e.IsDirty=$true}
$nE=0;$nR=0;$nC=0;$nEmb=0;$resTypes=@{}
$roots=@();if($Teams -like 'GER-*'){$roots+='Gameplay/Teams/BFTeamData_GER'};if($Teams -like '*-BOL'){$roots+='Gameplay/Teams/BFTeamData_BOL'}
function AddV($e){if(!$e -or (Avail $e)){return};$null=$e.AddToBundle($vb);$script:nE++
  if($null -eq $am.GetRawStream($e)){$script:nEmb++}  # left to the Tarnopol packer (packer\Offline.cs), which re-reads the original bytes
  $ids=[Collections.Generic.HashSet[uint64]]::new();$sn=@{};foreach($o in $am.GetEbx($e.Name).Objects){ResRefs $o $ids $sn 0}
  foreach($id in $ids){$r=$am.GetResEntry($id);if(!$r -or (Avail $r)){continue};$null=$r.AddToBundle($vb);$script:nR++;$rt="$([FrostySdk.Managers.ResourceType]$r.ResType)";$resTypes[$rt]=1+[int]$resTypes[$rt]
   $cids=@()
   if($rt -eq 'Texture'){$tx=ResAs $r ([FrostySdk.Resources.Texture]);$cids+=,@($tx.ChunkId,$tx.FirstMip,$r.Name)}
   elseif($rt -eq 'MeshSet'){$ms=ResAs $r $mt;foreach($l in $ms.Lods){if($l.ChunkId -ne [guid]::Empty){$cids+=,@($l.ChunkId,-1,$null)}}}
   foreach($c in $cids){$ce=$am.GetChunkEntry($c[0]);if(!$ce -or (Avail $ce)){continue};$null=$ce.AddToBundle($vb)
    if($c[2]){$ce.FirstMip=$c[1];$ce.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32](Get-Hash32 $c[2])),0)};$script:nC++}}}
foreach($root in $roots){$miss=@(Closure @($root)|?{-not (Avail $_)});foreach($e in $miss){AddV $e};"teams bundle: $root -> $($miss.Count) ebx"}
# mesh variation database: soldier outfits are looked up there at runtime (rows of the German / Red Army meshes come from
#   levels that have those soldiers); the object variations named by the rows are not ebx dependencies, they are added too
$cl=@{};foreach($root in $roots){foreach($e in (Closure @($root))){$cl[$e.Guid]=$e}}
$mvAll=@{};foreach($e in $am.EnumerateEbx()){if($e.Type -eq 'MeshVariationDatabase'){$mvAll[$e.Name.ToLower()]=$e}}
function LevelMvdb($lv){$id=$am.GetBundleId($lv);$hit=@($mvAll.Values|?{$_.Bundles.Contains($id) -and $_.Name -match '(?i)^.*levels/'});if($hit.Count -ne 1){throw "mvdb of $lv : $($hit.Count) ($(@($hit|%{$_.Name}) -join ', '))"};$hit[0].Name}
$vmN=LevelMvdb 'win32/xpack2/levels/mp/mp_valley/mp_valley';$vm=$am.GetEbx($vmN);$vEnt=$vm.RootObject.Entries
$key=[Collections.Generic.HashSet[string]]::new();foreach($row in $vEnt){$null=$key.Add("$($row.Mesh.External.FileGuid)/$($row.VariationAssetNameHash)")}
$srcLv=@();if($Teams -like '*-BOL'){$srcLv+='win32/xpack2/levels/mp/mp_tsaritsyn/mp_tsaritsyn'};if($Teams -like 'GER-*'){$srcLv+='win32/levels/mp/mp_amiens/mp_amiens','win32/xpack2/levels/mp/mp_islands/mp_islands'}
$nRow=0;$varG=[Collections.Generic.HashSet[guid]]::new()
foreach($lv in $srcLv){$sm=$am.GetEbx((LevelMvdb $lv))
 foreach($row in $sm.RootObject.Entries){$mg=$row.Mesh.External.FileGuid;if(!$cl.ContainsKey($mg)){continue};$k="$mg/$($row.VariationAssetNameHash)";if($key.Contains($k)){continue}
  $vEnt.Add($row);$null=$key.Add($k);$nRow++
  foreach($mat in $row.Materials){foreach($pn in 'MaterialVariation','Material'){$pr=$mat.$pn;if($pr -and "$($pr.Type)" -eq 'External'){$null=$varG.Add($pr.External.FileGuid)}}}}}
$am.ModifyEbx($vmN,$vm)
$nVar0=$script:nE;foreach($g in $varG){foreach($e in (Closure @($am.GetEbxEntry($g).Name))){AddV $e}}
"mesh variations: $vmN +$nRow rows from $($srcLv -join ', '); referenced variation ebx added $($script:nE-$nVar0)"
"teams bundle: added to galicia $nE ebx ($nEmb via packer fallback), $nR res ($(($resTypes.Keys|%{"$_ $($resTypes[$_])"}) -join ', ')), $nC chunks"
# network registry + unlock id table of Galicia: everything of the German / Red Army closure that Albion (GER) and Tsaritsyn (BOL)
#   register but Galicia does not (otherwise the server crashes choosing the loadout: SelectedLoadoutIndex)
$vrN='xpack2/levels/mp/mp_valley/mp_valley_networkregistry_Win32';$vr=$am.GetEbx($vrN);if(!$vr){throw 'valley registry'}
$vrl=$vr.RootObject.GetType().GetProperty('Objects').GetValue($vr.RootObject)
$haveRef=[Collections.Generic.HashSet[string]]::new();foreach($x in $vrl){$null=$haveRef.Add("$($x.External.FileGuid)/$($x.External.ClassGuid)")}
$nReg=0
foreach($rn in 'xpack2/levels/mp/mp_tsaritsyn/mp_tsaritsyn_networkregistry_Win32','xpack2/levels/mp/mp_islands/mp_islands_networkregistry_Win32'){
 $ra=$am.GetEbx($rn);if(!$ra){throw "registry $rn"};$rl=$ra.RootObject.GetType().GetProperty('Objects').GetValue($ra.RootObject)
 foreach($x in $rl){if("$($x.Type)" -ne 'External'){continue};$k="$($x.External.FileGuid)/$($x.External.ClassGuid)"
  if($cl.ContainsKey($x.External.FileGuid) -and !$haveRef.Contains($k)){$im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$x.External.FileGuid;$im.ClassGuid=$x.External.ClassGuid;$vrl.Add([FrostySdk.Ebx.PointerRef]::new($im));$null=$haveRef.Add($k);$nReg++}}}
$rusE=$am.GetEbxEntry('Gameplay/Teams/BFTeamData_RUS');if(@($vrl|?{$_.External.FileGuid -eq $rusE.Guid}).Count){$vrl.Add((New-Ref $am.GetEbx($gtN)));"registry: german team data registered like the russian one"}else{"registry: russian team data not in the registry, clone not added"}
$vr.Update();$am.ModifyEbx($vrN,$vr)
"registry: added $nReg refs to galicia (now $($vrl.Count))"
$lvdN='Xpack2/Levels/MP/MP_Valley/MP_Valley';$lvd=$am.GetEbx($lvdN);$tb=$lvd.RootObject.UnlockIdTable.Identifiers
$was=$tb.Count;for($k=1;$k -lt $was;$k++){if($tb[$k-1] -ge $tb[$k]){throw 'unlock table unsorted'}}
$nId=0
foreach($e in $cl.Values){if($e.Type -notmatch '(?i)unlock|customization'){continue};$ro=$am.GetEbx($e.Name).RootObject;$pi=$ro.GetType().GetProperty('Identifier');if(!$pi){continue}
 $id=[uint32]$pi.GetValue($ro);if($id -eq 0){continue};$at=$tb.BinarySearch($id);if($at -lt 0){$tb.Insert(-$at-1,$id);$nId++}}
$am.ModifyEbx($lvdN,$lvd)
"unlock ids: added $nId to galicia (was $was, now $($tb.Count))"
