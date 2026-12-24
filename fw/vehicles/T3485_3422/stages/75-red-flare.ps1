
& {
 $p='Gameplay/Vehicles/Custom_T3485/'
 $fx='FX/Weapons/Grenades/FX_Handflare_'
 $flare=$am.GetEbx($p+'T3485_Barrage_Flare')
 $bp=$flare.RootObject
 $body=$bp.Object.Internal
 function Get-FlareLight($asset){
  $lights=@($asset.Objects|Where-Object {$_ -is [FrostySdk.Ebx.PbrSphereLightEntityData]})
  if($lights.Count -ne 1){throw "Expected one light in $($asset.RootObject.Name)"}
  $lights[0]
 }
 function Match-RedLight($dst,$src){
  $dst.LightColorMode='LightColorMode_RGB'
  $dst.Color.x=1
  $dst.Color.y=0
  $dst.Color.z=0
  $dst.Intensity=[single](100*$src.Intensity)
  $dst.AttenuationRadius=$src.AttenuationRadius
  $dst.LightUnit=$src.LightUnit
  $dst.ParticleColorScale=$src.ParticleColorScale
 }
 $flight=Get-FlareLight $am.GetEbx($fx+'Flash_InFlight')
 $land=Get-FlareLight $am.GetEbx($fx+'Flash')
 # The red smoke effect carries bloom but no VE_Flashbang.
 $red=Copy-Ebx ($fx+'Red') ($p+'FX_Artillery_Red')
 $lamp=Get-FlareLight $red
 Match-RedLight $lamp $land
 if($lamp.Intensity -ne 500000000 -or $lamp.AttenuationRadius -ne 7){throw 'Impact light'}
 Add-NewAsset $red @($bid)
 $eff=@($flare.Objects|Where-Object {$_ -is [FrostySdk.Ebx.EffectComponentData]})
 if($eff.Count -ne 1 -or $eff[0].Effect.External.FileGuid -ne $am.GetEbxEntry($fx+'Red').Guid){throw 'Red smoke source'}
 $eff[0].Effect=New-Ref $red
 # Use the existing projectile lamp in flight, then hand off to the impact FX.
 $light=Get-FlareLight $flare
 Match-RedLight $light $flight
 $light.Enabled=$true
 $events=@($bp.EventConnections|Where-Object {[object]::ReferenceEquals($_.Target.Internal,$light) -and $_.SourceEvent.Id -eq -1304372294})
 if($events.Count -ne 1 -or $events[0].TargetEvent.Id -ne -1952177180){throw 'Impact handoff'}
 $off=$events[0].TargetEvent
 $off.Id=-117303631
 $off.Name='0x{0:x8}' -f [int]$off.Id
 $events[0].TargetEvent=$off
 # Replace only the color inputs of the world-space visuals. Leave the dynamic
 
 $rgb=[FrostySdk.Ebx.Vec3BuilderEntityData]::new()
 $rgb.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $rgb.Realm='Realm_Client'
 $rgb.Flags=[uint32]137937341
 $rgb.X=1
 $rgb.Y=0
 $rgb.Z=0
 $flare.AddObject($rgb,$false)
 $body.Components.Add([FrostySdk.Ebx.PointerRef]::new([object]$rgb))
 $n=0
 foreach($c in $bp.PropertyConnections){
  if($c.SourceFieldId -ne 212387320){continue}
  if($c.Target.Internal -isnot [FrostySdk.Ebx.VectorMathOpEntityData] -and ![object]::ReferenceEquals($c.Target.Internal,$light)){continue}
  $c.Source=[FrostySdk.Ebx.PointerRef]::new([object]$rgb)
  $c.SourceFieldId=193453899
  $c.SourceField='0x0b87df4b'
  $n++
 }
 # Two live shader inputs share one gain. Leave the separate smoke tint
 # and the danger-zone diameter untouched.
 $gain=@($flare.Objects|Where-Object {$_ -is [FrostySdk.Ebx.FloatEntityData] -and $_.Realm -eq 'Realm_Client' -and $_.DefaultValue -eq 800})
 if($gain.Count -ne 1){throw 'flare gain'}
 $wires=@($bp.PropertyConnections|Where-Object {[object]::ReferenceEquals($_.Source.Internal,$gain[0])})
 if($wires.Count -ne 2){throw 'flare gain fanout'}
 foreach($wire in $wires){
  if($wire.Target.Internal -isnot [FrostySdk.Ebx.VectorMathOpEntityData] -or $wire.TargetFieldId -ne -1365723201){throw 'flare gain target'}
 }
 $gain[0].DefaultValue=80000
 # Keep the native team selectors and hide events. Both variants now use
 # the red variant's palette with a larger warm central point.
 $lenses=@($flare.Objects|Where-Object {$_ -is [FrostySdk.Ebx.LensFlareComponentData] -and $_.Flags -in 35929807,62094208})
 if($lenses.Count -ne 2){throw 'active lenses'}
 $palette=@(@(800,90,11),@(30000,19808,17158),@(1000,109,12),@(550,62,8))
 foreach($component in $lenses){
  $lens=$component.LensFlare.Internal
  if($lens.Elements.Count -ne 4 -or $lens.Dimmer -ne 1){throw 'lens layout'}
  $lens.Dimmer=100
  foreach($i in 0..3){
   $element=$lens.Elements[$i]
   $tint=@($element.Shader.VectorParameters|Where-Object {"$($_.ParameterName)" -eq 'FlareColor'})
   if($tint.Count -ne 1){throw 'lens color'}
   $tint[0].Value.x=$palette[$i][0]
   $tint[0].Value.y=$palette[$i][1]
   $tint[0].Value.z=$palette[$i][2]
   if($i -eq 1){
    if($element.Size.x -ne [single]0.07){throw 'lens core'}
    $element.Size.x=[single]0.14
    $element.Size.y=[single]0.14
   }
  }
 }
 $count=0
 foreach($o in $flare.Objects){
  if($o -isnot [FrostySdk.Ebx.ShaderParameterComponentData]){continue}
  foreach($param in $o.ShaderParameterVectors){
   if("$($param.ParameterName)" -ne 'FlareColor'){continue}
   $param.Value.x=300000
   $param.Value.y=0
   $param.Value.z=0
   $count++
  }
 }
 if($n -ne 4 -or $count -ne 3 -or $light.Intensity -ne 50000000 -or $light.AttenuationRadius -ne 10){throw 'Flare visual binding'}
 $flare.Update()
 $am.ModifyEbx($p+'T3485_Barrage_Flare',$flare)
 "T3485 red flare: flight $($light.Intensity), impact $($lamp.Intensity), color links $n, shader defaults $count"
}
