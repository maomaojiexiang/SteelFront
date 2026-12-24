# (0.8096) Galicia breakthrough loads ONLY these level bundles: root, gameplay, content*, breakthrough0, globe, loading screen. 0.8095 crashed on
#   DebugSpeedGauges, which Galicia has only in zonecontrol0 (another mode's bundle) -> every 'is it loaded' test uses this whitelist
# (0.8071 test) attackers' behemoth: Char 2C (our own copy of the Fields spawner) instead of their armored train
# Fields Breakthrough: 4 Char 2C spawners in layer0, each Enabled <- that sector's attacker channel, team = prefab default Team1
# (0.8093) registries as they are before this stage (stock + earlier stages): only entries this stage adds are checked/removed in step 9
$bhRgSnap=@{};foreach($rgN in 'xpack2/levels/mp/mp_valley/breakthrough0_networkregistry_Win32','xpack2/levels/mp/mp_valley/mp_valley_networkregistry_Win32'){$h=[Collections.Generic.HashSet[string]]::new();foreach($x in $am.GetEbx($rgN).RootObject.Objects){$null=$h.Add("$($x.External.FileGuid)/$($x.External.ClassGuid)")};$bhRgSnap[$rgN]=$h}
function BhU32($v){[BitConverter]::ToUInt32([BitConverter]::GetBytes([int32]$v),0)}
$shN='Xpack1/Gameplay/VehicleSpawnerPrefabs/SpawnerPrefab_SuperHeavyTank';$shE=$am.GetEbxEntry($shN);if(!$shE){throw 'behemoth: prefab'}
$bhB=$am.GetBundleId('win32/xpack2/levels/mp/mp_valley/breakthrough0');$bhC=$am.GetBundleId('win32/xpack1/gameplay/blueprintbundles/vehicle_superheavytank_char2c')
if($bhB -lt 0 -or $bhC -lt 0){throw 'behemoth: bundles'}
if($BhMode -ne 'TrainShell'){
# 1) what the spawner needs that Galicia does not load (cinematic camera presets, behemoth info widgets, AnimatedSpawnerControl ...): add to the breakthrough bundle
$bhHave=[Collections.Generic.HashSet[int]]::new();foreach($b in $am.EnumerateBundles()){if($b.Name -match '^win32/xpack2/levels/mp/mp_valley/(mp_valley|gameplay|content[a-z_]*|breakthrough0|globesublevel|mp_valley_uiloadingscreen[a-z0-9_]*)$' -or "$($b.Type)" -eq 'SharedBundle'){$null=$bhHave.Add($am.GetBundleId($b.Name))}};$null=$bhHave.Add($bhC)
function BhAvail($e){foreach($b in $e.Bundles){if($bhHave.Contains($b)){return $true}};foreach($b in $e.AddedBundles){if($bhHave.Contains($b)){return $true}};$false}
$seen=@{};$q=[Collections.Generic.Queue[object]]::new();foreach($g in $shE.EnumerateDependencies()){$q.Enqueue($am.GetEbxEntry($g))};$bhMiss=@()
while($q.Count){$e=$q.Dequeue();if(!$e -or $seen.ContainsKey($e.Guid)){continue};$seen[$e.Guid]=1;if(BhAvail $e){continue};$bhMiss+=$e;foreach($g in $e.EnumerateDependencies()){$q.Enqueue($am.GetEbxEntry($g))}}
$nR=0;$nC=0
foreach($e in $bhMiss){$null=$e.AddToBundle($bhB)
 if($e.Type -eq 'TextureAsset'){$tro=$am.GetEbx($e).RootObject;$rid=[uint64]$tro.Resource;$r=$am.GetResEntry($rid)
  if($r -and -not (BhAvail $r)){$null=$r.AddToBundle($bhB);$nR++
   $gm=([FrostySdk.Managers.AssetManager].GetMethods()|?{$_.Name -eq 'GetResAs'})[0].MakeGenericMethod([FrostySdk.Resources.Texture]);$a=[object[]]::new($gm.GetParameters().Count);$a[0]=$r;$tx=$gm.Invoke($am,$a)
   $ce=$am.GetChunkEntry($tx.ChunkId);if($ce -and -not (BhAvail $ce)){$null=$ce.AddToBundle($bhB);$ce.FirstMip=$tx.FirstMip;$ce.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32](Get-Hash32 $r.Name)),0);$nC++}}}}
"behemoth: +$($bhMiss.Count) ebx, +$nR res, +$nC chunks to breakthrough0 ($((@($bhMiss)|%{$_.Name.Split('/')[-1]}) -join ', '))"
# 2) our own copy of the spawner prefab (new asset in the breakthrough bundle, fresh instance guids)
$shRoot0=[string]$am.GetEbx($shN).RootInstanceGuid
$shc=Copy-Ebx $shN 'Gameplay/VehicleSpawnerPrefabs/Tarnopol/SpawnerPrefab_SuperHeavyTank';$shMap=@{}
foreach($o in $shc.Objects){$g=$o.GetInstanceGuid();if(-not $g.IsExported){continue};if([object]::ReferenceEquals($o,$shc.RootObject)){continue};$nn=[guid]::NewGuid();$shMap[[string]$g.ExportedGuid]=$nn;$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($nn,$g.InternalId))}
$shMap[$shRoot0]=[guid]$shc.RootInstanceGuid
# (0.8075) the Fields spawner auto-spawns on enable (InitialAutoSpawn=True); here it was enabled at load and the server crashed creating the
#   vehicle (0xace108, Physical). Like the train spawner: no initial auto spawn, the behemoth logic spawns it
$vsr=@($shc.Objects|?{$_.GetType().Name -eq 'VehicleSpawnReferenceObjectData'});if($vsr.Count -ne 1){throw "behemoth: vehicle spawn refs $($vsr.Count)"}
if($BhNoInit){$vsr[0].InitialAutoSpawn=$false;"behemoth: copy InitialAutoSpawn True -> False"}
# (0.8076) the two cinematic cameras use camera body/lens presets of other maps (PhotoReal_35mm_Body, SquadPresentationLens, Cinematics_20mm);
#   0.8074/0.8075 crashed at load in 'Physical' (PhysicalCameraBody/Lens): point them at presets Galicia already loads
if($BhCamFix){$camMap=@{'PhotoReal_35mm_Body'='Levels/SP/EP1_FriendsInHighPlaces/SP_Blitz/Lighting/50mm_Body';'Cinematics_20mm_Body'='UI/Ingame/Cinematics/Cinematics_20mm_Body';'SquadPresentationLens'='Presets/CameraLenses/50mm';'Cinematics_20mm'='Presets/CameraLenses/24mm'}
 $nCam=0;foreach($o in @($shc.Objects|?{$_.GetType().Name -eq 'CameraEntityData'})){foreach($pn in 'PhysicalCameraBody','PhysicalCameraLens'){$v=$o.$pn;if("$($v.Type)" -ne 'External'){throw "behemoth: camera $pn not external"};$cur=$am.GetEbxEntry($v.External.FileGuid).Name.Split('/')[-1]
  if(-not $camMap.ContainsKey($cur)){throw "behemoth: camera preset $cur not mapped"};$o.$pn=New-Ref $am.GetEbx($camMap[$cur]);$nCam++;"behemoth: camera $pn $cur -> $($camMap[$cur])"}}
 if($nCam -ne 4){throw "behemoth: camera presets changed $nCam (expected 4)"}}
# (0.8097) in Fields the spawner is off at level start (Enabled <- sector channel); Galicia feeds the train a constant True. -BhOff = off from the start
if($BhOff){$ifo=@($shc.Objects|?{$_.GetType().Name -eq 'InterfaceDescriptorData'});if($ifo.Count -ne 1){throw "behemoth: interfaces $($ifo.Count)"};$n=0
 foreach($f in $ifo[0].Fields){if((BhU32 $f.Id) -eq 0x0028a000){if("$($f.Value)" -ne 'Boolean True'){throw "behemoth: Enabled default '$($f.Value)'"};$f.Value=[FrostySdk.Ebx.CString]'Boolean False';$n++}}
 if($n -ne 1){throw "behemoth: Enabled fields $n"};"behemoth: copy Enabled default True -> False"}
