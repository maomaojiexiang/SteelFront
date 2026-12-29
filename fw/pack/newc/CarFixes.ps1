# online and bot fixes per vehicle, as fw\pack\Merge.ps1 does for the tanks. Bytes of the vehicle file are patched in place, nothing is written anew:
# folder name the bots know, spawning into free seats (tanks), driver key of the A7V (tanks), borrowed gear and guns outside the kit open on spawn, exhaust that misses its signal
Add-Type -TypeDefinition (Get-Content "$PSScriptRoot\..\Fixes.cs" -Raw) -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core'
function Poke([byte[]]$b,[int]$i,[int]$v){$n=[byte[]]$b.Clone();[BitConverter]::GetBytes($v).CopyTo($n,$i);,$n}
function I32([uint32]$v){[BitConverter]::ToInt32([BitConverter]::GetBytes($v),0)}
function Fix-Car($c,$f){$n=$c.Vehicle;$raw=Read-Raw $f.Rd $f.Ebx[$n];$new=[byte[]]$raw.Clone();$a=From-Bytes $raw;$exp=@{Name=1}
 if($c.Tank){if([Fixes]::Spawner($a) -ne 'VehicleSpawnerType_NoSpawner'){throw "$($c.Id) spawner"};$at=@()
  for($try=0;$try -lt 20;$try++){$x=From-Bytes $raw;$s0=To-Bytes $x;$null=[Fixes]::SetSpawner($x,'VehicleSpawnerType_TeamSpawner');$s1=To-Bytes $x;$at=@([Atlas]::Differ($s0,$s1));if($at.Count -le 4){break}}
  if($at.Count -lt 1 -or $at.Count -gt 4 -or $at[-1]-$at[0] -gt 3){throw "$($c.Id) spawner bytes $($at.Count)"};foreach($i in $at){if($raw[$i] -ne $s0[$i]){throw "$($c.Id) spawner place"};$new[$i]=$s1[$i]}
  $was=[Fixes]::Seats($a);$want=$was -replace "\b0:$([Fixes]::KeyOld)\b","0:$([Fixes]::KeyNew)";if($want -eq $was){throw "$($c.Id) driver seat $was"};$hit=@([Fixes]::Places($new,[Fixes]::KeyOld)|?{[Fixes]::Seats((From-Bytes (Poke $new $_ ([Fixes]::KeyNew)))) -eq $want})
  if($hit.Count -ne 1){throw "$($c.Id) key places $($hit.Count)"};$new=Poke $new $hit[0] ([Fixes]::KeyNew);$exp.Key=1}
 $o0=[Fixes]::SpawnLock($a,'SpawnLock_Ignore');$o1=[Fixes]::SpawnLock($a,'SpawnLock_Unlocked');$todo=@();if($c.HullMgUnlock){$todo+=,@([uint32]$c.HullMgUnlock,'True')};foreach($q in $c.OpenLocks){$todo+=,@([uint32]$q,'False')}
 $delta=$null;$lk=0
 foreach($q in $todo){$id=$q[0];$s="${id}:SpawnLock_Ignore:$($q[1]):False";$was=[Fixes]::Locks((From-Bytes $new));$all=[regex]::Matches($was,"(?<!\d)${id}:").Count;$k=[regex]::Matches($was,"(?<!\d)$([regex]::Escape($s))").Count;if(!$k -or $k -ne $all){throw "$($c.Id) lock $id $k of $all"};$got=0
  foreach($p in [Fixes]::Places($new,(I32 $id))){foreach($d in $(if($null -ne $delta){,$delta}else{@(-16..16|%{4*$_})})){$i=$p+$d;if($i -lt 0 -or $i+4 -gt $new.Length -or [BitConverter]::ToInt32($new,$i) -ne $o0){continue}
    $b=Poke $new $i $o1;try{$t=[Fixes]::Locks((From-Bytes $b))}catch{continue};$w0=$was.Split(' ');$w1=$t.Split(' ');$ch=@(0..($w0.Count-1)|?{$w0[$_] -ne $w1[$_]})
    if($ch.Count -eq 1 -and $w0[$ch[0]] -eq $s -and $w1[$ch[0]] -eq $s.Replace('Ignore','Unlocked')){$new=$b;$was=$t;$delta=$d;$got++;break}}}
  if($got -ne $k){throw "$($c.Id) lock $id opened $got of $k"};$lk+=$k}
 if($c.Fire){$v=[uint32]([uint32]$c.Fire+0x2000000);$p=@([Fixes]::Places($new,(I32 $v)));if($p.Count -ne 1){throw "$($c.Id) exhaust places $($p.Count)"};$new=Poke $new $p[0] (I32 ([uint32]($v -bor 0x8000000)));$exp.Fire=1}
 $pp=$n.Split('/');$old=$pp[-2];if($old.Length -ne $c.BotFolder.Length){throw "$($c.Id) bot folder must have $($old.Length) letters"};$pn=$pp.Clone();$pn[$pp.Count-2]=$c.BotFolder.ToLower();$nn=$pn -join '/'
 if([Atlas]::Rename($new,$n,$old.ToLower()+'/',$c.BotFolder) -ne 1){throw "$($c.Id) path"}
 $z=From-Bytes $new;if("$($z.RootObject.Name)".ToLower() -ne $nn -or $z.FileGuid -ne $a.FileGuid -or $am.GetEbxEntry($nn)){throw "$($c.Id) name"}
 $dl=@([Merge3]::Diff((From-Bytes $raw),$z));$rx=[ordered]@{'^SET BFUnlockComponentData#\d+\.UnlockOnSpawn SpawnLock_Ignore > SpawnLock_Unlocked$'=$lk;'^SET VehicleBlueprint#0\.Name '=1}
 if($c.Tank){$rx['^SET VehicleEntityData#0\.(SpawnerType|ControllableType) ']=2;$rx['^SET DiceShooterVehicleEntryComponentData#\d+\.TriggerEventOnKey ']=1};if($c.Fire){$rx['^SET EffectComponentData#\d+\.Flags ']=1}
 $sum=0;foreach($r in $rx.Keys){$m=@($dl|?{$_ -match $r}).Count;if($m -ne $rx[$r]){throw "$($c.Id) $r $m of $($rx[$r]): $($dl -join ' | ')"};$sum+=$m};if($sum -ne $dl.Count){throw "$($c.Id) other changes: $($dl -join ' | ')"}
 Put 'Ebx' $n $new 'vehicle';$rows[$rows.Count-1].newName=$nn;"fixed $($c.Id): $nn, opened $lk, changes $($dl.Count), bytes $([Atlas]::Differ($raw,$new).Count)"}
