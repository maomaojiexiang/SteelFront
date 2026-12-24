& {
function Copy-EbxObj($src){
  $n=[Activator]::CreateInstance($src.GetType())
  foreach($p in $src.GetType().GetProperties()){
    if($p.CanWrite -and $p.GetIndexParameters().Length -eq 0){
      $v=$p.GetValue($src,$null)
      if($v -is [System.Collections.IList] -and -not ($v -is [array])){
        $nl=[Activator]::CreateInstance($v.GetType());foreach($item in $v){$nl.Add($item)};$v=$nl
      }
      $p.SetValue($n,$v,$null)
    }
  }
  $n.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
  $vehicle.AddObject($n,$false)
  return $n
}
function Copy-LT($src){
  $lt=[Activator]::CreateInstance($src.GetType())
  foreach($ax in 'right','up','forward','trans'){
    $v=[Activator]::CreateInstance($src.$ax.GetType())
    foreach($c in 'x','y','z'){$v.$c=[single]$src.$ax.$c}
    $lt.$ax=$v
  }
  return $lt
}
function U32([int]$x){[BitConverter]::ToUInt32([BitConverter]::GetBytes($x),0)}

$bp=$vehicle.RootObject
$usedFlags=[Collections.Generic.HashSet[uint32]]::new()
foreach($o in @($vehicle.Objects)){
  try{$fl=[uint32]$o.Flags;$null=$usedFlags.Add($fl)}catch{}
}
function Next-UniqueFlag([uint32]$baseFlag){
  $hi=$baseFlag -band [uint32]0xff000000L
  $lo=$baseFlag -band [uint32]0x00ffffffL
  for($i=0;$i -lt 512;$i++){
    $lo=($lo + 0x01000000L - 104729L) -band [uint32]0x00ffffffL
    $cand=[uint32]($hi -bor $lo)
    if(!$usedFlags.Contains($cand)){$null=$usedFlags.Add($cand);return $cand}
  }
  throw 'no unique flag'
}

$partMap=@{};$part44=$null;$part38=$null;$part37=$null;$part29=$null;$chassis=$null
$fxTpl=$null;$debTpl=$null
foreach($o in @($vehicle.Objects)){
  try{
    if([KnZ]::Of($o) -eq 'ChassisComponentData'){$chassis=$o}
    if($o -is [FrostySdk.Ebx.PartComponentData]){
      $p0=[int]$o.HealthStates[0].Internal.PartIndex
      if($p0 -in 13,15,17,19,21,23,25){$partMap[$p0]=$o}
      if($p0 -eq 44){$part44=$o}
      if($p0 -eq 38){$part38=$o}
      if($p0 -eq 37){$part37=$o}
      if($p0 -eq 29){$part29=$o}
      if($p0 -eq 39 -and $o.HealthStates.Count -gt 1){
        foreach($x in $o.HealthStates[1].Internal.Objects){
          $xi=$x.Internal
          if($xi -is [FrostySdk.Ebx.EffectReferenceObjectData] -and $am.GetEbxEntry($xi.Blueprint.External.FileGuid).Name -like '*FX_PartDest_MarkV_BodySide*'){$fxTpl=$xi}
          if($xi -is [FrostySdk.Ebx.ObjectReferenceObjectData] -and $am.GetEbxEntry($xi.Blueprint.External.FileGuid).Name -like '*VehicleDebris_01*'){$debTpl=$xi}
        }
      }
    }
  }catch{}
}
if(!$chassis -or !$part44 -or !$part38 -or !$part37 -or !$part29 -or !$fxTpl -or !$debTpl){throw 'missing skirt templates'}
foreach($k in 13,15,17,19,21,23,25){if(!$partMap[$k]){throw "missing part $k"}}

# Locate Side AD (linked to Part 38) and Turret AD (linked to Part 29), plus Link/Event templates
$adSide=$null;$adTurret=$null;$lcTpl=$null;$ecDestTpl=$null;$ecRepTpl=$null
foreach($lc in $bp.LinkConnections){
  if($lc.Source.Internal -is [FrostySdk.Ebx.AngleDamageEntityData]){
    if([object]::ReferenceEquals($lc.Target.Internal,$part38)){$adSide=$lc.Source.Internal;$lcTpl=$lc}
    if([object]::ReferenceEquals($lc.Target.Internal,$part29)){$adTurret=$lc.Source.Internal}
  }
}
foreach($ec in $bp.EventConnections){
  if([object]::ReferenceEquals($ec.Source.Internal,$adTurret) -and [object]::ReferenceEquals($ec.Target.Internal,$part29)){
    $se=U32 $ec.SourceEvent.Id
    if($se -eq 0xa96f26e7L){$ecDestTpl=$ec}
    if($se -eq 0xfb22e612L){$ecRepTpl=$ec}
  }
}
if(!$adSide -or !$adTurret -or !$lcTpl -or !$ecDestTpl -or !$ecRepTpl){throw 'missing AD link/event templates'}
$caAsset=$am.GetEbx('Gameplay/Vehicles/common/angleDamage/DamageCurve_Parts_AlwaysDamage')
if(!$caAsset){throw 'missing AlwaysDamage curve'}
$caImp=[FrostySdk.IO.EbxImportReference]::new()
$caImp.FileGuid=$caAsset.FileGuid
$caImp.ClassGuid=$caAsset.RootObject.Data.Internal.GetInstanceGuid().ExportedGuid
$nvAsset=$am.GetEbx('Gameplay/Vehicles/Custom_IS2/Damage/IS2_NoVeh')
if(!$nvAsset){throw 'missing IS2_NoVeh curve'}
$nvImp=[FrostySdk.IO.EbxImportReference]::new()
$nvImp.FileGuid=$nvAsset.FileGuid
$nvImp.ClassGuid=$nvAsset.RootObject.Data.Internal.GetInstanceGuid().ExportedGuid

# Snapshot AD incoming/outgoing vehicle wiring for Side & Turret AD BEFORE adding skirt ADs
$adWiring=@{}
foreach($srcAd in $adSide,$adTurret){
  $adWiring[$srcAd]=@{
    PC=@($bp.PropertyConnections|?{[object]::ReferenceEquals($_.Target.Internal,$srcAd)})
    LC=@($bp.LinkConnections|?{[object]::ReferenceEquals($_.Target.Internal,$srcAd)})
    InEC=@($bp.EventConnections|?{[object]::ReferenceEquals($_.Target.Internal,$srcAd)})
    OutDmgEC=@($bp.EventConnections|?{[object]::ReferenceEquals($_.Source.Internal,$srcAd) -and (U32 $_.SourceEvent.Id) -eq 0x635170efL})
  }
}

# Strip old FT-17 hatch/door connections touching Part 13,15,17,19,21,23,25 and detach PartLinks on 29/37
$stripSet=@{};foreach($v in $partMap.Values){$stripSet[$v]=$true}
foreach($list in @($bp.EventConnections,$bp.PropertyConnections,$bp.LinkConnections)){
  for($k=$list.Count-1;$k -ge 0;$k--){
    $s=$list[$k].Source.Internal;$t=$list[$k].Target.Internal
    if(($s -and $stripSet.ContainsKey($s)) -or ($t -and $stripSet.ContainsKey($t))){$list.RemoveAt($k)}
  }
}
$part29.PartLinks.Clear()
$part37.PartLinks.Clear()

# The FT-17 selects either 29 or 31. Keep both unlocks, but put all six
# screens directly under yaw, outside both mutually exclusive branches.
$before=[TreeIx]::All($entity)
$cup=@($before|Where-Object {$_ -is [FrostySdk.Ebx.PartComponentData] -and $_.HealthStates[0].Internal.PartIndex -eq 31})
if($cup.Count -ne 1 -or $cup[0].Components.Count -ne 4){throw 'cupola tree'}
$cup=$cup[0]
$yaw=@($chassis.Components|ForEach-Object {$_.Internal}|Where-Object {$_ -is [FrostySdk.Ebx.AimRotationBoneComponentData] -and $_.IsAimRotationBoneRoot -and $_.ApplyYaw -and !$_.ApplyPitch})
if($yaw.Count -ne 1){throw 'yaw count'}
$yaw=$yaw[0]
$gateIndex=-1
for($idx=0;$idx -lt $chassis.Components.Count;$idx++){
 $g=$chassis.Components[$idx].Internal
 if($g -is [FrostySdk.Ebx.BFUnlockComponentData] -and $g.Components.Count -eq 1 -and [object]::ReferenceEquals($g.Components[0].Internal,$cup)){$gateIndex=$idx}
}
if($gateIndex -lt 0){throw 'cupola unlock'}
$gate=$chassis.Components[$gateIndex].Internal
if($yaw -isnot [FrostySdk.Ebx.AimRotationBoneComponentData] -or !$yaw.ApplyYaw -or $gate -isnot [FrostySdk.Ebx.BFUnlockComponentData] -or ![object]::ReferenceEquals($gate.Components[0].Internal,$cup)){throw 'turret topology'}
$yaw.Components.Add($chassis.Components[$gateIndex])
$chassis.Components.RemoveAt($gateIndex)
$lt=Copy-LT $cup.Transform
$lt.trans.x=0;$lt.trans.y=0;$lt.trans.z=0
$cup.Transform=$lt
foreach($child in $cup.Components){$yaw.Components.Add($child)}
$cup.Components.Clear()
$frontIndex=-1
for($idx=0;$idx -lt $yaw.Components.Count;$idx++){
 $g=$yaw.Components[$idx].Internal
 if($g -is [FrostySdk.Ebx.BFUnlockComponentData] -and $g.Components.Count -eq 1 -and [object]::ReferenceEquals($g.Components[0].Internal,$part29)){$frontIndex=$idx}
}
if($frontIndex -lt 0 -or $part29.Components.Count -ne 2){throw 'front screen tree'}
foreach($child in $part29.Components){
 $frontIndex++
 $yaw.Components.Insert($frontIndex,$child)
}
$part29.Components.Clear()
foreach($pix in 13,15,17,19,21,23){
 $direct=@($yaw.Components|Where-Object {[object]::ReferenceEquals($_.Internal,$partMap[$pix])})
 if($direct.Count -ne 1 -or $partMap[$pix].Excluded){throw "screen $pix must be enabled directly under yaw"}
}
$after=[TreeIx]::All($entity)
if($before.Count -ne $after.Count){throw 'component count'}
for($i=0;$i -lt $before.Count;$i++){if(![object]::ReferenceEquals($before[$i],$after[$i])){throw "component moved $i"}}
$skirts=$is2Screens.panels
$hs0Tpl=$partMap[25].HealthStates[0].Internal
$hs1Tpl=$part29.HealthStates[1].Internal
$rem=0
foreach($sk in $skirts){
  $pix=[int]$sk.p
  $pt=$partMap[$pix]
  $pt.PartLinks.Clear()
  $pt.IsSupported=$true
  $pt.IsFragile=$false
  $pt.IsNetworkable=$true
  $pt.AffectsBoundingBox=$false
  $pt.AnimatePhysics=$false

  $lt=Copy-LT $part44.Transform
  $lt.trans.x=0;$lt.trans.y=0;$lt.trans.z=0
  $pt.Transform=$lt

  $h0=Copy-EbxObj $hs0Tpl
  $h0.PartIndex=[uint32]$pix
  $h0.Health=[single]100
  $h0.PhysicsEnabled=$true
  $h0.CanSupportOtherParts=$false
  $h0.Objects.Clear()

  $h1=Copy-EbxObj $hs1Tpl
  $h1.PartIndex=[uint32]4294967295
  $h1.Health=[single]0
  $h1.PhysicsEnabled=$false
  $h1.CanSupportOtherParts=$false
  $h1.SpawnedBangerBlueprint=(New-Object FrostySdk.Ebx.PointerRef)
  $h1.Objects.Clear()

  $fx=Copy-EbxObj $fxTpl
  $ftf=Copy-LT $fxTpl.BlueprintTransform
  $ftf.trans.x=[single]$sk.fx[0];$ftf.trans.y=[single]$sk.fx[1];$ftf.trans.z=[single]$sk.fx[2]
  $fx.BlueprintTransform=$ftf
  $h1.Objects.Add([FrostySdk.Ebx.PointerRef]::new([object]$fx))

  $db=Copy-EbxObj $debTpl
  $dtf=Copy-LT $debTpl.BlueprintTransform
  $dtf.trans.x=[single]$sk.fx[0];$dtf.trans.y=[single]$sk.fx[1];$dtf.trans.z=[single]$sk.fx[2]
  $db.BlueprintTransform=$dtf
  $h1.Objects.Add([FrostySdk.Ebx.PointerRef]::new([object]$db))

  $pt.HealthStates.Clear()
  $pt.HealthStates.Add([FrostySdk.Ebx.PointerRef]::new([object]$h0))
  $pt.HealthStates.Add([FrostySdk.Ebx.PointerRef]::new([object]$h1))

  # Dedicated AngleDamageEntityData per skirt (Spaced armor: 50 HP independent pool, 0 direct vehicle damage)
  $adSrc=$adTurret
  $ad=Copy-EbxObj $adSrc
  $ad.Flags=Next-UniqueFlag ([uint32]$adSrc.Flags)
  $ad.MaxHealth=[single]50
  $ad.Invulnerable=$false
  $ad.RepairRateModifier=[single]1
  $ad.DamageModifierCurve=[FrostySdk.Ebx.PointerRef]::new($caImp)
  $ad.DamageModifierCurveVehicle=[FrostySdk.Ebx.PointerRef]::new($nvImp)
  $entity.Components.Add([FrostySdk.Ebx.PointerRef]::new([object]$ad))

  $lc=[TreeIx]::Dup($lcTpl)
  $lc.Source=[FrostySdk.Ebx.PointerRef]::new([object]$ad)
  $lc.Target=[FrostySdk.Ebx.PointerRef]::new([object]$pt)
  $bp.LinkConnections.Add($lc)

  foreach($et in $ecDestTpl,$ecRepTpl){
    $ec=[TreeIx]::Dup($et)
    $ec.Source=[FrostySdk.Ebx.PointerRef]::new([object]$ad)
    $ec.Target=[FrostySdk.Ebx.PointerRef]::new([object]$pt)
    $bp.EventConnections.Add($ec)
  }

  $w=$adWiring[$adSrc]
  foreach($q in $w.PC){$n=[TreeIx]::Dup($q);$n.Target=[FrostySdk.Ebx.PointerRef]::new([object]$ad);$bp.PropertyConnections.Add($n)}
  foreach($q in $w.LC){$n=[TreeIx]::Dup($q);$n.Target=[FrostySdk.Ebx.PointerRef]::new([object]$ad);$bp.LinkConnections.Add($n)}
  foreach($q in $w.InEC){$n=[TreeIx]::Dup($q);$n.Target=[FrostySdk.Ebx.PointerRef]::new([object]$ad);$bp.EventConnections.Add($n)}
  foreach($q in $w.OutDmgEC){$n=[TreeIx]::Dup($q);$n.Source=[FrostySdk.Ebx.PointerRef]::new([object]$ad);$bp.EventConnections.Add($n)}

  $rem++
}
if($rem -ne 6){throw 'expected six screens'}
"IS2: six independent turret screens, 50 HP each, zero direct hull damage"
}