# 2b) (0.8099) our own copy of the behemoth vehicle. The level's animation bank (149 MB, one per map) lacks the Char 2C track rig (actor 37e5e496,
#   controller e54e96cb, game state 78313177): 0.8098 crashed creating the vehicle. The copy gets the Renault's complete track set per side
#   (mesh, skeleton, animation data, speed game state), which Galicia's bank has. Reusable: any donor whose track rig is in the map's bank
if($BhMode -eq 'Full' -and -not $BhFT){
if(-not ('BhVeh' -as [type])){Add-Type -TypeDefinition @"
using System;using System.Collections;using System.Collections.Generic;
public static class BhVeh{
 static object P(object o,string n){if(o==null)return null;var p=o.GetType().GetProperty(n);if(p!=null)return p.GetValue(o,null);var f=o.GetType().GetField(n);return f==null?null:f.GetValue(o);}
 static void S(object o,string n,object v){o.GetType().GetProperty(n).SetValue(o,v,null);}
 static object In(object pr){return P(pr,"Internal");}
 public static Dictionary<string,Guid> Reguid(IEnumerable objs,object root){var m=new Dictionary<string,Guid>();foreach(var o in objs){if(ReferenceEquals(o,root))continue;var g=o.GetType().GetMethod("GetInstanceGuid").Invoke(o,null);if(!(bool)P(g,"IsExported"))continue;
   var n=Guid.NewGuid();m[P(g,"ExportedGuid").ToString()]=n;var ng=Activator.CreateInstance(g.GetType(),new object[]{n,P(g,"InternalId")});o.GetType().GetMethod("SetInstanceGuid").Invoke(o,new object[]{ng});}return m;}
 // one track side: mesh component, its animatable, the speed writer linked to that animatable, the pin fed by the TrackComponent and its game state
 class Side{public object Mesh,Anim,Float;public float X;public Guid MeshFile;}
 static List<Side> Sides(object root){var r=new List<Side>();var links=(IEnumerable)P(root,"LinkConnections");var props=(IEnumerable)P(root,"PropertyConnections");
  foreach(var c in links){var s=In(P(c,"Source"));var t=In(P(c,"Target"));if(s==null||t==null||s.GetType().Name!="CharacterMeshComponentData"||t.GetType().Name!="AntAnimatableEntityData")continue;
   var d=new Side{Mesh=s,Anim=t};d.X=Convert.ToSingle(P(P(P(s,"Transform"),"trans"),"x"));d.MeshFile=(Guid)P(P(P(s,"Mesh"),"External"),"FileGuid");object w=null;
   foreach(var c2 in links){var s2=In(P(c2,"Source"));if(s2!=null&&s2.GetType().Name=="WriteAntGameStateEntityData"&&ReferenceEquals(In(P(c2,"Target")),t))w=s2;}
   if(w==null)throw new Exception("no speed writer");int pin=0,k=0;foreach(var c3 in props){var s3=In(P(c3,"Source"));if(s3!=null&&s3.GetType().Name=="TrackComponentData"&&ReferenceEquals(In(P(c3,"Target")),w)){pin=Convert.ToInt32(P(c3,"TargetFieldId"));k++;}}
   if(k!=1)throw new Exception("track speed connections "+k);foreach(var f in (IEnumerable)P(w,"AntGameStates")){var x=In(f);if(Convert.ToInt32(P(x,"PropertyHash"))==pin)d.Float=x;}
   if(d.Float==null)throw new Exception("no game state for the track speed pin");r.Add(d);}
  return r;}
 public static string Tracks(object dst,object src,Guid srcLeft){var D=Sides(dst);var R=Sides(src);if(D.Count!=2||R.Count!=2)throw new Exception("track sides "+D.Count+"/"+R.Count);var o="";int left=0;
  foreach(var d in D){bool l=d.X>0;if(l)left++;var m=R.FindAll(z=>(z.MeshFile==srcLeft)==l);if(m.Count!=1)throw new Exception("donor side");var q=m[0];
   S(d.Anim,"AnimationData",P(q.Anim,"AnimationData"));S(d.Float,"GameState",P(q.Float,"GameState"));
   o+=(l?"left":"right")+" x="+d.X+" state="+P(P(d.Float,"GameState"),"AssetGuid")+"; ";}
  if(left!=1)throw new Exception("left sides "+left);
  var lk=(IList)P(dst,"LinkConnections");int rm=0;for(int k=lk.Count-1;k>=0;k--){var s=In(P(lk[k],"Source"));var t=In(P(lk[k],"Target"));if(s!=null&&t!=null&&s.GetType().Name=="CharacterMeshComponentData"&&t.GetType().Name=="AntAnimatableEntityData"){lk.RemoveAt(k);rm++;}}
  if(rm!=2)throw new Exception("track links "+rm);return o+"own track meshes kept, "+rm+" animation links cut";}
}
"@ -ReferencedAssemblies ([FrostySdk.Ebx.PointerRef].Assembly.Location)}
 $bvSrc='Xpack1/Gameplay/Vehicles/FRA_Char_2c/FRA_Char-2C';$bvN='Xpack1/Gameplay/Vehicles/FRA_Char_2c/FRA_Char-2C_Tarnopol_Maus';$bvE=$am.GetEbxEntry($bvSrc)
 if("$($vsr[0].Blueprint.External.FileGuid)" -ne "$($bvE.Guid)"){throw 'behemoth: spawner vehicle is not the Char 2C'}
 $bvR0=[string]$am.GetEbx($bvSrc).RootInstanceGuid;$bvc=Copy-Ebx $bvSrc $bvN;$bvMap=[BhVeh]::Reguid($bvc.Objects,$bvc.RootObject);$bvMap[$bvR0]=[guid]$bvc.RootInstanceGuid
 $bvL=$am.GetEbxEntry('gameplay/vehicles/fra_renault-ft17/fra_renault-ft17_tracks36_left_Mesh');if(!$bvL){throw 'behemoth: Renault left track mesh'}
 "behemoth: vehicle copy tracks from the Renault: $([BhVeh]::Tracks($bvc.RootObject,$am.GetEbx('Gameplay/Vehicles/FRA_Renault-FT17/FRA_Renault-FT17').RootObject,$bvL.Guid))"
 if($Maus){. "$PSScriptRoot\maus.ps1"}
 Add-NewAsset $bvc @($bhB);$vsr[0].Blueprint=New-Ref $bvc;"behemoth: own vehicle copy $bvN, guids $($bvMap.Count), spawner points at it"
 # (0.8100) the spawner streams its vehicle through a BlueprintBundleCollection and that one WINS over the Blueprint field: 0.8099 still
 # spawned the stock Char 2C. Own blueprint bundle + own collection, the way the six cars do it
 $bbP='Gameplay/BlueprintBundles/Tarnopol/Vehicle_Behemoth_SuperHeavy';$bbS='XPack1/Gameplay/BlueprintBundles/Vehicle_SuperHeavyTank_Char2c';$bbK='win32/'+$bbP.ToLowerInvariant()
 $bbSrc=@($am.EnumerateBundles()|?{$_.Name -eq 'win32/'+$bbS.ToLowerInvariant()});if($bbSrc.Count -ne 1){throw 'behemoth: Char 2C bundle'}
 if($am.GetBundleId($bbK) -ge 0){throw 'behemoth: own bundle exists already'}
 $null=$am.AddBundle($bbK,[FrostySdk.Managers.BundleType]::BlueprintBundle,$bbSrc[0].SuperBundleId);$bbId=$am.GetBundleId($bbK);if($bbId -lt 0){throw 'behemoth: own bundle add'}
 $null=$am.GetEbxEntry($bvN).AddToBundle($bbId)
 $bb=Copy-Ebx $bbS $bbP;$bb.RootObject.Blueprint=New-Ref $bvc;Add-NewAsset $bb @($bbId)
 $bbR=Copy-Ebx "$($bbS.ToLowerInvariant())_networkregistry_Win32" "$($bbP.ToLowerInvariant())_networkregistry_Win32";$n=0;$ol=$bbR.RootObject.Objects
 for($k=0;$k -lt $ol.Count;$k++){$x=$ol[$k].External;if($x.FileGuid -ne $bvE.Guid){continue};$cg=[string]$x.ClassGuid;if(-not $bvMap.ContainsKey($cg)){throw "behemoth: own registry class $cg"};$i=[FrostySdk.IO.EbxImportReference]::new();$i.FileGuid=$bvc.FileGuid;$i.ClassGuid=$bvMap[$cg];$ol[$k]=[FrostySdk.Ebx.PointerRef]::new($i);$n++}
 if($n -ne 8){throw "behemoth: own registry vehicle rows $n"};if($Maus){foreach($r in $mzWr){$ol.Add($r)};$ol.Add($mzUr);$ol.Add($mzUrm);"maus: wreck rows in the own registry +$($mzWr.Count), unlock +2"};Add-NewAsset $bbR @($bbId)
 $bbCN='Gameplay/BlueprintBundles/Tarnopol/Vehicles_Behemoth_SuperHeavy';$bbC=Copy-Ebx 'XPack1/Gameplay/BlueprintBundles/Vehicles_SuperHeavyTank' $bbCN;$n=0
 foreach($r in $bbC.RootObject.Bundles){if("$($r.Name)" -ne $bbS){throw "behemoth: collection row $($r.Name)"};$r.Name=$bbP;$n++};Add-NewAsset $bbC @($bhB)
 $co=@($shc.Objects|?{$_.GetType().Name -eq 'BlueprintBundleCollectionEntityData'});if($co.Count -ne 1){throw "behemoth: spawner collections $($co.Count)"};$co[0].Collection=New-Ref $bbC
 "behemoth: own blueprint bundle $bbK ($bbId), collection rows $n, registry rows $($ol.Count)"}
Add-NewAsset $shc @($bhB);"behemoth: own prefab copy $($shc.RootObject.Name), exported guids $($shMap.Count)"
# registry entries of the prefab, taken from Fields Breakthrough, mapped onto the copy
$bhRgN='xpack2/levels/mp/mp_valley/breakthrough0_networkregistry_Win32';$bhRg=$am.GetEbx($bhRgN);$nr=0
foreach($r in $am.GetEbx('xpack1/levels/mp_fields/breakthrough0_networkregistry_Win32').RootObject.Objects){if($r.External.FileGuid -ne $shE.Guid){continue};$cg=[string]$r.External.ClassGuid;if(-not $shMap.ContainsKey($cg)){throw "behemoth: registry class $cg not in copy"}
 $i=[FrostySdk.IO.EbxImportReference]::new();$i.FileGuid=$shc.FileGuid;$i.ClassGuid=$shMap[$cg];$bhRg.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($i));$nr++}
