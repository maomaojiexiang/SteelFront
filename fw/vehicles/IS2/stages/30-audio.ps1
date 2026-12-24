# engine, gun and turret audio, firing data
# v0.9 Tiger engine audio; Renault assets stay untouched
$sd='Sound/Core/Vehicles/Land/FRA_Renault_FT-17/FRA_Renault_FT-17_'
$td='Sound/Core/Vehicles/Land/Custom_IS2/IS2_'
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
foreach($o in $m1P.Objects){if($o.GetType().Name -eq 'FlatOutputNodeData' -and "$($o.OutputName)" -eq '1p'){if($o.Gain -ne 6){throw 'mg 1p gain'};$o.Gain=12;$m1h++}}
if($m1h -ne 1){throw 'mg 1p output'}
$null=Add-NewAsset $m1P @($bid);$m1Spc.RootObject.Sound=New-Ref $m1P;$null=Add-NewAsset $m1Spc @($bid);$script:mg1pSpc=$m1Spc
# the same patch with the shooter output silent: the DShK brings its own recordings
$m0Spc=Copy-Ebx 'Sound/Core/Weapons/Vehicle/Lewis/Weapons_Vehicle_Lewis_MarkV_SPC' ($td+'Mute_1p_SPC')
$m0P=Copy-Ebx $am.GetEbxEntry($m0Spc.RootObject.Sound.External.FileGuid).Name ($td+'Mute_1p_Patch');$m0h=0
foreach($o in $m0P.Objects){if($o.GetType().Name -eq 'FlatOutputNodeData' -and "$($o.OutputName)" -eq '1p'){$o.Gain=-96;$m0h++}}
if($m0h -ne 1){throw 'mute 1p output'}
$null=Add-NewAsset $m0P @($bid);$m0Spc.RootObject.Sound=New-Ref $m0P;$null=Add-NewAsset $m0Spc @($bid);$script:muteSpc=$m0Spc
# Distinct actions in the private IS-2 input mapping. ConceptFire stays native on the full rack and DT.
$script:D25Actions=@{1=871087124;2=871087125;3=1018135856}
function Set-D25TRack($fx,$row){
  $fn=@($fx.Objects|Where-Object {$_ -is [FrostySdk.Ebx.FiringFunctionData]})
  if($fn.Count -ne 1){throw 'D25T function'}
  $ff=$fn[0];$bullet=$ff.Shot.ProjectileData.Internal
  $blast=$bullet.Explosion.Internal
  if(!$blast -or $bullet.TimeToLive -lt 1 -or $ff.Ammo.MagazineCapacity -ne 5 -or $ff.Ammo.NumberOfMagazines -ne -1){throw 'D25T donor'}
  if($ff.FireLogic.FireInputAction -ne 1018135856){throw 'D25 fire donor'}
  $ff.FireLogic.FireInputAction=[uint32]$script:D25Actions[$row[0]]
  $ff.Ammo.MagazineCapacity=3
  $ff.Ammo.AutoReplenishDelay=0
  $ff.Ammo.AutoReplenishWhenInactive=$true
  $arr=$ff.FireLogic.ReloadInfoArray
  $round=$arr[0];$round.ReloadTime=6;$arr[0]=$round
  $ff.FireLogic.BoltAction.TriggerBoltActionWhenOutOfAmmo=$false
  # the Renault's 2 s bolt action held back the first pack, which put the rack 2 s behind the charge switches
  if($ff.FireLogic.BoltAction.BoltActionTime -ne 2){throw 'D25 bolt donor'}
  $ff.FireLogic.BoltAction.BoltActionTime=[single]0.05
  $ff.Shot.InitialSpeed.z=$row[1]
  $atData=$am.GetEbx('Gameplay/Vehicles/common/WeaponData/MarkV/GBR_MarkV_Sponson_Firing_AT')
  $atBullet=@($atData.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BulletEntityData]})[0]
  $bullet.MaterialPair=$atBullet.MaterialPair
  $bullet.StartDamage=$row[2];$bullet.EndDamage=$row[2];$bullet.Drag=[single]0.003
  $blast.BlastDamage=$row[3];$blast.InnerBlastRadius=$row[4];$blast.BlastRadius=$row[5]
  if($bullet.MaterialPair.Packed -ne 1007714304 -or $ff.Shot.ProjectileData.Internal.StartDamage -ne $row[2]){throw 'D25T live shell'}
}
$fire=@{}
foreach($f in @('FT-17/FRA_FT-17_37mm_HE_Firing','D25T_HE_Firing',2),@('FT-17/FRA_FT-17_37mm_CA_Firing','IS2_CA_Firing',2),@('LMG_Firing_FT-17','DT_Firing',0)){
 $fb='Gameplay/Vehicles/common/WeaponData/'+$f[0];$fx=Copy-Ebx $fb ('Gameplay/Vehicles/Custom_IS2/'+$f[1]);$h=0
 foreach($obj in $fx.Objects){if($obj.GetType().Name -eq 'FiringFunctionData'){foreach($l in $obj.FireEffects1p,$obj.FireEffects3p){
  if($f[1] -eq 'DT_Firing' -and !$zm_done){$obj.Shot.SpawnVisualAtWeaponBone=$true;$zm_r=$obj.FireLogic.Recoil;foreach($zm_p in 'MaxRecoilAngleX','MinRecoilAngleX','MaxRecoilAngleY','MinRecoilAngleY','MaxRecoilAngleZ','MinRecoilAngleZ'){$zm_r.$zm_p=0;if($obj.FireLogic.Recoil.$zm_p -ne 0){throw 'mg recoil'}};if(!$obj.Shot.SpawnVisualAtWeaponBone){throw 'mg visual'};foreach($zm_e in $obj.FireEffects1p){$zm_e.Offset.x=0;$zm_e.Offset.y=.03;$zm_e.Offset.z=.15};if($obj.FireEffects1p.Count -ne 2 -or $obj.FireEffects1p[1].Offset.z -ne [single]0.15){throw 'mg effects'};$zm_done=$true}
  for($i=$l.Count-1;$i -ge 0;$i--){if($am.GetEbxEntry($l[$i].Effect.External.FileGuid).Name -like '*ShellEjection*'){$l.RemoveAt($i);$h++}}}}}
 if($h -ne $f[2]){throw "shell $($f[0]) $h"}
 if($f[1] -eq 'D25T_HE_Firing'){
  Set-D25TRack $fx @(3,480,750,200,4,8.5)
 }
 if($f[1] -eq 'DT_Firing'){$m1n=0;foreach($obj in $fx.Objects){if($obj.GetType().Name -eq 'FiringFunctionData'){$obj.Sound=New-Ref $script:mg1pSpc;$m1n++}};if($m1n -ne 1){throw 'coax 1p sound'}}
 $null=Add-NewAsset $fx @($bid)
 $in9=$fx.RootObject.Data.Internal;if($in9.GetType().Name -ne 'WeaponFiringData'){throw 'inner firing data'}
 $ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$fx.FileGuid;$ir.ClassGuid=$in9.GetInstanceGuid().ExportedGuid
 $fire[$am.GetEbxEntry($fb).Guid]=@($ir,$in9.GetInstanceGuid().ExportedGuid)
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
$shotGun=New-Shot 'D25T_HE_Shot' 'Gun' 114 11
$tailMg=New-Shot 'DT_Tail' 'MgTail' 105 16.5   
$smokeFire=New-Shot 'Smoke_Launch' 'SmokeFire' 103 6
$dshkIn=New-Shot 'DShK_In' 'Dshk1p' 108 9
$dshkOut=New-Shot 'DShK_Out' 'Dshk3p' 110 10
$smk='Sound/Core/Vehicles/Land/GBR_MarkV/GBR_MarkV_Smolder';$smw='Sound/Core/Vehicles/Land/GBR_MarkV/GBR_MarkV_Health_Smolder_Wave'
$lw=Copy-Ebx $smw ($td+'DT_Loop_Wave');$lr=$lw.RootObject
$ld=[IO.File]::ReadAllBytes("$dir\sound\MgLoop.chunk")
if($lr.Chunks.Count -ne 1 -or $lr.Chunks[0].ChunkSize -ne $ld.Length){throw 'loop size'}
$lid=$am.AddChunk($ld,$null,$null,[int[]]@($bid));$trackChunks+=,@($lid,[uint32](Get-Hash32 ($td+'DT_Loop_Wave')))
$lc=$lr.Chunks[0];$lc.ChunkId=$lid;$lr.Chunks[0]=$lc
$null=Add-NewAsset $lw @($bid)
$loopMg=Copy-Ebx $smk ($td+'DT_Loop');$loopMg.RootObject.Loudness=105;$loopMg.RootObject.DopplerFactor=0;$lh=0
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
$split=0
foreach($obj in $eng.Objects){
 if($obj.GetType().Name -ne 'SamplerNodeData'){continue}
 $og="$($obj.GetInstanceGuid().ExportedGuid)"
 if($og -eq 'bada2c21-cd09-4a6a-aa04-11d32ea85e65'){
  $obj.Wave=New-Ref $waves[$am.GetEbxEntry($sd+'Start_Wave').Guid]
  $obj.Trigger.ValueIndex=97;$obj.Delay.UnconnectedValue=[single]0
  $obj.Amplitude.ValueIndex=0;$obj.Amplitude.UnconnectedValue=[single]0.7
  $obj.LeadOut=[single]1;$split++
 } elseif($og -eq '8706737a-4c7b-4879-bcc4-4ba54aade3a6'){
  $obj.Wave=New-Ref $waves[$am.GetEbxEntry($sd+'Stop_Wave').Guid]
  $obj.ExternalWave.ValueIndex=0;$obj.Trigger.ValueIndex=98;$split++
 }
}
if($split -ne 2){throw "start/stop split $split"}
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
function Add-Ev($src,$ev,$dst,$in){
 $t=Get-Fab;$q=@($t.RootObject.EventConnections|?{$_.TargetType.ToString() -like '*_Client'})[0]
 $q.Source=$src;$q.Target=$dst;$q.SourceEvent.Id=(Get-Id32 $ev);$q.TargetEvent.Id=(Get-Id32 $in);$sfab.RootObject.EventConnections.Add($q)
}
function Add-Prop($src,$f,$dst,$g){
 $t=Get-Fab;$e=Get-Ent $t;$q=@($t.RootObject.PropertyConnections|?{[object]::ReferenceEquals($_.Target.Internal,$e) -and $_.TargetFieldId -eq $xfId})
 if($q.Count -ne 1 -or $q[0].Flags -ne 2){throw 'property template'}
 $q=$q[0];$q.Source=$src;$q.Target=$dst;$q.SourceFieldId=(Get-Id32 $f);$q.TargetFieldId=(Get-Id32 $g);$sfab.RootObject.PropertyConnections.Add($q)
}
foreach($n in 'IS2GunFire','IS2MgFire','IS2SmokeFire','IS2DshkIn','IS2DshkOut'){$ev=(Get-Fab).RootObject.Interface.Internal.InputEvents[0];$ev.Id=(Get-Id32 $n);$ifc.InputEvents.Add($ev);$ids9[$n]=$ev.Id}
$fd=@((Get-Fab).RootObject.Interface.Internal.Fields|?{$_.Id -eq 478254040});if($fd.Count -ne 1){throw 'locator field'}
$fd[0].Id=(Get-Id32 'IS2GunTransform');$ifc.Fields.Add($fd[0])
$sp=@{}
foreach($pr9 in @('gun',$shotGun),@('loop',$loopMg),@('tail',$tailMg),@('smoke',$smokeFire),@('dshkIn',$dshkIn),@('dshkOut',$dshkOut)){$e=Get-Ent (Get-Fab);$e.Sound=New-Ref $pr9[1];$sp[$pr9[0]]=Add-Ent $e;Add-Prop $ip 'IS2GunTransform' $sp[$pr9[0]] 'Transform'}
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
Add-Ev $ip 'IS2GunFire' $sp.gun 'Start'
Add-Ev $ip 'IS2DshkIn' $sp.dshkIn 'Start'
Add-Ev $ip 'IS2DshkOut' $sp.dshkOut 'Start'
Add-Ev $ip 'IS2MgFire' $bp 'SetTrue'
Add-Ev $ip 'IS2MgFire' $dp 'Restart'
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
Add-Ev $ip 'IS2SmokeFire' $bp5 'SetTrue'
Add-Ev $ip 'IS2SmokeFire' $dp5 'Restart'
Add-Ev $dp5 'Out' $bp5 'SetFalse'
Add-Prop $bp5 'Value' $cp5 'Bool'
Add-Ev $cp5 'OnTrue' $sp.smoke 'Start'






