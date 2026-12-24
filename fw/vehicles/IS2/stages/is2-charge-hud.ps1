# Private in-game widget only. The deployment panel never sees live ammo.
& {
 $root=$hr.RootObject
 $ui=$root.Object.Internal
 $iface=$root.Interface.Internal
 $layer=@($ui.Layers|ForEach-Object {$_.Internal}|Where-Object {"$($_.LayerName)" -eq 'LightTank'})
 $widget=@($vehicle.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BFUIDynamicVehicleInformationWidgetReferenceEntityData]})
 if($layer.Count -ne 1 -or $widget.Count -ne 1 -or $script:chargeBits.Count -ne 4){throw 'charge HUD layout'}
 function HudRef122($o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
 # This private widget changes the stock Armored/LightTank selection.
 # Render the readout independently of the seat diagram's selected layer.
 $readout=[TreeIx]::Dup($layer[0])
 $readout.LayerName='IS2Charges'
 $readout.Visible=$true
 $readout.Flags=[uint32]($readout.Flags+15887)
 $readout.Elements=[Activator]::CreateInstance($layer[0].Elements.GetType())
 $readout.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $hr.AddObject($readout,$false)
 $ui.Layers.Add((HudRef122 $readout))
 function HudWire122($blue,$src,$port,$dst,$pin){
  $q=[TreeIx]::Dup($blue.PropertyConnections[0])
  $q.Source=HudRef122 $src;$q.Target=HudRef122 $dst
  $q.SourceFieldId=$port;$q.TargetFieldId=$pin
  $q.SourceField='0x{0:x8}' -f [int]$port;$q.TargetField='0x{0:x8}' -f [int]$pin
  $q.Flags=2
  $blue.PropertyConnections.Add($q)
 }
 $last=$null
 foreach($i in 0..3){
  $id=Get-Id32 "IS2ChargeBit$i"
  $pin=[TreeIx]::Dup($nf)
  $pin.Id=$id;$pin.Name='0x{0:x8}' -f $id
  $pin.AccessType='FieldAccessType_Target'
  $pin.Value=if($i -eq 2){'Boolean True'}else{'Boolean False'}
  $iface.Fields.Add($pin)
  HudWire122 $vehicle.RootObject $script:chargeBits[$i] 225375086 $widget[0] $id
  $choice=[FrostySdk.Ebx.ConditionalStringEntityData]::new()
  $choice.Realm='Realm_Client';$choice.Flags=[uint32](136422126+7919*$i)
  $choice.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
  $choice.ValueIfTrue=if($i -eq 3){'[5] BOOST'}else{"$($i+1) / 3"}
  $choice.ValueIfFalse=if($i -eq 3){''}else{'0 / 3'}
  $hr.AddObject($choice,$false);$ui.Components.Add((HudRef122 $choice))
  HudWire122 $root $iface $id $choice 1800624758
  if($i -in 1,2){HudWire122 $root $last -1399230854 $choice -1379054756}
  $last=$choice
  if($i -lt 2){continue}
  $source=$am.GetEbx('UI/Ingame/Minimap/Widgets/MinimapArtilleryProjectionWidget',$true)
  $text=@($source.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BFUIElementTextFieldEntityData] -and "$($_.InstanceName)" -eq 'Range'})[0]
  $text.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
  $text.InstanceName="IS2Load$i";$text.InstanceNameHash=Get-Hash32 "IS2Load$i"
  $text.Offset.X=76;$text.Offset.Y=-46+($i-2)*26
  $text.FieldText=if($i -eq 2){'3 / 3'}else{''}
  $text.Size.x=150;$text.Size.y=26
  $hr.AddObject($text,$false);$readout.Elements.Add((HudRef122 $text))
  HudWire122 $root $choice -1399230854 $text -1235896070
 }
 'IS2 driver HUD: charge 0..3 and boost latch'
}