if($nr -ne 8){throw "behemoth: prefab registry entries $nr (expected 8)"}
if($bvMap){$nv=0;foreach($r in $am.GetEbx('xpack1/gameplay/blueprintbundles/vehicle_superheavytank_char2c_networkregistry_Win32').RootObject.Objects){if($r.External.FileGuid -ne $bvE.Guid){continue};$cg=[string]$r.External.ClassGuid;if(-not $bvMap.ContainsKey($cg)){throw "behemoth: vehicle registry class $cg not in copy"}
  $i=[FrostySdk.IO.EbxImportReference]::new();$i.FileGuid=$bvc.FileGuid;$i.ClassGuid=$bvMap[$cg];$bhRg.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($i));$nv++}
 if($nv -ne 8){throw "behemoth: vehicle registry entries $nv (expected 8)"};"behemoth: registry +$nv for the vehicle copy";if($Maus){foreach($r in $mzWr){$bhRg.RootObject.Objects.Add($r)};"maus: wreck rows in the level registry +$($mzWr.Count)"}}
if($BhMode -ne 'NoSwap'){
# 3) adding new objects never worked on this map (field guns) while swapping existing spawners did (Renault, hill guns):
#    the attackers' train spawner (layer0, Enabled <- interface True, team = prefab default Team1) becomes the Char 2C copy,
#    moved onto the ground 15 m behind (east of) the attacker HQ tank spawner, facing west (the push)
$bsN='Xpack2/Levels/MP/MP_Valley/BREAKTHROUGH0';$bs=$am.GetEbx($bsN);$bsr=$bs.RootObject
$trK=$null;$trL=$null;foreach($e in $am.EnumerateEbx()){if($e.Name -notmatch '^xpack2/levels/mp/mp_valley/breakthrough0/layer'){continue};$x=$am.GetEbx($e)
 foreach($o in $x.Objects){$g=$o.GetInstanceGuid();if($g.IsExported -and "$($g.ExportedGuid)".StartsWith('cf0a53a7')){$trK="$($g.ExportedGuid)";$trL=$e.Name}}}
if(!$trK){throw 'behemoth: attacker train instance cf0a53a7 not found'};"behemoth: attacker train $trK in $trL"
$hqN='xpack2/levels/mp/mp_valley/breakthrough0/layer1_breakthrough0_attackerhq';$hq=$null
foreach($o in $am.GetEbx($hqN).Objects){if($o.GetType().Name -ne 'SpatialPrefabReferenceObjectData' -or "$($o.Blueprint.Type)" -ne 'External'){continue};$bn=$am.GetEbxEntry($o.Blueprint.External.FileGuid).Name;if($bn -match 'Tanker'){$hq=$o.BlueprintTransform.trans;break}}
if(!$hq){throw 'behemoth: no tank spawner in the attacker HQ'}
$lx=$am.GetEbx($trL);$tr=@($lx.Objects|?{$_.GetInstanceGuid().IsExported -and "$($_.GetInstanceGuid().ExportedGuid)" -eq $trK})[0]
$tr.Blueprint=New-Ref $shc;$bt=$tr.BlueprintTransform
$r=$bt.right;$r.x=[single]0;$r.y=[single]0;$r.z=[single]1;$bt.right=$r;$u=$bt.up;$u.x=[single]0;$u.y=[single]1;$u.z=[single]0;$bt.up=$u;$f=$bt.forward;$f.x=[single]-1;$f.y=[single]0;$f.z=[single]0;$bt.forward=$f
$v=$bt.trans;
#   curves X/Y/Z), one per sector near the east (attacker) end of that sector's strip, +0.8 m
# (0.8136) s1 stands 12 m beside the rails (that rail stretch has no in-area way down for bots), s3 in the open north (from the rails the bots' search for the
#   objective passes its 65536-point limit, so nobody crews it). s2 and s4 stay on the rails
$bhRail=@(@('s1',204.4,16.7,-481.0),@('s2',149.54,18.27,-493.72),@('s3',-48.0,15.45,-160.0),@('s4',-175.45,18.10,-493.41))
$v.x=[single]$bhRail[0][1];$v.y=[single]($bhRail[0][2]+0.8);$v.z=[single]$bhRail[0][3];$bt.trans=$v;$tr.BlueprintTransform=$bt
$lx.Update();$am.ModifyEbx($trL,$lx)
$chk=@($am.GetEbx($trL).Objects|?{$_.GetInstanceGuid().IsExported -and "$($_.GetInstanceGuid().ExportedGuid)" -eq $trK -and $_.Blueprint.External.FileGuid -eq $shc.FileGuid}).Count
if($chk -ne 1){throw "behemoth: swap re-read $chk"};"behemoth: train spawner -> Char 2C copy at ($($v.x),$($v.y),$($v.z)) facing west"
# 4) the train-only connections of that instance go (the Char 2C spawner has no such fields; in Fields it only gets Enabled); Enabled stays
$drop=@();foreach($kind in 'PropertyConnections','LinkConnections','EventConnections'){foreach($c in @($bsr.$kind)){$isT="$($c.Target.Type)" -eq 'External' -and "$($c.Target.External.ClassGuid)" -eq $trK;$isS="$($c.Source.Type)" -eq 'External' -and "$($c.Source.External.ClassGuid)" -eq $trK
  if(-not ($isT -or $isS)){continue};if($kind -eq 'PropertyConnections' -and $isT -and (BhU32 $c.TargetFieldId) -in $(if($BhOff){0x7c885558}else{0x0028a000,0x7c885558})){continue};$drop+=,@($kind,$c)}}
if($BhMode -eq 'KeepConn'){"behemoth: (KeepConn) keeping all $($drop.Count) train connections";$drop=@()}
foreach($d in $drop){$null=$bsr.($d[0]).Remove($d[1])}
$left=@($bsr.PropertyConnections|?{"$($_.Target.Type)" -eq 'External' -and "$($_.Target.External.ClassGuid)" -eq $trK}).Count
if(($BhMode -ne 'KeepConn' -and $drop.Count -lt 5) -or ($left -lt 1 -and -not $BhOff) -or ($left -ne 0 -and $BhOff)){throw "behemoth: dropped $($drop.Count), left $left"}
# (0.8102) one spawner per sector like Fields (4 there, Enabled <- that sector's channel): 0.8101 had only sector 1's, out of bounds once the front moved.
#   Enabled source = the one of that sector's stock attacker tank spawner. New objects go into the sector layers the way ftspawn's tank copies do
if($BhMode -eq 'Full' -and -not $BhOff){
 $secs=@(@('layer1_breakthrough0_attackerhq','e415ae06'),@('layer4_breakthrough0_sector2','76e6b81b'),@('layer5_breakthrough0_sector3','f1118812'),@('layer6_breakthrough0_sector4','75965ab6'));$srcs=@{}
 for($k=0;$k -lt 4;$k++){$en=@($bsr.PropertyConnections|?{"$($_.Target.Type)" -eq 'External' -and "$($_.Target.External.ClassGuid)".StartsWith($secs[$k][1]) -and (BhU32 $_.TargetFieldId) -eq 0x0028a000 -and (BhU32 $_.SourceFieldId) -eq 0x107979ee -and "$($_.Source.Type)" -eq 'External'})
  if($en.Count -ne 1){throw "behemoth: sector $($k+1) enable connection $($en.Count)"};$sg=[string]$en[0].Source.External.ClassGuid;if($srcs[$sg]){throw 'behemoth: two sectors share a channel'};$srcs[$sg]=1
  if($k -eq 0){foreach($c in @($bsr.PropertyConnections|?{"$($_.Target.Type)" -eq 'External' -and "$($_.Target.External.ClassGuid)" -eq $trK -and (BhU32 $_.TargetFieldId) -eq 0x0028a000})){$null=$bsr.PropertyConnections.Remove($c)}
   $tf=$am.GetEbxEntry($trL).Guid;$tc=[guid]$trK}
  else{$lnF="xpack2/levels/mp/mp_valley/breakthrough0/$($secs[$k][0])";$le=$am.GetEbxEntry($lnF);$ly=$am.GetEbx($lnF);$n0=@($ly.Objects).Count;$maxId=0;foreach($o in $ly.Objects){$g=$o.GetInstanceGuid();if($g.InternalId -gt $maxId){$maxId=$g.InternalId}}
   $n=[Activator]::CreateInstance($tr.GetType());foreach($p in $tr.GetType().GetProperties()){if($p.CanWrite -and $p.Name -ne 'BlueprintTransform'){$p.SetValue($n,$p.GetValue($tr))}}
   $nt=[Activator]::CreateInstance($bt.GetType());foreach($a in 'right','up','forward'){$nt.$a=$bt.$a};$w=[Activator]::CreateInstance($bt.trans.GetType());$w.x=[single]$bhRail[$k][1];$w.y=[single]($bhRail[$k][2]+0.8);$w.z=[single]$bhRail[$k][3];$nt.trans=$w;$n.BlueprintTransform=$nt
   $ng=[guid]::NewGuid();$n.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($ng,$maxId+1));$g0=[BitConverter]::ToUInt32($ng.ToByteArray(),0);$n.Flags=[uint32](([uint32]$tr.Flags -band [uint32]4278190080) -bor ($g0 -band 0x00ffffff))
   $ly.AddObject($n);$ly.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($n));$ly.Update();$am.ModifyEbx($lnF,$ly)
   $z=@($am.GetEbx($lnF).Objects|?{$_.GetInstanceGuid().IsExported -and $_.GetInstanceGuid().ExportedGuid -eq $ng -and $_.Blueprint.External.FileGuid -eq $shc.FileGuid});if($z.Count -ne 1 -or @($am.GetEbx($lnF).Objects).Count -ne $n0+1){throw "behemoth: sector $($k+1) re-read"}
   $tf=$le.Guid;$tc=$ng;$ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$tf;$ir.ClassGuid=$tc;$bhRg.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($ir))}
  $ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$tf;$ir.ClassGuid=$tc;$d=[Activator]::CreateInstance($en[0].GetType());foreach($p in $en[0].GetType().GetProperties()){if($p.CanWrite){$p.SetValue($d,$p.GetValue($en[0]))}};$d.Target=[FrostySdk.Ebx.PointerRef]::new($ir);$bsr.PropertyConnections.Add($d)
  "behemoth: sector $($k+1) spawner at ($($bhRail[$k][1]), $($bhRail[$k][2]+0.8), $($bhRail[$k][3])), Enabled <- $sg"}}
