# engine, gun and turret audio, firing data
# v0.9 Tiger engine audio; Renault assets stay untouched
$sd='Sound/Core/Vehicles/Land/FRA_Renault_FT-17/FRA_Renault_FT-17_'
$td='Sound/Core/Vehicles/Land/Custom_Kugel/Kugel_'
$smeta=Get-Content "$dir\sound\meta.json" -Raw|ConvertFrom-Json
function New-Wave($from,$to,$file,$sec){
 $w=Copy-Ebx ($sd+$from) ($td+$to);$r=$w.RootObject
 $d=[IO.File]::ReadAllBytes("$dir\sound\$file.chunk")
 $id=$am.AddChunk($d,$null,$null,[int[]]@($bid))
 if($sec){
  while($r.Chunks.Count -gt 1){$r.Chunks.RemoveAt(1)}
  while($r.Segments.Count -gt 1){$r.Segments.RemoveAt(1)}
  while($r.RuntimeVariations.Count -gt 1){$r.RuntimeVariations.RemoveAt(1)}
  $v=$r.RuntimeVariations[0];$v.PersistentDataSize=0;$v.ChunkIndex=0;$v.FirstSegmentIndex=0;$r.RuntimeVariations[0]=$v
  $g=$r.Segments[0];$g.SamplesOffset=0;$g.SeekTableOffset=[uint32]::MaxValue;$g.SegmentLength=[single]$sec;$r.Segments[0]=$g
  $r.Seekable=$false
 }elseif($r.Chunks.Count -ne 1 -or $r.Chunks[0].ChunkSize -ne $d.Length){throw "loop size $to"}
 $c=$r.Chunks[0];$c.ChunkId=$id;$c.ChunkSize=[uint32]$d.Length;$r.Chunks[0]=$c
 $null=Add-NewAsset $w @($bid)
 $script:trackChunks+=,@($id,[uint32](Get-Hash32 ($td+$to)))
 return $w
}
$wb='Sound/Core/Weapons/';$wmeta=Get-Content "$dir\sound\wmeta.json" -Raw|ConvertFrom-Json
$sm46=Get-Content "$tdir\sound-v47\smeta.json" -Raw|ConvertFrom-Json;foreach($k in @('SmokeFire')){$wmeta|Add-Member $k $sm46.$k}
function New-WeaponWave($from,$to,$file,$keep){
 $w=Copy-Ebx $from ($td+$to);$r=$w.RootObject;$ids=@()
 $n=if($keep){$r.Chunks.Count}else{$wmeta.$file.Count}
 for($i=0;$i -lt $n;$i++){
  $d=[IO.File]::ReadAllBytes($(if($file -like 'Smoke*'){"$tdir\sound-v47\${file}_$i.chunk"}else{"$dir\sound\${file}_$i.chunk"}))
  if($keep -and $r.Chunks[$i].ChunkSize -ne $d.Length){throw "burst size $i"}
  $id=$am.AddChunk($d,$null,$null,[int[]]@($bid));$script:trackChunks+=,@($id,[uint32](Get-Hash32 ($td+$to)))
  $ids+=,@($id,$d.Length)
 }
 if(!$keep){
  $ct=$r.Chunks[0].GetType();$gt=$r.Segments[0].GetType();$vt=$r.RuntimeVariations[0].GetType()
  $r.Chunks.Clear();$r.Segments.Clear();$r.RuntimeVariations.Clear()
  for($i=0;$i -lt $n;$i++){
   $c=[Activator]::CreateInstance($ct);$g=[Activator]::CreateInstance($gt);$v=[Activator]::CreateInstance($vt)
   $g.SamplesOffset=0;$g.SeekTableOffset=[uint32]::MaxValue;$g.SegmentLength=[single]$wmeta.$file[$i]
   $v.PersistentDataSize=0;$v.FirstSegmentIndex=$i;$v.FirstSubtitleIndex=0;$v.SubtitleCount=0;$v.SegmentCount=1;$v.ChunkIndex=$i;$v.FirstLoopSegmentIndex=0;$v.LastLoopSegmentIndex=0;$v.Weight=100
   $r.Chunks.Add($c);$r.Segments.Add($g);$r.RuntimeVariations.Add($v)
  }
 }
 for($i=0;$i -lt $n;$i++){$c=$r.Chunks[$i];$c.ChunkId=$ids[$i][0];$c.ChunkSize=[uint32]$ids[$i][1];$r.Chunks[$i]=$c}
 $null=Add-NewAsset $w @($bid)
 return $w
}
# the Tiger's own weapon data; weapons point at the inner WeaponFiringData, never at the asset root

