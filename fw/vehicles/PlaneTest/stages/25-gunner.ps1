# rear gun = twin MG 81Z: own copy of the stock gunner firing, twice the rate of fire, half the heat per bullet
# (same seconds of fire before overheating, twice the bullets); the narrower traverse is set in 20-layout
$tgFn='Gameplay/Vehicles/common/WeaponData/Airplane_Gunner_HMG_Firing_GER';$tgFe=$am.GetEbxEntry($tgFn);if(!$tgFe){throw 'stock gunner firing'}
$tgW=@();foreach($o in $vehicle.Objects){try{if($o.GetType().Name -eq 'WeaponComponentData' -and "$($o.WeaponFiring.Type)" -eq 'External' -and $o.WeaponFiring.External.FileGuid -eq $tgFe.Guid){$tgW+=,$o}}catch{}}   # no pipeline: some classes have fields that differ only in case
if($tgW.Count -ne 1){throw "gunner weapon $($tgW.Count)"}
$tg=Copy-Ebx $tgFn 'Gameplay/Vehicles/Custom_PlaneTest/MG81Z_Firing'
foreach($o in $tg.Objects){if([object]::ReferenceEquals($o,$tg.RootObject)){continue};$gh=$o.GetInstanceGuid();if($gh.ExportedGuid -ne [guid]::Empty){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),[int]$gh.InternalId))}}
$tgF=@();foreach($o in $tg.Objects){if($o.GetType().Name -eq 'FiringFunctionData'){$tgF+=,$o}};$tgWF=$tg.RootObject.Data.Internal
if($tgF.Count -ne 1 -or $tgWF.GetType().Name -ne 'WeaponFiringData'){throw 'gunner firing parts'};$tgF=$tgF[0]
$tgL=$tgF.FireLogic;$tgO=$tgF.OverHeat
if($tgL.RateOfFire -ne 600 -or $tgL.RateOfFireForBurst -ne 550 -or [Math]::Abs($tgO.HeatPerBullet-.015) -gt 1e-6){throw 'stock gunner values changed'}
$tgL.RateOfFire=[single]1200;$tgL.RateOfFireForBurst=[single]1100;$tgF.FireLogic=$tgL
$tgO.HeatPerBullet=[single]0.0075;$tgF.OverHeat=$tgO
# v0.1045 rear gun 21/17 -> 15/11, because its rate of fire was doubled
$tgB=$tgF.Shot.ProjectileData.Internal;if($tgB.StartDamage -ne 21 -or $tgB.EndDamage -ne 17){throw 'rear gun bullet is not stock'};$tgB.StartDamage=[single]15;$tgB.EndDamage=[single]11
if($tgF.Shot.ProjectileData.Internal.StartDamage -ne 15){throw 'rear gun bullet write'}
if($tgF.FireLogic.RateOfFire -ne 1200 -or [Math]::Abs($tgF.OverHeat.HeatPerBullet-.0075) -gt 1e-6){throw "gunner firing values rof $($tgF.FireLogic.RateOfFire) heat $($tgF.OverHeat.HeatPerBullet) local $($tgO.HeatPerBullet) type $($tgO.GetType().FullName) $($tgO.GetType().IsValueType)"}
# fire effects (v0.1026): 20-layout gives the gun a barrel of its own at each muzzle, v0.1027: the barrels start on the receivers: shells at offset 0, flashes 0.75 m ahead
function TG-Dup($e){$d=[Activator]::CreateInstance($e.GetType());foreach($q in $e.GetType().GetProperties()){if($q.CanWrite -and $q.GetIndexParameters().Length -eq 0 -and !$q.Name.StartsWith('__')){$q.SetValue($d,$q.GetValue($e,$null),$null)}};return $d}
function TG-At($e,$x,$y,$z){$v=[Activator]::CreateInstance($e.Offset.GetType());$v.x=[single]$x;$v.y=[single]$y;$v.z=[single]$z;$e.Offset=$v;return $e}
# v0.1034: diagnostic v0.1033 showed that the first person list does place the shells (1 m sideways came out as 1 m) while the weapon's own position does nothing: the point they start from is 0.70 m above and 1.2 m ahead of the receivers. Taken off for shells, flashes (first person) and the shots' height
# v0.1035: back to 0, the hidden stock gun is lowered instead (20-layout); v0.1034's shift put the shells behind the gunner's head and did not move the shots