$bs.Update();$am.ModifyEbx($bsN,$bs);$bhRg.Update();$am.ModifyEbx($bhRgN,$bhRg)
if($srcs){$z=@($am.GetEbx($bsN).RootObject.PropertyConnections|?{"$($_.Source.Type)" -eq 'External' -and $srcs["$($_.Source.External.ClassGuid)"] -and (BhU32 $_.TargetFieldId) -eq 0x0028a000 -and "$($_.Target.Type)" -eq 'External'}|?{$t=$_.Target.External;$o=@($am.GetEbx($am.GetEbxEntry($t.FileGuid).Name).Objects|?{$_.GetInstanceGuid().IsExported -and $_.GetInstanceGuid().ExportedGuid -eq $t.ClassGuid});$o.Count -eq 1 -and $o[0].Blueprint.External.FileGuid -eq $shc.FileGuid}).Count
 if($z -ne 4){throw "behemoth: enabled sector spawners re-read $z"};"behemoth: sector check: 4 spawners, each on its own sector channel"}
$chk=@($am.GetEbx($bhRgN).RootObject.Objects|?{$_.External.FileGuid -eq $shc.FileGuid}).Count
if($chk -ne 8){throw "behemoth: registry re-read $chk"};"behemoth: registry +$nr, train connections dropped $($drop.Count), kept $left (Enabled)"
if($BhOff){$zz=@($am.GetEbx($shc.RootObject.Name).Objects|?{$_.GetType().Name -eq 'InterfaceDescriptorData'})[0];"behemoth: re-read copy Enabled default = $(@($zz.Fields|?{(BhU32 $_.Id) -eq 0x0028a000})[0].Value)"}
}else{$bhRg.Update();$am.ModifyEbx($bhRgN,$bhRg);"behemoth: (NoSwap) train untouched, prefab copy + registry + bundle only"}
}
if($BhMode -eq 'TrainShell'){
# (0.8078) the Char 2C spawner prefab cannot be placed in Galicia (0.8074-0.8077 load crash 0xace108). Instead: our copy of Galicia's own
#   train behemoth spawner (works here), only its vehicle changed to the Char 2C; the attackers' train instance uses the copy, all its connections kept
$tsN='Gameplay/VehicleSpawnerPrefabs/SpawnerPrefab_ArmoredTrain_Giant_Snow';$tsE=$am.GetEbxEntry($tsN);$tsRoot0=[string]$am.GetEbx($tsN).RootInstanceGuid
$bhRgN='xpack2/levels/mp/mp_valley/breakthrough0_networkregistry_Win32';$bhRg=$am.GetEbx($bhRgN)
$tsc=Copy-Ebx $tsN 'Gameplay/VehicleSpawnerPrefabs/Tarnopol/SpawnerPrefab_Behemoth_TrainShell';$tsMap=@{}
foreach($o in $tsc.Objects){$g=$o.GetInstanceGuid();if(-not $g.IsExported){continue};if([object]::ReferenceEquals($o,$tsc.RootObject)){continue};$nn=[guid]::NewGuid();$tsMap[[string]$g.ExportedGuid]=$nn;$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($nn,$g.InternalId))}
$tsMap[$tsRoot0]=[guid]$tsc.RootInstanceGuid
$vsr=@($tsc.Objects|?{$_.GetType().Name -eq 'VehicleSpawnReferenceObjectData'});if($vsr.Count -ne 1){throw "behemoth: train shell vehicle spawn refs $($vsr.Count)"}
$bhVeh=if($BhFT){'Gameplay/Vehicles/FRA_Renault-FT17/FRA_Renault-FT17'}else{'Xpack1/Gameplay/Vehicles/FRA_Char_2c/FRA_Char-2C'};$was=$am.GetEbxEntry($vsr[0].Blueprint.External.FileGuid).Name;$vsr[0].Blueprint=New-Ref $am.GetEbx($bhVeh)
Add-NewAsset $tsc @($bhB);"behemoth: train shell copy $($tsc.RootObject.Name): vehicle $was -> $bhVeh, exported guids $($tsMap.Count)"
$nr=0;foreach($r in @($bhRg.RootObject.Objects)){if($r.External.FileGuid -ne $tsE.Guid){continue};$cg=[string]$r.External.ClassGuid;if(-not $tsMap.ContainsKey($cg)){throw "behemoth: registry class $cg not in train shell"}
 $i=[FrostySdk.IO.EbxImportReference]::new();$i.FileGuid=$tsc.FileGuid;$i.ClassGuid=$tsMap[$cg];$bhRg.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($i));$nr++}
if($nr -lt 1){throw 'behemoth: train prefab not in the Galicia registry'}
$trK=$null;$trL=$null;foreach($e in $am.EnumerateEbx()){if($e.Name -notmatch '^xpack2/levels/mp/mp_valley/breakthrough0/layer'){continue};$x=$am.GetEbx($e)
 foreach($o in $x.Objects){$g=$o.GetInstanceGuid();if($g.IsExported -and "$($g.ExportedGuid)".StartsWith('cf0a53a7')){$trK="$($g.ExportedGuid)";$trL=$e.Name}}}
if(!$trK){throw 'behemoth: attacker train instance not found'}
$lx=$am.GetEbx($trL);$tr=@($lx.Objects|?{$_.GetInstanceGuid().IsExported -and "$($_.GetInstanceGuid().ExportedGuid)" -eq $trK})[0];$tr.Blueprint=New-Ref $tsc;$lx.Update();$am.ModifyEbx($trL,$lx)
$chk=@($am.GetEbx($trL).Objects|?{$_.GetInstanceGuid().IsExported -and "$($_.GetInstanceGuid().ExportedGuid)" -eq $trK -and $_.Blueprint.External.FileGuid -eq $tsc.FileGuid}).Count;if($chk -ne 1){throw "behemoth: train shell swap re-read $chk"}
$bhRg.Update();$am.ModifyEbx($bhRgN,$bhRg)
"behemoth: attacker train instance $trK -> train shell (connections kept, transform kept), registry +$nr"
$bhHave=[Collections.Generic.HashSet[int]]::new();foreach($b in $am.EnumerateBundles()){if($b.Name -match '^win32/xpack2/levels/mp/mp_valley/(mp_valley|gameplay|content[a-z_]*|breakthrough0|globesublevel|mp_valley_uiloadingscreen[a-z0-9_]*)$' -or "$($b.Type)" -eq 'SharedBundle'){$null=$bhHave.Add($am.GetBundleId($b.Name))}};$null=$bhHave.Add($bhC)
function BhAvail($e){foreach($b in $e.Bundles){if($bhHave.Contains($b)){return $true}};foreach($b in $e.AddedBundles){if($bhHave.Contains($b)){return $true}};$false}
}
# 5) Galicia does not stream the Char 2C blueprint bundle: add Fields' on-demand entry for it to Galicia's level description
$fdE=$am.GetEbx('Xpack1/Levels/MP_Fields/MP_Fields/Description');$odC=@($fdE.RootObject.OnDemandBundles|?{$_.BundlePath -eq 'xpack1/gameplay/blueprintbundles/vehicle_superheavytank_char2c'})
if($odC.Count -ne 1){throw "behemoth: Fields on-demand entry $($odC.Count)"}
if($bbP){$hs=Get-Hash32 $odC[0].BundlePath;if([uint32]$odC[0].BundleHash -ne $hs){throw "behemoth: bundle hash rule $hs"};$odC[0].BundlePath=$bbP.ToLowerInvariant();$odC[0].BundleHash=(Get-Hash32 $bbP)}
$vdE=$am.GetEbx($lvName);if(@($vdE.RootObject.OnDemandBundles|?{$_.BundlePath -eq $odC[0].BundlePath}).Count -eq 0){$vdE.RootObject.OnDemandBundles.Add($odC[0]);$vdE.Update();$am.ModifyEbx($lvName,$vdE)}
$odN=@($am.GetEbx($lvName).RootObject.OnDemandBundles|?{$_.BundlePath -eq $odC[0].BundlePath}).Count;if($odN -ne 1){throw "behemoth: Galicia on-demand re-read $odN"}
"behemoth: Galicia on-demand bundles + $($odC[0].BundlePath) (hash $($odC[0].BundleHash))"