# has its own '1p' flat output, used only for the shooter; copy patch + SPC, raise only that output, point our MG firing data at the copy.
$m1Spc=Copy-Ebx 'Sound/Core/Weapons/Vehicle/Lewis/Weapons_Vehicle_Lewis_MarkV_SPC' ($td+'MG_1p_SPC')
$m1P=Copy-Ebx $am.GetEbxEntry($m1Spc.RootObject.Sound.External.FileGuid).Name ($td+'MG_1p_Patch');$m1h=0
foreach($o in $m1P.Objects){if($o.GetType().Name -eq 'FlatOutputNodeData' -and "$($o.OutputName)" -eq '1p'){if($o.Gain -ne 6){throw 'mg 1p gain'};$m1h++}}
if($m1h -ne 1){throw 'mg 1p output'}
# as in the approved tank fix (v0.8151-0.8154): stock multi-layer path on, level set by Loudness (output gain does nothing audible), MG 34 recordings in the five main layers
if($m1Spc.RootObject.Loudness -ne 105){throw 'mg loudness'};$m1Spc.RootObject.Loudness=[single]109;$mvM=@{};$mvC=0
foreach($q in @('HiFi','HiFi/Weapons_Shared_HiFi_LMG_Wave'),@('BassC','CoreBass/Weapons_Shared_CoreBass_Close_LMG_Wave'),@('BassD','CoreBass/Weapons_Shared_CoreBass_Distant_LMG_Wave'),@('Toward','Towardsmeness/Weapons_Shared_Towardsmeness_Vehicle_MG_Wave'),@('Noise','Noise/Weapons_Shared_Noise_ClosedVehicle_Close_Wave')){
 $wn=$td+'MG34V_'+$q[0]+'_Wave';$w=Copy-Ebx ('Sound/Core/Weapons/Shared/'+$q[1]) $wn;$r=$w.RootObject
 for($i=0;$i -lt $r.Chunks.Count;$i++){$d=[IO.File]::ReadAllBytes("$dir\sound\mg34v\$($q[0])_$i.chunk");$c=$r.Chunks[$i];if($c.ChunkSize -ne $d.Length){throw "mg34 size $($q[0]) $i"}
  $id=$am.AddChunk($d,$null,$null,[int[]]@($bid));$script:trackChunks+=,@($id,[uint32](Get-Hash32 $wn));$c.ChunkId=$id;$r.Chunks[$i]=$c;$mvC++}
 $null=Add-NewAsset $w @($bid);$mvM["$($am.GetEbxEntry('Sound/Core/Weapons/Shared/'+$q[1]).Guid)"]=$w}
$mvA=0;$mvR=0
foreach($o in $m1Spc.Objects){if($o.GetType().Name -eq 'AudioGraphAssetParameterConfigData'){$w=$mvM["$($o.Asset.External.FileGuid)"];if($w){$o.Asset=New-Ref $w;$mvA++}}}
foreach($o in $m1Spc.RootObject.ReferencedData){$w=$mvM["$($o.SoundData.External.FileGuid)"];if($w){$o.SoundData=New-Ref $w;$mvR++}}
"MG 34 voice: $mvA layers, $mvR references, $mvC chunks, loudness $($m1Spc.RootObject.Loudness)";if($mvA -ne 5 -or $mvR -ne 5 -or $mvC -ne 17){throw 'mg34 voice'}
$null=Add-NewAsset $m1P @($bid);$m1Spc.RootObject.Sound=New-Ref $m1P;$null=Add-NewAsset $m1Spc @($bid);$script:mg1pSpc=$m1Spc
# 30 mm gun sound: the stock twin-Lewis patch with nine layers of recorded MK 103 shots at 450 a minute and their real ring-out (snd/mk103l.py, tails103.py); wiring as on the aircraft cannons
if(-not ('OwnRt' -as [type])){. "$StdRoot\fw\lib\Own.ps1"}
if(!$script:ownChunks){$script:ownChunks=@()}
$mkD="$dir\sound\mk103";$mkJ=Get-Content "$mkD\mk.json" -Raw|ConvertFrom-Json;$mkF='Gameplay/Vehicles/Custom_Kugel/Sound/';$mkK=@()
$mkP=Copy-Ebx 'Sound/Core/Weapons/Vehicle/Lewis/Weapons_Vehicle_Lewis_600' ($mkF+'MK103_Twin_Patch')
foreach($k in 'Mk_HiFi','Mk_HiFi2','Mk_BassC1','Mk_BassC2','Mk_BassD1','Mk_BassD2','Mk_Toward','Mk_Interior','Mk_LFE'){
 $q=$mkJ.$k;if(!$q){throw "mk103 wave $k"};$wn="$mkF${k}_Wave";$x=Copy-Ebx $q.stock $wn;$c=$x.RootObject.Chunks;if($c.Count -ne 1){throw "mk103 chunks $k"}
 $bb=[IO.File]::ReadAllBytes("$mkD\${k}_0.chunk");$e=$c[0];if($q.newsize){if($bb.Length -ne $q.newsize){throw "mk103 size $k"};$e.ChunkSize=[uint32]$bb.Length}elseif($e.ChunkSize -ne $bb.Length){throw "mk103 size $k"}
 $id=$am.AddChunk($bb,$null,$null,[int[]]@($bid));$trackChunks+=,@($id,[uint32](Get-Hash32 $wn));$e.ChunkId=$id;$c[0]=$e;if($x.RootObject.Chunks[0].ChunkId -ne $id){throw "mk103 chunk id $k"}
 if($q.newsegs){$r=$x.RootObject;if($r.Segments.Count -ne $q.newsegs.Count){throw "mk103 segments $k"}
  for($i=0;$i -lt $r.Segments.Count;$i++){$g=$r.Segments[$i];$g.SamplesOffset=[uint32]$q.newsegs[$i][0];$g.SegmentLength=[single]$q.newsegs[$i][1];$g.SeekTableOffset=[uint32]::MaxValue;$r.Segments[$i]=$g}
  $g=$r.RuntimeVariations[0];$g.PersistentDataSize=[uint32]0;$r.RuntimeVariations[0]=$g;$r.Seekable=$false
  if($r.Segments[$r.Segments.Count-1].SamplesOffset -ne $q.newsegs[-1][0] -or $r.RuntimeVariations[0].PersistentDataSize -ne 0){throw "mk103 tail $k"}}
 $null=Add-NewAsset $x @($bid);Add-OwnMap $q.stock $x;$mkK+=$am.GetEbxEntry($q.stock).Guid}
