. "$PSScriptRoot\common.ps1"
"## GATES"
foreach($n in 'Gameplay/Vehicles/Prefabs/Aiming/AimPrefab_FT','Gameplay/Vehicles/Prefabs/AirplaneThrottle_2Seater'){ $x=$am.GetEbx($n);"#### $n"
 foreach($o in $x.Objects){try{$k=$o.GetType().Name}catch{continue};if($k -ne 'MultiPropertyGateEntityData'){continue}
  "gate open $($o.Open) writeOnOpen $($o.WritePropertiesOnOpenGate) realm $($o.Realm) flags $('{0:x8}' -f [uint32]$o.Flags)";foreach($r in $o.RuntimeProperties){($r.PSObject.Properties|%{"$($_.Name)=$($_.Value)"}) -join ' '}
  foreach($l in 'PropertyConnections','EventConnections'){foreach($c in $x.RootObject.$l){if([object]::ReferenceEquals($c.Target.Internal,$o) -or [object]::ReferenceEquals($c.Source.Internal,$o)){"  $l $($c.Source.Internal.GetType().Name) -> $($c.Target.Internal.GetType().Name) f$($c.Flags) $($c.SourceFieldId) $($c.TargetFieldId) ev $($c.SourceEvent.Id) $($c.TargetEvent.Id) $($c.TargetType)"}}}}}
"## END"
