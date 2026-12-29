# rear gun = twin MG 81Z: own copy of the stock gunner firing, twice the rate of fire, half the heat per bullet
# (same seconds of fire before overheating, twice the bullets); the narrower traverse is set in 20-layout
$tgFn='Gameplay/Vehicles/common/WeaponData/Airplane_Gunner_HMG_Firing_GER';$tgFe=$am.GetEbxEntry($tgFn);if(!$tgFe){throw 'stock gunner firing'}
$tgW=@();foreach($o in $vehicle.Objects){try{if($o.GetType().Name -eq 'WeaponComponentData' -and "$($o.WeaponFiring.Type)" -eq 'External' -and $o.WeaponFiring.External.FileGuid -eq $tgFe.Guid){$tgW+=,$o}}catch{}}   # no pipeline: some classes have fields that differ only in case
if($tgW.Count -ne 1){throw "gunner weapon $($tgW.Count)"}
$tg=Copy-Ebx $tgFn 'Gameplay/Vehicles/Custom_Il2M/UBT_Firing'
foreach($o in $tg.Objects){if([object]::ReferenceEquals($o,$tg.RootObject)){continue};$gh=$o.GetInstanceGuid();if($gh.ExportedGuid -ne [guid]::Empty){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),[int]$gh.InternalId))}}
$tgF=@();foreach($o in $tg.Objects){if($o.GetType().Name -eq 'FiringFunctionData'){$tgF+=,$o}};$tgWF=$tg.RootObject.Data.Internal
if($tgF.Count -ne 1 -or $tgWF.GetType().Name -ne 'WeaponFiringData'){throw 'gunner firing parts'};$tgF=$tgF[0]
$tgL=$tgF.FireLogic;$tgO=$tgF.OverHeat
if($tgL.RateOfFire -ne 600 -or $tgL.RateOfFireForBurst -ne 550 -or [Math]::Abs($tgO.HeatPerBullet-.015) -gt 1e-6){throw 'stock gunner values changed'}
# single 12.7 mm UBT: stock rate (600) and stock heat
# v0.1045 rear gun 21/17 -> 15/11, because its rate of fire was doubled
$tgB=$tgF.Shot.ProjectileData.Internal;if($tgB.StartDamage -ne 21 -or $tgB.EndDamage -ne 17){throw 'rear gun bullet is not stock'};$tgB.StartDamage=[single]28;$tgB.EndDamage=[single]20
if($tgF.Shot.ProjectileData.Internal.StartDamage -ne 28){throw 'rear gun bullet write'}
if($tgF.FireLogic.RateOfFire -ne 600 -or [Math]::Abs($tgF.OverHeat.HeatPerBullet-.015) -gt 1e-6){throw "gunner firing values rof $($tgF.FireLogic.RateOfFire) heat $($tgF.OverHeat.HeatPerBullet) local $($tgO.HeatPerBullet) type $($tgO.GetType().FullName) $($tgO.GetType().IsValueType)"}
# fire effects (v0.1026): 20-layout gives the gun a barrel of its own at each muzzle, v0.1027: the barrels start on the receivers: shells at offset 0, flashes 0.75 m ahead
function TG-Dup($e){$d=[Activator]::CreateInstance($e.GetType());foreach($q in $e.GetType().GetProperties()){if($q.CanWrite -and $q.GetIndexParameters().Length -eq 0 -and !$q.Name.StartsWith('__')){$q.SetValue($d,$q.GetValue($e,$null),$null)}};return $d}
function TG-At($e,$x,$y,$z){$v=[Activator]::CreateInstance($e.Offset.GetType());$v.x=[single]$x;$v.y=[single]$y;$v.z=[single]$z;$e.Offset=$v;return $e}
# v0.1034: diagnostic v0.1033 showed that the first person list does place the shells (1 m sideways came out as 1 m) while the weapon's own position does nothing: the point they start from is 0.70 m above and 1.2 m ahead of the receivers. Taken off for shells, flashes (first person) and the shots' height
# v0.1035: back to 0, the hidden stock gun is lowered instead (20-layout); v0.1034's shift put the shells behind the gunner's head and did not move the shots

