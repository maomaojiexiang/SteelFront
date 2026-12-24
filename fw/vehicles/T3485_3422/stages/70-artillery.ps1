# v3422 has working input tables and projectile registry. Keep both exported IDs.
& {
 $p='Gameplay/Vehicles/Custom_T3485/'
 $v=$am.GetEbx($StdCfg.Asset)
 $root=$v.RootObject
 $entity=$root.Object.Internal
 $fl=$am.GetEbx($p+'T3485_Barrage_Flare')
 $gun=$am.GetEbx($p+'Barrage_Flare_T3485')
 function Ref85($o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
 function Unique85($items,$where){
  if(@($items).Count -ne 1 -or $null -eq $items){throw "Expected one $where, got $(@($items).Count)"}
  @($items)[0]
 }
 function One85($a,[type]$type){Unique85 @($a.Objects|Where-Object {$_ -is $type}) $type.Name}
 function Clone85($o){$o.GetType().GetMethod('MemberwiseClone',[Reflection.BindingFlags]'NonPublic,Instance').Invoke($o,$null)}
 function SetEvent85($c,$k,[int]$id){
  $ev=Clone85 $c.$k
  $ev.Id=$id
  $ev.Name='0x{0:x8}' -f $id
  $c.$k=$ev
 }
 $w=Unique85 @($v.Objects|Where-Object {$_ -is [FrostySdk.Ebx.WeaponComponentData] -and $_.WeaponFiring.External.FileGuid -eq $gun.FileGuid}) 'launcher'
 $stance=Unique85 @($v.Objects|Where-Object {$_ -is [FrostySdk.Ebx.StanceFilterComponentData] -and $_.ValidStances -contains 3}) 'stance 3'
 $gate=$stance.Components[0].Internal
 if(![object]::ReferenceEquals($gate.Components[2].Internal,$w)){throw 'flare gate'}
 $orig=$am.GetEbx('Gameplay/Gadgets/Scout/FlareGun/Flare_Projectile_Signal')
 $flare=One85 $fl ([FrostySdk.Ebx.FlareEntityData])
 $ff=One85 $gun ([FrostySdk.Ebx.FiringFunctionData])
 if($ff.Shot.ProjectileData.External.ClassGuid -ne $flare.GetInstanceGuid().ExportedGuid -or $ff.Shot.Projectile.External.FileGuid -ne $fl.FileGuid){throw 'flare registration'}
 # Check the verified launcher before installing the indirect-fire camera.
 if($w.Components.Count -ne 4 -or $w.CustomWeaponType.Type -ne 'Null' -or $ff.FireLogic.ReloadInfoArray[0].ReloadTime -ne 120){throw 'stock launcher'}
 $flare.TimeToLive=[single]35
 $flare.CollisionSpeedMultiplier=0
 # The infantry flare forces every shell to credit U_FlareGun_Elite.
 # Match the native HMS Lance salvo, retaining the captured vehicle owner.
 $salvo85=One85 $fl ([FrostySdk.Ebx.FireProjectileEntityData])
 $shot85=$salvo85.FireProjectileData
 $elite85=$am.GetEbx('Gameplay/Gadgets/Scout/FlareGun/U_FlareGun_Elite')
 if(!$shot85.HasUnlockAssetGuid -or $shot85.UnlockAssetGuid -ne $elite85.RootInstanceGuid -or $salvo85.FireProjectileDataList.Count){throw 'unexpected barrage attribution'}
 $lance85=$am.GetEbx('XPack3/Gameplay/Vehicles/HMS_Lance/HMS_Lance')
 $native85=Unique85 @($lance85.Objects|Where-Object {$_ -is [FrostySdk.Ebx.FireProjectileEntityData] -and $_.FireProjectileData.ProjectileBlueprint.External.FileGuid -eq $shot85.ProjectileBlueprint.External.FileGuid}) 'native ship salvo'
 if($native85.FireProjectileData.HasUnlockAssetGuid -or $native85.FireProjectileData.UnlockAssetGuid -ne [guid]::Empty){throw 'ship salvo override'}
 $shot85.HasUnlockAssetGuid=$false
 $shot85.UnlockAssetGuid=[guid]::Empty
 # Preserve the native captured owner. Start the server timer at first contact only.
 $contact=0
 foreach($c in $fl.RootObject.EventConnections){
  if($c.SourceEvent.Id -ne -1036968738){continue}
  $t=$c.Target.Internal
  if($t -is [FrostySdk.Ebx.DelayEntityData] -and $t.Delay -eq 5){$t.RunOnce=$true;$contact++}
  elseif($t -isnot [FrostySdk.Ebx.EffectComponentData] -and $t -isnot [FrostySdk.Ebx.PbrSphereLightEntityData] -and $t -isnot [FrostySdk.Ebx.RayCastEntityData] -and $t -isnot [FrostySdk.Ebx.MathEntityData]){continue}
  SetEvent85 $c SourceEvent -1304372294
 }
 if($contact -ne 1){throw 'contact fuse'}
 # A vehicle flare marks even a covered impact. Route contact to the native
 # success notifications and the one-shot fuse directly to the salvo loop.
 $events=$fl.RootObject.EventConnections
 $ray=Unique85 @($events|Where-Object {$_.SourceEvent.Id -eq -1304372294 -and $_.Target.Internal -is [FrostySdk.Ebx.RayCastEntityData]}) 'clearance ray'
 $result=Unique85 @($events|Where-Object {[object]::ReferenceEquals($_.Source.Internal,$ray.Target.Internal)}) 'clearance result'
 $success=Unique85 @($events|Where-Object {[object]::ReferenceEquals($_.Source.Internal,$result.Target.Internal) -and $_.SourceEvent.Id -eq -81881639 -and $_.Target.Internal -is [FrostySdk.Ebx.EventSplitterEntityData]}) 'accepted signal'
 $timer=Unique85 @($events|Where-Object {$_.Source.Internal -is [FrostySdk.Ebx.DelayEntityData] -and $_.Source.Internal.Delay -eq 5 -and $_.Source.Internal.RunOnce}) 'contact timer'
 $start=Unique85 @($events|Where-Object {[object]::ReferenceEquals($_.Source.Internal,$timer.Target.Internal) -and $_.Target.Internal -is [FrostySdk.Ebx.CompareIntEntityData]}) 'salvo entry'
 if($result.Target.Internal.TriggerOnStart -or $result.Target.Internal.TriggerOnPropertyChange){throw 'unexpected clearance trigger'}
 $ray.Target=$success.Target
 $ray.TargetEvent=$success.TargetEvent
 $timer.Target=$start.Target
 $timer.TargetEvent=$start.TargetEvent
 $rounds=Unique85 @($fl.Objects|Where-Object {$_ -is [FrostySdk.Ebx.IntEntityData] -and $_.DefaultValue -eq 6 -and $_.Realm -eq 'Realm_Server'}) 'counter'
 $rounds.DefaultValue=18
 $radius=Unique85 @($fl.Objects|Where-Object {$_ -is [FrostySdk.Ebx.FloatEntityData] -and $_.Realm -eq 'Realm_Server' -and $_.DefaultValue -eq 10}) 'spread'
 $radius.DefaultValue=15
 $gap=One85 $fl ([FrostySdk.Ebx.ConditionalFloatEntityData])
 $gap.ValueIfTrue=[single]0.70
 $gap.ValueIfFalse=[single]0.70
 $jitter=Unique85 @($fl.Objects|Where-Object {$_ -is [FrostySdk.Ebx.RandomFloatEntityData] -and $_.Min -eq 0.5}) 'interval'
 $jitter.Min=[single]0.6
 $jitter.Max=[single]0.8
 foreach($c in $fl.RootObject.PropertyConnections){
  if([object]::ReferenceEquals($c.Source.Internal,$gap)){$c.Target.Internal.Delay=[single]0.70}
 }
 # Restore all native team/visibility warnings using local objects only.
 $zone=One85 $fl ([FrostySdk.Ebx.LogicPrefabReferenceObjectData])
 $diam=Unique85 @($fl.RootObject.PropertyConnections|Where-Object {$_.TargetFieldId -eq -133514942 -and [object]::ReferenceEquals($_.Target.Internal,$zone)}) 'danger diameter'
 $diam.Source.Internal.DefaultValue=30
 $restored=0
 foreach($c in $orig.RootObject.EventConnections){
  if($c.Target.Internal -isnot [FrostySdk.Ebx.LogicPrefabReferenceObjectData]){continue}
  $src=Unique85 @($fl.Objects|Where-Object {$_.Flags -eq $c.Source.Internal.Flags}) 'area source'
  $copy=Clone85 $c
  $copy.Source=Ref85 $src
  $copy.Target=Ref85 $zone
  $fl.RootObject.EventConnections.Add($copy)
  $restored++
 }
 if($restored -ne 7){throw 'area widget'}
 # The infantry signal projectile also publishes its own minimap mode,
 # radius and scale. Only the tank's aiming prefab should own that channel.
 $mapId=$am.GetEbxEntry('UI/Ingame/Minimap/MinimapMeterScale').Guid
 $publisher=Unique85 @($fl.Objects|Where-Object {$_ -is [FrostySdk.Ebx.SchematicChannelEntityData] -and $_.Channel.External.FileGuid -eq $mapId}) 'infantry minimap publisher'
 $writes=@($fl.RootObject.PropertyConnections|Where-Object {[object]::ReferenceEquals($_.Target.Internal,$publisher)})
 if($writes.Count -ne 5 -or (Compare-Object @(-2145280713,-992194622,209689704,773140030,848803151) $writes.TargetFieldId)){throw 'unexpected minimap ports'}
 foreach($edge in $writes){$null=$fl.RootObject.PropertyConnections.Remove($edge)}
 $children=$flare.Components
 $ref=Unique85 @($children|Where-Object {[object]::ReferenceEquals($_.Internal,$publisher)}) 'minimap publisher component'
 if(!$children.Remove($ref)){throw 'minimap publisher removal'}
 $fl.Update()
 if(@($fl.Objects|Where-Object {$_ -is [FrostySdk.Ebx.SchematicChannelEntityData] -and $_.Channel.External.FileGuid -eq $mapId}).Count){throw 'projectile still owns map'}
 $gun.Update()
 $am.ModifyEbx($p+'T3485_Barrage_Flare',$fl)
 $am.ModifyEbx($p+'Barrage_Flare_T3485',$gun)
 # Replace only the T-34 package references. The Renault's smoke kit stays stock.
 $unlockPath=$p+'Unlocks/U_T3485_Artillery'
 $u=Copy-Ebx 'Gameplay/Vehicles/FRA_Renault-FT17/Unlocks/U_FRA_FT-17_Equipment_Smoke' $unlockPath
 if($gate.UnlockIdentifier -ne 3071717860){throw 'flare unlock'}
 [long]$uid=5381
 foreach($ch in 'U_T3485_Artillery'.ToCharArray()){$uid=(($uid*33) -bxor [int]$ch) -band 4294967295L}
 $u.RootObject.DebugUnlockId='U_T3485_Artillery'
 $u.RootObject.Identifier=[uint32]$uid
 $u.RootObject.AutoAvailable=$true
 Add-NewAsset $u $am.GetEbxEntry($p+'Unlocks/U_T3485_HullMG').AddedBundles
 $gate.UnlockIdentifier=$u.RootObject.Identifier
 $gate.UnlockAssetGuid=$u.RootInstanceGuid
 foreach($suffix in '88','88B'){
  $path=$p+'Unlocks/U_T3485_Package_'+$suffix
  $pkg=$am.GetEbx($path)
  if($am.GetEbxEntry($pkg.RootObject.Unlocks[3].External.FileGuid).Name -notlike '*/U_FRA_FT-17_Equipment_Smoke'){throw 'slot 4 package'}
  $pkg.RootObject.Unlocks[3]=New-Ref $u
  $pkg.Update()
  $am.ModifyEbx($path,$pkg)
 }
 $md='UI/Metadata/UIVehicleAccessoryMetaData'
 $ui=$am.GetEbx($md)
 $newrow=Unique85 @($am.GetEbx($md,$true).RootObject.Items|ForEach-Object {$_.Internal}|Where-Object {$_ -and $_.ItemIds -contains [uint32]3071717860}) 'smoke item'
 $newrow.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $newrow.Name='ID_T3485_ITEM_ARTILLERY'
 $newrow.Description='ID_T3485_IDESC_ARTILLERY'
 $newrow.__Id='U_T3485_Artillery'
 $newrow.ItemIds.Clear()
 $newrow.ItemIds.Add([uint32]$uid)
 foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){$newrow.$k='UI/Textures/Icons/HudIcons/vehiclePackages/deploy-flare'}
 $changed=0
 foreach($q in $ui.RootObject.Items){
  $o=$q.Internal
  if(!$o -or "$($o.Name)" -notin 'ID_T3485_PKG_88','ID_T3485_PKG_88B'){continue}
  $weapons=$o.FactionVehicleInformation[0].SeatList.Seats[0].Weapons
  if($weapons[3] -ne [uint32]3071717860){throw 'slot 4 seat'}
  $weapons[3]=[uint32]$uid
  $changed++
 }
 if($changed -ne 2){throw 'package count'}
 $ui.AddObject($newrow,$false)
 $ui.RootObject.Items.Add((Ref85 $newrow))
 $am.ModifyEbx($md,$ui)
 . "$PSScriptRoot\72-mortar-view.ps1"
 $am.ModifyEbx($StdCfg.Asset,$v)
 "T3485: 18 rounds / 15 m, 5 s after impact"
}