if(-not $BhNoUnlock -and -not $BhFT){
# 6) (0.8074) 0.8071/0.8073 crashed at load on VehicleSpawnAllowed (server): the Char 2C seat unlocks and its paint are in Fields' sorted
#    unlock id table and registry but not Galicia's. Every unlock asset reachable from the vehicle + spawner goes into Galicia's
#    LevelData.UnlockIdTable (sorted insert) and, where Fields registers it, into the same kind of Galicia registry
$ulRoots='Xpack1/Gameplay/Vehicles/FRA_Char_2c/FRA_Char-2C',$shN
$seen=@{};$q=[Collections.Generic.Queue[object]]::new();foreach($r in $ulRoots){$q.Enqueue($am.GetEbxEntry($r))};$ulA=@()
while($q.Count){$e=$q.Dequeue();if(!$e -or $seen.ContainsKey($e.Guid)){continue};$seen[$e.Guid]=1;if($e.Type -match 'Unlock|Customization'){$ulA+=$e}
 if($e.Name -match '(?i)char.?2c|superheavy|behemoth' -or $ulRoots -contains $e.Name -or $e.Type -match 'Unlock|Customization'){foreach($g in $e.EnumerateDependencies()){$q.Enqueue($am.GetEbxEntry($g))}}}
$lvdN='Xpack2/Levels/MP/MP_Valley/MP_Valley';$lvd=$am.GetEbx($lvdN);$tb=$lvd.RootObject.UnlockIdTable.Identifiers
$fiT=$am.GetEbx('Xpack1/Levels/MP_Fields/MP_Fields').RootObject.UnlockIdTable.Identifiers
$was=$tb.Count;for($k=1;$k -lt $was;$k++){if($tb[$k-1] -ge $tb[$k]){throw 'behemoth: unlock table unsorted'}}
$nId=0;$ulNames=@()
foreach($e in $ulA){$ro=$am.GetEbx($e.Name).RootObject;$pi=$ro.GetType().GetProperty('Identifier');if(!$pi){continue};$id=[uint32]$pi.GetValue($ro);if($id -eq 0){continue}
 if($fiT.BinarySearch($id) -lt 0){continue};$at=$tb.BinarySearch($id);if($at -lt 0){$tb.Insert(-$at-1,$id);$nId++;$ulNames+=$e.Name.Split('/')[-1]}}
for($k=1;$k -lt $tb.Count;$k++){if($tb[$k-1] -ge $tb[$k]){throw 'behemoth: unlock id order'}}
if($nId -lt 5){throw "behemoth: unlock ids added $nId (expected the 5 seat unlocks + paint)"}
if($Maus){foreach($u9 in $uId,$uIdM){$at=$tb.BinarySearch([uint32]$u9);if($at -ge 0){throw 'maus: unlock id in the table already'};$tb.Insert(-$at-1,[uint32]$u9);$nId++;$ulNames+="own $u9"};for($k=1;$k -lt $tb.Count;$k++){if($tb[$k-1] -ge $tb[$k]){throw 'maus: unlock id order'}}}
$lvd.Update();$am.ModifyEbx($lvdN,$lvd)
if($am.GetEbx($lvdN).RootObject.UnlockIdTable.Identifiers.Count -ne $was+$nId){throw 'behemoth: unlock table re-read'}
"behemoth: unlock ids +$nId to Galicia ($was -> $($was+$nId)): $($ulNames -join ', ')"
$ulG=@{};foreach($e in $ulA){$ulG[$e.Guid]=$e}
$nRg=0
foreach($pair in @(@('xpack1/levels/mp_fields/mp_fields_networkregistry_Win32','xpack2/levels/mp/mp_valley/mp_valley_networkregistry_Win32'),@('xpack1/levels/mp_fields/breakthrough0_networkregistry_Win32',$bhRgN))){
 $fr=$am.GetEbx($pair[0]);if(!$fr){throw "behemoth: no $($pair[0])"};$vr=$am.GetEbx($pair[1]);$have=[Collections.Generic.HashSet[string]]::new();foreach($x in $vr.RootObject.Objects){$null=$have.Add("$($x.External.FileGuid)/$($x.External.ClassGuid)")}
 $k=0;foreach($x in $fr.RootObject.Objects){if(-not $ulG.ContainsKey($x.External.FileGuid)){continue};$key="$($x.External.FileGuid)/$($x.External.ClassGuid)";if($have.Contains($key)){continue}
  $im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$x.External.FileGuid;$im.ClassGuid=$x.External.ClassGuid;$vr.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($im));$null=$have.Add($key);$k++}
 if($k){$vr.Update();$am.ModifyEbx($pair[1],$vr)};$nRg+=$k;"behemoth: registry $($pair[1].Split('/')[-1]) +$k unlock refs (as in $($pair[0].Split('/')[-1]))"}
if($nRg -lt 1){throw 'behemoth: no unlock registry refs found in Fields'}
if($Maus){$vrN='xpack2/levels/mp/mp_valley/mp_valley_networkregistry_Win32';$vr=$am.GetEbx($vrN);$vr.RootObject.Objects.Add($mzUr);$vr.RootObject.Objects.Add($mzUrm);$vr.Update();$am.ModifyEbx($vrN,$vr);"maus: both gun unlocks in the level root registry"}
# the unlock assets themselves must be loadable in Galicia: (0.8084) like Fields, in the LEVEL ROOT bundle (mp_fields/mp_fields), because the
#   level's unlock id table is resolved when the root loads. 0.8083 (ids + registry only, unlocks only in the on-demand Char 2C bundle) crashed 0xace108
$bhRoot=$am.GetBundleId('win32/xpack2/levels/mp/mp_valley/mp_valley');if($bhRoot -lt 0){throw 'behemoth: root bundle'}
$rootHave=[Collections.Generic.HashSet[int]]::new();$null=$rootHave.Add($bhRoot);foreach($b in $am.EnumerateBundles()){if("$($b.Type)" -eq 'SharedBundle'){$null=$rootHave.Add($am.GetBundleId($b.Name))}}
function BhInRoot($e){foreach($b in $e.Bundles){if($rootHave.Contains($b)){return $true}};foreach($b in $e.AddedBundles){if($rootHave.Contains($b)){return $true}};$false}
$ulSeen=@{};$ulQ=[Collections.Generic.Queue[object]]::new();foreach($e in $ulA){$ulQ.Enqueue($e)};$ulAdd=@()
while($ulQ.Count){$e=$ulQ.Dequeue();if(!$e -or $ulSeen.ContainsKey($e.Guid)){continue};$ulSeen[$e.Guid]=1
 if(BhInRoot $e){continue};$null=$e.AddToBundle($bhRoot);$ulAdd+=$e.Name.Split('/')[-1]
 foreach($g in $e.EnumerateDependencies()){$ulQ.Enqueue($am.GetEbxEntry($g))}}
"behemoth: unlock assets (+deps) added to the Galicia root bundle: $($ulAdd.Count) ($($ulAdd -join ', '))"
if($ulAdd.Count -lt 5){throw 'behemoth: unlock assets to root'}

}else{"behemoth: unlock step skipped"}
# 7) (0.8077) Fields carries the Char 2C vehicle in its breakthrough0 level bundle (like Galicia carries its train); in Galicia it was only
#    on-demand and the server resolved the spawner's vehicle at load to null (0.8074-0.8076 crash 0xace108). Everything in the Char 2C
#    blueprint bundle that Galicia's own bundles lack goes into Galicia's breakthrough0 bundle (ebx, res, chunks)
if($BhCarry){$cbE=@($am.EnumerateBundles()|?{$_.Name -eq 'win32/xpack1/gameplay/blueprintbundles/vehicle_superheavytank_char2c'})[0]
 # (0.8092) only what Galicia really loads: its own level bundles + the shared bundles of its own superbundle and of globals
 #   (0.8077-0.8091 counted the shared bundles of EVERY map as loaded -> 113 of 186 Char 2C chunks not carried; 0.8091 hung at load looking for one)
 $vh=[Collections.Generic.HashSet[int]]::new();foreach($b in $am.EnumerateBundles()){$sbn=$am.GetSuperBundle($b.SuperBundleId).Name;if($b.Name -match '^win32/xpack2/levels/mp/mp_valley/(mp_valley|gameplay|content[a-z_]*|breakthrough0|globesublevel|mp_valley_uiloadingscreen[a-z0-9_]*)$' -or ("$($b.Type)" -eq 'SharedBundle' -and $sbn -in 'win32/xpack2/levels/mp/mp_valley/mp_valley','win32/globals')){$null=$vh.Add($am.GetBundleId($b.Name))}}
 function BhIn($e){foreach($b in $e.Bundles){if($vh.Contains($b)){return $true}};foreach($b in $e.AddedBundles){if($vh.Contains($b)){return $true}};$false}
 $ce=0;$cr=0;$cc=0
 # (0.8077b) whole-bundle res/chunk copy broke the packer (null data on chunks without FirstMip/H32); same way as the team soldiers instead:
 #   res reached from the carried ebx, and the texture / mesh chunks of those res with their first mip and name hash
 $gRs=([FrostySdk.Managers.AssetManager].GetMethods()|?{$_.Name -eq 'GetResAs'})[0]
 function BhResAs($r,$t){$m=$gRs.MakeGenericMethod($t);$a=[object[]]::new($m.GetParameters().Count);$a[0]=$r;return $m.Invoke($am,$a)}
 if(-not ('BhRes' -as [type])){Add-Type -TypeDefinition @"
using System;using System.Collections;using System.Collections.Generic;using System.Reflection;using System.Runtime.CompilerServices;
public static class BhRes{
 public static List<ulong> Collect(IEnumerable objs){var acc=new HashSet<ulong>();var seen=new HashSet<int>();foreach(var o in objs)Walk(o,acc,seen,0);return new List<ulong>(acc);}
 static void Walk(object o,HashSet<ulong> acc,HashSet<int> seen,int d){if(o==null||d>20)return;if(!seen.Add(RuntimeHelpers.GetHashCode(o)))return;
  foreach(var pp in o.GetType().GetProperties(BindingFlags.Public|BindingFlags.Instance)){if(pp.GetIndexParameters().Length>0)continue;object v;try{v=pp.GetValue(o,null);}catch{continue;}if(v==null)continue;Visit(v,acc,seen,d);}}
 static void Visit(object v,HashSet<ulong> acc,HashSet<int> seen,int d){var t=v.GetType();
  if(t.Name=="ResourceRef"){foreach(var m in t.GetMethods(BindingFlags.Public|BindingFlags.Static)){if(m.Name=="op_Implicit"&&m.ReturnType==typeof(ulong)){ulong id=(ulong)m.Invoke(null,new[]{v});if(id!=0)acc.Add(id);break;}}return;}
  if(t.Name=="PointerRef"){var ty=t.GetProperty("Type").GetValue(v,null).ToString();if(ty=="Internal")Walk(t.GetProperty("Internal").GetValue(v,null),acc,seen,d+1);return;}
  if(v is IList&&!(v is string)){foreach(var x in (IList)v){if(x!=null)Visit(x,acc,seen,d+1);}return;}
  if(t.Namespace!=null&&t.Namespace.StartsWith("FrostySdk.Ebx")&&!t.IsEnum&&!t.IsPrimitive)Walk(v,acc,seen,d+1);}
}
"@ -ReferencedAssemblies ([FrostySdk.Ebx.PointerRef].Assembly.Location)}
 $carried=@();foreach($e in @($am.EnumerateEbx($cbE))){if($e.Type -in 'NetworkRegistryAsset','MeshVariationDatabase','BlueprintBundle'){continue};if(-not (BhIn $e)){$null=$e.AddToBundle($bhB);$ce++;$carried+=$e}}
 foreach($e in $carried){$ids=[BhRes]::Collect($am.GetEbx($e.Name).Objects)
  foreach($id in $ids){$r=$am.GetResEntry($id);if(!$r -or (BhIn $r)){continue};$null=$r.AddToBundle($bhB);$cr++;$rt="$([FrostySdk.Managers.ResourceType]$r.ResType)";$cids=@()
   if($rt -eq 'Texture'){$tx=BhResAs $r ([FrostySdk.Resources.Texture]);$cids+=,@($tx.ChunkId,$tx.FirstMip,$r.Name)}
   elseif($rt -eq 'MeshSet'){$ms=BhResAs $r $mt;foreach($l in $ms.Lods){if($l.ChunkId -ne [guid]::Empty){$cids+=,@($l.ChunkId,-1,$null)}}}
   foreach($c in $cids){$ch=$am.GetChunkEntry($c[0]);if(!$ch -or (BhIn $ch)){continue};$null=$ch.AddToBundle($bhB)
    if($c[2]){$ch.FirstMip=$c[1];$ch.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32](Get-Hash32 $c[2])),0)};$cc++}}}
 # (0.8092) every res and chunk of the Char 2C bundle that Galicia does not load, not only those reached from carried ebx
 $txOf=@{};foreach($r in @($am.EnumerateRes($cbE))){if("$([FrostySdk.Managers.ResourceType]$r.ResType)" -eq 'Texture'){try{$tx=BhResAs $r ([FrostySdk.Resources.Texture]);$txOf["$($tx.ChunkId)"]=@($tx.FirstMip,$r.Name)}catch{}}}
 foreach($r in @($am.EnumerateRes($cbE))){if(BhIn $r){continue};$null=$r.AddToBundle($bhB);$cr++}
 foreach($ch in @($am.EnumerateChunks($cbE))){if(BhIn $ch){continue};$null=$ch.AddToBundle($bhB);$t=$txOf["$($ch.Id)"];if($t){$ch.FirstMip=$t[0];$ch.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32](Get-Hash32 $t[1])),0)};$cc++}
 $miss=@($am.EnumerateChunks($cbE)|?{-not (BhIn $_)}).Count;if($miss){throw "behemoth: $miss Char 2C chunks still not in Galicia"}
 if($ce -lt 50){throw "behemoth: Char 2C carried ebx $ce (too few)"}
 $vE=$am.GetEbxEntry('Xpack1/Gameplay/Vehicles/FRA_Char_2c/FRA_Char-2C');if(-not (BhIn $vE)){throw 'behemoth: Char 2C vehicle not in Galicia after carry'}
 "behemoth: Char 2C bundle carried into breakthrough0: +$ce ebx, +$cr res, +$cc chunks"}

