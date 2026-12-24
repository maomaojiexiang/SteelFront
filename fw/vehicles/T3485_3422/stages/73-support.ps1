# Loaded in the private artillery prefab (3448) or the legacy vehicle graph.
param([switch]$RadioOnly85)
& {
 $out=193453899
 $mapPort=$out
 $inPrefab85=$StdCfg.ArcInPrefab -and !$RadioOnly85
 if($inPrefab85){
  if(!$StdCfg.LowArcOnly){throw 'prefab only supports low arc'}
  $root=$aa.RootObject
  $showMap=$iface
  $mapPort=-1913400440
  $w=$iface
 }
 $next=@{id=0}
 function Node85([string]$class,[uint32]$flags){
  $obj=[Activator]::CreateInstance($w.GetType().Assembly.GetType("FrostySdk.Ebx.${class}EntityData",$true))
  $next.id++
  $obj.Flags=[uint32]($flags+$next.id)
  if($obj.PSObject.Properties['Realm']){$obj.Realm='Realm_Client'}
  if($inPrefab85){
   if($StdCfg.InternalArcNodes){
    # The private graph is referenced only through the prefab interface.
    $obj.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([int]@($aa.Objects).Count))
   }else{
    $obj.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
   }
   $aa.AddObject($obj,$false)
   if($StdCfg.InternalArcNodes -and $obj.GetInstanceGuid().IsExported){throw "unexpected export $class"}
   $root.Objects.Add((Ref85 $obj))
   return $obj
  }
  NewNode85 $obj $entity
 }
 function Expr85 {
  $math=Node85 Math 142690000
  $math.Assembly=[FrostySdk.Ebx.MathEntityAssembly]::new()
  $math.EvaluateOnEvent=$false
  $math
 }
 function Op85($math,$op,$dest,$left,$right=0){
  $inst=[FrostySdk.Ebx.MathEntityInstruction]::new()
  if($op -eq 'ConstF'){$left=[BitConverter]::ToInt32([BitConverter]::GetBytes([single]$left),0)}
  $inst.Code='MathOpCode_'+$op
  $inst.Result=$dest
  $inst.Param1=$left
  $inst.Param2=$right
  $math.Assembly.Instructions.Add($inst)
 }
 function Fn85($math,$dest,$fn,$registers){
  $call=[FrostySdk.Ebx.MathEntityFunctionCall]::new()
  foreach($reg in $registers){$call.Parameters.Add([uint32]$reg)}
  Op85 $math Func $dest $fn $math.Assembly.FunctionCalls.Count
  $math.Assembly.FunctionCalls.Add($call)
 }
 function Join85($type,$a,$ai,$b,$bi){
  $node=Node85 $type $(if($type -eq 'And'){155806000}else{137206000})
  $node.InputCount=2
  Wire85 $a $ai $node 193450867 2
  Wire85 $b $bi $node 193450864 2
  $node
 }
 if(!$RadioOnly85){
 # Use the gun's actual TargetTransform, not the screen center or the camera.
 $origin=Node85 TransformQuery 1751510000
 $origin.AlwaysEnabled=!$StdCfg.LowArcOnly
 if($StdCfg.LowArcOnly){
  # Use the native AimArtillery AlwaysEnabled port on this query only.
  Wire85 $showMap $mapPort $origin -1461717327 2
 }
 # Keep the HUD query client-only and independent of projectile spawning.
 if($StdCfg.ArcInPrefab){Wire85 $origin 1924866442 $iface -248450604 -1}
 else{Wire85 $origin 1924866442 $locator 0 -1}
 $delta=Expr85
 Op85 $delta InputT 0 927994776
 Op85 $delta InputT 1 1849681172
 Op85 $delta FieldT 0 0 3
 Op85 $delta FieldT 1 1 3
 Op85 $delta SubV3 0 0 1
 Op85 $delta Return 0 16
 Wire85 $w 927994776 $delta 927994776 2
 Wire85 $origin 1849681172 $delta 1849681172 2
 # R=v^2/g. D=R^2-2R*dy-dx^2-dz^2. K=g*t^2/2=R-dy-sqrt(D).
 $R=[math]::Round($speed*$speed/(-$flare.Gravity),3)
 if($R -ne 100){throw 'arc range mismatch'}
 $disc=Expr85
 Op85 $disc InputV3 0 177604
 foreach($axis in 0..2){Op85 $disc FieldV3 $axis 0 $axis}
 Op85 $disc MulF 0 0 0
 Op85 $disc MulF 2 2 2
 Op85 $disc AddF 0 0 2
 Op85 $disc ConstF 2 (2*$R)
 Op85 $disc MulF 1 1 2
 Op85 $disc AddF 0 0 1
 Op85 $disc ConstF 1 ($R*$R)
 Op85 $disc SubF 0 1 0
 Op85 $disc Return 0 4
 Wire85 $delta $out $disc 177604 2
 $invalid=Expr85
 Op85 $invalid InputF 0 177629
 Op85 $invalid ConstF 1 -0.01
 Op85 $invalid LessF 0 0 1
 Op85 $invalid Return 0 1
 Wire85 $disc $out $invalid 177629 2
 $lift=Expr85
 Op85 $lift InputF 0 177629
 Op85 $lift ConstF 1 0
 Fn85 $lift 0 2087696823 @(0,1)
 Op85 $lift ConstF 1 0.5
 Op85 $lift PowF 0 0 1
 Op85 $lift ConstF 1 $R
 Op85 $lift SubF 0 1 0
 Op85 $lift InputV3 0 177604
 Op85 $lift FieldV3 1 0 1
 Op85 $lift SubF 0 0 1
 Op85 $lift Return 0 4
 Wire85 $disc $out $lift 177629 2
 Wire85 $delta $out $lift 177604 2
 # Equal-time chords. Limit end clearance to the last fraction of the
 # descending segment, avoiding a false positive on the target floor.
 $segments=if($StdCfg.LowArcOnly){20}else{32}
 # Follow the continuously enabled first ray in Aim3pWeaponLOSGate.
 $nodes=@()
 foreach($j in 0..$segments){
  $u=$j/[double]$segments
  if($j -eq $segments){$u=0.998}
  $point=Expr85
  Op85 $point InputT 0 1849681172
  Op85 $point FieldT 0 0 3
  Op85 $point InputV3 1 177604
  Op85 $point ConstF 0 $u
  Op85 $point MulV3F 1 1 0
  Op85 $point AddV3 0 0 1
  Op85 $point ConstF 0 0
  Op85 $point InputF 1 177629
  Op85 $point ConstF 2 ($u*(1-$u))
  Op85 $point MulF 1 1 2
  Fn85 $point 1 2088167974 @(0,1,0)
  Op85 $point AddV3 0 0 1
  Op85 $point Return 0 16
  Wire85 $origin 1849681172 $point 1849681172 2
  Wire85 $delta $out $point 177604 2
  Wire85 $lift $out $point 177629 2
  if($j -gt 0){
   $cast=Node85 RayCast 1751410000
   $cast.Radius=0
   $cast.Enabled=$false
   $cast.SeeThrough=$true
   $cast.Penetrable=$true
   $cast.ExcludeAttachedControllable=!$StdCfg.StaticArcOnly
   $cast.DetailedQueryMode=$true
   $cast.IncludeTerrain=$true
   $cast.IncludeFixed=$true
   $cast.IncludeKeyframed=!$StdCfg.StaticArcOnly
   $cast.IncludeDynamic=!$StdCfg.StaticArcOnly
   $cast.IncludeVehicles=!$StdCfg.StaticArcOnly
   $cast.IncludeWater=!$StdCfg.StaticArcOnly
   if($StdCfg.StaticArcOnly){
    $cast.IncludeCharacters=$false
    $cast.IncludeRagdolls=$false
   }
   $cast.Async=$false
   Wire85 $prev $out $cast 230748069 2
   Wire85 $point $out $cast 2089401213 2
   if(!$StdCfg.StaticArcOnly){
    if($StdCfg.ArcInPrefab){Wire85 $cast -1371125048 $iface -366744154 -1}
    else{Wire85 $cast -1371125048 $entity 0 -1}
   }
   Wire85 $showMap $mapPort $cast 2662400 2
   $nodes+=$cast
  }
  $prev=$point
 }
 $blocked=Expr85
 Op85 $blocked InputB 0 177629
 Wire85 $invalid $out $blocked 177629 2
 # Keep the same 20 casts. Limit each OR expression to five inputs.
 if($StdCfg.GroupArcHits){
  if($nodes.Count -ne 20){throw 'expected 20 arc segments'}
  for($group=0;$group -lt 4;$group++){
   $batch=Expr85
   for($slot=0;$slot -lt 5;$slot++){
    $i=5*$group+$slot
    $port=[bitconverter]::ToInt32([bitconverter]::GetBytes([uint32](Get-Hash32 ('arc'+$i))),0)
    Op85 $batch InputB ([int]($slot -gt 0)) $port
    if($slot -gt 0){Op85 $batch OrB 0 0 1}
    Wire85 $nodes[$i] -1235342390 $batch $port 2
   }
   Op85 $batch Return 0 1
   $groupPort=[bitconverter]::ToInt32([bitconverter]::GetBytes([uint32](Get-Hash32 ('arcGroup'+$group))),0)
   Op85 $blocked InputB 1 $groupPort
   Op85 $blocked OrB 0 0 1
   Wire85 $batch $out $blocked $groupPort 2
  }
 }else{
 for($i=0;$i -lt $segments;$i++){
  $port=Get-Hash32 ('arc'+$i)
  $port=[bitconverter]::ToInt32([bitconverter]::GetBytes([uint32]$port),0)
  Op85 $blocked InputB 1 $port
  Op85 $blocked OrB 0 0 1
  Wire85 $nodes[$i] -1235342390 $blocked $port 2
 }
 }
 Op85 $blocked Return 0 1
 $inhibit=Join85 And $showMap $mapPort $blocked $out
 # Both the main gun and flare use 1018135856. Never alter the shared
 # driver input for a local trajectory prediction. Only feed UI here.
 if($StdCfg.ArcInPrefab){
  $feedback.Source=Ref85 $inhibit
  $feedback.SourceFieldId=$out
  $feedback.SourceField='0x{0:x8}' -f $out
 }else{Wire85 $inhibit $out $pref 848803151 2}
 "Arc: $segments low-arc chords; HUD warning only"
 if($StdCfg.LowArcOnly){return}
 }
 # A private projection contains only four fill bars. It has no team,
 # squad, visibility or spotting dependencies and does not write map scale.
 $style=Copy-Ebx 'UI/Styles/Fills/TunguskaSolidWhite' ($p+'LeakFill')
 Add-NewAsset $style @($bid)
 function Frame85($name,$world,$width,$height,$thick,$green=0.015){
  $template=if($world){'UI/Ingame/Shared/Widgets/GameModeInfo/OperationsCleanupRetreater_Projected'}else{'UI/Ingame/Minimap/Widgets/MinimapArtilleryProjectionWidget'}
  $asset=Copy-Ebx $template ($p+$name)
  $bp=$asset.RootObject
  $bp.EventConnections.Clear()
  $bp.PropertyConnections.Clear()
  $bp.LinkConnections.Clear()
  $bp.Interface=[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef])
  $widget=$bp.Object.Internal
  $widget.Components.Clear()
  $widget.TextureMappings.Clear()
  $widget.InputEnabled=$false
  $widget.ClipToEdge=$false
  $widget.Size.X=$width
  $widget.Size.Y=$height
  if($world){$widget.IconWorldOffset.y=[single]1.1}
  $layer=$widget.Layers[0].Internal
  $layer.Elements.Clear()
  $fillSource='UI/InGame/Deploy/Widgets/DeployBottomBarGap'
  foreach($idx in 0..3){
   $bar=One85 ($am.GetEbx($fillSource,$true)) ([FrostySdk.Ebx.BFUIElementFillEntityData])
   $bar.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
   $bar.Style=New-Ref $style
   $bar.DrawOutline=$false
   $bar.DrawBackground=$true
   $bar.LayoutMode='UILayoutMode_AnchorOffset'
   $bar.Anchor.X=[single]0.5
   $bar.Anchor.Y=[single]0.5
   $bar.Color.x=1
   $bar.Color.y=[single]$green
   $bar.Color.z=[single]0.01
   $bar.Alpha=1
   $bar.Visible=$true
   $bar.InstanceName="RadioBar$idx"
   $bar.InstanceNameHash=Get-Hash32 "RadioBar$idx"
   $bar.Offset.X=0
   $bar.Offset.Y=0
   if($idx -lt 2){
    $bar.Size.x=$width
    $bar.Size.y=$thick
    $bar.Offset.Y=(2*$idx-1)*($height-$thick)/2
   }else{
    $bar.Size.x=$thick
    $bar.Size.y=$height
    $bar.Offset.X=(2*$idx-5)*($width-$thick)/2
   }
   $asset.AddObject($bar,$false)
   $layer.Elements.Add((Ref85 $bar))
  }
  Add-NewAsset $asset @($bid)
  return $asset
 }
 $worldFrame=Frame85 'LeakWorldFrame' $true 76 46 2
 $mapFrame=Frame85 'LeakMapFrame' $false 18 18 2
 function Project85($asset,$world,$source,$port,$state,$statePort){
  if($world){
   $ref85=Node85 BFUIDynamicHudWidgetReference 1784494100
  }else{
   $ref85=Node85 BFUIDynamicWidgetReference 153743000
   $ref85.GroupAsset=New-Ref ($am.GetEbx('UI/Ingame/Minimap/GenericMinimapObject'))
  }
  $ref85.CenterWidgetOnScreen=!$world
  $ref85.LocalPlayerId='LocalPlayerId_Invalid'
  $ref85.SubRealm='SubRealm_All'
  $ref85.Blueprint=New-Ref $asset
  $ref85.Enabled=$false
  Wire85 $source $port $ref85 -1756643285 2
  Wire85 $state $statePort $ref85 2662400 2
  Wire85 $state $statePort $ref85 901540267 2
  return $ref85
 }
 # Vehicle-scoped state survives changing seat/weapon. The projectile has
 # no per-launcher back-link. Estimate the barrage window from nominal
 # flight + contact fuse + all 18 intervals, never use a global stop event.
 $burstSeconds=5+$rounds.DefaultValue*$gap.ValueIfTrue
 $flightSeconds=2*$speed/(-$flare.Gravity)
 $duration=[single][Math]::Round($burstSeconds+$flightSeconds,2)
 function ServerTimer85($seconds){
  $t=Node85 Delay 518751000
  $t.Realm='Realm_Server'
  $t.Delay=[single]$seconds
  $t.TimeDeltaType='TimeDeltaType_World'
  $t.RemoveDuplicateEvents=$true
  $t.RunOnce=$false
  $t.AutoStart=$false
  return $t
 }
 $end=ServerTimer85 $duration
 $tail=ServerTimer85 15
 Event85 $w -1308977461 $end 5862146 Server
 Event85 $end $out $tail 5862146 Server
 # Only reset this tank. The fired projectile owns the barrage independently.
 foreach($timer85 in $end,$tail){Event85 $entity -1452333337 $timer85 229946160 Server}
 function LeakFlag85($until){
  $state=Node85 Bool 126880000
  $state.Realm='Realm_Server'
  $state.DefaultValue=$false
  $sync=Node85 SyncedBool 300540000
  Event85 $w -1308977461 $state -1541066415 Server
  Event85 $until $out $state 668205626 Server
  Wire85 $state 225375086 $sync 5862146 3
  Event85 $entity -1452333337 $state 668205626 Server
  # Also close local HUD/audio without waiting for the final replication.
  return (Join85 And $live85 225375086 $sync $out)
 }
 $broadcast=LeakFlag85 $end
 $exposed=LeakFlag85 $tail
 $null=Project85 $worldFrame $true $query 1849681172 $exposed $out
 $null=Project85 $mapFrame $false $query 1849681172 $exposed $out
 # Read the replicated states directly. Never start a local timer or
 # send the diagnostic overlays back into the spotting or firing graph.
 if($StdCfg.DriverLeakProbe){
  $driverView=Join85 Or $normal $out $stockCam -709588
  $driverMarked=Join85 And $driverView $out $exposed $out
  $driverTx=Join85 And $driverMarked $out $broadcast $out
  $outer85=Frame85 'DriverLeakProbe' $false 56 56 3
  $inner85=Frame85 'DriverRadioProbe' $false 40 40 3 0.85
  $probeOuter=Project85 $outer85 $false $query 1849681172 $driverMarked $out
  $probeInner=Project85 $inner85 $false $query 1849681172 $driverTx $out
  $probeOuter.SubRealm='SubRealm_LocalPlayer'
  $probeInner.SubRealm='SubRealm_LocalPlayer'
 }
 if($StdCfg.DriverLeakProbe -and $StdCfg.DriverStatusChannel){
  # Private client channel, independent of the minimap projection layer.
  # Only the local driver's vehicle may publish. Clear before closing.
  $bus85=Copy-Ebx 'UI/Ingame/Minimap/MinimapMeterScale' ($p+'DriverStatusChannel')
  $ports85=@(209689704,848803151,-1214466583)
  $schema85=$bus85.RootObject.Properties
  $bits85=@($schema85|Where-Object {$_.Id -in $ports85})
  $schema85.Clear()
  foreach($port85 in $ports85){
   $bit85=Unique85 @($bits85|Where-Object Id -eq $port85) 'client bool'
   if($bit85.FieldTypeHash -ne -1774669279){throw 'driver channel type'}
   $schema85.Add($bit85)
  }
  Add-NewAsset $bus85 @($bid)
  $sender85=Node85 SchematicChannel 147635000
  $sender85.Channel=New-Ref $bus85
  $gate85=Node85 MultiPropertyGate 200902000
  $gate85.Open=$false
  $gate85.WritePropertiesOnOpenGate=$true
  $on85=Node85 LocalPlayerFilter 38242000
  $off85=Node85 LocalPlayerFilter 38242000
  $seat85=Node85 Bool 126880000
  $seat85.DefaultValue=$false
  $close85=Node85 Delay 52704000
  $close85.Delay=[single]0.1
  $close85.AutoStart=$false
  $close85.RunOnce=$false
  $close85.TimeDeltaType='TimeDeltaType_World'
  Event85 $driver 1577401599 $on85 5862146 Client
  Event85 $driver 47785047 $off85 5862146 Client
  Event85 $on85 $out $close85 229946160 Client
  Event85 $on85 $out $gate85 2089008817 Client
  Event85 $on85 $out $seat85 -1541066415 Client
  Event85 $off85 $out $seat85 668205626 Client
  Event85 $off85 $out $close85 5862146 Client
  Event85 $close85 $out $gate85 212633683 Client
  $active85=Join85 And $seat85 225375086 $exposed $out
  $sending85=Join85 And $active85 $out $broadcast $out
  $sources85=@($seat85,$active85,$sending85)
  foreach($i85 in 0..2){
   $id85=$ports85[$i85]
   $info85=[FrostySdk.Ebx.MultiPropertyGatePropertyInfo]::new()
   $info85.TypeHash=[uint32]2520298017
   $info85.PropertyHash=[BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$id85),0)
   $gate85.RuntimeProperties.Add($info85)
   $sender85.InputProperties.Add($i85)
   Wire85 $sources85[$i85] @(225375086,$out,$out)[$i85] $gate85 $id85 2
   Wire85 $gate85 $id85 $sender85 $id85 2
  }
 }
 # Reuse the ship's call-for-fire loop and include its patch, wave and chunk
 # even on maps where the naval bundle is absent.
 $patchName='Xpack3/Sound/Core/Weapons/Vehicle/Airstrike/Weapons_Vehicle_Airstrike_MorseCode_Telegraphing'
 $patchEntry=$am.GetEbxEntry($patchName)
 $waveEntry=$am.GetEbxEntry($patchName+'_Loop_Wave')
 $wave=$am.GetEbx($waveEntry.Name)
 foreach($entry in $patchEntry,$waveEntry){if(!$entry.IsInBundle($bid)){$null=$entry.AddToBundle($bid)}}
 foreach($chunk in $wave.RootObject.Chunks){
  if($chunk.ChunkId -ne [guid]'e561ef95-9ca9-8ca7-88b6-b2264d5ff76a' -or $chunk.ChunkSize -ne 64500){throw 'unexpected radio wave'}
  $data=$am.GetChunkEntry($chunk.ChunkId)
  if(!$data.IsInBundle($bid)){$null=$data.AddToBundle($bid)}
  # Native HMS Lance and Astra Torres both store this h32 on the loop.
  $data.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]4104722441),0)
  if($data.ModifiedEntry){$data.ModifiedEntry.H32=$data.H32}
 }
 $ship=$am.GetEbx('XPack3/Gameplay/Vehicles/HMS_Lance/HMS_Lance')
 $audio=Unique85 @($ship.Objects|Where-Object {$_ -is [FrostySdk.Ebx.SoundEntityData] -and $_.Sound.External.FileGuid -eq $patchEntry.Guid}) 'airstrike radio'
 $audio.Amplitude=[single]0.55
 $null=NewNode85 $audio $entity
 $change=Node85 CompareBool 190186000
 $change.TriggerOnPropertyChange=$true
 $change.AlwaysSend=$false
 Wire85 $query 1849681172 $audio -2024647575 2
 Wire85 $broadcast $out $change 2088812747 2
 Event85 $change -1433512622 $audio 230748069 Client
 Event85 $change -81881639 $audio 2089401213 Client
 "Radio: $duration s estimated, extra $($tail.Delay) s exposure, all teams"
}
