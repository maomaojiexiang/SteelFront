# Slot 2: the roof DShK as an autocannon. The mount turns on its own while the turret stands still,
# the same way the stock Renault stops its turret bone for the small gun on top (And#91 / Not#471).
& {
 $root=$vehicle.RootObject;$links=$root.LinkConnections;$ze=$root.EventConnections
 $before=[TreeIx]::All($entity)
 function Same($a,$b){[object]::ReferenceEquals($a,$b)}
 function PtrD($o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
 function NewId($o){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$vehicle.AddObject($o,$false)}
 $used=[Collections.Generic.HashSet[uint32]]::new();foreach($o in $vehicle.Objects){try{$null=$used.Add([uint32]$o.Flags)}catch{}}
 function Fresh($o){$hi=[uint32]$o.Flags -band [uint32]0xfe000000L;$lo=[uint32]$o.Flags -band [uint32]0x01ffffffL;do{$lo=($lo+104729) -band 0x01ffffffL;$f=[uint32]($hi -bor $lo)}while(!$used.Add($f));$o.Flags=$f}
 function Twin($o){$n=[TreeIx]::Dup($o);if($n.GetType().GetProperty('Components')){$n.Components=[Activator]::CreateInstance($o.Components.GetType())};Fresh $n;NewId $n;return $n}
 function Place($o,[double]$x,[double]$y,[double]$z){$m=[Activator]::CreateInstance($o.Transform.GetType());$m.right.x=[single]1;$m.up.y=[single]1;$m.forward.z=[single]1;$m.trans.x=[single]($x*.86);$m.trans.y=[single]($y*.86);$m.trans.z=[single]($z*.86);$o.Transform=$m}
 function Prop($like,$a,[int]$f,$b,[int]$g,[int]$flags){$q=[TreeIx]::Dup($like);$q.Source=PtrD $a;$q.Target=PtrD $b;$q.SourceFieldId=$f;$q.TargetFieldId=$g;$q.SourceField='0x{0:x8}' -f $f;$q.TargetField='0x{0:x8}' -f $g;$q.Flags=$flags;$pc.Add($q)}
 function Into($o,[int]$f){@($pc|?{(Same $_.Target.Internal $o) -and $_.TargetFieldId -eq $f})}
 function FromOf($o,[int]$f){@($pc|?{(Same $_.Source.Internal $o) -and $_.SourceFieldId -eq $f})}
 $ON=Hx 0x94118d49L;$SEEN=Hx 0xd7535cf2L;$STANCE=Hx 0x3c3b59d3L;$OUT=Hx 0x0b87df4bL;$I1=Hx 0x0b87d373L;$I2=Hx 0x0b87d370L;$I3=Hx 0x0b87d371L;$AIMON=Hx 0x559a2d84L

 # what is already there
 $gun=$xb_w['LMG_Firing_FT-17'];if(!$gun){$gun=$xb_w['DT_Firing']};if(!$gun){throw 'roof gun: old slot 2 weapon'}
 $hold=[TreeIx]::Find($before,$gun);$unlock=$null;foreach($o in [TreeIx]::Kind($before,'BFUnlockComponentData')){if($o.Components.Count -and (Same $o.Components[0].Internal $gun)){$unlock=$o}}
 $filter=$null;foreach($o in [TreeIx]::Kind($before,'StanceFilterComponentData')){if($unlock -and @($o.Components|?{Same $_.Internal $unlock}).Count){$filter=$o}}
 if(!$filter -or $filter.ValidStances.Count -ne 1 -or $filter.ValidStances[0] -ne 1 -or $filter.Components.Count -ne 1){throw 'roof gun: stance 1 holder'}
 $bones=@([TreeIx]::Kind($before,'AimRotationBoneComponentData'))
 $turret=@($bones|?{$_.IsAimRotationBoneRoot});$barrel=@($bones|?{!$_.ApplyYaw -and $_.ApplyPitch});$cam=@([TreeIx]::Kind($before,'CameraComponentData')|?{$_.IsFirstPerson})
 if($turret.Count -ne 1 -or $barrel.Count -ne 1 -or $cam.Count -ne 1 -or $bones.Count -ne 4){throw 'roof gun: bones or camera'}
 $turret=$turret[0];$barrel=$barrel[0];$cam=$cam[0]
 if([Math]::Abs($turret.Transform.trans.y-1.3416) -gt 1e-3 -or [Math]::Abs($turret.Transform.trans.z-.9083) -gt 1e-3){throw 'roof gun: turret axis'}
 $chassis=[TreeIx]::Kind($before,'ChassisComponentData')[0]
 $part=@([TreeIx]::Kind($before,'PartComponentData')|?{$_.HealthStates.Count -eq 1 -and $_.HealthStates[0].Internal.PartIndex -eq 1});if($part.Count -ne 1 -or $part[0].PartLinks.Count){throw 'roof gun: part donor'};$part=$part[0]

 # bones and parts: a second turret bone at the end of the chassis keeps the order of all existing parts
 $ring=Twin $turret;$ring.IsAimRotationBoneRoot=$false
 $yaw=Twin $barrel;$yaw.ApplyYaw=$false;$yaw.ApplyPitch=$false # turns with the turret: a seat has one aim direction, and a bone that is switched off snaps to straight ahead
 $pitch=Twin $barrel
 Place $yaw .501 1.155943 -.570197;Place $pitch -.004 .341 .276
 $mesh=@{};foreach($ix in 5,9){$p=Twin $part;$h=[TreeIx]::Dup($part.HealthStates[0].Internal);NewId $h;$h.PartIndex=[uint32]$ix;$p.HealthStates=[Activator]::CreateInstance($part.HealthStates.GetType());$p.HealthStates.Add((PtrD $h));$p.PartLinks=[Activator]::CreateInstance($part.PartLinks.GetType());Place $p 0 0 0;$mesh[$ix]=$p}
 # the camera turns in place on its own bone above the gun: behind the gun it was blocked by the sight and sank into the turret
 $head=Twin $barrel;Place $head -.004 .821 .076
 $eye=Twin $cam;Place $eye .004 0 0
 foreach($row in @($cam,0),@($eye,1)){$s=[TreeIx]::Dup($row[0].StanceData);foreach($f in 'ValidStances','DefaultCameraForStances'){$l=[Activator]::CreateInstance($s.$f.GetType());$l.Add($row[1]);$s.$f=$l};$row[0].StanceData=$s;if($row[0].StanceData.ValidStances.Count -ne 1 -or $row[0].StanceData.ValidStances[0] -ne $row[1]){throw 'roof gun: camera stance'}}
 # three empty filters stay in the old place, so every later component keeps its number
 $p=[TreeIx]::Find($before,$filter);$moved=$p[0][$p[1]];$p[0].RemoveAt($p[1])
 foreach($k in 1..3){$hole=Twin $filter;$hole.ValidStances=[Activator]::CreateInstance($filter.ValidStances.GetType());$hole.ValidStances.Add(1);$p[0].Insert($p[1],(PtrD $hole))}
 Place $gun .005 0 1.40
 $chassis.Components.Add((PtrD $ring));$ring.Components.Add((PtrD $yaw))
 $yaw.Components.Add((PtrD $mesh[5]));$yaw.Components.Add((PtrD $pitch));$yaw.Components.Add((PtrD $head));$head.Components.Add((PtrD $eye))
 $pitch.Components.Add((PtrD $mesh[9]));$pitch.Components.Add($moved)
 $after=[TreeIx]::All($entity)
 if([TreeIx]::Moved($before,$after,'PartComponentData') -or $after.Count -ne $before.Count+10){throw "roof gun: part order $($before.Count) $($after.Count)"}
 foreach($key in 'ClientRuntimeComponentCount','ServerRuntimeComponentCount'){$entity.$key+=10}
 foreach($key in 'ClientRuntimeTransformationCount','ServerRuntimeTransformationCount'){$entity.$key+=7}

 # who turns: stance 0 = turret and main gun, stance 1 = roof gun
 $main=$zp_heflt;$tg=@(Into $turret $ON);if($tg.Count -ne 1 -or $tg[0].Source.Internal -isnot [FrostySdk.Ebx.AndEntityData]){throw 'roof gun: turret gate'}
 $tAnd=$tg[0].Source.Internal;if($tAnd.InputCount -ne 2){throw 'roof gun: turret gate inputs'}
 $aimIn=@(Into $tAnd $I1);$like=$aimIn[0];$fab=$like.Source.Internal;if($aimIn.Count -ne 1 -or $like.SourceFieldId -ne $AIMON -or $like.Flags -ne 1){throw 'roof gun: aim prefab'}
 # the turret follows the aim with either weapon
 foreach($q in @(Into $turret $ON)+@(Into $turret $SEEN)){Prop $like $q.Source.Internal $q.SourceFieldId $ring $q.TargetFieldId $q.Flags}
 $and0=Twin $tAnd;$and0.InputCount=2;Prop $like $fab $AIMON $and0 $I1 1;Prop $like $main $STANCE $and0 $I2 1
 $and1=Twin $tAnd;$and1.InputCount=2;Prop $like $fab $AIMON $and1 $I1 1;Prop $like $filter $STANCE $and1 $I2 1
 $bq=@(Into $barrel $ON)+@(Into $barrel $SEEN);if($bq.Count -ne 2){throw 'roof gun: barrel gate'}
 foreach($q in $bq){foreach($b in $yaw,$pitch,$head){Prop $like $and1 $OUT $b $q.TargetFieldId $q.Flags};$q.Source=PtrD $and0;$q.SourceFieldId=$OUT;$q.SourceField='0x{0:x8}' -f $OUT}
 $n=0;foreach($q in @($links|?{(Same $_.Source.Internal $barrel) -and (Same $_.Target.Internal $fab)})){foreach($b in $ring,$yaw,$pitch,$head){$k=[TreeIx]::Dup($q);$k.Source=PtrD $b;$links.Add($k);$n++}};if($n -ne 8){throw "roof gun: bone links $n"}
 Prop $like $filter $STANCE $fab (Get-Id32 'IS2RoofGun') 18

 # either first person camera counts as "inside"
 $orLike=@($pc|?{(Same $_.Source.Internal $cam) -and $_.Target.Internal -is [FrostySdk.Ebx.OrEntityData]})[0].Target.Internal;if(!$orLike -or "$($orLike.Realm)" -ne 'Realm_Client'){throw 'roof gun: or donor'}
 $inside=$null;$kept=0
 # the stock car hides the turret shell while its inside camera is on (CompareBool Hide -> part 29). The camera on the roof must not do that.
 $shell=@(FromOf $cam (Hx 0xfff52c2cL)|?{$_.Target.Internal -is [FrostySdk.Ebx.AndEntityData]}|%{$_.Target.Internal});if(!$shell.Count){$shell=@(FromOf $cam (Hx 0xfff52c2cL)|?{$_.Target.Internal -is [FrostySdk.Ebx.OrEntityData]}|%{FromOf $_.Target.Internal $OUT}|?{$_.Target.Internal -is [FrostySdk.Ebx.AndEntityData]}|%{$_.Target.Internal})}
 if($shell.Count -ne 1 -or $shell[0].InputCount -ne 2 -or "$($shell[0].Realm)" -ne 'Realm_Client'){throw "turret shell switch $($shell.Count)"};$shell=$shell[0]
 foreach($f in (Hx 0xfff52c2cL),(Hx 0xc9e1d573L)){
  $outs=@(FromOf $cam $f);if(!$outs.Count){throw 'roof gun: camera outputs'}
  $or=Twin $orLike;$or.InputCount=2;$entity.Components.Add((PtrD $or));foreach($q in $outs){if((Same $q.Target.Internal $shell)){$kept++;continue};$q.Source=PtrD $or;$q.SourceFieldId=$OUT;$q.SourceField='0x{0:x8}' -f $OUT}
  Prop $like $cam $f $or $I1 2;Prop $like $eye $f $or $I2 2;if(!$inside){$inside=$or}
 }

 if($kept -ne 1){throw "turret shell switch kept $kept"}

 # shots start at the eye. Its place is a constant in the turret frame, chosen by weapon (the scaling stage leaves ValueIfTrue alone, so true size here)
 $so=@($pc|?{(Same $_.Target.Internal $fab) -and $_.TargetFieldId -eq (Hx 0x65400f27L)});if($so.Count -ne 1 -or $so[0].Source.Internal -isnot [FrostySdk.Ebx.ConditionalVec3EntityData]){throw 'shot origin'}
 $so=$so[0].Source.Internal;$from=@(FromOf $so (Hx 0xac996e7aL));if($from.Count -ne 2){throw "shot origin users $($from.Count)"}
 $sp=Twin $so;$v=[TreeIx]::Dup($sp.ValueIfTrue);$v.x=[single].501;$v.y=[single]1.976943;$v.z=[single]-.494197;$sp.ValueIfTrue=$v
 $v=[TreeIx]::Dup($sp.ValueIfFalse);$v.x=[single]0;$v.y=[single]0;$v.z=[single]0;$sp.ValueIfFalse=$v
 if($sp.ValueIfTrue.y -ne [single]1.976943 -or $sp.ValueIfFalse.z -ne 0 -or [Math]::Abs($so.ValueIfFalse.z-1.463) -gt 1e-3){throw 'shot origin values'}
 foreach($q in $from){$q.Source=PtrD $sp}
 Prop $like $so (Hx 0xac996e7aL) $sp (Hx 0xadcd4b5cL) 1;Prop $like $filter $STANCE $sp (Hx 0x6b535a76L) 1
 $entity.Components.Add((PtrD $sp))

 # the gun itself
 $fx=Copy-Ebx 'Gameplay/Vehicles/common/WeaponData/FT-17/FRA_FT-17_20mm_HE_Firing' 'Gameplay/Vehicles/Custom_IS2/DShK_Firing'
 $fn=@($fx.Objects|?{$_ -is [FrostySdk.Ebx.FiringFunctionData]});if($fn.Count -ne 1){throw 'DShK function'};$fn=$fn[0]
 $bl=$fn.Shot.ProjectileData.Internal;$ex=$bl.Explosion.Internal
 if($fn.FireLogic.RateOfFire -ne 359 -or $fn.Ammo.MagazineCapacity -ne 15 -or $bl.StartDamage -ne 17.5 -or $ex.BlastDamage -ne 22){throw 'DShK donor'}
 $fn.FireLogic.RateOfFire=300;$fn.Ammo.MagazineCapacity=50;$fn.Ammo.AutoReplenishDelay=[single]30;$arr=$fn.FireLogic.ReloadInfoArray;$r=$arr[0];$r.ReloadTime=6;$arr[0]=$r
 $fn.Shot.InitialSpeed.z=500;$fn.Shot.SpawnVisualAtWeaponBone=$true
 $bl.StartDamage=35;$bl.EndDamage=25;$bl.DamageFalloffStartDistance=100;$bl.DamageFalloffEndDistance=250;$bl.TimeToLive=2
 $ex.BlastDamage=15;$ex.BlastRadius=[single]1.5;$ex.InnerBlastRadius=[single]1.49
 # damage by target: the heavy machine gun bullet does nothing to tanks (light, heavy, landship, artillery truck), .4 to armoured cars, .6 to open transports; the blast already spares armour
 $hb=@($am.GetEbx('Gameplay/Vehicles/common/WeaponData/HMG_Firing_Open').Objects|?{$_ -is [FrostySdk.Ebx.BulletEntityData]});if($hb.Count -ne 1){throw 'DShK bullet kind'}
 $bl.MaterialPair=[TreeIx]::Dup($hb[0].MaterialPair)
 if(('{0:x8}' -f [uint32]$bl.MaterialPair.Packed) -ne '3a7d8000' -or ('{0:x8}' -f [uint32]$ex.MaterialPair.Packed) -ne '5d258000' -or $bl.StartDamage -ne 35 -or $ex.BlastDamage -ne 15){throw 'DShK damage kind'}
 'DShK: heavy machine gun bullet, no damage to tanks'
 foreach($l in $fn.FireEffects1p,$fn.FireEffects3p){for($j=$l.Count-1;$j -ge 0;$j--){if($am.GetEbxEntry($l[$j].Effect.External.FileGuid).Name -like '*ShellEjection*'){$l.RemoveAt($j)}else{$e=$l[$j];$e.Offset.z=[single].05;$l[$j]=$e}}}
 $fn.Sound=New-Ref $script:muteSpc
 # the donor swaps a part used magazine 5 s after the last shot, and the gun is dead for the 6 s that takes; 30 s leaves it alone in a fight
 if($fn.FireLogic.RateOfFire -ne 300 -or $fn.Ammo.AutoReplenishDelay -ne 30 -or $fn.FireLogic.ReloadInfoArray[0].ReloadTime -ne 6 -or $fn.Shot.InitialSpeed.z -ne 500){throw 'DShK values'}
 $null=Add-NewAsset $fx @($bid);$gun.WeaponFiring=ToWRef $fx $fx.RootObject.Data.Internal
 $unlock.UnlockIdentifier=$script:zd_u.RootObject.Identifier;$unlock.UnlockAssetGuid=$script:zd_u.RootInstanceGuid

 # the Renault presses the reload key by itself 10 s after a cannon shot. Every gun hears it, so a part used DShK magazine was swapped in the middle of a fight.
 # The 122 loads on its own and does not need it: cut the timer from the switch behind that key press.
 $rk=@($vehicle.Objects|?{$_ -is [FrostySdk.Ebx.InputModifierEntityData] -and $_.Action -eq $fn.FireLogic.ReloadInputAction -and $_.Offset -eq 1});if($rk.Count -ne 1){throw "reload key press $($rk.Count)"}
 $rb=@($pc|?{(Same $_.Target.Internal $rk[0]) -and $_.Source.Internal -is [FrostySdk.Ebx.BoolEntityData]});if($rb.Count -ne 1){throw 'reload key switch'};$rb=$rb[0].Source.Internal
 $re=@($ze|?{(Same $_.Target.Internal $rb) -and $_.TargetEvent.Id -eq (Get-Id32 'SetTrue')});if($re.Count -ne 1 -or $re[0].Source.Internal -isnot [FrostySdk.Ebx.DelayEntityData] -or $re[0].Source.Internal.Delay -ne 10 -or $rb.DefaultValue){throw 'reload key timer'}
 if(!$ze.Remove($re[0]) -or @($ze|?{(Same $_.Target.Internal $rb) -and $_.TargetEvent.Id -eq (Get-Id32 'SetTrue')}).Count){throw 'reload key cut'}
 'DShK: a cannon shot no longer presses the reload key'

 # sound: the shooter hears the inside recording, everybody else the outside one
 $shot=@($ze|?{(Same $_.Source.Internal $gun) -and $_.TargetEvent.Id -eq $ids9['IS2MgFire']});if($shot.Count -ne 1){throw 'DShK shot event'};$shot=$shot[0];$sfx=$shot.Target.Internal
 function Ev($a,[int]$f,$b,[int]$g){$q=[TreeIx]::Dup($shot);foreach($n in 'SourceEvent','TargetEvent'){$s=[TreeIx]::Dup($shot.$n);$s.Id=$(if($n -eq 'SourceEvent'){$f}else{$g});if($s.GetType().GetProperty('Name')){$s.Name='0x{0:x8}' -f $s.Id};$q.$n=$s};$q.Source=PtrD $a;$q.Target=PtrD $b;$ze.Add($q)}
 $cmp=@($vehicle.Objects|?{$_ -is [FrostySdk.Ebx.CompareBoolEntityData] -and "$($_.Realm)" -eq 'Realm_Client' -and $_.TriggerOnPropertyChange -and !$_.TriggerOnStart})[0];if(!$cmp){throw 'DShK compare donor'}
 $cmp=Twin $cmp;$cmp.Flags=[uint32](($cmp.Flags -band 0x1ffffff)+4*0x2000000);Prop $like $inside $OUT $cmp (Get-Id32 'Bool') 2
 $null=$ze.Remove($shot)
 foreach($row in @('IS2DshkIn',$false,'OnTrue','OnFalse'),@('IS2DshkOut',$true,'OnFalse','OnTrue')){
  $g=[FrostySdk.Ebx.EventGateEntityData]::new();$g.Realm='Realm_Client';$g.Default=$row[1];$g.Flags=[uint32]36857178;Fresh $g;NewId $g
  $entity.Components.Add((PtrD $g))
  Ev $gun -1308977461 $g (Get-Id32 'In');Ev $cmp (Get-Id32 $row[2]) $g (Get-Id32 'Open');Ev $cmp (Get-Id32 $row[3]) $g (Get-Id32 'Close');Ev $g (Get-Id32 'Out') $sfx $ids9[$row[0]]
 }
 foreach($o in $and0,$and1,$cmp){$entity.Components.Add((PtrD $o))}
 "DShK: 7 components, parts 5 and 9, turret follows both guns, $n bone links, shots from the eye"
}
