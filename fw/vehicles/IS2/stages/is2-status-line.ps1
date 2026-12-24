# One white line above the hull diagram while the main gun is selected: loaded charges, their muzzle velocity and the armed slot 5.
# It reads the switches that pick the shell, not the ammo counter, so a mismatch between the two shows a fault.
& {
 $root=$hr.RootObject;$ui=$root.Object.Internal;$iface=$root.Interface.Internal
 $widget=@($vehicle.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BFUIDynamicVehicleInformationWidgetReferenceEntityData]})
 $base=@($ui.Layers|ForEach-Object {$_.Internal}|Where-Object {"$($_.LayerName)" -eq 'LightTank'})
 if($base.Count -ne 1 -or $widget.Count -ne 1){throw 'status line sources'}
 function SRef($obj){[FrostySdk.Ebx.PointerRef]::new([object]$obj)}
 function SPut($obj,$list){$obj.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$hr.AddObject($obj,$false);$list.Add((SRef $obj))}
 function SWire($blue,$src,[int]$port,$dst,[int]$pin){
  $q=[TreeIx]::Dup($blue.PropertyConnections[0]);$q.Source=SRef $src;$q.Target=SRef $dst
  $q.SourceFieldId=$port;$q.TargetFieldId=$pin
  $q.SourceField='0x{0:x8}' -f $port;$q.TargetField='0x{0:x8}' -f $pin;$q.Flags=2
  $blue.PropertyConnections.Add($q)}
 $OUT=-1399230854;$WHENTRUE=Get-Id32 'ValueIfTrue';$WHENFALSE=Get-Id32 'ValueIfFalse';$IF=Get-Id32 'Condition'
 if($WHENFALSE -ne -1379054756 -or $IF -ne 1800624758){throw 'status line pins'}
 $in=@{}
 foreach($key in 'R1','R2','R3','Stance','Armed'){
  if(!$script:D25Probe[$key]){throw "status line source $key"}
  $id=Get-Id32 "D25Probe$key";$in[$key]=$id
  $pin=[TreeIx]::Dup($nf);$pin.Id=$id;$pin.Name='0x{0:x8}' -f $id;$pin.AccessType='FieldAccessType_Target';$pin.Value='Boolean False';$iface.Fields.Add($pin)
  SWire $vehicle.RootObject $script:D25Probe[$key] $(if($key -eq 'Stance'){1010522579}else{193453899}) $widget[0] $id
 }
 $script:slRow=0
 function SPick($key,$yes,$no){
  $c=[FrostySdk.Ebx.ConditionalStringEntityData]::new();$c.Realm='Realm_Client';$c.Flags=[uint32](136422126+7919*(++$script:slRow));$c.ValueIfTrue='';$c.ValueIfFalse=''
  if($yes -is [string]){$c.ValueIfTrue=$yes}
  if($no -is [string]){$c.ValueIfFalse=$no}
  SPut $c $ui.Components;SWire $root $iface $in[$key] $c $IF
  if($yes -isnot [string]){SWire $root $yes $OUT $c $WHENTRUE}
  if($no -isnot [string]){SWire $root $no $OUT $c $WHENFALSE}
  return $c}
 $row=@{}
 foreach($sfx in '','B'){$c=SPick 'R1' "ID_IS2_LOAD_1$sfx" "ID_IS2_LOAD_0$sfx";$c=SPick 'R2' "ID_IS2_LOAD_2$sfx" $c;$row["k$sfx"]=SPick 'R3' "ID_IS2_LOAD_3$sfx" $c}
 $last=SPick 'Stance' (SPick 'Armed' $row['kB'] $row['k']) ''
 $loc=[FrostySdk.Ebx.LocalizedStringEntityData]::new();$loc.Sid='';$loc.Flags=[uint32](136422126+7919*20)
 SPut $loc $ui.Components;SWire $root $last $OUT $loc (Get-Id32 'Sid')
 $layer=[TreeIx]::Dup($base[0]);$layer.LayerName='IS2Status';$layer.Visible=$true;$layer.Flags=[uint32]($layer.Flags+15887)
 $layer.Elements=[Activator]::CreateInstance($base[0].Elements.GetType());SPut $layer $ui.Layers
 $source=$am.GetEbx('UI/Ingame/Minimap/Widgets/MinimapArtilleryProjectionWidget',$true)
 $text=@($source.Objects|Where-Object {$_ -is [FrostySdk.Ebx.BFUIElementTextFieldEntityData] -and "$($_.InstanceName)" -eq 'Range'})[0]
 $text.InstanceName='IS2Status';$text.InstanceNameHash=Get-Hash32 'IS2Status'
 $text.Offset.X=0;$text.Offset.Y=-114;$text.Size.x=360;$text.Size.y=26;$text.FieldText=''
 $text.Color.x=1;$text.Color.y=1;$text.Color.z=1
 $k=$text.Text;$k.HorizonalAlignment=[Enum]::Parse($k.HorizonalAlignment.GetType(),'UIElementAlignment_Center');$text.Text=$k
 if("$($text.Text.HorizonalAlignment)" -ne 'UIElementAlignment_Center'){throw 'status line alignment'}
 SPut $text $layer.Elements;SWire $root $loc -974853808 $text -1235896070
 if($layer.Elements.Count -ne 1 -or $script:slRow -ne 8){throw 'status line parts'}
 'D25 status line: 8 switches, one white text'
}