$FixY=0;$FixZ=0
foreach($ln in 'FireEffects1p','FireEffects3p'){$l=$tgF.$ln;if($l.Count -ne 3){throw "$ln has $($l.Count)"};$ns=0;$nf=0;$c=$(if($ln -eq 'FireEffects1p'){@(0,(-.10+$FixY),$FixZ)}else{@(0,.015,0)});$m=$(if($ln -eq 'FireEffects1p'){@(0,$FixY,(.76+$FixZ))}else{@(0,0,.76)})
 for($i=0;$i -lt 3;$i++){$e=TG-Dup $l[$i];if($am.GetEbxEntry($e.Effect.External.FileGuid).Name -match 'ShellEjection'){$e=TG-At $e $c[0] $c[1] $c[2];$ns++}else{$e=TG-At $e $m[0] $m[1] $m[2];$nf++};$l[$i]=$e}
 $tgF.$ln=$l;if($ns -ne 1 -or $nf -ne 2 -or @($tgF.$ln|?{[Math]::Abs($_.Offset.y-$c[1]) -lt 1e-4 -and [Math]::Abs($_.Offset.z-$c[2]) -lt 1e-4}).Count -ne 1 -or @($tgF.$ln|?{[Math]::Abs($_.Offset.y-$m[1]) -lt 1e-4 -and [Math]::Abs($_.Offset.z-$m[2]) -lt 1e-4}).Count -ne 2){throw "$ln write"}}