# 8) (0.8081) the carried Char 2C is networked through registries Galicia lacks: its own bundle registry (loaded only with that bundle) and
#    Fields' level registries; Renault in the same train shell works because Galicia registers it (0.8079), Char 2C hung/crashed (0.8078/0.8080)
if($BhCarry -and -not $BhNoReg){$cg=@{};foreach($e in @($am.EnumerateEbx($cbE))){$cg[$e.Guid]=1}
 $tot=0
 foreach($pair in @(@('xpack1/gameplay/blueprintbundles/vehicle_superheavytank_char2c_networkregistry_Win32','xpack2/levels/mp/mp_valley/breakthrough0_networkregistry_Win32',$false),
                   @('xpack1/levels/mp_fields/breakthrough0_networkregistry_Win32','xpack2/levels/mp/mp_valley/breakthrough0_networkregistry_Win32',$true),
                   @('xpack1/levels/mp_fields/mp_fields_networkregistry_Win32','xpack2/levels/mp/mp_valley/mp_valley_networkregistry_Win32',$true))){
  $src=$am.GetEbx($pair[0]);if(!$src){throw "behemoth: no $($pair[0])"};$dst=$am.GetEbx($pair[1]);$have=[Collections.Generic.HashSet[string]]::new();foreach($x in $dst.RootObject.Objects){$null=$have.Add("$($x.External.FileGuid)/$($x.External.ClassGuid)")}
  $k=0;foreach($x in $src.RootObject.Objects){if($pair[2] -and -not $cg.ContainsKey($x.External.FileGuid)){continue};$key="$($x.External.FileGuid)/$($x.External.ClassGuid)";if($have.Contains($key)){continue}
   $im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$x.External.FileGuid;$im.ClassGuid=$x.External.ClassGuid;$dst.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($im));$null=$have.Add($key);$k++}
  if($k){$dst.Update();$am.ModifyEbx($pair[1],$dst)};$tot+=$k;"behemoth: registry $($pair[1].Split('/')[-1]) +$k from $($pair[0].Split('/')[-1])"}
 if($tot -lt 20){throw "behemoth: Char 2C registry entries added $tot (too few)"}}

