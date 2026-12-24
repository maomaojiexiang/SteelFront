# Match IVF1 v4110. The original DT firing assets already use St Chamond HMG data.
& {
 $root='Gameplay/Vehicles/Custom_T3485/'
 $prefix=$root+'Unlocks/U_T3485_'
 $stock='Gameplay/Vehicles/FRA_Renault-FT17/Unlocks/U_FRA_FT-17_Secondary_LMG'
 $old=$am.GetEbx($stock)
 $prior=$old.RootObject.Identifier
 $hull=$am.GetEbx($prefix+'HullMG')
 $vehicle=$am.GetEbx($StdCfg.Asset)
 foreach($gun in 'DT_Firing','DT_Hull_Firing'){
  $asset=$am.GetEbx($root+$gun)
  $ff=@($asset.Objects|Where-Object {$_ -is [FrostySdk.Ebx.FiringFunctionData]})
  $bb=@($asset.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BulletEntityData]})
  if($ff.Count -ne 1 -or $bb.Count -ne 1){throw "Firing data $gun"}
  $f=$ff[0];$b=$bb[0];$heat=$f.OverHeat
  if($f.FireLogic.RateOfFire -ne 480 -or $f.Shot.InitialSpeed.z -ne 740 -or $heat.HeatPerBullet -ne [single]0.08 -or $heat.HeatDropPerSecond -ne [single]0.4 -or $heat.OverHeatPenaltyTime -ne 0.5 -or $heat.OverHeatThreshold -ne [single]0.01){throw "HMG fire $gun"}
  if($b.StartDamage -ne 26.5 -or $b.EndDamage -ne 17.5 -or $b.DamageFalloffStartDistance -ne 20 -or $b.DamageFalloffEndDistance -ne 50 -or $b.MaterialPair.Packed -ne 981303296 -or $b.Drag -ne [single]0.0027 -or $b.Gravity -ne -15){throw "HMG ballistics $gun"}
  $weapons=@($vehicle.Objects|Where-Object {$_ -is [FrostySdk.Ebx.WeaponComponentData] -and $_.WeaponFiring.External.FileGuid -eq $asset.FileGuid})
  if($weapons.Count -ne 1 -or $weapons[0].WeaponItemHash -ne [uint32]4133640209){throw "HMG binding $gun"}
 }
 $key='U_T3485_CoaxHMG'
 [long]$hash=5381
 foreach($ch in $key.ToCharArray()){$hash=(($hash*33) -bxor [int]$ch) -band 4294967295L}
 $id=[uint32]$hash
 $coax=Copy-Ebx $stock ($root+'Unlocks/'+$key)
 $coax.RootObject.DebugUnlockId=$key
 $coax.RootObject.Identifier=$id
 $coax.RootObject.AutoAvailable=$true
 $bundles=$am.GetEbxEntry($prefix+'HullMG').AddedBundles
 if($bundles -notcontains 883){throw 'Missing vehicle bundle'}
 Add-NewAsset $coax $bundles
 $gates=@($vehicle.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BFUnlockComponentData] -and $_.UnlockIdentifier -eq $prior})
 if($gates.Count -ne 1 -or $gates[0].UnlockAssetGuid -ne $old.RootInstanceGuid){throw 'Coax gate'}
 $gates[0].UnlockIdentifier=$id
 $gates[0].UnlockAssetGuid=$coax.RootInstanceGuid
 $am.ModifyEbx($StdCfg.Asset,$vehicle)
 foreach($suffix in 'Package_88','Package_88B'){
  $pkg=$am.GetEbx($prefix+$suffix)
  if($pkg.RootObject.Unlocks[1].External.FileGuid -ne $old.FileGuid){throw "Coax slot $suffix"}
  $pkg.RootObject.Unlocks[1]=New-Ref $coax
  $pkg.Update()
  $am.ModifyEbx($prefix+$suffix,$pkg)
 }
 $name='UI/Metadata/UIVehicleAccessoryMetaData'
 $ui=$am.GetEbx($name)
 $items=@($ui.RootObject.Items|ForEach-Object {$_.Internal}|Where-Object {$_})
 $rows=@($items|Where-Object {"$($_.Name)" -in 'ID_T3485_PKG_88','ID_T3485_PKG_88B'})
 $h=@($items|Where-Object {"$($_.Name)" -eq 'ID_T3485_ITEM_HULLMG'})
 if($rows.Count -ne 2 -or $h.Count -ne 1 -or $h[0].ItemIds[0] -ne $hull.RootObject.Identifier -or @($items|Where-Object {$_.ItemIds -contains $id}).Count){throw 'HMG metadata'}
 foreach($row in $rows){
  $seats=$row.FactionVehicleInformation[0].SeatList.Seats
  if($seats[0].Weapons[1] -ne $prior -or $seats[1].Weapons[0] -ne $hull.RootObject.Identifier){throw 'Seat list'}
  $seats[0].Weapons[1]=$id
 }
 $fresh=$am.GetEbx($name,$true)
 $src=@($fresh.RootObject.Items|ForEach-Object {$_.Internal}|Where-Object {"$($_.Name)" -eq 'ID_P_VNAME_ITEM_COAX'})
 if($src.Count -ne 1 -or $src[0].ItemIds.Count -ne 1 -or $items -contains $src[0]){throw 'Coax template'}
 $c=$src[0]
 $c.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $c.Name='ID_T3485_ITEM_COAXHMG'
 $c.Description='ID_T3485_IDESC_COAXHMG'
 $c.__Id=$key
 $c.ItemIds[0]=$id
 foreach($field in 'IconTexturePath','TexturePath','UnlockTexturePath'){
  $c.$field='UI/Textures/Icons/HudIcons/vehiclePackages/hmg'
  $h[0].$field=$c.$field
 }
 $ui.AddObject($c,$false)
 $ui.RootObject.Items.Add([FrostySdk.Ebx.PointerRef]::new([object]$c))
 $am.ModifyEbx($name,$ui)
 Set-GameStrings @{
  ID_T3485_ITEM_ARTILLERY=@('炮兵支援','Artillery Support')
  ID_T3485_IDESC_ARTILLERY=@('按 4 進入俯視瞄準，左鍵發射紅色信號彈。落地 5 秒後，半徑 15 公尺內落下 18 發砲彈。冷卻 120 秒。','Press 4 to aim from above and fire a red flare. After 5 seconds, 18 shells strike within 15 m of impact. Cooldown 120 s.')
  ID_T3485_PKG_88_DESC=@('配備 85mm ZiS-S-53 主砲、同軸重機槍與車體重機槍的中型戰車。','Medium tank with an 85 mm ZiS-S-53 gun and coaxial and hull heavy machine guns.')
  ID_T3485_ITEM_COAXHMG=@('同軸重機槍','Coaxial Heavy MG')
  ID_T3485_IDESC_COAXHMG=@('與主砲同軸的重機槍，由駕駛員操控。','Driver-operated heavy machine gun mounted alongside the main gun.')
  ID_T3485_ITEM_HULLMG=@('車體重機槍','Hull Heavy MG')
  ID_T3485_IDESC_HULLMG=@('裝在車體右前方球形槍座的重機槍，由副駕駛操控。','Heavy machine gun in the front-right hull ball mount, operated from the second seat.')
 }
 "T3485 HMG: both guns match IVF1, coax $id, hull $($hull.RootObject.Identifier)"
}