$sh=$tgF.Shot;$v=[Activator]::CreateInstance($sh.InitialPosition.GetType());if($sh.InitialPosition.x -or $sh.InitialPosition.y -or $sh.InitialPosition.z){throw 'stock shot position'};$v.x=[single]0;$v.y=[single]$FixY;$v.z=[single]0;$sh.InitialPosition=$v;$tgF.Shot=$sh;if([Math]::Abs($tgF.Shot.InitialPosition.y-$FixY) -gt 1e-5){throw 'shot position write'};"shots start $FixY m"
"muzzle flashes on the two barrels, shells: first person $(@($tgF.FireEffects1p|%{"($($_.Offset.x),$($_.Offset.y),$($_.Offset.z))"}) -join " ") third person $(@($tgF.FireEffects3p|%{"($($_.Offset.x),$($_.Offset.y),$($_.Offset.z))"}) -join " ")"
# wing guns: own copy of the stock 20 mm (Becker) firing data as the 23 mm: 450 a minute, two barrels in turn, 350 m/s, direct 18 (blast stays 22), overheats after about 2 s
$t20n='Gameplay/Vehicles/common/WeaponData/Airplane_20mmBecker_Firing';$t20e=$am.GetEbxEntry($t20n);$t20w=$juAll[381]
if("$($t20w.WeaponFiring.Type)" -ne 'External' -or $t20w.WeaponFiring.External.FileGuid -ne $t20e.Guid){throw '20 mm weapon'}
$t20=Copy-Ebx $t20n 'Gameplay/Vehicles/Custom_Il2M/VYA23_Firing';$t20D=$t20.RootObject.Data.Internal;if($t20D.GetType().Name -ne 'WeaponFiringData'){throw '20 mm data'}
foreach($o in $t20.Objects){if([object]::ReferenceEquals($o,$t20.RootObject)){continue};$gh=$o.GetInstanceGuid();if($gh.ExportedGuid -ne [guid]::Empty){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),[int]$gh.InternalId))}}
$t20F=@();foreach($o in $t20.Objects){if($o.GetType().Name -eq 'FiringFunctionData'){$t20F+=,$o}};if($t20F.Count -ne 1){throw '20 mm firing'};$t20F=$t20F[0];$n=0;$script:t20Z=0
foreach($ln in 'FireEffects1p','FireEffects3p'){$l=$t20F.$ln;for($i=0;$i -lt $l.Count;$i++){if($l[$i].UpdateTransform){$e=TG-Dup $l[$i];$e.UpdateTransform=$false;$l[$i]=$e;$n++}};$t20F.$ln=$l;for($i=0;$i -lt $l.Count;$i++){if([Math]::Abs($l[$i].Offset.z-.9) -lt .001){$e=TG-Dup $l[$i];$o9=$e.Offset;$o9.z=[single]0.05;$e.Offset=$o9;$l[$i]=$e;$script:t20Z++}};$t20F.$ln=$l;if(@($t20F.$ln|?{$_.UpdateTransform}).Count){throw "20 mm $ln write"}}
$l=$t20F.FireLogic;if($l.RateOfFire -ne 400 -or "$($l.FireLogicType)" -ne 'fltAutomaticFire'){throw '20 mm fire logic is not stock'};$l.RateOfFire=[single]450;if($l.RateOfFireForBurst -gt 0){$l.RateOfFireForBurst=[single]450};$t20F.FireLogic=$l
$o2=$t20F.OverHeat;if([Math]::Abs($o2.HeatPerBullet-.04) -gt 1e-5){throw '20 mm heat is not stock'};$o2.HeatPerBullet=[single]0.07;$t20F.OverHeat=$o2
$sh=$t20F.Shot;$b2=$sh.ProjectileData.Internal;if($b2.GetType().Name -ne 'BulletEntityData' -or $b2.StartDamage -ne 10 -or $b2.EndDamage -ne 10 -or $sh.InitialSpeed.z -ne 250){throw '20 mm shell is not stock'}
$b2.StartDamage=[single]18;$b2.EndDamage=[single]18;$sv=$sh.InitialSpeed;$sv.z=[single]350;$sh.InitialSpeed=$sv;$t20F.Shot=$sh
if($t20F.Shot.InitialSpeed.z -ne 350 -or $t20F.Shot.ProjectileData.Internal.StartDamage -ne 18 -or $t20F.Shot.ProjectileData.Internal.Explosion.Internal.BlastDamage -ne 22 -or [Math]::Abs($t20F.OverHeat.HeatPerBullet-.07) -gt 1e-5){throw '23 mm shell write'}
if($script:t20Z -ne 4 -or @(@($t20F.FireEffects1p)+@($t20F.FireEffects3p)|?{[Math]::Abs($_.Offset.z-.05) -lt .001}).Count -ne 4){throw "20 mm flash $($script:t20Z)"};"wing guns: 4 flashes at the muzzle";if($t20F.FireLogic.RateOfFire -ne 450){throw '20 mm rate'};$null=Add-NewAsset $t20 @($bid)
$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$t20.FileGuid;$r.ClassGuid=$t20D.GetInstanceGuid().ExportedGuid;$t20w.WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($r);if($t20w.WeaponFiring.External.FileGuid -ne $t20.FileGuid){throw '20 mm firing write'}
"wing guns: 450 a minute, shell 18 + 22 at 350 m/s, two barrels in turn, $n effects stay where they were fired, heat $($t20F.OverHeat.HeatPerBullet)"
# ---- sound (v0.1024): the gun plays an own copy of the stock twin-Lewis patch (Weapons_Vehicle_Lewis_600, the scout fighters' twin guns, which the
# game keeps in vehicle bundles like ours). Its nine firing layers are War Thunder MG 81 shots laid out at 1200 rounds a minute (snd/mk81.py:
# stock chunk layout, segments, loops and loudness kept, stock Lewis release tails); the shell wave is copied as it is; overheat stays stock.
# v0.1020-1023 used a copy of the infantry LMG source patch (it also lives in the customise-screen bundle): any copy of it crashed, even unchanged (test B).
if(-not ('OwnRt' -as [type])){. "$StdRoot\fw\lib\Own.ps1"}
$tgSd="$StdRoot\PlaneTest\snd\out";$tgSj=Get-Content "$tgSd\snd.json" -Raw|ConvertFrom-Json
if($am.GetEbxEntry($tgF.Sound.External.FileGuid).Name -ne 'Sound/Core/Weapons/Vehicle/Lewis/Weapons_Vehicle_Lewis_Fire_SPC'){throw 'gunner sound is not the stock Lewis config'}
function TG-Wave($k){$q=$tgSj.$k;if(!$q){throw "mg81 wave $k not built"};$wn="Gameplay/Vehicles/Custom_Il2M/Sound/${k}_Wave";$x=Copy-Ebx $q.stock $wn;$c=$x.RootObject.Chunks
 if($c.Count -ne @($q.chunks).Count){throw "mg81 wave chunks $k"}
 for($i=0;$i -lt $c.Count;$i++){$bb=[IO.File]::ReadAllBytes("$tgSd\${k}_$i.chunk");$e=$c[$i];if($q.newsize){if($bb.Length -ne $q.newsize){throw "cannon wave size $k"};$e.ChunkSize=[uint32]$bb.Length}elseif($e.ChunkSize -ne $bb.Length){throw "mg81 wave size $k $i"}
  $id=$am.AddChunk($bb,$null,$null,[int[]]@($bid));$ce=$am.GetChunkEntry($id);$ce.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32](Get-Hash32 $wn)),0);if($ce.ModifiedEntry){$ce.ModifiedEntry.H32=$ce.H32}
  $e.ChunkId=$id;$c[$i]=$e;if($x.RootObject.Chunks[$i].ChunkId -ne $id){throw "mg81 wave chunk id $k"}}
 if($q.newsegs){$r=$x.RootObject;if($r.Segments.Count -ne $q.newsegs.Count){throw "cannon tail segments $k"}   # longer release from recorded last shots (snd/tails.py); firing part unchanged
  for($i=0;$i -lt $r.Segments.Count;$i++){$g=$r.Segments[$i];$g.SamplesOffset=[uint32]$q.newsegs[$i][0];$g.SegmentLength=[single]$q.newsegs[$i][1];$g.SeekTableOffset=[uint32]::MaxValue;$r.Segments[$i]=$g}
  $g=$r.RuntimeVariations[0];$g.PersistentDataSize=[uint32]0;$r.RuntimeVariations[0]=$g;$r.Seekable=$false
  $z=$r.Segments[$r.Segments.Count-1];if($z.SamplesOffset -ne $q.newsegs[-1][0] -or $r.RuntimeVariations[0].PersistentDataSize -ne 0){throw "cannon tail write $k"}}
 Add-NewAsset $x @($bid);Add-OwnMap $q.stock $x;$script:tgKeys+=$am.GetEbxEntry($q.stock).Guid}