$FixY=0;$FixZ=0
foreach($ln in 'FireEffects1p','FireEffects3p'){$l=$tgF.$ln;if($l.Count -ne 3){throw "$ln has $($l.Count)"};$ns=0;$nf=0;$c=$(if($ln -eq 'FireEffects1p'){@(0,(-.10+$FixY),$FixZ)}else{@(0,.015,0)});$m=$(if($ln -eq 'FireEffects1p'){@(0,$FixY,(.75+$FixZ))}else{@(0,0,.75)})
 for($i=0;$i -lt 3;$i++){$e=TG-Dup $l[$i];if($am.GetEbxEntry($e.Effect.External.FileGuid).Name -match 'ShellEjection'){$e=TG-At $e $c[0] $c[1] $c[2];$ns++}else{$e=TG-At $e $m[0] $m[1] $m[2];$nf++};$l[$i]=$e}
 $tgF.$ln=$l;if($ns -ne 1 -or $nf -ne 2 -or @($tgF.$ln|?{[Math]::Abs($_.Offset.y-$c[1]) -lt 1e-4 -and [Math]::Abs($_.Offset.z-$c[2]) -lt 1e-4}).Count -ne 1 -or @($tgF.$ln|?{[Math]::Abs($_.Offset.y-$m[1]) -lt 1e-4 -and [Math]::Abs($_.Offset.z-$m[2]) -lt 1e-4}).Count -ne 2){throw "$ln write"}}
$sh=$tgF.Shot;$v=[Activator]::CreateInstance($sh.InitialPosition.GetType());if($sh.InitialPosition.x -or $sh.InitialPosition.y -or $sh.InitialPosition.z){throw 'stock shot position'};$v.x=[single]0;$v.y=[single]$FixY;$v.z=[single]0;$sh.InitialPosition=$v;$tgF.Shot=$sh;if([Math]::Abs($tgF.Shot.InitialPosition.y-$FixY) -gt 1e-5){throw 'shot position write'};"shots start $FixY m"
"muzzle flashes on the two barrels, shells: first person $(@($tgF.FireEffects1p|%{"($($_.Offset.x),$($_.Offset.y),$($_.Offset.z))"}) -join " ") third person $(@($tgF.FireEffects3p|%{"($($_.Offset.x),$($_.Offset.y),$($_.Offset.z))"}) -join " ")"
# v0.1026: own copy of the 37 mm firing data. Its muzzle effects follow the current barrel (UpdateTransform); with two barrels taking turns the smoke
# jumped to the other gun. The stock weapon that fires its barrels in turn (Le Prieur rockets) has it off, so it is off here too
$t37n='Gameplay/Vehicles/common/WeaponData/Aircraft/Airplane_37mmCannon_Firing';$t37e=$am.GetEbxEntry($t37n);$t37w=$juAll[374]
if("$($t37w.WeaponFiring.Type)" -ne 'External' -or $t37w.WeaponFiring.External.FileGuid -ne $t37e.Guid){throw '37 mm weapon'}
$t37=Copy-Ebx $t37n 'Gameplay/Vehicles/Custom_PlaneTest/BK37_Firing';$t37D=$t37.RootObject.Data.Internal;if($t37D.GetType().Name -ne 'WeaponFiringData'){throw '37 mm data'}
foreach($o in $t37.Objects){if([object]::ReferenceEquals($o,$t37.RootObject)){continue};$gh=$o.GetInstanceGuid();if($gh.ExportedGuid -ne [guid]::Empty){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),[int]$gh.InternalId))}}
$t37F=@();foreach($o in $t37.Objects){if($o.GetType().Name -eq 'FiringFunctionData'){$t37F+=,$o}};if($t37F.Count -ne 1){throw '37 mm firing'};$t37F=$t37F[0];$n=0
foreach($ln in 'FireEffects1p','FireEffects3p'){$l=$t37F.$ln;for($i=0;$i -lt $l.Count;$i++){if($am.GetEbxEntry($l[$i].Effect.External.FileGuid).Name -match 'MuzzleFlashes'){$e=TG-Dup $l[$i];if(!$e.UpdateTransform){throw '37 mm flash'};$e.UpdateTransform=$false;$l[$i]=$e;$n++}};$t37F.$ln=$l
 if(@($t37F.$ln|?{$_.UpdateTransform}).Count){throw "37 mm $ln write"}}
if($n -ne 2){throw "37 mm flashes $n"}
# v0.1041: handled like the stock 20 mm autocannon (Becker): full automatic, its recoil, its rumble, no push on the plane; the shell itself (speed, damage,

