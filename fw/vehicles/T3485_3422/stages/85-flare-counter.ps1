# The stock large counter selects primary/secondary. Tiger extends it to slot 5.
# Override its integer only for the selected equipment-2 stance of a five-slot kit.
& {
 $name='UI/InGame/Hud/Widgets/VehicleStatusInfoWidget'
 $hud=$am.GetEbx($name)
 $links=$hud.RootObject.PropertyConnections
 function Status85($cat){
  $rows=@($hud.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BFUIVehicleSeatWeaponStatusInfoEntityData] -and "$($_.WeaponCategory)" -eq "ID_P_CAT_$cat"})
  if($rows.Count -ne 1){throw "HUD $cat"}
  $rows[0]
 }
 function Ptr85($o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
 function Add85($o,$seed){
  $o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
  $o.Flags=[uint32]$seed
  $hud.AddObject($o,$false)
  $hud.RootObject.Object.Internal.Components.Add((Ptr85 $o))
  $o
 }
 function Connect85($a,[int]$ai,$b,[int]$bi){
  $row=[Activator]::CreateInstance($links[0].GetType())
  $row.Source=Ptr85 $a
  $row.SourceFieldId=$ai
  $row.SourceField='0x{0:x8}' -f $ai
  $row.Target=Ptr85 $b
  $row.TargetFieldId=$bi
  $row.TargetField='0x{0:x8}' -f $bi
  $row.Flags=2
  $links.Add($row)
 }
 $primary=Status85 PRIMARY
 $secondary=Status85 SECONDARY
 $five=Status85 SLOT5
 $exists=1803341031
 $active=2113819729
 $ammo=-1985435352
 $loading=1936484526
 $out=193453899
 $base=@($links|Where-Object {[object]::ReferenceEquals($_.Source.Internal,$secondary) -and $_.SourceFieldId -eq $ammo})
 if($base.Count -ne 1){throw 'secondary ammo'}
 $select=$base[0].Target.Internal
 $consumers=@($links|Where-Object {[object]::ReferenceEquals($_.Source.Internal,$select) -and $_.SourceFieldId -eq $out})
 if($consumers.Count -ne 2 -or $select.Assembly.FunctionCalls[0].Parameters.Count -ne 3){throw 'counter outputs'}
 $four=Add85 ([FrostySdk.Ebx.BFUIVehicleSeatWeaponStatusInfoEntityData]::new()) 167490627
 $four.WeaponCategory='ID_P_CAT_EQUIPMENT_2'
 $four.UpdateAutomatically=$true
 $seat=@($links|Where-Object {[object]::ReferenceEquals($_.Target.Internal,$five)})
 if($seat.Count -ne 2){throw 'seat and player'}
 foreach($q in $seat){Connect85 $q.Source.Internal $q.SourceFieldId $four $q.TargetFieldId}
 function Math85($seed,$ops,$choose){
  $o=Add85 ([FrostySdk.Ebx.MathEntityData]::new()) $seed
  $o.Realm='Realm_Client'
  $o.EvaluateOnEvent=$false
  $o.Assembly=[Activator]::CreateInstance($select.Assembly.GetType())
  $sample=$select.Assembly.Instructions[0]
  foreach($op in $ops){
   $ins=[Activator]::CreateInstance($sample.GetType())
   $ins.Code=[Enum]::Parse($sample.Code.GetType(),'MathOpCode_'+$op[0])
   $ins.Result=$op[1];$ins.Param1=$op[2];$ins.Param2=$op[3]
   $o.Assembly.Instructions.Add($ins)
  }
  if($choose){$o.Assembly.FunctionCalls.Add($select.Assembly.FunctionCalls[0])}
  $o
 }
 # Equipment 2 is not a stance gun to the stock HUD. On a five-slot kit
 # treat the absence of an active 1/2/5 as the fourth selectable stance.
 function Add-FlareSelection {
  $m=Math85 142584411 @(
   @('InputB',0,-946896267,0),@('InputB',1,-946896266,0),
   @('InputB',2,-946896265,0),@('OrB',1,1,2),
   @('InputB',2,-946896272,0),@('OrB',1,1,2),@('NotB',1,1,0),
   @('AndB',0,0,1),@('Return',0,1,0)
  ) $false
  Connect85 $five $exists $m -946896267
  Connect85 $primary $active $m -946896266
  Connect85 $secondary $active $m -946896265
  Connect85 $five $active $m -946896272
  return $m
 }
 $pick=Add-FlareSelection
 # 0 if empty or reloading, 1 if ready (including infinite reserve).
 $count=Math85 142584412 @(
  @('InputI',0,214778559,0),@('ConstI',1,0,0),@('EqI',0,0,1),
  @('InputB',1,1936484526,0),@('OrB',0,0,1),
  @('ConstI',0,0,0),@('ConstI',1,1,0),@('Func',0,193418243,0),@('Return',0,2,0)
 ) $true
 Connect85 $four $ammo $count 214778559
 Connect85 $four $loading $count $loading
 $mux=Math85 142584413 @(
  @('InputB',0,-818352823,0),@('InputI',0,-1502297076,0),@('InputI',1,214778559,0),
  @('Func',0,193418243,0),@('Return',0,2,0)
 ) $true
 Connect85 $pick $out $mux -818352823
 Connect85 $count $out $mux -1502297076
 Connect85 $select $out $mux 214778559
 foreach($q in $consumers){$q.Source=Ptr85 $mux}
 # The string fallback is a dash. UnlimitedAmmo is a separate widget.
 $infinity=@($links|Where-Object {$_.Target.Internal -is [FrostySdk.Ebx.ConditionalStringEntityData] -and $_.TargetFieldId -eq 1800624758})
 if($infinity.Count -ne 1){throw 'infinity output'}
 $guard=Math85 142584414 @(
  @('InputB',0,-946896267,0),@('InputB',1,-946896266,0),@('NotB',1,1,0),
  @('AndB',0,0,1),@('Return',0,1,0)
 ) $false
 Connect85 $infinity[0].Source.Internal $infinity[0].SourceFieldId $guard -946896267
 Connect85 $pick $out $guard -946896266
 $infinity[0].Source=Ptr85 $guard
 # Gate both sides of the same visibility decision, including the NOT
 # node that enables the Ammo text and its blur.
 $icon=@($links|Where-Object {$_.TargetFieldId -eq 901540267 -and "$($_.Target.Internal.InstanceName)" -eq 'UnlimitedAmmo'})
 if($icon.Count -ne 1 -or $icon[0].SourceFieldId -ne $out){throw 'UnlimitedAmmo visibility'}
 $visible=$icon[0].Source.Internal
 $pair=@($links|Where-Object {[object]::ReferenceEquals($_.Source.Internal,$visible) -and $_.SourceFieldId -eq $out})
 if($pair.Count -ne 2 -or @($pair|Where-Object {$_.Target.Internal -is [FrostySdk.Ebx.NotEntityData]}).Count -ne 1){throw 'Ammo visibility inversion'}
 $showInfinity=Math85 142584415 @(
  @('InputB',0,-946896267,0),@('InputB',1,-946896266,0),@('NotB',1,1,0),
  @('AndB',0,0,1),@('Return',0,1,0)
 ) $false
 Connect85 $visible $out $showInfinity -946896267
 Connect85 $pick $out $showInfinity -946896266
 foreach($q in $pair){$q.Source=Ptr85 $showInfinity}
 if($StdCfg.DriverLeakProbe -and $StdCfg.DriverStatusChannel){
  $bus85=$am.GetEbx('Gameplay/Vehicles/Custom_T3485/DriverStatusChannel')
  $rx85=Add85 ([FrostySdk.Ebx.SchematicChannelEntityData]::new()) 23067511
  $rx85.Realm='Realm_Client'
  $rx85.Channel=New-Ref $bus85
  foreach($i85 in 0..2){$rx85.OutputProperties.Add($i85)}
  # Reuse the numeric ammo font and layout, leaving the counter untouched.
  $label85=$am.GetEbx($name,$true).Objects|Where-Object {$_ -is [FrostySdk.Ebx.BFUIElementTextFieldEntityData] -and "$($_.InstanceName)" -eq 'Ammo'}
  $label85.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
  $label85.InstanceName='DriverStatus'
  $label85.InstanceNameHash=Get-Hash32 'DriverStatus'
  $label85.Offset.X-=110
  $label85.Visible=$false
  $label85.Alpha=1
  $hud.AddObject($label85,$false)
  $hud.RootObject.Object.Internal.Layers[0].Internal.Elements.Add((Ptr85 $label85))
  $text85=Add85 ([FrostySdk.Ebx.ConditionalStringEntityData]::new()) 136422125
  $text85.Realm='Realm_Client'
  $text85.ValueIfTrue='TX'
  $text85.ValueIfFalse='LEAK'
  $tint85=Add85 ([FrostySdk.Ebx.ConditionalVec3EntityData]::new()) 145673520
  $tint85.Realm='Realm_Client'
  $tint85.ValueIfTrue.x=1
  $tint85.ValueIfTrue.y=[single]0.85
  $tint85.ValueIfTrue.z=0
  $tint85.ValueIfFalse.x=1
  $tint85.ValueIfFalse.y=[single]0.04
  $tint85.ValueIfFalse.z=[single]0.04
  Connect85 $rx85 848803151 $label85 901540267
  Connect85 $rx85 -1214466583 $text85 1800624758
  Connect85 $rx85 -1214466583 $tint85 1800624758
  Connect85 $text85 -1399230854 $label85 -1235896070
  Connect85 $tint85 -1399230854 $label85 212387320
  $ready85=Add85 ([FrostySdk.Ebx.ConditionalVec3EntityData]::new()) 145673521
  $ready85.Realm='Realm_Client'
  $ready85.ValueIfFalse.x=1
  $ready85.ValueIfFalse.y=1
  $ready85.ValueIfFalse.z=1
  $ready85.ValueIfTrue.x=0
  $ready85.ValueIfTrue.y=1
  $ready85.ValueIfTrue.z=1
  $ammo85=$hud.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BFUIElementTextFieldEntityData] -and "$($_.InstanceName)" -eq 'Ammo'}
  Connect85 $rx85 209689704 $ready85 1800624758
  Connect85 $ready85 -1399230854 $ammo85 212387320
 }
 $hud.Update()
 $am.ModifyEbx($name,$hud)

 # Mirror the slot 5 boolean port on the equipment layout. Identify row 4
 # by its key concept, never by the order in the serialized object array.
 $eqName='UI/InGame/Hud/Widgets/VehicleEquipmentInventoryLayoutWidget'
 $eq=$am.GetEbx($eqName)
 $iface=$eq.RootObject.Interface.Internal
 $tpl=@($iface.Fields|Where-Object {$_.Id -eq -1957111326})
 if($tpl.Count -ne 1 -or @($iface.Fields|Where-Object Id -eq 1897799907).Count){throw 'slot 4 port'}
 $port=$tpl[0].GetType().GetMethod('MemberwiseClone',[Reflection.BindingFlags]'Instance,NonPublic').Invoke($tpl[0],$null)
 $port.Id=1897799907
 $port.Name='0x{0:x8}' -f $port.Id
 $iface.Fields.Add($port)
 $ec=$eq.RootObject.PropertyConnections
 $key=@($ec|Where-Object {$_.SourceFieldId -eq -141474857 -and $_.TargetFieldId -eq -1249633371})
 if($key.Count -ne 1){throw 'equipment 2 key'}
 $high=@($ec|Where-Object {$_.TargetFieldId -eq 994139703 -and [object]::ReferenceEquals($_.Target.Internal,$key[0].Target.Internal)})
 if($high.Count -ne 1 -or $high[0].SourceFieldId -ne -141474860){throw 'row 4 highlight'}
 $high[0].SourceFieldId=$port.Id
 $high[0].SourceField=$port.Name
 $eq.Update()
 $am.ModifyEbx($eqName,$eq)

 $name='UI/InGame/Hud/Widgets/VehicleInventoryLayoutWidget'
 $hud=$am.GetEbx($name)
 $links=$hud.RootObject.PropertyConnections
 $primary=Status85 PRIMARY
 $secondary=Status85 SECONDARY
 $five=Status85 SLOT5
 $ref=@($links|Where-Object {$_.TargetFieldId -eq -1957111326 -and [object]::ReferenceEquals($_.Source.Internal,$five)})
 if($ref.Count -ne 1 -or $ref[0].Target.Internal.Blueprint.External.FileGuid -ne $eq.FileGuid){throw 'equipment layout binding'}
 $rowPick=Add-FlareSelection
 Connect85 $rowPick $out $ref[0].Target.Internal $port.Id
 $hud.Update()
 $am.ModifyEbx($name,$hud)
 "HUD: shared slot 4 selection, highlight and numeric ammo"
}