if(-not ('BhExp' -as [type])){Add-Type -TypeDefinition @"
using System;using System.Collections;using System.Collections.Generic;
public static class BhExp{ public static HashSet<Guid> Of(IEnumerable objs){var h=new HashSet<Guid>();foreach(var o in objs){var g=o.GetType().GetMethod("GetInstanceGuid").Invoke(o,null);var t=g.GetType();if((bool)t.GetProperty("IsExported").GetValue(g,null))h.Add((Guid)t.GetProperty("ExportedGuid").GetValue(g,null));}return h;} }
"@}
# 9) (0.8093) full crash dump of 0.8092: the server crashed resolving breakthrough0_networkregistry (null object). Every entry we added to the
#    Galicia registries must point at an ebx Galicia really loads (its own level bundles + own shared + non-level superbundles + what we added)
#    and at an exported instance that exists in it; entries that do not are removed again (only ours: originals are never touched)
$glo=[Collections.Generic.HashSet[int]]::new();foreach($b in $am.EnumerateBundles()){if("$($b.Type)" -eq 'BlueprintBundle'){continue};$sbn=$am.GetSuperBundle($b.SuperBundleId).Name
 if($sbn -notmatch '/levels/' -or ($b.Name -match '^win32/xpack2/levels/mp/mp_valley/(mp_valley|gameplay|content[a-z_]*|breakthrough0|globesublevel|mp_valley_uiloadingscreen[a-z0-9_]*)$')){$null=$glo.Add($am.GetBundleId($b.Name))}}
function BhLoads($e){foreach($b in $e.Bundles){if($glo.Contains($b)){return $true}};foreach($b in $e.AddedBundles){if($glo.Contains($b)){return $true}};$false}
$valSb=[Collections.Generic.HashSet[int]]::new();foreach($b in $am.EnumerateBundles()){if($b.Name -match '^win32/xpack2/levels/mp/mp_valley/(mp_valley|gameplay|content[a-z_]*|breakthrough0|globesublevel|mp_valley_uiloadingscreen[a-z0-9_]*)$'){$null=$valSb.Add($am.GetBundleId($b.Name))}}
$carriedReg=@()
foreach($rgN in 'xpack2/levels/mp/mp_valley/breakthrough0_networkregistry_Win32','xpack2/levels/mp/mp_valley/mp_valley_networkregistry_Win32'){
 $rg=$am.GetEbx($rgN)
 $orig=$bhRgSnap[$rgN];if($orig.Count -lt 100 -or $orig.Count -ge $rg.RootObject.Objects.Count){throw "behemoth: registry snapshot $rgN $($orig.Count) vs $($rg.RootObject.Objects.Count)"}
 $bad=@();$ok=0;$cache=@{}
 for($i=$rg.RootObject.Objects.Count-1;$i -ge 0;$i--){$x=$rg.RootObject.Objects[$i];$fg=$x.External.FileGuid;$cg=$x.External.ClassGuid;if($orig.Contains("$fg/$cg")){if($am.GetEbxEntry($fg).Name -match 'DebugSpeed'){"   diag DebugSpeed entry is in the snapshot"};continue};$e=$am.GetEbxEntry($fg)
  $why=$null;if(!$e){$why='no asset'}else{
   # (0.8095) strict: the target must be in a Galicia level bundle (stock or added). 0.8094 crashed on a char2c-registry entry pointing at
   #   Test/.../DebugSpeedGauges, which Fields loads in its own level but Galicia does not -> carry such targets like Fields has them
   $inLvl=$false;foreach($b in @($e.Bundles)+@($e.AddedBundles)){if($valSb.Contains($b)){$inLvl=$true}}
   if($e.Name -match 'DebugSpeed'){"   diag $($e.Name): inLvl=$inLvl bundles=$((@($e.Bundles)+@($e.AddedBundles)|%{$am.GetBundleEntry($_).Name}|?{$_ -match 'valley'}) -join ',')"}
   if(-not $inLvl -and $e.Type -notin 'NetworkRegistryAsset','MeshVariationDatabase','BlueprintBundle'){$null=$e.AddToBundle($bhB);$carriedReg+="$($e.Name) [$($e.Type)]"}
   if(-not $cache.ContainsKey($fg)){$cache[$fg]=[BhExp]::Of($am.GetEbx($e).Objects)}
   if(-not $cache[$fg].Contains($cg)){$why='instance missing'}}
  if($why){$bad+="$($e.Name) [$why]";$rg.RootObject.Objects.RemoveAt($i)}else{$ok++}}
 if($bad.Count){$rg.Update();$am.ModifyEbx($rgN,$rg)}
 "behemoth: registry check $($rgN.Split('/')[-1]): stock $($orig.Count), ours ok $ok, removed $($bad.Count)";$bad|select -First 30|%{"   removed: $_"}}
"behemoth: registry targets not in a Galicia level bundle, carried into breakthrough0: $($carriedReg.Count)";$carriedReg|%{"   carried: $_"}
# (0.8099) an asset we add has an empty EnumerateDependencies() on its entry: read the references from the asset itself
function BhDeps($e){if($e.IsAdded -or $e.HasModifiedData){@($am.GetEbx($e.Name).Dependencies)}else{@($e.EnumerateDependencies())}}
# 10) (0.8094) 0.8092 full dump: the Char 2C vehicle's resolved import list had a NULL slot (between FRA_Char_2C_Tail and VehicleScoring):
#     an asset it references is not loaded in Galicia. Walk every reference of the vehicle + our spawner copy and list/carry what is not loaded
$cl=@{};$q=[Collections.Generic.Queue[object]]::new();foreach($n in 'Xpack1/Gameplay/Vehicles/FRA_Char_2c/FRA_Char-2C','Gameplay/VehicleSpawnerPrefabs/Tarnopol/SpawnerPrefab_SuperHeavyTank'){$q.Enqueue($am.GetEbxEntry($n))}
$nl=@();while($q.Count){$e=$q.Dequeue();if(!$e -or $cl.ContainsKey($e.Guid)){continue};$cl[$e.Guid]=1;if(-not (BhLoads $e)){$nl+=$e};foreach($d in (BhDeps $e)){$q.Enqueue($am.GetEbxEntry($d))}}
"behemoth: reference walk $($cl.Count) assets, not loaded in Galicia: $($nl.Count)";$nl|select -First 40|%{"   not loaded: $($_.Name) [$($_.Type)] in $((@($_.Bundles)|%{$am.GetBundleEntry($_).Name}|select -First 3) -join ', ')"}
# carry them (ebx + their res + the res' texture / mesh chunks), then the walk must come back empty
foreach($e in $nl){$null=$e.AddToBundle($bhB);$ids=[BhRes]::Collect($am.GetEbx($e.Name).Objects);$rn=$am.GetResEntry($e.Name.ToLower());$rl=@($ids|%{$am.GetResEntry($_)})+@($rn)
 foreach($r in $rl){if(!$r -or (BhLoads $r)){continue};$null=$r.AddToBundle($bhB);$rt="$([FrostySdk.Managers.ResourceType]$r.ResType)"
  if($rt -eq 'Texture'){$tx=BhResAs $r ([FrostySdk.Resources.Texture]);$ch=$am.GetChunkEntry($tx.ChunkId);if($ch -and -not (BhLoads $ch)){$null=$ch.AddToBundle($bhB);$ch.FirstMip=$tx.FirstMip;$ch.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32](Get-Hash32 $r.Name)),0)}}
  elseif($rt -eq 'MeshSet'){$ms=BhResAs $r $mt;foreach($l in $ms.Lods){if($l.ChunkId -ne [guid]::Empty){$ch=$am.GetChunkEntry($l.ChunkId);if($ch -and -not (BhLoads $ch)){$null=$ch.AddToBundle($bhB)}}}}
  "   carried res $($r.Name) [$rt]"}}
$cl=@{};foreach($n in 'Xpack1/Gameplay/Vehicles/FRA_Char_2c/FRA_Char-2C','Gameplay/VehicleSpawnerPrefabs/Tarnopol/SpawnerPrefab_SuperHeavyTank'){$q.Enqueue($am.GetEbxEntry($n))}
$nl2=0;while($q.Count){$e=$q.Dequeue();if(!$e -or $cl.ContainsKey($e.Guid)){continue};$cl[$e.Guid]=1;if(-not (BhLoads $e)){$nl2++};foreach($d in (BhDeps $e)){$q.Enqueue($am.GetEbxEntry($d))}}
if($nl2){throw "behemoth: still $nl2 referenced assets not loaded in Galicia"};"behemoth: reference walk after carry: all $($cl.Count) loaded"

# 11) (0.8098) 0.8096/0.8097 crashed at 0xaf8030 creating the spawner's camera sequence: TransformPartPropertyTrackData.Resource (AnimTrackData res
#     89c26cbff586f575, in Fields' breakthrough0) was not in Galicia. Every res any asset of the closure points at must be loaded; carry the missing ones
if($BhCarry){
function BhResMiss{$h=[Collections.Generic.HashSet[uint64]]::new();$c2=@{};$q2=[Collections.Generic.Queue[object]]::new()
 foreach($n in 'Xpack1/Gameplay/Vehicles/FRA_Char_2c/FRA_Char-2C','Gameplay/VehicleSpawnerPrefabs/Tarnopol/SpawnerPrefab_SuperHeavyTank'){$q2.Enqueue($am.GetEbxEntry($n))}
 while($q2.Count){$e=$q2.Dequeue();if(!$e -or $c2.ContainsKey($e.Guid)){continue};$c2[$e.Guid]=1;foreach($d in (BhDeps $e)){$q2.Enqueue($am.GetEbxEntry($d))};foreach($id in [BhRes]::Collect($am.GetEbx($e.Name).Objects)){$null=$h.Add($id)}}
 $script:bhResSeen=$h.Count;foreach($id in $h){$r=$am.GetResEntry($id);if(!$r){throw ("behemoth: res {0:x16} does not exist" -f $id)};if(-not (BhLoads $r)){$r}}}
$rm=@(BhResMiss);"behemoth: res check: $bhResSeen res references, not loaded in Galicia: $($rm.Count)"
foreach($r in $rm){$rt="$([FrostySdk.Managers.ResourceType]$r.ResType)";if($rt -ne 'AnimTrackData'){throw "behemoth: missing res $($r.Name) [$rt] needs its chunks handled"};$null=$r.AddToBundle($bhB);"   carried res $($r.Name) [$rt]"}
$rm=@(BhResMiss);if($rm.Count){throw "behemoth: $($rm.Count) res still not loaded"};"behemoth: res check after carry: all $bhResSeen loaded"}

# 11a) (0.8101) the vehicle bundle loads BEFORE breakthrough0's assets are visible: 0.8100 crashed registering own registry row 3
#   (PF_Char2CAngleDamage, only in breakthrough0). So the bundle carries all its own parts like the stock one (421 ebx), plus the Renault track set
if($bbP){
 $early=[Collections.Generic.HashSet[int]]::new();foreach($b in $glo){if($b -ne $bhB){$null=$early.Add($b)}}
 function BhEarly($e){foreach($b in @($e.Bundles)+@($e.AddedBundles)){if($b -eq $bbId -or $early.Contains($b)){return $true}};$false}
 function BhOwn($e){foreach($b in $e.AddedBundles){if($b -eq $bbId){return $true}};$false}
 function BhPutChunk($id,$fm,$nm){$ch=$am.GetChunkEntry($id);if(!$ch -or (BhOwn $ch)){return 0};$null=$ch.AddToBundle($bbId);if($nm){$ch.FirstMip=$fm;$ch.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32](Get-Hash32 $nm)),0)};1}
 function BhPutRes($r){if(BhOwn $r){return 0};$null=$r.AddToBundle($bbId);$n=0;$rt="$([FrostySdk.Managers.ResourceType]$r.ResType)"
  if($rt -eq 'Texture'){$tx=BhResAs $r ([FrostySdk.Resources.Texture]);$n+=BhPutChunk $tx.ChunkId $tx.FirstMip $r.Name}
  elseif($rt -eq 'MeshSet'){$ms=BhResAs $r $mt;foreach($l in $ms.Lods){if($l.ChunkId -ne [guid]::Empty){$n+=BhPutChunk $l.ChunkId -1 $null}}};$n}
 $ne=0;$nr=0;$nc=0
 foreach($e in @($am.EnumerateEbx($cbE))){if($e.Type -in 'NetworkRegistryAsset','MeshVariationDatabase','BlueprintBundle' -or $e.Guid -eq $bvE.Guid){continue};if(-not (BhOwn $e)){$null=$e.AddToBundle($bbId);$ne++}}
 foreach($r in @($am.EnumerateRes($cbE))){$nc+=BhPutRes $r;$nr++}
 foreach($ch in @($am.EnumerateChunks($cbE))){if(-not (BhOwn $ch)){$t=$txOf["$($ch.Id)"];if($t){$nc+=BhPutChunk $ch.Id $t[0] $t[1]}else{$nc+=BhPutChunk $ch.Id -1 $null}}}
 # everything the vehicle reaches: own bundle or a bundle that is up before it
 $c4=@{};$q4=[Collections.Generic.Queue[object]]::new();$q4.Enqueue($am.GetEbxEntry($bvN));$xt=@()
 while($q4.Count){$e=$q4.Dequeue();if(!$e -or $c4.ContainsKey($e.Guid)){continue};$c4[$e.Guid]=$e;foreach($d in (BhDeps $e)){$q4.Enqueue($am.GetEbxEntry($d))}
  if(-not (BhEarly $e)){$null=$e.AddToBundle($bbId);$ne++;$xt+=$e.Name.Split('/')[-1]}
  if(BhOwn $e){foreach($id in [BhRes]::Collect($am.GetEbx($e.Name).Objects)){$r=$am.GetResEntry($id);if($r -and -not (BhEarly $r)){$nc+=BhPutRes $r;$nr++}}}}
 "behemoth: own bundle filled: +$ne ebx, +$nr res, +$nc chunks; beyond the stock bundle: $($xt -join ', ')"
 if($ne -lt 400){throw "behemoth: own bundle ebx $ne (too few)"}
 $bad=@();foreach($e in $c4.Values){if(-not (BhEarly $e)){$bad+=$e.Name};if(BhOwn $e){foreach($id in [BhRes]::Collect($am.GetEbx($e.Name).Objects)){$r=$am.GetResEntry($id);if(!$r -or -not (BhEarly $r)){$bad+="res $id of $($e.Name)"}}}}
 $k=0;foreach($r in $am.GetEbx("$($bbP.ToLowerInvariant())_networkregistry_Win32").RootObject.Objects){$e=$am.GetEbxEntry($r.External.FileGuid);if(!$e -or -not (BhEarly $e)){$bad+="registry row $k $($e.Name)"}elseif(-not [BhExp]::Of($am.GetEbx($e.Name).Objects).Contains("$($r.External.ClassGuid)") -and "$($r.External.ClassGuid)" -ne "$($am.GetEbx($e.Name).RootInstanceGuid)"){$bad+="registry row $k no instance in $($e.Name)"};$k++}
 $ms9=@($am.EnumerateChunks($cbE)|?{-not (BhOwn $_)}).Count;if($ms9){$bad+="$ms9 chunks"}
 if($bad.Count){throw "behemoth: own bundle not self-contained: $(($bad|select -First 12) -join ' | ')"}
 "behemoth: own bundle check: vehicle closure $($c4.Count) assets and $k registry rows are all up when the bundle loads"}