$tgPo='Sound/Core/Weapons/Vehicle/Lewis/Weapons_Vehicle_Lewis_600';$tgKeys=@()
# v0.3003 rear gun: War Thunder UBT (Berezin) shots at 600 a minute (snd/ubt.py)
$tgPa=Copy-Ebx $tgPo 'Gameplay/Vehicles/Custom_Il2M/Sound/UBT_Patch'
foreach($k in 'Ub_HiFi','Ub_HiFi2','Ub_BassC1','Ub_BassC2','Ub_BassD1','Ub_BassD2','Ub_Toward','Ub_Interior','Ub_LFE'){TG-Wave $k}
$x=Copy-OwnWave 'Sound/Core/Weapons/Vehicle/Lewis/Weapons_Vehicle_Shells_Air_Wave' 'Gameplay/Vehicles/Custom_Il2M/Sound/Shells_Air_Wave';$tgKeys+=$am.GetEbxEntry('Sound/Core/Weapons/Vehicle/Lewis/Weapons_Vehicle_Shells_Air_Wave').Guid
foreach($q in $script:ownChunks){$c=$am.GetChunkEntry($q[0]);$c.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$q[1]),0);if($c.ModifiedEntry){$c.ModifiedEntry.H32=$c.H32}}
$n=[OwnRt]::Run($tgPa.Objects);foreach($g in $tgKeys){$null=[OwnRt]::Map.Remove($g)}
$left=@([OwnRt]::Refs($tgPa.Objects)|?{$tgKeys -contains $_}).Count
if($n -lt 10 -or $left){throw "mg81 rear gun patch: $n references moved, $left still on stock waves"}
$oth=@([OwnRt]::Refs($tgPa.Objects)|%{$am.GetEbxEntry($_)}|?{$_ -and $_.Type -eq 'SoundWaveAsset'}|%{$_.Name.Split('/')[-1]})
Add-NewAsset $tgPa @($bid)
$tgR2=[FrostySdk.IO.EbxImportReference]::new();$tgR2.FileGuid=$tgPa.FileGuid;$tgR2.ClassGuid=$tgPa.RootInstanceGuid;$tgF.Sound=[FrostySdk.Ebx.PointerRef]::new($tgR2)
if($tgF.Sound.External.FileGuid -ne $tgPa.FileGuid){throw 'mg81 sound write'}
"UBT sound: own twin-Lewis patch, $n wave references on 10 own waves (600 rounds a minute); stock waves left: $($oth -join ' ')"

