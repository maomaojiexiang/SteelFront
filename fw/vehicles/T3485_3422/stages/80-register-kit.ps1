# Every custom unlock must be available everywhere the existing hull gun is.
& {
 $prefix='Gameplay/Vehicles/Custom_T3485/Unlocks/U_T3485_'
 $anchor=$am.GetEbx($prefix+'HullMG')
 $kit=@($am.GetEbx($prefix+'CoaxHMG'),$am.GetEbx($prefix+'Artillery'))
 $baseId=[uint32]$anchor.RootObject.Identifier
 $net=0
 $levels=0
 foreach($e in @($am.EnumerateEbx())){
  if(!$e.HasModifiedData -or $e.Type -notin 'NetworkRegistryAsset','LevelData'){continue}
  $a=$am.GetEbx($e.Name)
  if($e.Type -eq 'NetworkRegistryAsset'){
   $refs=$a.RootObject.Objects
   $hit=0
   foreach($q in $refs){if($q.External.FileGuid -eq $anchor.FileGuid -and $q.External.ClassGuid -eq $anchor.RootInstanceGuid){$hit++}}
   if(!$hit){continue}
   if($hit -ne 1){throw "Duplicate anchor $($e.Name)"}
   foreach($u in $kit){$refs.Add((New-Ref $u))}
   $net++
  }else{
   $ids=$a.RootObject.UnlockIdTable.Identifiers
   if(!$ids -or !$ids.Contains($baseId)){continue}
   foreach($u in $kit){
    $id=[uint32]$u.RootObject.Identifier
    $pos=$ids.BinarySearch($id)
    if($pos -ge 0){throw "Unlock collision $id"}
    $ids.Insert(-$pos-1,$id)
   }
   for($i=1;$i -lt $ids.Count;$i++){if($ids[$i-1] -ge $ids[$i]){throw "Unsorted unlock table $($e.Name)"}}
   $levels++
  }
  $a.Update()
  $am.ModifyEbx($e.Name,$a)
 }
 if($net -ne 34 -or $levels -ne 33){throw "Incomplete unlock coverage $net / $levels"}
 $path='Persistence/PlayerTypeProfiles/MPProfile'
 $profile=$am.GetEbx($path)
 $db=$profile.RootObject
 $seed=@($db.UnlockInfos|Where-Object {$_.Identifier -eq $baseId})
 if($seed.Count -ne 1){throw 'Hull gun profile'}
 foreach($u in $kit){
  $id=[uint32]$u.RootObject.Identifier
  $key="$($u.RootObject.DebugUnlockId)"
  if(@($db.UnlockInfos|Where-Object {$_.Identifier -eq $id -or "$($_.StringId)" -eq $key}).Count){throw "Profile duplicate $key"}
  $row=$seed[0].GetType().GetMethod('MemberwiseClone',[Reflection.BindingFlags]'Instance,NonPublic').Invoke($seed[0],$null)
  $row.Identifier=$id
  $row.StringId=$key
  $row.UnlockGuid=$u.RootInstanceGuid
  $db.UnlockInfos.Add($row)
  $db.OrderedUnlockNames.Add($db.OrderedUnlockNames[0].GetType()::new($key))
 }
 $profile.Update()
 $am.ModifyEbx($path,$profile)
 "T3485 slots 2 and 4: $net network registries, $levels level tables, 2 profile rows"
}
