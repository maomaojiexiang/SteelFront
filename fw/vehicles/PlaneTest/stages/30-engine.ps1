# v0.1040 engine sound: own copies of the stock engine prefab and its sound settings; six waves are War Thunder Stuka recordings (snd/engine.py,
# stock chunk layout and level): low/high rpm outside and in the cockpit, distant, fly-by. Start, stop, backfire, prop strain, wind stay stock.
# The stock prefab is shared with the Salmson and the Rumpler and is left alone. Uses TG-Wave from 25-gunner.
$enB='Sound/Core/Vehicles/Air/Halberstadt_CLII/Vehicles_Air_Halberstadt_CLII_';$tgKeys=@()
foreach($k in 'En_Low','En_High','En_LowInt','En_HighInt','En_Distant','En_FlyBy'){if($tgSj.$k.stock -notlike "$enB*"){throw "engine wave $k is made from $($tgSj.$k.stock)"};TG-Wave $k}
$enS=Copy-Ebx ($enB+'SPC') 'Gameplay/Vehicles/Custom_PlaneTest/Sound/JU87_Engine_SPC'
$n=[OwnRt]::Run($enS.Objects);foreach($g in $tgKeys){$null=[OwnRt]::Map.Remove($g)}
if($n -ne 12 -or @([OwnRt]::Refs($enS.Objects)|?{$tgKeys -contains $_}).Count){throw "engine settings: $n references moved"}   # each wave: one parameter, one line in the reference list
$null=Add-NewAsset $enS @($bid)
$enP=Copy-Ebx ($enB+'Prefab') 'Gameplay/Vehicles/Custom_PlaneTest/Sound/JU87_Engine_Prefab';$enOld=$am.GetEbx($enB+'Prefab')
Add-OwnMap ($enB+'SPC') $enS;$m=[OwnRt]::Run($enP.Objects);$null=[OwnRt]::Map.Remove($am.GetEbxEntry($enB+'SPC').Guid);if($m -ne 1){throw "engine prefab: $m"}
$null=Add-NewAsset $enP @($bid)
$n=0;foreach($o in $vehicle.Objects){try{$k=$o.GetType().Name}catch{continue}
 if($k -eq 'LogicPrefabReferenceObjectData' -and "$($o.Blueprint.Type)" -eq 'External' -and $o.Blueprint.External.FileGuid -eq $enOld.FileGuid){$o.Blueprint=New-Ref $enP;$n++}};if($n -ne 1){throw "engine in the plane $n"}
$vehicle.Update();$am.ModifyEbx($newName,$vehicle)
"engine: own prefab and settings, 6 own waves"
# 37 mm: own copy of the stock cannon's sound settings, its main shot is a War Thunder BK 3.7 recording (snd/bk37.py); bass, distant and reload layers stay stock
$bkS='Sound/Core/Weapons/Vehicle/37mm/Weapons_Vehicle_37mm_Airplane_SPC';if($am.GetEbxEntry($t37F.Sound.External.FileGuid).Name -ne $bkS){throw '37 mm sound is not the stock one'}
$tgKeys=@();TG-Wave 'BK37_HiFi';$bk=Copy-Ebx $bkS 'Gameplay/Vehicles/Custom_PlaneTest/Sound/BK37_SPC';$n=[OwnRt]::Run($bk.Objects);foreach($g in $tgKeys){$null=[OwnRt]::Map.Remove($g)};if($n -ne 2){throw "37 mm settings $n"}
$null=Add-NewAsset $bk @($bid);$t37F.Sound=New-Ref $bk;if($t37F.Sound.External.FileGuid -ne $bk.FileGuid){throw '37 mm sound write'};$t37.Update();$am.ModifyEbx($t37.RootObject.Name.ToString(),$t37)
"BK 3.7 sound: own settings, 1 own wave"