$sw='Sound/Core/Weapons/Vehicle/Lewis/Weapons_Vehicle_Shells_Air_Wave';$n0=$script:ownChunks.Count;$null=Copy-OwnWave $sw ($mkF+'MK103_Shells_Wave');$mkK+=$am.GetEbxEntry($sw).Guid
for($i=$n0;$i -lt $script:ownChunks.Count;$i++){$trackChunks+=,$script:ownChunks[$i]}
$mkN=[OwnRt]::Run($mkP.Objects);foreach($g in $mkK){$null=[OwnRt]::Map.Remove($g)}
if($mkN -lt 10 -or @([OwnRt]::Refs($mkP.Objects)|?{$mkK -contains $_}).Count){throw "mk103 patch $mkN"}
# a 30 mm gun is louder than the 20 mm aircraft cannon (110). Output gain has no audible effect, the level is the patch loudness
$mk1=@($mkP.Objects|?{$_.GetType().Name -eq 'FlatOutputNodeData' -and "$($_.OutputName)" -eq 'Flat'});if($mk1.Count -ne 1){throw "mk103 1p outputs $($mk1.Count)"};$mkG=$mkP.RootObject.Loudness;if($mkG -ne 110){throw 'mk103 loudness'};$mkP.RootObject.Loudness=[single]113
$null=Add-NewAsset $mkP @($bid);$mkR=[FrostySdk.IO.EbxImportReference]::new();$mkR.FileGuid=$mkP.FileGuid;$mkR.ClassGuid=$mkP.RootInstanceGuid
"MK 103 sound: own patch, $mkN wave references, loudness $mkG -> $($mkP.RootObject.Loudness)"
$fire=@{}
foreach($f in @('AA_Prototype_Firing','MK103_AA_Firing',2),@('FT-17/FRA_FT-17_37mm_CA_Firing','Kugel_CA_Firing',2),@('LMG_Firing_FT-17','MG34_Firing',0)){
 $fb='Gameplay/Vehicles/common/WeaponData/'+$f[0];$fx=Copy-Ebx $fb ('Gameplay/Vehicles/Custom_Kugel/'+$f[1]);$h=0
 foreach($obj in $fx.Objects){if($obj.GetType().Name -eq 'FiringFunctionData'){foreach($l in $obj.FireEffects1p,$obj.FireEffects3p){
  if($f[1] -eq 'MG34_Firing' -and !$zm_done){$obj.Shot.SpawnVisualAtWeaponBone=$true;$zm_r=$obj.FireLogic.Recoil;foreach($zm_p in 'MaxRecoilAngleX','MinRecoilAngleX','MaxRecoilAngleY','MinRecoilAngleY','MaxRecoilAngleZ','MinRecoilAngleZ'){$zm_r.$zm_p=0;if($obj.FireLogic.Recoil.$zm_p -ne 0){throw 'mg recoil'}};if(!$obj.Shot.SpawnVisualAtWeaponBone){throw 'mg visual'};foreach($zm_e in $obj.FireEffects1p){$zm_e.Offset.x=0;$zm_e.Offset.y=.03;$zm_e.Offset.z=.15};if($obj.FireEffects1p.Count -ne 2 -or $obj.FireEffects1p[1].Offset.z -ne [single]0.15){throw 'mg effects'};$zm_done=$true}
  for($i=$l.Count-1;$i -ge 0;$i--){if($am.GetEbxEntry($l[$i].Effect.External.FileGuid).Name -like '*ShellEjection*'){$l.RemoveAt($i);$h++}}}}}
 if($h -ne $f[2]){throw "shell $($f[0]) $h"}
 if($f[1] -eq 'MK103_AA_Firing'){
  # stock anti-air gun data (proximity fuse, air burst, materials) with the agreed Kugelblitz numbers.
  # effects and sounds that only exist in some maps are replaced by ones that are always loaded
  $ka_h=$am.GetEbx('Gameplay/Vehicles/common/WeaponData/FT-17/FRA_FT-17_37mm_HE_Firing');$ka_n=0
  foreach($obj in $fx.Objects){
   if($obj.GetType().Name -eq 'FiringFunctionData'){
    if($obj.FireLogic.RateOfFire -ne 200 -or $obj.Shot.InitialSpeed.z -ne 200 -or $obj.Shot.InitialSpeedScaleByPitch.Count -ne 13 -or $obj.Ammo.MagazineCapacity -ne -1 -or $obj.FireLogic.FireInputAction -ne 1018135856){throw 'aa fire donor'}
    $obj.FireLogic.RateOfFire=450;$obj.Shot.InitialSpeed.z=300;$obj.Shot.InitialSpeedScaleByPitch.Clear();$obj.Shot.SpawnVisualAtWeaponBone=$true
    $obj.OverHeat.HeatPerBullet=[single]0.0267;$obj.Sound=[FrostySdk.Ebx.PointerRef]::new($mkR);if($obj.Sound.External.FileGuid -ne $mkP.FileGuid){throw 'gun sound'}
    # shooter's kick per shot: the stock 20 mm Becker of the Char 2C
    $kr=@($am.GetEbx('Xpack1/Gameplay/Vehicles/common/WeaponData/Char2c_Becker_Firing').Objects|?{$_.GetType().Name -eq 'FiringFunctionData'})[0].FireLogic.Recoil;foreach($q in 'MaxRecoilAngleX','MinRecoilAngleX','MaxRecoilAngleY','MinRecoilAngleY','MaxRecoilAngleZ','MinRecoilAngleZ','RecoilFollowsDispersion'){$obj.FireLogic.Recoil.$q=$kr.$q};if([Math]::Abs($obj.FireLogic.Recoil.MaxRecoilAngleX+.4) -gt .001){throw 'gun kick'}
    foreach($ka_p in @($obj.FireEffects1p,'1P'),@($obj.FireEffects3p,'3P')){if($ka_p[0].Count -ne 1){throw 'aa flash'};$e=$ka_p[0][0];$e.Effect=New-Ref $am.GetEbx('FX/Weapons/MuzzleFlashes/FX_Muzz_Airplane_HMG_'+$ka_p[1]);$e.Offset.x=0;$e.Offset.y=0;$e.Offset.z=[single]0.05;$e.UpdateTransform=$false;if($e.UpdateTransform -or $ka_p[0][0].UpdateTransform){throw 'aa flash follows the barrels'}}
    $obj.OverHeat.OverHeatEffect.Offset.x=0;$obj.OverHeat.OverHeatEffect.Offset.y=0;$obj.OverHeat.OverHeatEffect.Offset.z=0
    if($obj.FireLogic.RateOfFire -ne 450 -or $obj.Shot.InitialSpeed.z -ne 300 -or $obj.Shot.InitialSpeedScaleByPitch.Count -or [Math]::Abs($obj.OverHeat.HeatPerBullet-.0267) -gt .0001 -or !$obj.Shot.SpawnVisualAtWeaponBone){throw "aa fire $($obj.FireLogic.RateOfFire) $($obj.Shot.InitialSpeed.z) $($obj.Shot.InitialSpeedScaleByPitch.Count) $($obj.OverHeat.HeatPerBullet) $($obj.Shot.SpawnVisualAtWeaponBone)"};$ka_n++}
   if($obj.GetType().Name -eq 'BulletEntityData'){
    $ka_d=$obj.Explosion.Internal;$ka_e=$obj.DudExplosion.Internal
    if($obj.TimeToLive -ne 1.5 -or $obj.VehicleDetonationRadius -ne 1 -or !$obj.DetonateOnTimeout -or [Math]::Abs($obj.TimeToArmExplosion-1.4) -gt .001 -or $ka_d.BlastDamage -ne 100 -or $ka_d.InnerBlastRadius -ne 6 -or $ka_d.BlastRadius -ne 12 -or $ka_e.BlastRadius -ne 2.5){throw 'aa shell donor'}
    $obj.TimeToLive=[single]1.2;$obj.TimeToArmExplosion=[single]1.1;$obj.StartDamage=40;$obj.EndDamage=40
    if($ka_e.BlastDamage -ne [single]16.7){throw "aa dud donor"};$ka_e.BlastDamage=[single]23;$ka_d.BlastDamage=65;$ka_d.InnerBlastRadius=3;$ka_d.BlastRadius=6
    $obj.FlyBySound=New-Ref $am.GetEbx('Sound/Core/Projectiles/Flybys/Shells/Projectiles_Flybys_Shells_Cannon_S')
    if([Math]::Abs($obj.TimeToLive-1.2) -gt .001 -or $obj.StartDamage -ne 40 -or $obj.Explosion.Internal.BlastDamage -ne 65 -or $obj.Explosion.Internal.BlastRadius -ne 6 -or $ka_e.BlastDamage -ne [single]23){throw 'aa shell'};$ka_n+=10}}
  if($ka_n -ne 11){throw "aa data $ka_n"};$script:xa_he=$fx}
 if($f[1] -eq 'MG34_Firing'){$m1n=0;foreach($obj in $fx.Objects){if($obj.GetType().Name -eq 'FiringFunctionData'){$obj.Sound=New-Ref $script:mg1pSpc;$m1n++}};if($m1n -ne 1){throw 'coax 1p sound'}}
 $null=Add-NewAsset $fx @($bid)
 $in9=$fx.RootObject.Data.Internal;if($in9.GetType().Name -ne 'WeaponFiringData'){throw 'inner firing data'}
 $ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$fx.FileGuid;$ir.ClassGuid=$in9.GetInstanceGuid().ExportedGuid
 if($f[1] -eq 'MK103_AA_Firing'){$fire[$ka_h.FileGuid]=@($ir,$ka_h.RootObject.Data.Internal.GetInstanceGuid().ExportedGuid)}else{$fire[$am.GetEbxEntry($fb).Guid]=@($ir,$in9.GetInstanceGuid().ExportedGuid)}
}
$silent9=New-Wave 'Shift_Wave' 'Silent_Wave' 'Silent' $smeta.Silent
$hiFi=$wb+'Shared/HiFi/Weapons_Shared_HiFi_57mm_Cannon_Wave'
$horn='Sound/Core/Vehicles/Land/RUS_ArmoredTrain/RUS_ArmoredTrain_Intro_Horn'
if($am.GetEbx($horn+'_Wave').RootObject.ChannelCount -ne 2){throw 'horn channels'}
function Clear-Damping($o){
 # nothing on the Tiger itself may muffle its own guns
 foreach($f in 'HFDampingDistance','HFDampingObstruction'){$v=$o.$f;$v.UnconnectedValue=0;$o.$f=$v}
 $o.HFDampingOcclusion=0
 if($o.GetType().Name -eq 'ObjectOutputNodeData'){$o.HFDampingAngle=0}
 if($o.HFDampingDistance.UnconnectedValue -ne 0 -or $o.HFDampingObstruction.UnconnectedValue -ne 0){throw 'damping'}
}
function New-Shot($to,$file,$loud,$gain){
 $w=New-WeaponWave $hiFi ($to+'_Wave') $file $false
 $s=Copy-Ebx $horn ($td+$to);$r=$s.RootObject;$r.Loudness=$loud;$r.Radius=2;$h=0
 $r.ReferencedData[0].SoundData=New-Ref $w
 foreach($o in $s.Objects){
  $k=$o.GetType().Name
  if($k -like '*OutputNodeData'){$o.Gain=$gain}
  if($k -eq 'SamplerNodeData'){$o.Wave=New-Ref $w;$h++}
  if($k -eq 'FlatOutputNodeData'){foreach($p in $o.AttenuationCurve.Points){$p.X=[single]($p.X*.15);$p.K=[single]($p.K/.15)};Clear-Damping $o;$h++}
  if($k -eq 'ObjectOutputNodeData'){foreach($p in $o.AttenuationCurve.Points){$p.X=[single]([Math]::Max(0,$p.X)*.15);$p.K=[single]($p.K/.15)};Clear-Damping $o;$h++}
 }
 if($h -ne 3){throw "shot patch $to"}
 $null=Add-NewAsset $s @($bid);return $s
}
$tailMg=New-Shot 'MG34_Tail' 'MgTail' 40 -96   
$smokeFire=New-Shot 'Smoke_Launch' 'SmokeFire' 103 6
$smk='Sound/Core/Vehicles/Land/GBR_MarkV/GBR_MarkV_Smolder';$smw='Sound/Core/Vehicles/Land/GBR_MarkV/GBR_MarkV_Health_Smolder_Wave'
$lw=Copy-Ebx $smw ($td+'MG34_Loop_Wave');$lr=$lw.RootObject
$ld=[IO.File]::ReadAllBytes("$dir\sound\MgLoop.chunk")
if($lr.Chunks.Count -ne 1 -or $lr.Chunks[0].ChunkSize -ne $ld.Length){throw 'loop size'}
$lid=$am.AddChunk($ld,$null,$null,[int[]]@($bid));$trackChunks+=,@($lid,[uint32](Get-Hash32 ($td+'MG34_Loop_Wave')))
$lc=$lr.Chunks[0];$lc.ChunkId=$lid;$lr.Chunks[0]=$lc
$null=Add-NewAsset $lw @($bid)
$loopMg=Copy-Ebx $smk ($td+'MG34_Loop');$loopMg.RootObject.Loudness=105;$loopMg.RootObject.DopplerFactor=0;$lh=0
$smg=$am.GetEbxEntry($smw).Guid
foreach($q in $loopMg.RootObject.ReferencedData){$q.SoundData=New-Ref $(if($q.SoundData.External.FileGuid -eq $smg){$lw}else{$silent9})}
foreach($o in $loopMg.Objects){
 switch($o.GetType().Name){
  'SamplerNodeData'{$o.Wave=New-Ref $(if($o.Looping){$lw}else{$silent9});$lh++}
  'LfoNodeData'{if($o.Max -lt 2){$o.Min=1;$o.Max=1;$lh++}}
  'ScaleClampNodeData'{foreach($f in 'OutMin','OutMax'){$v=$o.$f;$v.UnconnectedValue=$(if($o.OutMax.UnconnectedValue -gt 100){24000}else{1});$o.$f=$v};$lh++}
  'AdsrNodeData'{$v=$o.A;$v.UnconnectedValue=.001;$o.A=$v;$v=$o.R;$v.UnconnectedValue=.012;$o.R=$v;$lh++}
  'ObjectOutputNodeData'{$o.MinDistance=3;$o.Gain=16.5;foreach($p in $o.AttenuationCurve.Points){$p.X=[single]($p.X*8);$p.K=[single]($p.K/8)};Clear-Damping $o;$lh++}
 }
}
"mg loop nodes=$lh"
if($lh -ne 8){throw 'mg loop graph'}
# the old single recording stays wired but silent: the stock path above plays the gun
foreach($o in $loopMg.Objects){if($o.GetType().Name -like '*OutputNodeData'){$o.Gain=-96;foreach($p in $o.AttenuationCurve.Points){$p.Y=[single]-96;$p.K=[single]0}}};$loopMg.RootObject.Loudness=40
$null=Add-NewAsset $loopMg @($bid)
$waves=@{}
foreach($n in 'Idle','Low_RPM','High_RPM','Tracks_Close'){$waves[$am.GetEbxEntry($sd+$n+'_Wave').Guid]=New-Wave ($n+'_Wave') ($n+'_Wave') $n 0}
foreach($n in 'Start','Stop'){$waves[$am.GetEbxEntry($sd+$n+'_Wave').Guid]=New-Wave ($n+'_Wave') ($n+'_Wave') $n $smeta.$n}
$silent=$silent9
foreach($n in 'Shift','PipeAttack'){$waves[$am.GetEbxEntry($sd+$n+'_Wave').Guid]=$silent}
$eng=Copy-Ebx ($sd+'Engine') ($td+'Engine')
$wr=0;$ws=0;$wl=0;$env=0
foreach($q in $eng.RootObject.ReferencedData){$g=$q.SoundData.External.FileGuid;if($waves.ContainsKey($g)){$q.SoundData=New-Ref $waves[$g];$wr++}}
foreach($obj in $eng.Objects){
 $k=$obj.GetType().Name
 if($k -eq 'SamplerNodeData' -and $obj.Wave.External -and $waves.ContainsKey($obj.Wave.External.FileGuid)){$obj.Wave=New-Ref $waves[$obj.Wave.External.FileGuid];$ws++}
 if($k -eq 'WaveSwitcherNodeData'){for($i=0;$i -lt $obj.Waves.Count;$i++){$g=$obj.Waves[$i].External.FileGuid;if($waves.ContainsKey($g)){$obj.Waves[$i]=New-Ref $waves[$g];$wl++}}}
 if($k -eq 'AudioEnvelopeNodeData' -and $obj.Envelope.Points[$obj.Envelope.Points.Count-1].Point.x -gt 1400){
  # gentler pitch rise: the Tiger loops already carry their own engine speed
  foreach($pt in $obj.Envelope.Points){$pt.Point.y=[single](1+($pt.Point.y-1)*.45)};$env++
 }
}
"audio refs=$wr samplers=$ws switch=$wl env=$env lastpitch=$(($eng.Objects|?{$_.GetType().Name -eq 'AudioEnvelopeNodeData'}|%{$_.Envelope.Points[$_.Envelope.Points.Count-1].Point.y}) -join ',')"
if($wr -ne 8 -or $ws -ne 6 -or $wl -ne 2 -or $env -ne 3){throw 'audio graph'}
if(@($eng.Objects).Count -ne 417){throw "Kugel_Engine pre-add objects=$(@($eng.Objects).Count) expected 417"}
Add-NewAsset $eng @($bid)
$sfab=Copy-Ebx ($sd+'Prefab') ($td+'Prefab');$sn=0
foreach($obj in $sfab.Objects){if($obj.GetType().Name -eq 'SoundEntityData' -and $obj.Sound.External.FileGuid -eq $am.GetEbxEntry($sd+'Engine').Guid){$obj.Sound=New-Ref $eng;$sn++}}
if($sn -ne 1){throw 'audio prefab'}
function Get-Id32([string]$str){$h=[long]5381;foreach($ch in $str.ToCharArray()){$h=(($h*33) -bxor [int]$ch) -band 4294967295L};return [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$h),0)}
$ifc=$sfab.RootObject.Interface.Internal
$startId=230748069;$xfId=-2024647575;$ids9=@{}
$ip=[FrostySdk.Ebx.PointerRef]::new([object]$ifc)
function Get-Fab{$t=$am.GetEbx($sd+'Prefab');if([object]::ReferenceEquals($t.RootObject,$sfab.RootObject)){throw 'shared prefab instance'};return $t}
function Add-Ent($e){$e.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$sfab.AddObject($e,$false);$p=[FrostySdk.Ebx.PointerRef]::new([object]$e);$sfab.RootObject.Objects.Add($p);return $p}
function Get-Ent($t){$x=@($t.Objects|?{$_.GetType().Name -eq 'SoundEntityData' -and $am.GetEbxEntry($_.Sound.External.FileGuid).Name -like '*Smolder*'});if($x.Count -ne 1){throw 'smolder entity'};return $x[0]}
function Add-EvId($src,$ev,$dst,$id){
 $t=Get-Fab;$q=@($t.RootObject.EventConnections|?{$_.TargetType.ToString() -like '*_Client'})[0]
 $q.Source=$src;$q.Target=$dst;$q.SourceEvent.Id=(Get-Id32 $ev);$q.TargetEvent.Id=[int]$id;$q.TargetEvent.Name='0x{0:x8}' -f [int]$id;$sfab.RootObject.EventConnections.Add($q)
}
function Add-Ev($src,$ev,$dst,$in){Add-EvId $src $ev $dst (Get-Id32 $in)}
function Add-Prop($src,$f,$dst,$g){
 $t=Get-Fab;$e=Get-Ent $t;$q=@($t.RootObject.PropertyConnections|?{[object]::ReferenceEquals($_.Target.Internal,$e) -and $_.TargetFieldId -eq $xfId})
 if($q.Count -ne 1 -or $q[0].Flags -ne 2){throw 'property template'}
 $q=$q[0];$q.Source=$src;$q.Target=$dst;$q.SourceFieldId=(Get-Id32 $f);$q.TargetFieldId=(Get-Id32 $g);$sfab.RootObject.PropertyConnections.Add($q)
}
foreach($n in 'KugelGunFire','KugelMgFire','KugelSmokeFire','KugelMineEject'){$ev=(Get-Fab).RootObject.Interface.Internal.InputEvents[0];$ev.Id=(Get-Id32 $n);$ifc.InputEvents.Add($ev);$ids9[$n]=$ev.Id}
# every shot kicks one tube, in turn: event switch as in the stock MAS boat sound prefab, outputs leave the prefab as in the stock ProjectileHide prefab
$ksw=@($am.GetEbx('Sound/Core/Vehicles/Sea/ITA_MAS/ITA_MAS_Sound_Prefab',$true).Objects|?{$_.GetType().Name -eq 'EventSwitchEntityData'});if($ksw.Count -ne 1 -or $ksw[0].OutEvents -ne 2 -or !$ksw[0].AutoIncrement -or "$($ksw[0].Realm)" -ne 'Realm_Client'){throw 'event switch'}
$kswP=Add-Ent $ksw[0];Add-EvId $ip 'KugelGunFire' $kswP (Get-Id32 'In');$kn=0
foreach($q in @('Out0','KugelKickR'),@('Out1','KugelKickL')){$ev=(Get-Fab).RootObject.Interface.Internal.InputEvents[0];$ev.Id=(Get-Id32 $q[1]);$ifc.OutputEvents.Add($ev);Add-EvId $kswP $q[0] $ip (Get-Id32 $q[1]);$kn++}
if((Get-Id32 'Out0') -ne 2089011355 -or (Get-Id32 'Out1') -ne 2089011354 -or (Get-Id32 'In') -ne 5862146 -or $ifc.OutputEvents.Count -lt 2){throw 'switch ids'};"barrel switch: $kn outputs"
$fd=@((Get-Fab).RootObject.Interface.Internal.Fields|?{$_.Id -eq 478254040});if($fd.Count -ne 1){throw 'locator field'}
$fd[0].Id=(Get-Id32 'KugelGunTransform');$ifc.Fields.Add($fd[0])
$sp=@{}
$mineSoundPath='Xpack2/Sound/Core/Vehicles/Land/RU_PutilovGarford/RU_PutilovGarford_Hatch_OpenClose_Eject'
$mineSound=$am.GetEbx($mineSoundPath);if(!$mineSound){throw 'eject sound'}
foreach($pr9 in @('loop',$loopMg),@('tail',$tailMg),@('smoke',$smokeFire),@('mine',$mineSound)){$e=Get-Ent (Get-Fab);$e.Sound=New-Ref $pr9[1];$sp[$pr9[0]]=Add-Ent $e;Add-Prop $ip 'KugelGunTransform' $sp[$pr9[0]] 'Transform'}
# held-fire latch: every shot re-arms the timer, the loop stops once shots cease
$vx=$am.GetEbx($name);$be=$null;$ce=$null;$de=$null
foreach($o in $vx.Objects){
 try{$k=$o.GetType().Name}catch{continue}
 if($k -eq 'BoolEntityData' -and !$be -and $o.Realm.ToString() -eq 'Realm_Client' -and !$o.DefaultValue){$be=$o}
 if($k -eq 'CompareBoolEntityData' -and !$ce -and $o.Realm.ToString() -eq 'Realm_Client' -and !$o.TriggerOnStart -and $o.TriggerOnPropertyChange){$ce=$o}
 if($k -eq 'DelayEntityData' -and !$de -and $o.Realm.ToString() -eq 'Realm_Client' -and !$o.AutoStart -and !$o.RunOnce){$de=$o}
}
if(!$be -or !$ce -or !$de){throw 'latch templates'}
$de.Delay=0.12;if([Math]::Abs($de.Delay-0.12) -gt .001){throw 'latch delay'}
$bp=Add-Ent $be;$cp=Add-Ent $ce;$dp=Add-Ent $de
Add-Ev $ip 'KugelMgFire' $bp 'SetTrue'
Add-Ev $ip 'KugelMgFire' $dp 'Restart'
Add-Ev $dp 'Out' $bp 'SetFalse'
Add-Prop $bp 'Value' $cp 'Bool'
Add-Ev $cp 'OnTrue' $sp.loop 'Start'
Add-Ev $cp 'OnFalse' $sp.loop 'Stop'
Add-Ev $cp 'OnFalse' $sp.tail 'Start'
# the launcher reports every shot: one latch so the four-pop recording starts once per salvo
$vx5=$am.GetEbx($name);$be5=$null;$ce5=$null;$de5=$null
foreach($o in $vx5.Objects){
 try{$k=$o.GetType().Name}catch{continue}
 if($k -eq 'BoolEntityData' -and !$be5 -and $o.Realm.ToString() -eq 'Realm_Client' -and !$o.DefaultValue){$be5=$o}
 if($k -eq 'CompareBoolEntityData' -and !$ce5 -and $o.Realm.ToString() -eq 'Realm_Client' -and !$o.TriggerOnStart -and $o.TriggerOnPropertyChange){$ce5=$o}
 if($k -eq 'DelayEntityData' -and !$de5 -and $o.Realm.ToString() -eq 'Realm_Client' -and !$o.AutoStart -and !$o.RunOnce){$de5=$o}
}
if(!$be5 -or !$ce5 -or !$de5 -or [object]::ReferenceEquals($be5,$be) -or [object]::ReferenceEquals($de5,$de)){throw 'smoke latch'}
$de5.Delay=1
$bp5=Add-Ent $be5;$cp5=Add-Ent $ce5;$dp5=Add-Ent $de5
Add-Ev $ip 'KugelSmokeFire' $bp5 'SetTrue'
Add-Ev $ip 'KugelSmokeFire' $dp5 'Restart'
Add-Ev $dp5 'Out' $bp5 'SetFalse'
Add-Prop $bp5 'Value' $cp5 'Bool'
Add-Ev $cp5 'OnTrue' $sp.smoke 'Start'
# One mechanical open/eject and close cycle per salvo. Use a fresh donor timer.
$mineClose=$null
foreach($o in $am.GetEbx($name).Objects){
 if($o -is [FrostySdk.Ebx.DelayEntityData] -and "$($o.Realm)" -eq 'Realm_Client' -and !$o.AutoStart -and !$o.RunOnce){$mineClose=$o;break}
}
if(!$mineClose -or [object]::ReferenceEquals($mineClose,$de5) -or [object]::ReferenceEquals($mineClose,$de)){throw 'Kugel independent eject timer'}
$mineClose.Delay=[single]0.75
$mineTimer=Add-Ent $mineClose
Add-EvId $ip 'KugelMineEject' $sp.mine (-479297448)
Add-Ev $ip 'KugelMineEject' $mineTimer 'Restart'
Add-EvId $mineTimer 'Out' $sp.mine 1124342266
# the 30 mm gun is heard through its own weapon sound (see above), never through this prefab
