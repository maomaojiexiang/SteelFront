# v0.1040 engine sound: own copies of the stock engine prefab and its sound settings; six waves are War Thunder Yak recordings (snd/engine_il2.py,
# stock chunk layout and level): low/high rpm outside and in the cockpit, distant, fly-by. Start, stop, backfire, prop strain, wind stay stock.
# The stock prefab is shared with the Salmson and the Rumpler and is left alone. Uses TG-Wave from 25-gunner.
$enB='Sound/Core/Vehicles/Air/Halberstadt_CLII/Vehicles_Air_Halberstadt_CLII_';$tgKeys=@()
foreach($k in 'Ye_Low','Ye_High','Ye_LowInt','Ye_HighInt','Ye_Distant','Ye_FlyBy'){if($tgSj.$k.stock -notlike "$enB*"){throw "engine wave $k is made from $($tgSj.$k.stock)"};TG-Wave $k}
$enS=Copy-Ebx ($enB+'SPC') 'Gameplay/Vehicles/Custom_Il2N/Sound/IL2_Engine_SPC'
$n=[OwnRt]::Run($enS.Objects);foreach($g in $tgKeys){$null=[OwnRt]::Map.Remove($g)}
if($n -ne 12 -or @([OwnRt]::Refs($enS.Objects)|?{$tgKeys -contains $_}).Count){throw "engine settings: $n references moved"}   # each wave: one parameter, one line in the reference list
$null=Add-NewAsset $enS @($bid)
$enP=Copy-Ebx ($enB+'Prefab') 'Gameplay/Vehicles/Custom_Il2N/Sound/IL2_Engine_Prefab';$enOld=$am.GetEbx($enB+'Prefab')
Add-OwnMap ($enB+'SPC') $enS;$m=[OwnRt]::Run($enP.Objects);$null=[OwnRt]::Map.Remove($am.GetEbxEntry($enB+'SPC').Guid);if($m -ne 1){throw "engine prefab: $m"}
# landing gear (automatic): own copy of the prefab that shook the stock engine's rocker arms (parts 1 and 0, empty on our model). Input = the speed the engine sound gets, outputs = 0 (down, as modelled) .. GEARA about x (folded back).
# If the logic does not run (customize screen) the gear stays down.
function SiRef($o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
$pc=$enP.RootObject.PropertyConnections
function SiProp($list,$a,$b,$c,$d,$fl){$q=[Activator]::CreateInstance($pc[0].GetType());$q.Source=SiRef $a;$q.SourceFieldId=[int]$b;$q.SourceField='0x{0:x8}' -f [int]$b;$q.Target=SiRef $c;$q.TargetFieldId=[int]$d;$q.TargetField='0x{0:x8}' -f [int]$d;$q.Flags=$fl;$list.Add($q)}
$gearA=[single]((Get-Content "$dir\converted\ext.json" -Raw|ConvertFrom-Json).gear);if($gearA -lt 90 -or $gearA -gt 125){throw 'gear angle'}
$raN='Gameplay/Vehicles/Prefabs/PlaneEngineAnimation';$raOld=$am.GetEbx($raN);$ra=Copy-Ebx $raN 'Gameplay/Vehicles/Custom_Il2N/IL2_Landing_Gear';$rp=$ra.RootObject.PropertyConnections
$ri=$null;$rv=@();$ru=@{};foreach($o in $ra.Objects){if($o.GetType().Name -eq 'InterfaceDescriptorData'){$ri=$o};if($o.PSObject.Properties['Flags']){$ru[[uint32]$o.Flags -band 0x1FFFFFF]=1}}
for($j=$rp.Count-1;$j -ge 0;$j--){$c=$rp[$j];$t=$c.Target.Internal;if([object]::ReferenceEquals($t,$ri)){if($c.TargetFieldId -notin -233203598,-233202570,-83956837,-83957985){throw 'gear output'}}elseif($t.GetType().Name -eq 'RotationTransformBuilderEntityData'){$rv+=$c.Source.Internal}else{$rp.RemoveAt($j)}}
$ra.RootObject.EventConnections.Clear();if($rp.Count -ne 6 -or $rv.Count -ne 2 -or [object]::ReferenceEquals($rv[0],$rv[1])){throw "gear links $($rp.Count) $($rv.Count)"}
$fiT=@($am.GetEbx('Gameplay/Vehicles/Prefabs/AimArtillery').Objects|?{$_.GetType().Name -eq 'FloatInterpolatorEntityData'})[0];$frT=$null;foreach($o in $enP.Objects){if($o.GetType().Name -eq 'FloatRangeConverterEntityData'){$frT=$o;break}};if(!$fiT -or !$frT){throw 'gear templates'}
$rf=TG-Dup $frT;$rf.Realm=$fiT.Realm;$rf.InStart=[single]20;$rf.InEnd=[single]28;$rf.OutStart=[single]0;$rf.OutEnd=$gearA;$rf.Clamp=$true
$rn=TG-Dup $fiT;$rn.Duration=[single]2;foreach($o in $am.GetEbx('Gameplay/Vehicles/RUS_ArmoredTrain/RUS_ArmoredTrain_Short').Objects){try{$k=$o.GetType().Name}catch{continue};if($k -eq 'FloatInterpolatorEntityData' -and "$($o.InterpolationType)" -eq 'PropertyInterpolationType_Linear'){$rn.InterpolationType=$o.InterpolationType;$rn.InterpolationMode=$o.InterpolationMode;break}}
$k=0;foreach($x in $rf,$rn){$lo=[uint32](0x0C41000+$k*7919);if($ru[$lo]){throw 'gear flags'};$x.Flags=[uint32](0x08000000 -bor $lo);$x.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$ra.AddObject($x,$false);$ra.RootObject.Objects.Add((SiRef $x));$k++}
SiProp $rp $ri 193432010 $rf 1591366968 2;SiProp $rp $rf 731416433 $rn 5862146 2
# doors: closed only over the last quarter of the folding. Output -233202570 = leg (x), -233203598 and -83957985 = +DOOR about z, -83956837 = -DOOR about z (these two came from scale builders, now rotations)
$doorA=[single]((Get-Content "$dir\converted\ext.json" -Raw|ConvertFrom-Json).door);if($doorA -lt 60 -or $doorA -gt 100){throw 'door angle'}
$rL=$null;$vL=$null;$rD=$null;$vD=$null;foreach($c in @($rp)){if($c.TargetFieldId -eq -233202570){$rL=$c.Source.Internal};if($c.TargetFieldId -eq -233203598){$rD=$c.Source.Internal}}
foreach($c in @($rp)){if([object]::ReferenceEquals($c.Target.Internal,$rL)){$vL=$c.Source.Internal};if([object]::ReferenceEquals($c.Target.Internal,$rD)){$vD=$c.Source.Internal}};if(!$rL -or !$vL -or !$rD -or !$vD -or [object]::ReferenceEquals($rL,$rD)){throw 'door builders'}
function GearAdd($src){$d=TG-Dup $src;$lo=[uint32](0x0C41000+$script:gk*7919);if($ru[$lo]){throw 'door flags'};$d.Flags=[uint32]([uint32]($src.Flags -band 0xFE000000L) -bor $lo);$script:gk++;$d.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$ra.AddObject($d,$false);$ra.RootObject.Objects.Add((SiRef $d));return $d}
$script:gk=2;$rE=GearAdd $rD;$vE=GearAdd $vD;$cP=GearAdd $rf;$cN=GearAdd $rf;$rG=GearAdd $rD;$vG=GearAdd $vD # one builder per output: a node wired to two outputs of a prefab only reaches one of them (left inner door stayed open), stock never does it
foreach($q in @($cP,$doorA),@($cN,(-$doorA))){$q[0].InStart=[single]($gearA*.75);$q[0].InEnd=$gearA;$q[0].OutStart=[single]0;$q[0].OutEnd=[single]$q[1];$q[0].Clamp=$true;SiProp $rp $rn 193453899 $q[0] 1591366968 2}
SiProp $rp $rn 193453899 $vL 177661 2;SiProp $rp $cP 731416433 $vD 177663 2;SiProp $rp $cN 731416433 $vE 177663 2;SiProp $rp $vE 193453899 $rE 48673745 2;SiProp $rp $cP 731416433 $vG 177663 2;SiProp $rp $vG 193453899 $rG 48673745 2
$n=0;foreach($c in $rp){if($c.TargetFieldId -eq -83956837){$c.Source=SiRef $rE;$n++}elseif($c.TargetFieldId -eq -83957985){$c.Source=SiRef $rG;$n++}};if($n -ne 2 -or $rp.Count -ne 16){throw "door links $n $($rp.Count)"}
$null=Add-NewAsset $ra @($bid)
$rr=$null;$bm2=$null;foreach($o in $vehicle.Objects){try{$k=$o.GetType().Name}catch{continue};if($k -eq 'LogicPrefabReferenceObjectData' -and "$($o.Blueprint.Type)" -eq 'External' -and $o.Blueprint.External.FileGuid -eq $raOld.FileGuid){if($rr){throw 'two rocker prefabs'};$rr=$o}};if(!$rr){throw 'no rocker prefab'};$rr.Blueprint=New-Ref $ra
$vp=$vehicle.RootObject.PropertyConnections;$sq=@($vp|?{$_.TargetFieldId -eq -434200814 -and $_.SourceFieldId -eq 1252550863});if($sq.Count -ne 1 -or $sq[0].Source.Internal.GetType().Name -ne 'ClientAudioVehicleEngineParametersEntityData'){throw "speed source $($sq.Count)"}
$n=0;foreach($c in $vp){if([object]::ReferenceEquals($c.Target.Internal,$rr) -and $c.TargetFieldId -eq 193432010){if($c.SourceFieldId -ne -793498325 -or $c.Flags -ne 18){throw 'gear input'};$c.Source=SiRef $sq[0].Source.Internal;$c.SourceFieldId=1252550863;$c.SourceField='0x{0:x8}' -f 1252550863;$n++}};if($n -ne 1){throw "gear input $n"}
# part 2 (right inner door) closes the other way than part 3: take the minus output
$n=0;foreach($c in $vp){$t=$c.Target.Internal;if(!$t){continue};try{$k=$t.GetType().Name}catch{continue};if($k -ne 'PartComponentData' -or ![object]::ReferenceEquals($c.Source.Internal,$rr)){continue};$id=[int64]$t.HealthStates[0].Internal.PartIndex
 $want=@{1=-233202570;0=-233202570;3=-233203598;2=-233203598;5=-83956837;6=-83956837;4=-83957985;7=-83957985}[[int]$id];if($c.SourceFieldId -ne $want){throw "part $id input"};if($id -eq 2){$c.SourceFieldId=-83956837;$c.SourceField='0x{0:x8}' -f -83956837};$n++};if($n -ne 8){throw "turning parts $n"}
# the four bones: leg hinges with the inner doors (1, 0), outer door hinges (5, 4); their parent is the engine cover part, straight, at (0, .418, 1.092)
$pv=(Get-Content "$dir\converted\ext.json" -Raw|ConvertFrom-Json);$n=0;foreach($o in $vehicle.Objects){try{$k=$o.GetType().Name}catch{continue};if($k -ne 'BoneComponentData' -or $o.Components.Count -ne 2){continue}
 $id=[int64]$o.Components[0].Internal.HealthStates[0].Internal.PartIndex;if($id -notin 0,1,4,5){continue};$t=$o.Transform;$p=$pv.pivots."$id";$q=$pv.rot."$id"
 $by=@(.1877,.1315)[[int]($id -gt 1)];$bz=@(.5267,.5126)[[int]($id -gt 1)];if([Math]::Abs($t.trans.y-$by) -gt .002 -or [Math]::Abs($t.trans.z-$bz) -gt .002){throw 'gear bone was moved'}
 $w=$t.trans;$w.x=[single]$p[0];$w.y=[single]($p[1]-.4184651);$w.z=[single]($p[2]-1.091772);$t.trans=$w;$j=0;foreach($r in 'right','up','forward'){$w=$t.$r;$w.x=[single]$q[$j][0];$w.y=[single]$q[$j][1];$w.z=[single]$q[$j][2];$t.$r=$w;$j++};$o.Transform=$t;if([Math]::Abs($o.Transform.trans.x-$p[0]) -gt 1e-4 -or [Math]::Abs($o.Transform.right.y-$q[0][1]) -gt 1e-4){throw 'gear bone write'};$n++}
if($n -ne 4){throw "gear bones $n"}
"landing gear: 2 parts, 0..$gearA deg in 2 s, folds between speed 20 and 28; 4 doors 0..$doorA deg"
$null=Add-NewAsset $enP @($bid)
$n=0;foreach($o in $vehicle.Objects){try{$k=$o.GetType().Name}catch{continue}
 if($k -eq 'LogicPrefabReferenceObjectData' -and "$($o.Blueprint.Type)" -eq 'External' -and $o.Blueprint.External.FileGuid -eq $enOld.FileGuid){$o.Blueprint=New-Ref $enP;$n++}};if($n -ne 1){throw "engine in the plane $n"}
$vehicle.Update();$am.ModifyEbx($newName,$vehicle)
"engine: own prefab and settings, 6 own waves"
# 37 mm: own copy of the stock cannon's sound settings, its main shot is a War Thunder NS-37 recording (snd/ns37.py); bass, distant and reload layers stay stock
$bkS='Sound/Core/Weapons/Vehicle/37mm/Weapons_Vehicle_37mm_Airplane_SPC';if($am.GetEbxEntry($t37F.Sound.External.FileGuid).Name -ne $bkS){throw '37 mm sound is not the stock one'}
$tgKeys=@();TG-Wave 'NS37_HiFi';$bk=Copy-Ebx $bkS 'Gameplay/Vehicles/Custom_Il2N/Sound/NS37_SPC';$n=[OwnRt]::Run($bk.Objects);foreach($g in $tgKeys){$null=[OwnRt]::Map.Remove($g)};if($n -ne 2){throw "37 mm settings $n"}
$null=Add-NewAsset $bk @($bid);$t37F.Sound=New-Ref $bk;if($t37F.Sound.External.FileGuid -ne $bk.FileGuid){throw '37 mm sound write'};$t37.Update();$am.ModifyEbx($t37.RootObject.Name.ToString(),$t37)
"NS-37 sound: own settings, 1 own wave"
