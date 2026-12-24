# Private Mark V indirect-fire setup. Loaded by 70-artillery in its local scope.
 function NewNode85($o,$parent){
  $o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
  $v.AddObject($o,$false)
  if($parent){$parent.Components.Add((Ref85 $o))}
  return $o
 }
 function Wire85($src,[int]$si,$dst,[int]$di,[int]$flags=1){
  $list=if($flags -eq -1){,$root.LinkConnections}else{,$root.PropertyConnections}
  $c=Clone85 $list[0]
  $c.Source=Ref85 $src
  $c.Target=Ref85 $dst
  $c.SourceFieldId=$si
  $c.TargetFieldId=$di
  $c.SourceField='0x{0:x8}' -f $si
  $c.TargetField='0x{0:x8}' -f $di
  if($flags -ne -1){$c.Flags=$flags}
  $list.Add($c)
 }
 function Event85($src,$si,$dst,$di,$realm='ClientAndServer'){
  $c=Clone85 $root.EventConnections[0]
  $c.Source=Ref85 $src
  $c.Target=Ref85 $dst
  SetEvent85 $c SourceEvent $si
  SetEvent85 $c TargetEvent $di
  $c.TargetType='EventConnectionTargetType_'+$realm
  $root.EventConnections.Add($c)
 }
 # Stock Mark V indirect fire uses a forward-only velocity and a gravity of 35.
 # Flat maximum at 45 degrees is v^2/g. Zero has no artificial minimum.
 $speed=[single][Math]::Sqrt(100*35)
 $flare.Gravity=[single]-35
 $ff.Shot.InitialSpeed.y=0
 $ff.Shot.InitialSpeed.z=$speed
 $ff.Shot.InheritWeaponSpeedAmount=0
 $ff.Shot.ActiveForceSpawnToCamera=$true
 $ff.Shot.ForceSpawnToCamera=$false
 # Reuse only the Infiltrator's firing patch, not its projectile or speed.
 $elite=$am.GetEbxEntry('Xpack3/Sound/Core/Gadgets/FlareGunElite/FlareGunElite_Fire')
 $flareGun=$am.GetEbx('Gameplay/Gadgets/Scout/FlareGun/FlareGun')
 $signal=Unique85 @($flareGun.Objects|Where-Object {$_ -is [FrostySdk.Ebx.FiringFunctionData] -and $_.Sound.External.FileGuid -eq $elite.Guid}) 'elite signal gun'
 $ff.Sound=$signal.Sound
 $smoke=Unique85 @($root.EventConnections|Where-Object {[object]::ReferenceEquals($_.Source.Internal,$w) -and $_.TargetEvent.Id -eq -542737316}) 'old smoke cue'
 $null=$root.EventConnections.Remove($smoke)
 "T3485: $($elite.Name), removed smoke launch event"

 $flare.InitialSpeed=$speed
 $fl.Update()
 $gun.Update()
 $am.ModifyEbx($p+'T3485_Barrage_Flare',$fl)
 $am.ModifyEbx($p+'Barrage_Flare_T3485',$gun)
 # Give this vehicle a private indirect-fire controller with an exported inner data pointer.
 $idf=Copy-Ebx 'Gameplay/Vehicles/common/WeaponData/IndirectFire_MarkV' ($p+'IndirectFire_T3485')
 $ctrl=$idf.RootObject.Data.Internal
 $ctrl.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),1))
 $ctrl.Dispersion.MaxAngle=0
 $ctrl.Dispersion.MinAngle=0
 $ctrl.Dispersion.DispersionFiring=0
 Add-NewAsset $idf @($bid)
 $import=[FrostySdk.IO.EbxImportReference]::new()
 $import.FileGuid=$idf.FileGuid
 $import.ClassGuid=$ctrl.GetInstanceGuid().ExportedGuid
 $w.CustomWeaponType=[FrostySdk.Ebx.PointerRef]::new($import)
 # Match the vehicle metadata item rather than the donor smoke generator.
 $giver85=($v.RootObject.Name.ToString() -split '/')[-1]
 [long]$hash85=5381
 foreach($ch85 in $giver85.ToCharArray()){$hash85=(($hash85*33) -bxor [int]$ch85) -band 4294967295L}
 $vehicleUI85=$am.GetEbx('UI/Metadata/UIVehicleMetaData')
 $row85=Unique85 @($vehicleUI85.Objects|Where-Object {"$($_.Name)" -eq 'ID_T3485_VNAME_UP' -and $_.ItemIds -contains [uint32]$hash85}) 'T3485 vehicle attribution'
 $w.DamageGiverName=$giver85
 $w.WeaponItemHash=[uint32]$hash85
 # Use the native artillery projection, minimap range and input logic.
 $mark=$am.GetEbx('Gameplay/Vehicles/GBR_MarkV/GBR_MarkV')
 $aim=$am.GetEbx('Gameplay/Vehicles/Prefabs/Aiming/AimPrefab_MarkV_Driver_MP')
 $aa=Copy-Ebx 'Gameplay/Vehicles/Prefabs/AimArtillery' ($p+'AimArtillery_T3485')
 $fields=(One85 $aa ([FrostySdk.Ebx.InterfaceDescriptorData])).Fields
 $settings=@{
  '-1016712164'='Float32 0.18'
  '-1079412952'='LinearTransform ((1,0,0),(0,1,0),(0,0,1),(1,80,1))'
  '773140030'='Int32 2'
  '1377338772'='Float32 15'
  '1377338775'='Float32 0.067'
  '-2145280713'='Float32 100'
  # MPMinimapControllerLogic applies a 5x multiplier in expanded mode.
  '-141474864'='Float32 30'
 }
 foreach($key in $settings.Keys){
  $field=Unique85 @($fields|Where-Object {$_.Id -eq [int]$key}) $key
  $field.Value=$settings[$key]
 }
 # Use one live selection for the projection and the minimap mode. In the
 # stock controller the post-shot size selector is inverted. Force the
 # normal size whenever the projection closes, even after its timer resets.
 $mapGate=One85 $aa ([FrostySdk.Ebx.MultiPropertyGateEntityData])
 $iface=$aa.RootObject.Interface.Internal
 # The tank exits immediately. Do not enter Mark V's shell-follow mode:
 # it hides the range layer and closes both projection update gates.
 # Keep the native shot timer for the primary-slot pulse alone.
 $shotState=Unique85 @($aa.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BoolEntityData] -and $_.Flags -eq 126790031}) 'shot state'
 $aimState=Clone85 $shotState
 $aimState.Flags=126790039
 $aimState.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $aa.AddObject($aimState,$false)
 $aa.RootObject.Objects.Add((Ref85 $aimState))
 $shotEvents=@($aa.RootObject.EventConnections|Where-Object {$_.Source.Internal.Flags -eq 518723654})
 if($shotEvents.Count -ne 3 -or $aimState.DefaultValue){throw 'shot transition'}
 foreach($ev in $shotEvents){
  if([object]::ReferenceEquals($ev.Target.Internal,$shotState)){continue}
  if($ev.Target.Internal.Flags -notin 35890083,181388845){throw 'unknown shot event'}
  $null=$aa.RootObject.EventConnections.Remove($ev)
 }
 $hidden=[FrostySdk.Ebx.NotEntityData]::new()
 $hidden.Realm='Realm_Client'
 $hidden.Flags=[uint32]138276978
 $hidden.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $aa.AddObject($hidden,$false)
 $aa.RootObject.Objects.Add((Ref85 $hidden))
 & {
  $root=$aa.RootObject
  foreach($id in 209689704,-992194622,773140030){
   $edge=Unique85 @($root.PropertyConnections|Where-Object {[object]::ReferenceEquals($_.Target.Internal,$mapGate) -and $_.TargetFieldId -eq $id}) 'minimap gate input'
   $root.PropertyConnections.Remove($edge)|Out-Null
  }
  Wire85 $iface -1913400440 $mapGate 209689704 2
  Wire85 $iface -1913400440 $hidden 5862146 2
  Wire85 $hidden 193453899 $mapGate -992194622 2
  Wire85 $iface -141474864 $mapGate 773140030 2
  $follow=@($root.PropertyConnections|Where-Object {[object]::ReferenceEquals($_.Source.Internal,$shotState) -and $_.TargetFieldId -ne 1271311124})
  if($follow.Count -ne 6){throw 'shell-follow inputs'}
  foreach($edge in $follow){$edge.Source=Ref85 $aimState}
 }
 if(!$StdCfg.MortarIsolation -or $StdCfg.LowArcOnly){
 # The shell-follow flag is unused on this vehicle. Reuse that connection
 # for local clearance feedback on the native targeting ring itself.
 $ringAsset=Copy-Ebx 'UI/Ingame/Minimap/Widgets/MinimapArtilleryProjectionWidget' ($p+'ArcReticle')
 $ring=Unique85 @($ringAsset.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BFUIElementBitmapEntityData] -and "$($_.InstanceName)" -eq 'Ring 5'}) 'mortar ring'
 $ring.Alpha=[single]0.95
 $colour=[FrostySdk.Ebx.ConditionalVec3EntityData]::new()
 $colour.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $colour.Realm='Realm_Client'
 $colour.Flags=145673510
 $colour.ValueIfTrue.x=1
 $colour.ValueIfTrue.y=[single]0.015
 $colour.ValueIfTrue.z=[single]0.015
 $colour.ValueIfFalse.x=0
 $colour.ValueIfFalse.y=1
 $colour.ValueIfFalse.z=1
 $ringAsset.AddObject($colour,$false)
 $ringAsset.RootObject.Object.Internal.Components.Add((Ref85 $colour))
 & {
  $root=$ringAsset.RootObject
  $old=@($root.PropertyConnections|Where-Object {[object]::ReferenceEquals($_.Target.Internal,$ring) -and $_.TargetFieldId -in 901540267,212387320})
  if($old.Count -ne 2){throw 'ring visibility and tint'}
  foreach($edge in $old){$null=$root.PropertyConnections.Remove($edge)}
  Wire85 $root.Interface.Internal -48810809 $colour 1800624758 2
  Wire85 $colour -1399230854 $ring 212387320 2
  # The original point and range remain visible even when spread is zero.
  foreach($element85 in $root.Object.Internal.Layers[0].Internal.Elements){
   $target85=$element85.Internal
   if("$($target85.InstanceName)" -notin 'Hit Icon','Range'){continue}
   $tint85=Unique85 @($root.PropertyConnections|Where-Object {[object]::ReferenceEquals($_.Target.Internal,$target85) -and $_.TargetFieldId -eq 212387320}) 'native point colour'
   $null=$root.PropertyConnections.Remove($tint85)
   Wire85 $colour -1399230854 $target85 212387320 2
  }
  $status85=[FrostySdk.Ebx.ConditionalStringEntityData]::new()
  $status85.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
  $status85.Realm='Realm_Client'
  $status85.Flags=136422126
  $status85.ValueIfTrue='BLOCK'
  $status85.ValueIfFalse='OK'
  $ringAsset.AddObject($status85,$false)
  $root.Object.Internal.Components.Add((Ref85 $status85))
  $caption85=One85 ($am.GetEbx('UI/Ingame/Minimap/Widgets/MinimapArtilleryProjectionWidget',$true)) ([FrostySdk.Ebx.BFUIElementTextFieldEntityData])
  $caption85.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
  $caption85.InstanceName='ArcStatus'
  $caption85.InstanceNameHash=Get-Hash32 'ArcStatus'
  $caption85.Offset.Y+=62
  $ringAsset.AddObject($caption85,$false)
  $root.Object.Internal.Layers[0].Internal.Elements.Add((Ref85 $caption85))
  Wire85 $root.Interface.Internal -48810809 $status85 1800624758 2
  Wire85 $status85 -1399230854 $caption85 -1235896070 2
  Wire85 $colour -1399230854 $caption85 212387320 2
 }
 Add-NewAsset $ringAsset @($bid)
 $hudRef=One85 $aa ([FrostySdk.Ebx.BFUIDynamicWidgetReferenceEntityData])
 $hudRef.Blueprint=New-Ref $ringAsset
 $feedback=Unique85 @($aa.RootObject.PropertyConnections|Where-Object {$_.TargetFieldId -eq -48810809 -and [object]::ReferenceEquals($_.Target.Internal,$hudRef)}) 'artillery feedback'
 if(@($fields|Where-Object Id -eq 848803151).Count -ne 1 -or @($aa.RootObject.PropertyConnections|Where-Object {$_.SourceFieldId -eq 848803151 -and [object]::ReferenceEquals($_.Source.Internal,$iface)}).Count){throw 'reserved aim port'}
 if($StdCfg.ArcInPrefab){
  if(!$StdCfg.StaticArcOnly){
   $los85=$am.GetEbx('Gameplay/Vehicles/Prefabs/Aiming/Aim3pWeaponLOSGate')
   $port85=Unique85 @($los85.RootObject.Interface.Internal.OutputLinks|Where-Object Id -eq -366744154) 'LOS owner'
   if(@($iface.OutputLinks|Where-Object Id -eq $port85.Id).Count){throw 'duplicate owner port'}
   $iface.OutputLinks.Add((Clone85 $port85))
  }
  . "$PSScriptRoot\73-support.ps1"
 }else{
 $feedback.Source=Ref85 $iface
 $feedback.SourceFieldId=848803151
 $feedback.SourceField='0x{0:x8}' -f 848803151
 }
 }
 Add-NewAsset $aa @($bid)
 $pref=Unique85 @($aim.Objects|Where-Object {$_ -is [FrostySdk.Ebx.LogicPrefabReferenceObjectData] -and $am.GetEbxEntry($_.Blueprint.External.FileGuid).Name -like '*/AimArtillery'}) 'artillery prefab'
 $pref.Blueprint=New-Ref $aa
 $null=NewNode85 $pref $entity

 # Append the native camera to the unlocked stance. Never remove the four
 # exported barrel nodes or change the original sequential firing mode.
 $stockCam=Unique85 @($mark.Objects|Where-Object {$_ -is [FrostySdk.Ebx.CameraComponentData] -and $_.StanceData.ValidStances.Count -eq 1 -and $_.StanceData.ValidStances[0] -eq 1 -and $_.UseOverrideTransform -and $_.Flags -eq 161497746}) 'Mark V camera'
 $bone=Unique85 @($mark.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BoneComponentData] -and $_.Flags -eq 139532239}) 'camera anchor'
 $locator=Unique85 @($mark.Objects|Where-Object {$_ -is [FrostySdk.Ebx.LocatorComponentData] -and $_.Flags -eq 121537575}) 'locator'
 if($w.Components.Count -ne 4 -or $bone.Components.Count -ne 1 -or ![object]::ReferenceEquals($bone.Components[0].Internal,$stockCam)){throw 'camera subtree'}
 $driver=Unique85 @($v.Objects|Where-Object {$_ -is [FrostySdk.Ebx.DiceShooterVehicleEntryComponentData] -and $w.GetType().Assembly.GetType('FrostySdk.Ebx.DiceShooterVehicleEntryComponentData').GetProperty('NumberOfStances').GetValue($_) -eq 4}) 'driver'
 $cams=@($v.Objects|Where-Object {$_ -is [FrostySdk.Ebx.CameraComponentData] -and $_.StanceData.ValidStances -contains 3})
 if($cams.Count -ne 2){throw 'driver cameras'}
 foreach($c in $cams){
  foreach($k in 'ValidStances','DefaultCameraForStances'){
   $a=$c.StanceData.$k
   if($a.Count -ne 4 -or $a[3] -ne 3){throw 'camera stances'}
   $a.RemoveAt(3)
  }
 }
 $stockCam.StanceData.ValidStances[0]=3
 $stockCam.StanceData.DefaultCameraForStances[0]=3
 $stockCam.CameraSoundData=[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef])
 $stockCam.FieldOfView=45
 $locator.Transform.trans.y=[single]0.55
 $locator.Transform.trans.z=[single]0.8
 foreach($hud in $stockCam.Camera.Internal.Hud){
  $null=NewNode85 $hud.Internal $null
 }
 $null=NewNode85 $stockCam.Camera.Internal $null
 $null=NewNode85 $stockCam $null
 $null=NewNode85 $bone $gate
 $null=NewNode85 $locator $gate

 foreach($key in 'ClientRuntimeComponentCount','ServerRuntimeComponentCount','ClientRuntimeTransformationCount','ServerRuntimeTransformationCount'){
  $entity.$key+=3
 }
 $query=Unique85 @($root.LinkConnections|Where-Object {$_.SourceFieldId -eq 452546764 -and [object]::ReferenceEquals($_.Target.Internal,$entity) -and $_.Source.Internal -is [FrostySdk.Ebx.TransformQueryEntityData] -and $_.Source.Internal.AlwaysEnabled}|ForEach-Object {$_.Source.Internal}) 'hull query'
 # External ports from AimPrefab_MarkV_Driver_MP -> AimArtillery.
 Wire85 $stance 1010522579 $pref -1674770873 1
 if($StdCfg.MortarIsolation){
  $activeCam85=$stockCam
  $cameraPort85=-709588
 }else{
 # A destroyed tank must not retain an active projection across respawns.
 # Match the vehicle's native OnDestroyed networked client event.
 $live85=NewNode85 ([FrostySdk.Ebx.BoolEntityData]::new()) $entity
 $live85.Flags=126889911
 $live85.Realm='Realm_Client'
 $live85.DefaultValue=$true
 Event85 $entity -1452333337 $live85 668205626 NetworkedClient
 Event85 $entity -1036968738 $live85 -1541066415 Client
 $activeCam85=NewNode85 ([FrostySdk.Ebx.AndEntityData]::new()) $entity
 $activeCam85.Flags=155799510
 $activeCam85.Realm='Realm_Client'
 $activeCam85.InputCount=2
 Wire85 $live85 225375086 $activeCam85 193450867 2
 Wire85 $stockCam -709588 $activeCam85 193450864 2
  $cameraPort85=193453899
 }
 Wire85 $activeCam85 $cameraPort85 $pref 121659093 2
 # The original driver camera OR stays live outside the flare stance.
 $normal=Unique85 @($v.Objects|Where-Object {$_ -is [FrostySdk.Ebx.OrEntityData] -and $_.Flags -eq 137193224}) 'normal camera OR'
 $normalPins=@($root.PropertyConnections|Where-Object {[object]::ReferenceEquals($_.Target.Internal,$normal) -and $_.SourceFieldId -eq -709588 -and $cams -contains $_.Source.Internal})
 if($normalPins.Count -ne 2){throw 'normal cameras'}
 $cancel=NewNode85 ([FrostySdk.Ebx.OrEntityData]::new()) $entity
 $allow=NewNode85 ([FrostySdk.Ebx.NotEntityData]::new()) $entity
 $showMap=NewNode85 ([FrostySdk.Ebx.AndEntityData]::new()) $entity
 $cancel.Flags=137193229
 $allow.Flags=138276979
 $showMap.Flags=155799509
 foreach($node in $cancel,$allow,$showMap){$node.Realm='Realm_Client'}
 $cancel.InputCount=2
 $showMap.InputCount=2
 Wire85 $normal 193453899 $cancel 193450867 2
 Wire85 $pref 1271311124 $cancel 193450864 2
 Wire85 $cancel 193453899 $allow 5862146 2
 Wire85 $allow 193453899 $showMap 193450867 2
 Wire85 $activeCam85 $cameraPort85 $showMap 193450864 2
 Wire85 $showMap 193453899 $pref -1913400440 2
 Wire85 $w 927994776 $pref 927994776 2
 Wire85 $query 1849681172 $pref -837496469 2
 Wire85 $pref -1074540646 $bone -2024647575 2
 Wire85 $pref -657517494 $stockCam -983854482 2
 Wire85 $pref -248450604 $locator 0 -1
 if($StdCfg.ArcInPrefab -and !$StdCfg.StaticArcOnly){Wire85 $pref -366744154 $entity 0 -1}
 Wire85 $pref 266823830 $entity 0 -1
 Wire85 $driver -773028713 $pref -773028713 -1
 Event85 $driver 1577401599 $pref -182176866 Client
 Event85 $driver 47785047 $pref 775358998 Client
 Event85 $w -1308977461 $pref -1308977461

 # The native post-shot boolean is set by Delay 33 on WeaponFired and
 # cleared by Delay 34. It cannot fire when switching away without shooting.
 $pulse=Unique85 @($aa.RootObject.PropertyConnections|Where-Object {$_.TargetFieldId -eq 1271311124 -and $_.Source.Internal -is [FrostySdk.Ebx.BoolEntityData]}) 'return pulse'
 if($pulse.Source.Internal.DefaultValue){throw 'primary forced at rest'}
 $returnInput=[FrostySdk.Ebx.InputModifierEntityData]::new()
 $returnInput.Action=871087123
 $returnInput.Realm='Realm_ClientAndServer'
 $returnInput.Scale=1
 $returnInput.Offset=1
 $returnInput.Enabled=$false
 $returnInput.Flags=[uint32]503316480
 $null=NewNode85 $returnInput $entity
 Wire85 $driver -773028713 $returnInput 0 -1
 Wire85 $pref 1271311124 $returnInput 2662400 1
 if(!$StdCfg.MortarIsolation -or ($StdCfg.LowArcOnly -and !$StdCfg.ArcInPrefab)){
  . "$PSScriptRoot\73-support.ps1"
 }elseif($StdCfg.RadioLeak){
  # Keep the stock camera and the private targeting prefab independent.
  $live85=NewNode85 ([FrostySdk.Ebx.BoolEntityData]::new()) $entity
  $live85.Flags=126889911
  $live85.Realm='Realm_Client'
  $live85.DefaultValue=$true
  Event85 $entity -1452333337 $live85 668205626 NetworkedClient
  Event85 $entity -1036968738 $live85 -1541066415 Client
  & "$PSScriptRoot\73-support.ps1" -RadioOnly85
 }elseif($StdCfg.ArcInPrefab){
  'T3485 isolation: arc queries in artillery prefab, no leak, radio or lifecycle hooks'
 }else{
  'T3485 isolation: native reticle, no arc queries, leak, radio or lifecycle hooks'
 }
 $v.Update()
 "T3485: indirect fire, speed $speed, camera stance 3, return pulse 180 ms"