$bk20=$am.GetEbx('Gameplay/Vehicles/common/WeaponData/Airplane_20mmBecker_Firing',$true).RootObject.Data.Internal;$bkF=$bk20.PrimaryFire.Internal;$l=$t37F.FireLogic;$q=$bkF.FireLogic
if("$($l.FireLogicType)" -ne 'fltSingleFireWithBoltAction' -or "$($q.FireLogicType)" -ne 'fltAutomaticFire' -or $t37F.Ammo.MagazineCapacity -ne 5){throw '37 mm fire logic is not the stock one'}
$l.FireLogicType=$q.FireLogicType;$l.Recoil=$q.Recoil;$l.RateOfFire=[single]80;$l.RateOfFireForBurst=[single]80;$l.ClientFireRateMultiplier=[single]1;$l.AlwaysAutoReload=$true
$ri=$l.ReloadInfoArray;if($ri.Count -ne 1){throw '37 mm reload'};$z=$ri[0];if("$($z.ReloadType)" -ne 'rtSingleBullet'){throw '37 mm reload type'};$z.ReloadTime=[single]3;$ri[0]=$z;$l.ReloadInfoArray=$ri;$t37F.FireLogic=$l
$m=$t37F.Ammo;$m.MagazineCapacity=14;$t37F.Ammo=$m;$t37D.Rumble=$bk20.Rumble
$me=$t37F.Shot.MuzzleExplosion.Internal;$me.BlastImpulse=[single]0;$me.ShockwaveImpulse=[single]0
$l=$t37F.FireLogic;if("$($l.FireLogicType)" -ne 'fltAutomaticFire' -or $l.RateOfFire -ne 80 -or $t37F.Ammo.MagazineCapacity -ne 14 -or "$($l.ReloadInfoArray[0].ReloadType)" -ne 'rtSingleBullet' -or $l.ReloadInfoArray[0].ReloadTime -ne 3 -or [Math]::Abs($l.Recoil.MaxRecoilAngleX+.6) -gt .01){throw '37 mm autocannon write'}
$bw=$null;foreach($o in $juAll){try{if($o.GetType().Name -eq 'WeaponComponentData' -and "$($o.WeaponItemHash)" -eq '3516056415'){$bw=$o}}catch{}};if(!$bw){throw 'Becker weapon'};$t37w.ImpulseStrength=$bw.ImpulseStrength

