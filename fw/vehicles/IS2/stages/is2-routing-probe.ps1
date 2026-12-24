# Temporary read-only diagnostic for the 10/100/1000 trial.
& {
 $root=$hr.RootObject;$ui=$root.Object.Internal;$iface=$root.Interface.Internal
 $widget=@($vehicle.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BFUIDynamicVehicleInformationWidgetReferenceEntityData]})
 $base=@($ui.Layers|ForEach-Object {$_.Internal}|Where-Object {"$($_.LayerName)" -eq 'LightTank'})
 if($base.Count -ne 1 -or $widget.Count -ne 1 -or $script:D25Probe.Count -ne 9){throw 'routing probe sources'}
 function PRef($obj){[FrostySdk.Ebx.PointerRef]::new([object]$obj)}
 function PutProbe($obj,$list){
  $obj.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
  $hr.AddObject($obj,$false)
  $list.Add((PRef $obj))
 }
 function ProbeWire($blue,$src,[int]$port,$dst,[int]$pin){
  $q=[TreeIx]::Dup($blue.PropertyConnections[0])
  $q.Source=PRef $src;$q.Target=PRef $dst
  $q.SourceFieldId=$port;$q.TargetFieldId=$pin
  $q.SourceField='0x{0:x8}' -f $port;$q.TargetField='0x{0:x8}' -f $pin;$q.Flags=2
  $blue.PropertyConnections.Add($q)
 }
 $layer=[TreeIx]::Dup($base[0])
 $layer.LayerName='D25Routing';$layer.Visible=$true;$layer.Flags=[uint32]($layer.Flags+15887)
 $layer.Elements=[Activator]::CreateInstance($base[0].Elements.GetType())
 PutProbe $layer $ui.Layers
 $ports=@{}
 foreach($key in 'R1','R2','R3','Stance',1,2,3,'Armed','Fast'){
  $id=Get-Id32 "D25Probe$key";$ports[$key]=$id
  $pin=[TreeIx]::Dup($nf);$pin.Id=$id;$pin.Name='0x{0:x8}' -f $id
  $pin.AccessType='FieldAccessType_Target'
  $pin.Value='Boolean False'
  $iface.Fields.Add($pin)
  $port=if($key -eq 'Stance'){1010522579}else{193453899}
  ProbeWire $vehicle.RootObject $script:D25Probe[$key] $port $widget[0] $id
 }
 function ProbeText($row,$src,$port,$yes,$no,$prior){
  $choice=[FrostySdk.Ebx.ConditionalStringEntityData]::new()
  $choice.Realm='Realm_Client';$choice.Flags=[uint32](136422126+$row)
  $choice.ValueIfTrue=$yes;$choice.ValueIfFalse=$no
  PutProbe $choice $ui.Components
  ProbeWire $root $src $port $choice 1800624758
  if($prior){ProbeWire $root $prior -1399230854 $choice -1379054756}
  return $choice
 }
 $lines=@()
 foreach($i in 1..3){$lines+=ProbeText $i $iface $ports["R$i"] "$($i*6)S ON" "$($i*6)S OFF" $null}
 $lines+=ProbeText 16 $iface $ports['Stance'] 'MAIN ON' 'MAIN OFF' $null
 foreach($i in 1..3){$lines+=ProbeText ($i+16) $iface $ports[$i] "$i LOCK" "$i OPEN" $null}
 $lines+=ProbeText 21 $iface $ports['Armed'] 'BURST ARMED' 'BURST --' $null
 $lines+=ProbeText 22 $iface $ports['Fast'] 'FAST ON' 'FAST OFF' $null
 for($i=0;$i -lt $lines.Count;$i++){
  $source=$am.GetEbx('UI/Ingame/Minimap/Widgets/MinimapArtilleryProjectionWidget',$true)
  $text=@($source.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BFUIElementTextFieldEntityData] -and "$($_.InstanceName)" -eq 'Range'})[0]
  $text.InstanceName="D25Line$i";$text.InstanceNameHash=Get-Hash32 "D25Line$i"
  $text.Offset.X=99;$text.Offset.Y=-101+$i*25
  $text.Color.x=1;$text.Color.y=[single]0.9;$text.Color.z=[single]0.1
  $text.Size.x=160;$text.Size.y=26;$text.FieldText='--'
  PutProbe $text $layer.Elements
  ProbeWire $root $lines[$i] -1399230854 $text -1235896070
 }
 if($layer.Elements.Count -ne 9){throw 'D25 probe labels'}
 'D25 client routing probe: reader, stance and three input filters'
}