$tgShell=$x;$tgKeys=@();$mcP=Copy-Ebx $tgPo 'Gameplay/Vehicles/Custom_Il2M/Sound/VYA23_Twin_Patch'
foreach($k in 'Vy_HiFi','Vy_HiFi2','Vy_BassC1','Vy_BassC2','Vy_BassD1','Vy_BassD2','Vy_Toward','Vy_Interior','Vy_LFE'){TG-Wave $k}
$sw='Sound/Core/Weapons/Vehicle/Lewis/Weapons_Vehicle_Shells_Air_Wave';if($tgShell.RootObject.Name.ToString() -notlike '*Shells_Air_Wave'){throw 'shell wave'};Add-OwnMap $sw $tgShell;$tgKeys+=$am.GetEbxEntry($sw).Guid
$m=[OwnRt]::Run($mcP.Objects);foreach($g in $tgKeys){$null=[OwnRt]::Map.Remove($g)};if($m -lt 10 -or @([OwnRt]::Refs($mcP.Objects)|?{$tgKeys -contains $_}).Count){throw "mg151 patch: $m references"}
$null=Add-NewAsset $mcP @($bid);if($am.GetEbxEntry($t20F.Sound.External.FileGuid).Name -ne 'Sound/Core/Weapons/Vehicle/20mm_Pom_Pom/Weapons_Vehicle_20mm_Pom_Pom_Airplane_SPC'){throw '20 mm sound is not the stock one'}
$mr=[FrostySdk.IO.EbxImportReference]::new();$mr.FileGuid=$mcP.FileGuid;$mr.ClassGuid=$mcP.RootInstanceGuid;$t20F.Sound=[FrostySdk.Ebx.PointerRef]::new($mr);if($t20F.Sound.External.FileGuid -ne $mcP.FileGuid){throw '20 mm sound write'}
$t20.Update();$am.ModifyEbx($t20.RootObject.Name.ToString(),$t20);"VYa-23 sound: own patch, $m references on 9 own waves (450 rounds a minute)"
# DIAGNOSTIC (only while Il2M\DIAG exists): unmistakable values to see in game which settings of this seat are read
if(Test-Path "$StdRoot\Il2M\DIAG"){$dg=$am.GetEbx('Gameplay/Vehicles/common/WeaponData/Airplane_20mmBecker_Firing');$dS=$null;foreach($o in $dg.Objects){if($o.GetType().Name -eq 'FiringFunctionData'){$dS=$o.Sound}}
 if(!$dS -or "$($dS.Type)" -ne 'External'){throw 'diag: 20mm sound'};$tgF.Sound=$dS;$l=$tgF.FireLogic;$l.RateOfFire=[single]300;$l.RateOfFireForBurst=[single]300;$tgF.FireLogic=$l
 if($tgF.FireLogic.RateOfFire -ne 300){throw 'diag: rate'};"DIAGNOSTIC: gunner sound = 20 mm Becker ($($am.GetEbxEntry($dS.External.FileGuid).Name)), rate 300"}
$null=Add-NewAsset $tg @($bid)
$tgR=[FrostySdk.IO.EbxImportReference]::new();$tgR.FileGuid=$tg.FileGuid;$tgR.ClassGuid=$tgWF.GetInstanceGuid().ExportedGuid;$tgW[0].WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($tgR)
if($tgW[0].WeaponFiring.External.FileGuid -ne $tg.FileGuid){throw 'gunner firing write'}
"UBT: rate 600, 28/20"