$sh=$t37F.Shot;$bu=$sh.ProjectileData.Internal;if($bu.GetType().Name -ne 'BulletEntityData' -or $bu.StartDamage -ne 200 -or $bu.EndDamage -ne 200 -or $sh.InitialSpeed.z -ne 267){throw '37 mm shell is not stock'}
$bu.StartDamage=[single]120;$bu.EndDamage=[single]120;$sv=$sh.InitialSpeed;$sv.z=[single]300;$sh.InitialSpeed=$sv;$t37F.Shot=$sh
if($t37F.Shot.InitialSpeed.z -ne 300 -or $t37F.Shot.ProjectileData.Internal.StartDamage -ne 120){throw '37 mm shell write'}
"37 mm autocannon: 80 a minute, 14 rounds, reload $($l.ReloadInfoArray[0].ReloadType) $($l.ReloadInfoArray[0].ReloadTime) s, recoil up $($l.Recoil.MaxRecoilAngleX) side $($l.Recoil.MinRecoilAngleY)..$($l.Recoil.MaxRecoilAngleY), push on the plane $($t37w.ImpulseStrength), shell damage $($t37F.Shot.ProjectileData.Internal.StartDamage)"
$null=Add-NewAsset $t37 @($bid)
$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$t37.FileGuid;$r.ClassGuid=$t37D.GetInstanceGuid().ExportedGuid;$t37w.WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($r);if($t37w.WeaponFiring.External.FileGuid -ne $t37.FileGuid){throw '37 mm firing write'}
"37 mm: own firing data, muzzle flash and smoke stay on the gun that fired"
# ---- sound (v0.1024): the gun plays an own copy of the stock twin-Lewis patch (Weapons_Vehicle_Lewis_600, the scout fighters' twin guns, which the
# game keeps in vehicle bundles like ours). Its nine firing layers are War Thunder MG 81 shots laid out at 1200 rounds a minute (snd/mk81.py:
# stock chunk layout, segments, loops and loudness kept, stock Lewis release tails); the shell wave is copied as it is; overheat stays stock.
# v0.1020-1023 used a copy of the infantry LMG source patch (it also lives in the customise-screen bundle): any copy of it crashed, even unchanged (test B).
if(-not ('OwnRt' -as [type])){. "$StdRoot\fw\lib\Own.ps1"}
$tgSd="$StdRoot\PlaneTest\snd\out";$tgSj=Get-Content "$tgSd\snd.json" -Raw|ConvertFrom-Json
if($am.GetEbxEntry($tgF.Sound.External.FileGuid).Name -ne 'Sound/Core/Weapons/Vehicle/Lewis/Weapons_Vehicle_Lewis_Fire_SPC'){throw 'gunner sound is not the stock Lewis config'}
function TG-Wave($k){$q=$tgSj.$k;if(!$q){throw "mg81 wave $k not built"};$wn="Gameplay/Vehicles/Custom_PlaneTest/Sound/${k}_Wave";$x=Copy-Ebx $q.stock $wn;$c=$x.RootObject.Chunks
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
$tgPa=Copy-Ebx $tgPo 'Gameplay/Vehicles/Custom_PlaneTest/Sound/MG81Z_Twin_Patch'
foreach($k in 'Tw_HiFi','Tw_HiFi2','Tw_BassC1','Tw_BassC2','Tw_BassD1','Tw_BassD2','Tw_Toward','Tw_Interior','Tw_LFE'){TG-Wave $k}
$x=Copy-OwnWave 'Sound/Core/Weapons/Vehicle/Lewis/Weapons_Vehicle_Shells_Air_Wave' 'Gameplay/Vehicles/Custom_PlaneTest/Sound/Shells_Air_Wave';$tgKeys+=$am.GetEbxEntry('Sound/Core/Weapons/Vehicle/Lewis/Weapons_Vehicle_Shells_Air_Wave').Guid
foreach($q in $script:ownChunks){$c=$am.GetChunkEntry($q[0]);$c.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$q[1]),0);if($c.ModifiedEntry){$c.ModifiedEntry.H32=$c.H32}}
$n=[OwnRt]::Run($tgPa.Objects);foreach($g in $tgKeys){$null=[OwnRt]::Map.Remove($g)}
$left=@([OwnRt]::Refs($tgPa.Objects)|?{$tgKeys -contains $_}).Count
if($n -lt 10 -or $left){throw "mg81 twin patch: $n references moved, $left still on stock waves"}
$oth=@([OwnRt]::Refs($tgPa.Objects)|%{$am.GetEbxEntry($_)}|?{$_ -and $_.Type -eq 'SoundWaveAsset'}|%{$_.Name.Split('/')[-1]})
Add-NewAsset $tgPa @($bid)
$tgR2=[FrostySdk.IO.EbxImportReference]::new();$tgR2.FileGuid=$tgPa.FileGuid;$tgR2.ClassGuid=$tgPa.RootInstanceGuid;$tgF.Sound=[FrostySdk.Ebx.PointerRef]::new($tgR2)
if($tgF.Sound.External.FileGuid -ne $tgPa.FileGuid){throw 'mg81 sound write'}
"MG 81Z sound: own twin-Lewis patch, $n wave references on 10 own waves (1200 rounds a minute); stock waves left: $($oth -join ' ')"
# DIAGNOSTIC (only while PlaneTest\DIAG exists): unmistakable values to see in game which settings of this seat are read
if(Test-Path "$StdRoot\PlaneTest\DIAG"){$dg=$am.GetEbx('Gameplay/Vehicles/common/WeaponData/Airplane_20mmBecker_Firing');$dS=$null;foreach($o in $dg.Objects){if($o.GetType().Name -eq 'FiringFunctionData'){$dS=$o.Sound}}
 if(!$dS -or "$($dS.Type)" -ne 'External'){throw 'diag: 20mm sound'};$tgF.Sound=$dS;$l=$tgF.FireLogic;$l.RateOfFire=[single]300;$l.RateOfFireForBurst=[single]300;$tgF.FireLogic=$l
 if($tgF.FireLogic.RateOfFire -ne 300){throw 'diag: rate'};"DIAGNOSTIC: gunner sound = 20 mm Becker ($($am.GetEbxEntry($dS.External.FileGuid).Name)), rate 300"}
$null=Add-NewAsset $tg @($bid)
$tgR=[FrostySdk.IO.EbxImportReference]::new();$tgR.FileGuid=$tg.FileGuid;$tgR.ClassGuid=$tgWF.GetInstanceGuid().ExportedGuid;$tgW[0].WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($tgR)
if($tgW[0].WeaponFiring.External.FileGuid -ne $tg.FileGuid){throw 'gunner firing write'}
"twin MG 81Z: rate 1200, heat per bullet 0.0075"