# 11b) (0.8100) material variations for our bundle: the Char 2C rows whose assets are loaded here, plus the two Renault track rows
if($bbP){$mv=Copy-Ebx "$bbS/MeshVariationDb_Win32" "$bbP/MeshVariationDb_Win32";$en=$mv.RootObject.Entries
 foreach($r in @($am.GetEbx('Gameplay/BlueprintBundles/Vehicle_LightTank_FRA-FT17/MeshVariationDb_Win32').RootObject.Entries)){if($am.GetEbxEntry($r.Mesh.External.FileGuid).Name -match 'tracks36_(left|right)_mesh$'){$en.Add($r)}}
 if($Maus){MzRows $mv}
 $dr=@();for($k=$en.Count-1;$k -ge 0;$k--){$r=$en[$k];$gs=@($r.Mesh.External.FileGuid);foreach($m in $r.Materials){$gs+=$m.Material.External.FileGuid;$gs+=$m.MaterialVariation.External.FileGuid;foreach($t in $m.TextureParameters){$gs+=$t.Value.External.FileGuid}}
  $bad=@($gs|?{$_ -and $_ -ne [guid]::Empty}|select -Unique|?{$e=$am.GetEbxEntry($_);(-not $e) -or -not (BhEarly $e)});if($bad.Count){$dr+=$am.GetEbxEntry($r.Mesh.External.FileGuid).Name.Split('/')[-1];$en.RemoveAt($k)}}
 $kept=@($en|%{$am.GetEbxEntry($_.Mesh.External.FileGuid).Name.Split('/')[-1]});Add-NewAsset $mv @($bbId)
 "behemoth: material rows kept $($kept.Count) ($($kept -join ', ')); dropped $($dr.Count) ($(@($dr|select -Unique) -join ', '))"
 foreach($q in 'fra_char-2c_Mesh','fra_char_2c_frontturret_Mesh','fra_char_2c_rearturret_Mesh','fra_char_2c_track_Mesh','fra_char_2c_track_02_Mesh'){if($kept -notcontains $q){throw "behemoth: no material row for $q"}};if($Maus){foreach($q in 'maus_mesh','maus_wreck_mesh','maus_track_l_mesh','maus_track_r_mesh','maus_scope_mesh'){if($kept -notcontains $q){throw "maus: material row dropped $q"}}}
 # what the game will really spawn: spawner -> collection -> bundle name -> blueprint
 $z=$am.GetEbx('Gameplay/VehicleSpawnerPrefabs/Tarnopol/SpawnerPrefab_SuperHeavyTank');$zc=@($z.Objects|?{$_.GetType().Name -eq 'BlueprintBundleCollectionEntityData'})[0].Collection.External.FileGuid
 foreach($r in $am.GetEbx($am.GetEbxEntry($zc)).RootObject.Bundles){$t=$am.GetEbx([string]$r.Name);if(!$t -or $t.RootObject.Blueprint.External.FileGuid -ne $bvc.FileGuid){throw "behemoth: collection row $($r.Name) does not give our vehicle"}
  if(@($am.GetEbx($lvName).RootObject.OnDemandBundles|?{$_.BundlePath -eq ([string]$r.Name).ToLowerInvariant()}).Count -ne 1){throw 'behemoth: own bundle not on demand in Galicia'}}
 "behemoth: spawn check: every collection row gives $($am.GetEbxEntry($bvc.FileGuid).Name)"}
# 12) (0.8099) every animation id (AntRef) used by what we spawn must be in the level's own animation bank
if($bvc){Add-Type -TypeDefinition @"
using System;using System.IO;
public static class BhFind{public static byte[] All(Stream s){using(var m=new MemoryStream()){s.CopyTo(m);return m.ToArray();}}
 public static string Find(byte[] a,byte[] p){int n=0;int f=-1;int i=0;while(true){i=Array.IndexOf(a,p[0],i);if(i<0||i+p.Length>a.Length)break;int k=1;while(k<p.Length&&a[i+k]==p[k])k++;if(k==p.Length){if(f<0)f=i;n++;}i++;}return n+"@"+f;}}
"@
Add-Type -TypeDefinition @"
using System;using System.Collections;using System.Collections.Generic;using System.Reflection;using System.Runtime.CompilerServices;
public static class BhAnt{public static List<string> R=new List<string>();static HashSet<int> S=new HashSet<int>();
 public static void Go(IEnumerable o){int i=0;foreach(var x in o)W(x,"#"+(i++)+" "+x.GetType().Name,0);}
 static void W(object o,string p,int d){if(o==null||d>12)return;var t=o.GetType();foreach(var q in t.GetProperties()){if(q.GetIndexParameters().Length>0||q.Name.StartsWith("__"))continue;object v;try{v=q.GetValue(o,null);}catch{continue;}Vv(v,p+"."+q.Name,d);}}
 static void Vv(object v,string p,int d){if(v==null)return;var t=v.GetType();if(t.Name=="PointerRef"||t.Name=="CString"||t.IsPrimitive||t.IsEnum)return;
  if(t.Name=="AntRef"){string s="";foreach(var q in t.GetProperties()){object x=null;try{x=q.GetValue(v,null);}catch{}s+=" "+q.Name+"="+x;}if(!s.Contains("00000000-0000-0000-0000-000000000000"))R.Add(p+s);return;}
  if(v is IList){int k=0;foreach(var x in (IList)v)Vv(x,p+"["+(k++)+"]",d+1);return;}if(t.Namespace!=null&&t.Namespace.StartsWith("FrostySdk.Ebx"))W(v,p,d+1);}}
"@

 $c3=@{};$q3=[Collections.Generic.Queue[object]]::new();$q3.Enqueue($am.GetEbxEntry('Gameplay/VehicleSpawnerPrefabs/Tarnopol/SpawnerPrefab_SuperHeavyTank'));$aid=@{}
 while($q3.Count){$e=$q3.Dequeue();if(!$e -or $c3.ContainsKey($e.Guid)){continue};$c3[$e.Guid]=1;foreach($d in (BhDeps $e)){$q3.Enqueue($am.GetEbxEntry($d))};[BhAnt]::R.Clear();[BhAnt]::Go($am.GetEbx($e.Name).Objects)
  foreach($l in [BhAnt]::R){$m=[regex]::Match($l,'AssetGuid=([0-9a-f-]{36})').Groups[1].Value;if($m){$aid[$m]="$($e.Name.Split('/')[-1]) $($l.Split(' ')[0..1] -join ' ')"}}}
 if(-not $c3.ContainsKey($bvc.FileGuid)){throw 'behemoth: vehicle copy not reached from the spawner'};if($c3.ContainsKey($bvE.Guid)){throw 'behemoth: the stock Char 2C is still reachable from the spawner'}
 $bank=[BhFind]::All($am.GetRes($am.GetResEntry('animations/antanimations/xpack2/levels/mp/mp_valley/mp_valley_win32_antstate')));if($bank.Length -lt 100MB){throw "behemoth: animation bank $($bank.Length)"}
 $noA=@();foreach($k in $aid.Keys){$by=[byte[]](([guid]$k).ToByteArray()[0..7]);if([BhFind]::Find($bank,$by) -like '0@*'){$noA+="$k $($aid[$k])"}}
 if($aid.Count -lt 5){throw "behemoth: animation ids $($aid.Count) (too few)"};if($noA.Count){throw "behemoth: animation ids not in Galicia's bank: $($noA -join ' | ')"};"behemoth: animation check: all $($aid.Count) ids in Galicia's bank"}
