# no Renault boarding animation
# v0.74 no Renault boarding: first person cameras do not ride the soldier's entry animation and the first person soldier is hidden while seated
$nc=0;$ne=0;$script:ne7=0
foreach($o in [TreeIx]::All($entity)){$k=[KnZ]::Of($o)
 if($k -eq 'CameraComponentData' -and [Ry]::Get($o,'IsFirstPerson')){$s=[Ry]::Get($o,'SoldierAnimatedCamera');$s.EnableFeature=$false;[Ry]::Set($o,'SoldierAnimatedCamera',$s);if([Ry]::Get($o,'SoldierAnimatedCamera').EnableFeature){throw 'animated camera'};$nc++}
 if($k -eq 'DiceShooterVehicleEntryComponentData'){$en=[Ry]::Get($o,'AntEntryEnumeration');if("$($en.Type)" -ne 'Internal'){throw 'entry enumeration'};if($en.Internal.Value -eq 7){$en.Internal.Value=17;$script:ne7++};if($en.Internal.Value -ne 17){throw "entry value $($en.Internal.Value)"};[Ry]::Set($o,'Show1pSoldierInEntry',$false);if([Ry]::Get($o,'Show1pSoldierInEntry')){throw '1p soldier'};$ne++}}
"boarding off: cameras $nc seats $ne renault entries $script:ne7";if($nc -ne 3 -or $ne -ne 3 -or $script:ne7 -ne 1){throw 'boarding off'}
$vehicle.Update();$am.ModifyEbx($newName,$vehicle)
