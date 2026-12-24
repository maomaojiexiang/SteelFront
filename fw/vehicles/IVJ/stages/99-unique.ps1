# the T-34-57 mod is loaded after the tiger mod: no asset it adds may carry a name the tiger mod already adds
& {
$bm=@{};foreach($p in @($StdCfg.BaseMods)){$st=[IO.File]::OpenRead($p)
 try{$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails();foreach($x in $rd.ReadResources()){if($x.IsAdded -and "$($x.Type)" -in 'Ebx','Res'){$bm["$($x.Type)|$($x.Name)".ToLowerInvariant()]=1}}}finally{$st.Close()}}
$hit=@();$ne=0;$nr=0
foreach($e in @($am.EnumerateEbx('',$true))){if($e.IsAdded){$ne++;if($bm["ebx|$($e.Name)".ToLowerInvariant()]){$hit+=$e.Name}}}
foreach($e in @($am.EnumerateRes())){if($e.IsAdded){$nr++;if($bm["res|$($e.Name)".ToLowerInvariant()]){$hit+=$e.Name}}}
"unique names: base mod added $($bm.Count), T-34 added ebx $ne res $nr, same names $($hit.Count)";if($hit.Count){$hit|select -First 20;throw 'names shared with the tiger mod'}
if($bm.Count -lt 100){throw 'base mod list looks empty'}
$engChk=$am.GetEbx('Sound/Core/Vehicles/Land/Custom_IVJ/IVJ_Engine')
$engObjs=@($engChk.Objects)
if($engObjs.Count -ne 417){throw "IVJ_Engine objs=$($engObjs.Count) expected 417"}
foreach($eo in $engObjs){
 $tn=$eo.GetType().Name
 if($tn -eq 'SoundGraphData'){for($ni=0;$ni -lt $eo.Nodes.Count;$ni++){if($eo.Nodes[$ni].Type -eq 'Null'){throw "IVJ_Engine SoundGraphData.Nodes[$ni] is Null"}}}
 elseif($tn -eq 'ReceiveNodeData'){for($ni=0;$ni -lt $eo.Entries.Count;$ni++){if($eo.Entries[$ni].Type -eq 'Null'){throw "IVJ_Engine ReceiveNodeData.Entries[$ni] is Null"}}}
}
$vehChk=$am.GetEbx($StdCfg.Asset)
$mineCue=Get-Id32 'IVJMineEject'
$smokeCue=Get-Id32 'IVJSmokeFire'
$mineEvents=@($vehChk.RootObject.EventConnections | Where-Object {$_.TargetEvent.Id -eq $mineCue})
$smokeEvents=@($vehChk.RootObject.EventConnections | Where-Object {$_.TargetEvent.Id -eq $smokeCue})
if($mineEvents.Count -ne 1 -or $smokeEvents.Count -ne 1 -or
   $mineEvents[0].Source.Internal -isnot [FrostySdk.Ebx.EventSplitterEntityData] -or
   $smokeEvents[0].Source.Internal -isnot [FrostySdk.Ebx.WeaponComponentData]){throw 'IVJ mine/smoke audio routing'}
$audioPrefab=$am.GetEbx('Sound/Core/Vehicles/Land/Custom_IVJ/IVJ_Prefab')
$ejectGuid=$am.GetEbxEntry('Sound/Core/Vehicles/Land/Custom_IVJ/IVJ_MineEject').Guid
$ejectEvents=@($audioPrefab.RootObject.EventConnections | Where-Object {
 $_.Target.Internal -is [FrostySdk.Ebx.SoundEntityData] -and $_.Target.Internal.Sound.External.FileGuid -eq $ejectGuid
})
if($ejectEvents.Count -ne 2 -or @($ejectEvents | Where-Object {$_.SourceEvent.Id -eq $mineCue -and $_.TargetEvent.Id -eq -479297448}).Count -ne 1 -or
   @($ejectEvents | Where-Object {$_.TargetEvent.Id -eq 1124342266 -and $_.Source.Internal.Delay -eq [single]0.75}).Count -ne 1){throw 'IVJ S-mine eject sound cycle'}
# Read back the private projectile and trigger after registration and reference rewriting.
$sm=$am.GetEbx('Gameplay/Vehicles/Custom_IVJ/SMine_Projectile')
$smBody=$sm.RootObject.Object.Internal
$smBlast=$smBody.Explosion.Internal
if(!$smBlast -or $smBlast.AllowDamageToOwner -or $smBlast.MaterialPair.Packed -ne 929529856 -or
   $smBlast.BlastDamage -ne 115 -or $smBlast.InnerBlastRadius -ne [single]6 -or $smBlast.BlastRadius -ne 8 -or
   $smBody.CollisionDamage -ne 0 -or $smBody.TimeToLive -ne 2){throw 'IVJ S-mine explosion readback'}
$smTrigger=$am.GetEbx('Gameplay/Vehicles/Custom_IVJ/SMine_Trigger_Firing')
$smFire=@($smTrigger.Objects | Where-Object {$_ -is [FrostySdk.Ebx.FiringFunctionData]})
if($smFire.Count -ne 1 -or !$smFire[0].IsPassiveWeapon -or [uint32]$smFire[0].FireLogic.FireInputAction -ne 871087121 -or
   $smFire[0].FireLogic.ReloadInfoArray[0].ReloadTime -ne 30 -or $smFire[0].Ammo.MagazineCapacity -ne 1){throw 'IVJ S-mine trigger readback'}
. "$PSScriptRoot\ivj-mine-ports.ps1"
$ports=@(Get-IvjMinePorts)
$seen=@{}
$triggerCount=0
foreach($vo in $vehChk.Objects){
 if($vo -is [FrostySdk.Ebx.WeaponComponentData] -and $vo.WeaponFiring.External.FileGuid -eq $smTrigger.FileGuid){$triggerCount++}
 if($vo -isnot [FrostySdk.Ebx.FireProjectileEntityData]){continue}
 $ref=$vo.FireProjectileData.ProjectileBlueprint.External
 if($ref.FileGuid -ne $sm.FileGuid){continue}
 if($ref.ClassGuid -ne $sm.RootInstanceGuid -or $vo.Index -ne -1 -or $vo.FireProjectileDataList.Count){throw 'IVJ S-mine projectile reference'}
 $inputs=@($vehChk.RootObject.PropertyConnections | Where-Object {[object]::ReferenceEquals($_.Target.Internal,$vo) -and $_.TargetFieldId -in 0x249d951a,0x31b1e36e})
 $owners=@($vehChk.RootObject.LinkConnections | Where-Object {[object]::ReferenceEquals($_.Source.Internal,$vo) -and $_.SourceFieldId -eq -2085142687 -and $_.Target.Internal -is [FrostySdk.Ebx.DiceShooterVehicleEntryComponentData]})
 $shots=@($vehChk.RootObject.EventConnections | Where-Object {[object]::ReferenceEquals($_.Target.Internal,$vo) -and $_.TargetEvent.Id -eq 2088671869})
 if($inputs.Count -ne 2 -or $owners.Count -ne 1 -or $shots.Count -ne 1 -or ![object]::ReferenceEquals($inputs[0].Source.Internal,$inputs[1].Source.Internal)){throw 'IVJ S-mine connections'}
 $localFrame=$inputs[0].Source.Internal.In1
 $index=[int][Math]::Round([Math]::Atan2($localFrame.forward.x,$localFrame.forward.z)*4/[Math]::PI)
 $index=($index+8)%8
 if($seen.ContainsKey($index) -or [Math]::Abs($vo.FireProjectileData.Speed-$ports[$index].speed) -gt 0.001){throw "IVJ S-mine outlet $index"}
 foreach($axis in 'trans','forward','right','up'){
  foreach($coord in 'x','y','z'){
   if([Math]::Abs($localFrame.$axis.$coord-$ports[$index].$axis.$coord) -gt 0.001){throw "IVJ S-mine frame $index $axis $coord"}
  }
 }
 $seen[$index]=$true
}
if($triggerCount -ne 1 -or $seen.Count -ne 8){throw 'IVJ S-mine salvo count'}
"verify IVJ: 8 S-mine outlets, owner damage disabled, 30s cooldown"
$partById=@{};foreach($vo in $vehChk.Objects){if($vo -is [FrostySdk.Ebx.PartComponentData] -and $vo.HealthStates.Count -gt 0 -and $vo.HealthStates[0].Internal){$partById[[int]$vo.HealthStates[0].Internal.PartIndex]=$vo}}
foreach($px in 13,15,25,29,37){
 $pt=$partById[$px];if(!$pt){throw "missing Part $px in $($StdCfg.Asset)"}
 if($pt.PartLinks.Count -ne 0 -or $pt.IsFragile -or !$pt.IsSupported){throw "Part $px unsafe: PL=$($pt.PartLinks.Count) Frag=$($pt.IsFragile) Supp=$($pt.IsSupported)"}
}
"verify IVJ: Engine objs=$($engObjs.Count) Parts 13/15/25/29/37 clean"
}
