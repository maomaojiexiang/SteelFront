# v0.1040 engine sound: own copies of the stock engine prefab and its sound settings; six waves are War Thunder Stuka recordings (snd/engine.py,
# stock chunk layout and level): low/high rpm outside and in the cockpit, distant, fly-by. Start, stop, backfire, prop strain, wind stay stock.
# The stock prefab is shared with the Salmson and the Rumpler and is left alone. Uses TG-Wave from 25-gunner.
$enB='Sound/Core/Vehicles/Air/Halberstadt_CLII/Vehicles_Air_Halberstadt_CLII_';$tgKeys=@()
foreach($k in 'En_Low','En_High','En_LowInt','En_HighInt','En_Distant','En_FlyBy'){if($tgSj.$k.stock -notlike "$enB*"){throw "engine wave $k is made from $($tgSj.$k.stock)"};TG-Wave $k}
$enS=Copy-Ebx ($enB+'SPC') 'Gameplay/Vehicles/Custom_StukaD5/Sound/JU87_Engine_SPC'
$n=[OwnRt]::Run($enS.Objects);foreach($g in $tgKeys){$null=[OwnRt]::Map.Remove($g)}
if($n -ne 12 -or @([OwnRt]::Refs($enS.Objects)|?{$tgKeys -contains $_}).Count){throw "engine settings: $n references moved"}   # each wave: one parameter, one line in the reference list
$null=Add-NewAsset $enS @($bid)
$enP=Copy-Ebx ($enB+'Prefab') 'Gameplay/Vehicles/Custom_StukaD5/Sound/JU87_Engine_Prefab';$enOld=$am.GetEbx($enB+'Prefab')
Add-OwnMap ($enB+'SPC') $enS;$m=[OwnRt]::Run($enP.Objects);$null=[OwnRt]::Map.Remove($am.GetEbxEntry($enB+'SPC').Guid);if($m -ne 1){throw "engine prefab: $m"}
# ---- dive siren (v0.2011): own copy of the stock vehicle horn patch (start / loop / release, pitch and volume as live inputs) with War Thunder Stuka recordings
# (snd/siren.py). dive = -forward.y * clamp(speed 8..22 -> 0..1); on above 0.45 (about 27 deg); after it falls below 0.40 (about 24 deg) it runs on for 1 s in all: half a second full, then a half-second release (a new dive cancels that). Pitch follows the dive value, volume is constant.
# The engine prefab already receives the plane's transform and speed, so the plane itself is not touched.
& {
$siO='Sound/Core/Vehicles/Land/GBR_RollsRoyce_ArmoredCar/';$siP='Sound/Core/Vehicles/SourcePatches/SourcePatch_Vehicle_Horn';$siD='Gameplay/Vehicles/Custom_StukaD5/Sound/'
$siJ=Get-Content "$tgSd\siren.json" -Raw|ConvertFrom-Json;$siK=@()
foreach($q in @('GBR_RollsRoyce_ArmoredCar_Horn02_Lp_Wave','Siren_Loop'),@('GBR_RollsRoyce_ArmoredCar_Horn02_Stop_Wave','Siren_End')){
 $wo=$siO+'Content/'+$q[0];$wn=$siD+$q[1]+'_Wave';$x=Copy-Ebx $wo $wn;$r=$x.RootObject;$bb=[IO.File]::ReadAllBytes("$tgSd\$($q[1])_0.chunk")
 if($q[1] -eq 'Siren_Loop'){if($bb.Length -ne $siJ.loop.size -or $r.Segments.Count -ne 2){throw 'siren loop'};$g=$r.Segments[0];$g.SegmentLength=[single]$siJ.loop.sec[0];$r.Segments[0]=$g;$g=$r.Segments[1];$g.SamplesOffset=[uint32]$siJ.loop.off2;$g.SegmentLength=[single]$siJ.loop.sec[1];$r.Segments[1]=$g;if($r.Segments[1].SamplesOffset -ne $siJ.loop.off2){throw 'siren loop write'}}
 else{if($bb.Length -ne $siJ.end.size -or $r.Segments.Count -ne 1){throw 'siren end'};if([Math]::Abs($siJ.end.sec-1) -gt .01){throw 'siren tail length'};$g=$r.Segments[0];$g.SegmentLength=[single]$siJ.end.sec;$r.Segments[0]=$g}
 $id=$am.AddChunk($bb,$null,$null,[int[]]@($bid));$script:juChunks+=,@($id,[uint32](Get-Hash32 $wn));$c=$r.Chunks[0];$c.ChunkId=$id;$c.ChunkSize=[uint32]$bb.Length;$r.Chunks[0]=$c;if($r.Chunks[0].ChunkId -ne $id){throw 'siren chunk'}
 $null=Add-NewAsset $x @($bid);Add-OwnMap $wo $x;$siK+=$am.GetEbxEntry($wo).Guid}
# the patch: louder, heard far away like an engine, no horn flutter
$siA=XB-Clone $siP ($siD+'JU87_Siren_Patch');if($siA.RootObject.Loudness -ne 103){throw 'stock horn loudness'};$siA.RootObject.Loudness=[single]130;$siA.RootObject.Radius=[single]6;$n1=0;$n2=0;$n3=0
foreach($o in $siA.Objects){$t=$o.GetType().Name
 if($t -eq 'LfoNodeData'){$o.Min=[single]1;$o.Max=[single]1;$n1++}
 elseif($t -eq 'ScaleClampNodeData' -and $o.In.ValueIndex -eq 45){$g=$o.InMin;$g.UnconnectedValue=[single]($g.UnconnectedValue*16);$o.InMin=$g;$g=$o.InMax;$g.UnconnectedValue=[single]($g.UnconnectedValue*16);$o.InMax=$g;$n2++}
 elseif($t -eq 'ObjectOutputNodeData'){$o.MinDistance=[single]80;$o.Gain=[single]6;if($o.Gain -ne 6){throw 'siren gain'};$cu=$o.AttenuationCurve;$pt=$cu.Points;for($i=0;$i -lt $pt.Count;$i++){$z=$pt[$i];$z.X=[single]($z.X*12);$z.K=[single]($z.K/12);$pt[$i]=$z};$cu.Points=$pt;$o.AttenuationCurve=$cu;if([Math]::Abs($o.AttenuationCurve.Points[$pt.Count-1].X-1232) -gt 12){throw "siren range $($o.AttenuationCurve.Points[$pt.Count-1].X)"};$n3++}}
if($n1 -ne 2 -or $n2 -lt 5 -or $n3 -ne 1){throw "siren patch $n1 $n2 $n3"};$null=Add-NewAsset $siA @($bid);Add-OwnMap $siP $siA;$siK+=$am.GetEbxEntry($siP).Guid
# its settings: our waves and patch; pitch and volume are left to the live inputs
$siS=XB-Clone ($siO+'GBR_RollsRoyce_ArmoredCar_Horn_SPC') ($siD+'JU87_Siren_SPC');$m=[OwnRt]::Run($siS.Objects);foreach($g in $siK){$null=[OwnRt]::Map.Remove($g)}
if($m -ne 7 -or @([OwnRt]::Refs($siS.Objects)|?{$siK -contains $_}).Count){throw "siren settings $m"}
$l=$siS.RootObject.ParameterConfigs;$n=0;for($i=$l.Count-1;$i -ge 0;$i--){$o=$l[$i].Internal;if([uint32]$o.NameHash -in [uint32]232604323,[uint32]1788110791){$l.RemoveAt($i);$siS.RemoveObject($o);$n++}};if($n -ne 2 -or $siS.RootObject.ParameterConfigs.Count -ne 10){throw "siren live inputs $n"};$null=Add-NewAsset $siS @($bid)
# the logic, inside our engine prefab
$pc=$enP.RootObject.PropertyConnections;$ec=$enP.RootObject.EventConnections;$p0=$pc.Count;$e0=$ec.Count
function SiRef($o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
$all=@($enP.Objects);$if=@($all|?{$_.GetType().Name -eq 'InterfaceDescriptorData'})[0]
$cf=@($all|?{$_.GetType().Name -eq 'CompareFloatEntityData'})[0];$fr=@($all|?{$_.GetType().Name -eq 'FloatRangeConverterEntityData'})[0];$sn=@($all|?{$_.GetType().Name -eq 'SoundEntityData'})[0]
if(!$if -or !$cf -or !$fr -or !$sn -or "$($cf.Realm)" -ne 'Realm_Client' -or "$($fr.Realm)" -ne 'Realm_Client'){throw 'siren templates'}
$mh=$null;foreach($o in $vehicle.Objects){try{$k=$o.GetType().Name}catch{continue};if($k -eq 'MathEntityData'){$mh=$o;break}};if(!$mh){throw 'siren math template'}
$used=@{};foreach($o in $all){if($o.PSObject.Properties['Flags']){$used[[uint32]$o.Flags -band 0x1FFFFFF]=1}};$script:siN=0
function SiAdd($src,$hi){$d=TG-Dup $src;$script:siN++;$lo=[uint32](0x0A51000+$script:siN*7919);if($used[$lo]){throw 'siren flags taken'};$d.Flags=[uint32]($hi -bor $lo);$d.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$enP.AddObject($d,$false);$enP.RootObject.Objects.Add((SiRef $d));return $d}
$P=[uint32]0x08000000;$PE=[uint32]0x0A000000
$sSp=SiAdd $fr $P;$sSp.InStart=[single]8;$sSp.InEnd=[single]22;$sSp.OutStart=[single]0;$sSp.OutEnd=[single]1;$sSp.Clamp=$true
$sMa=SiAdd $mh $P;$sMa.Realm=$cf.Realm;$sMa.EvaluateOnEvent=$false
$as=[Activator]::CreateInstance($mh.Assembly.GetType());$ty=$mh.Assembly.Instructions[0].GetType();$et=$mh.Assembly.Instructions[0].Code.GetType()
foreach($c in @('InputT',0,-2024647575,0),@('FieldT',0,0,2),@('FieldV3',0,0,1),@('NegF',0,0,0),@('InputF',1,1356452847,0),@('MulF',0,0,1),@('Return',0,4,0)){$x=[Activator]::CreateInstance($ty);$x.Code=[Enum]::Parse($et,'MathOpCode_'+$c[0]);$x.Result=$c[1];$x.Param1=$c[2];$x.Param2=$c[3];$as.Instructions.Add($x)}
$sMa.Assembly=$as;if($sMa.Assembly.Instructions.Count -ne 7 -or [object]::ReferenceEquals($sMa.Assembly,$mh.Assembly)){throw 'siren math'}
$sOn=SiAdd $cf $P;$sOn.B=[single]0.45;$sOn.TriggerOnStart=$false
$sOf=SiAdd $cf $P;$sOf.B=[single]0.4;$sOf.TriggerOnStart=$false
$sPi=SiAdd $fr $P;$sPi.InStart=[single]0.3;$sPi.InEnd=[single]0.95;$sPi.OutStart=[single]0.85;$sPi.OutEnd=[single]1.08;$sPi.Clamp=$true
$sVo=SiAdd $fr $P;$sVo.InStart=[single]0.05;$sVo.InEnd=[single]0.45;$sVo.OutStart=[single]2;$sVo.OutEnd=[single]2;$sVo.Clamp=$true
$de=@($am.GetEbx('Sound/Core/Soldier/Ragdoll/Soldier_Ragdoll_Prefab').Objects|?{$_.GetType().Name -eq 'DelayEntityData'})[0];if(!$de -or "$($de.Realm)" -ne 'Realm_Client'){throw 'siren delay template'}
$sDe=SiAdd $de ([uint32]0x02000000);$sDe.Delay=[single]1;$sDe.AutoStart=$false;$sDe.RunOnce=$false
$sSo=SiAdd $sn $PE;$sSo.Sound=New-Ref $siS;$sSo.Amplitude=[single]1;$sSo.PlayOnCreation=$false;$sSo.EnableOnCreation=$true
$fO=731416433;$fI=1591366968;$mO=193453899
foreach($k in @($if,-2024647575,$sMa,-2024647575),@($if,-434200814,$sSp,$fI),@($sSp,$fO,$sMa,1356452847),@($sMa,$mO,$sOn,177636),@($sMa,$mO,$sOf,177636),@($sMa,$mO,$sPi,$fI),@($sMa,$mO,$sVo,$fI),@($sPi,$fO,$sSo,232604323),@($sVo,$fO,$sSo,1788110791),@($if,-2024647575,$sSo,-2024647575)){
 $q=[Activator]::CreateInstance($pc[0].GetType());$q.Source=SiRef $k[0];$q.SourceFieldId=[int]$k[1];$q.SourceField='0x{0:x8}' -f [int]$k[1];$q.Target=SiRef $k[2];$q.TargetFieldId=[int]$k[3];$q.TargetField='0x{0:x8}' -f [int]$k[3];$q.Flags=2;$pc.Add($q)}
foreach($k in @($sOn,193445336,$sSo,230748069),@($sOf,193445146,$sDe,5862146),@($sOn,193445336,$sDe,229946160),@($sDe,193453899,$sSo,2089401213)){$q=TG-Dup $ec[0];$q.Source=SiRef $k[0];$q.Target=SiRef $k[2]
 foreach($z in @('SourceEvent',$k[1]),@('TargetEvent',$k[3])){$ev=[Activator]::CreateInstance($q.($z[0]).GetType());$ev.Id=[int]$z[1];if($ev.PSObject.Properties['Name']){$ev.Name='0x{0:x8}' -f [int]$z[1]};$q.($z[0])=$ev};$ec.Add($q)}
if($pc.Count -ne $p0+10 -or $ec.Count -ne $e0+4 -or $enP.RootObject.Objects.Count -ne 25 -or $ec[$e0].SourceEvent.Id -ne 193445336 -or $ec[0].SourceEvent.Id -ne 230748069){throw 'siren logic'}
"siren: patch, settings, 2 waves, 8 parts in the engine logic, 1 s + 1 s run-on, $n2 distance ramps stretched"
# ---- dive brakes (v0.2015), sound: own copy of the same horn patch at stock level with War Thunder brake recordings; runs while the brake value coming from the plane is above 0.5
$brV=1387032175   # field DiveBrakeValue, new in our engine prefab
$siK=@();foreach($q in @('GBR_RollsRoyce_ArmoredCar_Horn02_Lp_Wave','Brake_Loop'),@('GBR_RollsRoyce_ArmoredCar_Horn02_Stop_Wave','Brake_End')){
 $wo=$siO+'Content/'+$q[0];$wn=$siD+$q[1]+'_Wave';$x=Copy-Ebx $wo $wn;$r=$x.RootObject;$bb=[IO.File]::ReadAllBytes("$tgSd\$($q[1])_0.chunk")
 if($q[1] -eq 'Brake_Loop'){if($bb.Length -ne $siJ.brake.size){throw 'brake loop'};$g=$r.Segments[0];$g.SegmentLength=[single]$siJ.brake.sec[0];$r.Segments[0]=$g;$g=$r.Segments[1];$g.SamplesOffset=[uint32]$siJ.brake.off2;$g.SegmentLength=[single]$siJ.brake.sec[1];$r.Segments[1]=$g}
 else{if($bb.Length -ne $siJ.brake.esize){throw 'brake end'};$g=$r.Segments[0];$g.SegmentLength=[single]$siJ.brake.esec;$r.Segments[0]=$g}
 $id=$am.AddChunk($bb,$null,$null,[int[]]@($bid));$script:juChunks+=,@($id,[uint32](Get-Hash32 $wn));$c=$r.Chunks[0];$c.ChunkId=$id;$c.ChunkSize=[uint32]$bb.Length;$r.Chunks[0]=$c
 $null=Add-NewAsset $x @($bid);Add-OwnMap $wo $x;$siK+=$am.GetEbxEntry($wo).Guid}
$brA=XB-Clone $siP ($siD+'JU87_Brake_Patch');$n=0;foreach($o in $brA.Objects){if($o.GetType().Name -eq 'LfoNodeData'){$o.Min=[single]1;$o.Max=[single]1;$n++}};if($n -ne 2){throw 'brake patch'};$null=Add-NewAsset $brA @($bid);Add-OwnMap $siP $brA;$siK+=$am.GetEbxEntry($siP).Guid
$brS=XB-Clone ($siO+'GBR_RollsRoyce_ArmoredCar_Horn_SPC') ($siD+'JU87_Brake_SPC');$m=[OwnRt]::Run($brS.Objects);foreach($g in $siK){$null=[OwnRt]::Map.Remove($g)}
if($m -ne 7 -or @([OwnRt]::Refs($brS.Objects)|?{$siK -contains $_}).Count){throw "brake settings $m"}
$l=$brS.RootObject.ParameterConfigs;$n=0;for($i=$l.Count-1;$i -ge 0;$i--){$o=$l[$i].Internal;if([uint32]$o.NameHash -in [uint32]232604323,[uint32]1788110791){$l.RemoveAt($i);$brS.RemoveObject($o);$n++}};if($n -ne 2){throw 'brake settings live'};$null=Add-NewAsset $brS @($bid)
$f0=@($if.Fields|?{$_.Id -eq -2024647575})[0];if(!$f0 -or @($if.Fields|?{$_.Id -eq $brV}).Count){throw 'brake field'};$f=TG-Dup $f0;$f.Id=[int]$brV;$f.Name='0x{0:x8}' -f [int]$brV;$nf=$if.Fields.Count;$if.Fields.Add($f)
$bOn=SiAdd $cf $P;$bOn.B=[single]0.5;$bOn.TriggerOnStart=$false;$bOf=SiAdd $cf $P;$bOf.B=[single]0.2;$bOf.TriggerOnStart=$false
$bSo=SiAdd $sn $PE;$bSo.Sound=New-Ref $brS;$bSo.Amplitude=[single]1;$bSo.PlayOnCreation=$false;$bSo.EnableOnCreation=$true
function SiProp($list,$a,$b,$c,$d,$fl){$q=[Activator]::CreateInstance($pc[0].GetType());$q.Source=SiRef $a;$q.SourceFieldId=[int]$b;$q.SourceField='0x{0:x8}' -f [int]$b;$q.Target=SiRef $c;$q.TargetFieldId=[int]$d;$q.TargetField='0x{0:x8}' -f [int]$d;$q.Flags=$fl;$list.Add($q)}
SiProp $pc $if $brV $bOn 177636 2;SiProp $pc $if $brV $bOf 177636 2;SiProp $pc $if -2024647575 $bSo -2024647575 2
foreach($k in @($bOn,193445336,$bSo,230748069),@($bOf,193445146,$bSo,2089401213)){$q=TG-Dup $ec[0];$q.Source=SiRef $k[0];$q.Target=SiRef $k[2]
 foreach($z in @('SourceEvent',$k[1]),@('TargetEvent',$k[3])){$ev=[Activator]::CreateInstance($q.($z[0]).GetType());$ev.Id=[int]$z[1];if($ev.PSObject.Properties['Name']){$ev.Name='0x{0:x8}' -f [int]$z[1]};$q.($z[0])=$ev};$ec.Add($q)}
if($pc.Count -ne $p0+13 -or $ec.Count -ne $e0+6 -or $enP.RootObject.Objects.Count -ne 28 -or $if.Fields.Count -ne $nf+1){throw 'brake sound logic'}
# in the plane: value = clamp((sin(dive)-0.3)*5) * max(0,-throttle), on client and server; it drives a damping part as on the stock horse (speed-proportional, mass does not matter).
# Two client-only debug text parts give up their places, so the plane keeps 412 parts and every other place stays as it is.
$vc=$vehicle.RootObject.Object.Internal.Components;$vp=$vehicle.RootObject.PropertyConnections;$slot=@();$tq=$null;$iq=$null;$vu=@{}
$vs=$null;for($i=0;$i -lt $vc.Count;$i++){$x=$vc[$i].Internal;try{$k=$x.GetType().Name}catch{continue};if($k -eq 'Vec3SplitterEntityData'){if($vs){throw 'two splitters'};$vs=$x}}
for($i=0;$i -lt $vc.Count;$i++){$x=$vc[$i].Internal;try{$k=$x.GetType().Name;$vu[[uint32]$x.Flags -band 0x1FFFFFF]=1}catch{continue}
 if($k -eq 'TransformQueryEntityData' -and "$($x.Realm)" -eq 'Realm_ClientAndServer'){if($tq){throw 'two shared transforms'};$tq=$x}
 if($k -eq 'InputQueryEntityData' -and $x.Action -eq -442021152){if($iq){throw 'two throttles'};$iq=$x}
 if($k -eq 'PropertyDebugEntityData'){$hit=@();for($j=0;$j -lt $vp.Count;$j++){if([object]::ReferenceEquals($vp[$j].Target.Internal,$x)){$hit+=$j}};if($hit.Count -eq 1 -and $vs -and [object]::ReferenceEquals($vp[$hit[0]].Source.Internal,$vs)){$slot+=,@($i,$x)}}}
if(!$tq -or !$iq -or $slot.Count -ne 2){throw "brake places $($slot.Count)"}
$n=0;for($j=$vp.Count-1;$j -ge 0;$j--){foreach($s in $slot){if([object]::ReferenceEquals($vp[$j].Target.Internal,$s[1]) -or [object]::ReferenceEquals($vp[$j].Source.Internal,$s[1])){$vp.RemoveAt($j);$n++;break}}};if($n -ne 2){throw "brake links $n"}
$bM=TG-Dup $mh;$bM.Realm=$tq.Realm;$bM.EvaluateOnEvent=$false;$as=[Activator]::CreateInstance($mh.Assembly.GetType())
function Fb([single]$x){[BitConverter]::ToInt32([BitConverter]::GetBytes($x),0)}
$mx=2087696823;$mn=2087688425
foreach($c in @('InputT',0,-2024647575,0),@('FieldT',0,0,2),@('FieldV3',0,0,1),@('NegF',0,0,0),@('ConstF',1,(Fb 0.3),0),@('SubF',0,0,1),@('ConstF',1,(Fb 5),0),@('MulF',0,0,1),@('ConstF',1,0,0),@('Func',0,$mx,0),@('ConstF',1,(Fb 1),0),@('Func',0,$mn,0),@('InputF',1,-1585193683,0),@('NegF',1,1,0),@('ConstF',2,0,0),@('Func',1,$mx,1),@('MulF',0,0,1),@('Return',0,4,0)){$x=[Activator]::CreateInstance($ty);$x.Code=[Enum]::Parse($et,'MathOpCode_'+$c[0]);$x.Result=$c[1];$x.Param1=$c[2];$x.Param2=$c[3];$as.Instructions.Add($x)}
$tplF=$null;foreach($o in $am.GetEbx('Gameplay/Vehicles/Prefabs/AirplaneThrottle_2Seater').Objects){if($o.GetType().Name -eq 'MathEntityData' -and $o.Assembly.FunctionCalls.Count){$tplF=$o.Assembly.FunctionCalls[0]}};if(!$tplF){throw 'function call template'}
foreach($r in @(0,1),@(1,2)){$fc=[Activator]::CreateInstance($tplF.GetType());foreach($z in $r){$fc.Parameters.Add($z)};$as.FunctionCalls.Add($fc)}
$bM.Assembly=$as;if($bM.Assembly.Instructions.Count -ne 18 -or $bM.Assembly.FunctionCalls.Count -ne 2 -or $bM.Assembly.FunctionCalls[1].Parameters[1] -ne 2){throw 'brake math'}
$dt=@($am.GetEbx('Gameplay/Vehicles/Horse/PF_Horse_Physics').Objects|?{$_.GetType().Name -eq 'MotionDampingPhysicsActionData'})[1];if("$($dt.Realm)" -ne 'Realm_ClientAndServer'){throw 'damping template'}
$bD=TG-Dup $dt;$bD.ForwardDamping=[single]0.3;foreach($z in 'SideDamping','UpDamping','RollDamping','PitchDamping','YawDamping','BlendFactor'){$bD.$z=[single]0};$bD.InputBlendFactor=[single]1;$bD.ClampLinAcc=[single]20
$k=0;foreach($x in $bM,$bD){$lo=[uint32](0x0B3D000+$k*7919);if($vu[$lo]){throw 'brake flags taken'};$x.Flags=[uint32](0x18000000 -bor $lo);$x.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$vehicle.AddObject($x,$false);$vc[$slot[$k][0]]=SiRef $x;$vehicle.RemoveObject($slot[$k][1]);if(![object]::ReferenceEquals($vc[$slot[$k][0]].Internal,$x)){throw 'brake place write'};$k++}
$epr=$null;foreach($o in $vehicle.Objects){try{$k=$o.GetType().Name}catch{continue};if($k -eq 'LogicPrefabReferenceObjectData' -and "$($o.Blueprint.Type)" -eq 'External' -and $o.Blueprint.External.FileGuid -eq $enOld.FileGuid){$epr=$o}};if(!$epr){throw 'brake: engine in the plane'}
SiProp $vp $tq 1849681172 $bM -2024647575 1;SiProp $vp $iq 225375086 $bM -1585193683 1;SiProp $vp $bM 193453899 $bD -1399889463 1;SiProp $vp $bM 193453899 $epr $brV 18
"dive brakes: damping 0.3 (at most 20 m/s2) from 17 to 30 deg nose down with the decelerate key, sound, parts swapped at places $($slot[0][0]) and $($slot[1][0])"
# v0.2016 the slats turn: own copy of the prefab that shook the stock engine's rocker arms (parts 1 and 0, empty on our model). Input = the brake value, both rotation outputs = 0..90 deg about x
$raN='Gameplay/Vehicles/Prefabs/PlaneEngineAnimation';$raOld=$am.GetEbx($raN);$ra=Copy-Ebx $raN 'Gameplay/Vehicles/Custom_StukaD5/JU87_DiveBrake_Slats';$rp=$ra.RootObject.PropertyConnections
$ri=$null;$rv=@();$ru=@{};foreach($o in $ra.Objects){if($o.GetType().Name -eq 'InterfaceDescriptorData'){$ri=$o};if($o.PSObject.Properties['Flags']){$ru[[uint32]$o.Flags -band 0x1FFFFFF]=1}}
for($j=$rp.Count-1;$j -ge 0;$j--){$c=$rp[$j];$t=$c.Target.Internal;if([object]::ReferenceEquals($t,$ri)){if($c.TargetFieldId -notin -233203598,-233202570,-83956837,-83957985){throw 'slats output'}}elseif($t.GetType().Name -eq 'RotationTransformBuilderEntityData'){$rv+=$c.Source.Internal}else{$rp.RemoveAt($j)}}
$ra.RootObject.EventConnections.Clear();if($rp.Count -ne 6 -or $rv.Count -ne 2 -or [object]::ReferenceEquals($rv[0],$rv[1])){throw "slats links $($rp.Count) $($rv.Count)"}
$fiT=@($am.GetEbx('Gameplay/Vehicles/Prefabs/AimArtillery').Objects|?{$_.GetType().Name -eq 'FloatInterpolatorEntityData'})[0];$frT=$null;foreach($o in $enP.Objects){if($o.GetType().Name -eq 'FloatRangeConverterEntityData'){$frT=$o;break}};if(!$fiT -or !$frT){throw 'slats templates'}
$rf=TG-Dup $frT;$rf.Realm=$fiT.Realm;$rf.InStart=[single]0.3;$rf.InEnd=[single]0.5;$rf.OutStart=[single]0;$rf.OutEnd=[single]90;$rf.Clamp=$true
$rn=TG-Dup $fiT;$rn.Duration=[single]0.5;foreach($o in $am.GetEbx('Gameplay/Vehicles/RUS_ArmoredTrain/RUS_ArmoredTrain_Short').Objects){try{$k=$o.GetType().Name}catch{continue};if($k -eq 'FloatInterpolatorEntityData' -and "$($o.InterpolationType)" -eq 'PropertyInterpolationType_Linear'){$rn.InterpolationType=$o.InterpolationType;$rn.InterpolationMode=$o.InterpolationMode;break}}
$k=0;foreach($x in $rf,$rn){$lo=[uint32](0x0C41000+$k*7919);if($ru[$lo]){throw 'slats flags'};$x.Flags=[uint32](0x08000000 -bor $lo);$x.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$ra.AddObject($x,$false);$ra.RootObject.Objects.Add((SiRef $x));$k++}
SiProp $rp $ri 193432010 $rf 1591366968 2;SiProp $rp $rf 731416433 $rn 5862146 2;foreach($x in $rv){SiProp $rp $rn 193453899 $x 177661 2}
$null=Add-NewAsset $ra @($bid)
$rr=$null;$bm2=$null;foreach($o in $vehicle.Objects){try{$k=$o.GetType().Name}catch{continue};if($k -eq 'LogicPrefabReferenceObjectData' -and "$($o.Blueprint.Type)" -eq 'External' -and $o.Blueprint.External.FileGuid -eq $raOld.FileGuid){if($rr){throw 'two rocker prefabs'};$rr=$o}};if(!$rr){throw 'no rocker prefab'};$rr.Blueprint=New-Ref $ra
$vp=$vehicle.RootObject.PropertyConnections;foreach($c in $vp){if($c.TargetFieldId -eq $brV){$bm2=$c.Source.Internal}};$n=0;foreach($c in $vp){if([object]::ReferenceEquals($c.Target.Internal,$rr) -and $c.TargetFieldId -eq 193432010){if($c.SourceFieldId -ne -793498325 -or $c.Flags -ne 18){throw 'slats input'};$c.Source=SiRef $bm2;$c.SourceFieldId=193453899;$c.SourceField='0x{0:x8}' -f 193453899;$n++}};if($n -ne 1 -or !$bm2){throw "slats input $n"}
# the two bones that carry parts 1 and 0 move to the slats' long axes; their parent is the engine cover part, straight, at (0, .418, 1.092)
$pv=(Get-Content "$dir\converted\ext.json" -Raw|ConvertFrom-Json);$n=0;foreach($o in $vehicle.Objects){try{$k=$o.GetType().Name}catch{continue};if($k -ne 'BoneComponentData' -or $o.Components.Count -ne 2){continue}
 $id=[int64]$o.Components[0].Internal.HealthStates[0].Internal.PartIndex;if($id -notin 0,1){continue};$t=$o.Transform;$p=$pv.pivots."$id";$q=$pv.rot."$id"
 if([Math]::Abs($t.trans.y-.1877) -gt .002 -or [Math]::Abs($t.trans.z-.5267) -gt .002){throw 'slat bone was moved'}
 $w=$t.trans;$w.x=[single]$p[0];$w.y=[single]($p[1]-.4184651);$w.z=[single]($p[2]-1.091772);$t.trans=$w;$j=0;foreach($r in 'right','up','forward'){$w=$t.$r;$w.x=[single]$q[$j][0];$w.y=[single]$q[$j][1];$w.z=[single]$q[$j][2];$t.$r=$w;$j++};$o.Transform=$t;if([Math]::Abs($o.Transform.trans.x-$p[0]) -gt 1e-4 -or [Math]::Abs($o.Transform.right.y-$q[0][1]) -gt 1e-4){throw 'slat bone write'};$n++}
if($n -ne 2){throw "slat bones $n"}
"dive brake slats: 2 parts turn 0..90 deg in 0.5 s, own prefab"
}
$null=Add-NewAsset $enP @($bid)
$n=0;foreach($o in $vehicle.Objects){try{$k=$o.GetType().Name}catch{continue}
 if($k -eq 'LogicPrefabReferenceObjectData' -and "$($o.Blueprint.Type)" -eq 'External' -and $o.Blueprint.External.FileGuid -eq $enOld.FileGuid){$o.Blueprint=New-Ref $enP;$n++}};if($n -ne 1){throw "engine in the plane $n"}
$vehicle.Update();$am.ModifyEbx($newName,$vehicle)
"engine: own prefab and settings, 6 own waves"
