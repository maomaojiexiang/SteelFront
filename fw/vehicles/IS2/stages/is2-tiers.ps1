# Native D-25T tier experiment. Keep all three magazines synchronized.
& {
 $root=$vehicle.RootObject
 $links=$root.LinkConnections
 $before=[TreeIx]::All($entity)
 function Ptr122($obj){[FrostySdk.Ebx.PointerRef]::new([object]$obj)}
 # Bits 25-28 of Flags say which side listens: 1 client event, 2 server event, 4 client value, 8 server value.
 # v0.4413 had server-only timers and client-only math, so neither side ever had the whole chain.
 function Sides122([uint32]$flags,[int]$sides){[uint32](($flags -band 0x1ffffff)+$sides*0x2000000)}
 function Attach122($obj,$parent){
  $obj.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
  $vehicle.AddObject($obj,$false)
  $parent.Components.Add((Ptr122 $obj))
 }
 function Wire122($sample,$a,[int]$ai,$b,[int]$bi,$list){
  $q=[TreeIx]::Dup($sample)
  $q.Source=Ptr122 $a;$q.Target=Ptr122 $b
  $q.SourceFieldId=$ai;$q.TargetFieldId=$bi
  $q.SourceField='0x{0:x8}' -f $ai;$q.TargetField='0x{0:x8}' -f $bi
  $list.Add($q)
 }
 $primary=$zp_h
 $active=@($pc|Where-Object {[object]::ReferenceEquals($_.Target.Internal,$primary) -and $_.TargetFieldId -eq 530400})
 if($active.Count -ne 1 -or $active[0].Flags -ne 1 -or $active[0].SourceFieldId -ne 1436167556){throw 'D25T aim gate'}
 $active=$active[0]
 # Keep the stock aim connection. It did not suppress shots in 4409.
 $view=@($pc|Where-Object {[object]::ReferenceEquals($_.Target.Internal,$primary) -and $_.TargetFieldId -eq -1429643463})
 $aim=@($links|Where-Object {[object]::ReferenceEquals($_.Source.Internal,$primary) -and $_.SourceFieldId -eq -1647340986})
 $fx=@($ze|Where-Object {[object]::ReferenceEquals($_.Source.Internal,$primary) -and $_.SourceEvent.Id -eq -1308977461 -and $_.TargetEvent.Id -ne 1768725803})
 if($fx.Count -ne 3 -or $view.Count -ne 1 -or $aim.Count -ne 1 -or $primary.Components.Count){throw 'D25T stock wiring'}
 # Keep the depth-first index of every damage part. Move only unconnected,
 # empty donor filters from the two unused aim bones to the end.
 $empty=@([TreeIx]::Kind($before,'StanceFilterComponentData')|Where-Object {!$_.Components.Count})
 if($empty.Count -ne 2){throw 'unused stance filters'}
 foreach($unused in $empty){
  foreach($list in $ze,$pc,$links){foreach($q in $list){
   if([object]::ReferenceEquals($q.Source.Internal,$unused) -or [object]::ReferenceEquals($q.Target.Internal,$unused)){throw 'connected filter'}
  }}
  $p=[TreeIx]::Find($before,$unused)
  $entity.Components.Add($p[0][$p[1]])
  $p[0].RemoveAt($p[1])
 }
 $guns=@{3=$primary}
 $primary.SequentialFiring=$false
 foreach($row in @(@(1,240,200,105,1.5,4.5),@(2,355,420,135,2.8,6.5))){
  $tier=$row[0]
  $asset=ZG-Clone 'Gameplay/Vehicles/common/WeaponData/FT-17/FRA_FT-17_37mm_HE_Firing' "Gameplay/Vehicles/Custom_IS2/D25T_Tier$tier"
  Set-D25TRack $asset $row
  $fn=$asset.RootObject.Data.Internal.PrimaryFire.Internal
  foreach($l in $fn.FireEffects1p,$fn.FireEffects3p){
   for($j=$l.Count-1;$j -ge 0;$j--){if($am.GetEbxEntry($l[$j].Effect.External.FileGuid).Name -like '*ShellEjection*'){$l.RemoveAt($j)}}
  }
  $null=Add-NewAsset $asset @($bid)
  $g=[TreeIx]::Dup($primary)
  $g.Flags=[uint32]($primary.Flags+7919*$tier)
  $g.WeaponFiring=ToWRef $asset $asset.RootObject.Data.Internal
  Attach122 $g $zp_c
  $guns[$tier]=$g
  $q=[TreeIx]::Dup($active);$q.Target=Ptr122 $g;$pc.Add($q)
  $q=[TreeIx]::Dup($view[0]);$q.Target=Ptr122 $g;$pc.Add($q)
  $q=[TreeIx]::Dup($aim[0]);$q.Source=Ptr122 $g;$links.Add($q)
  foreach($item in $fx){$q=[TreeIx]::Dup($item);$q.Source=Ptr122 $g;$ze.Add($q)}
 }
 foreach($key in 'ClientRuntimeComponentCount','ServerRuntimeComponentCount','ClientRuntimeTransformationCount','ServerRuntimeTransformationCount'){$entity.$key+=2}
 # Keep the proven full-charge self-unload and extend it to a 3x3 fan-out.
 foreach($from in 1..3){foreach($to in 1..3){
  if($from -eq 3 -and $to -eq 3){continue}
  $q=[TreeIx]::Dup($rackEvent)
  $q.Source=Ptr122 $guns[$from];$q.Target=Ptr122 $guns[$to];$ze.Add($q)
 }}
 $stock=$am.GetEbx('Gameplay/Gadgets/Support/Mortar/Mortar_Deployed')
 $binding=@($stock.RootObject.LinkConnections|Where-Object {$_.Source.Internal -is [FrostySdk.Ebx.WeaponStateEntityData] -and $_.SourceFieldId -eq -436895966 -and $_.Target.Internal -is [FrostySdk.Ebx.WeaponComponentData]})[0]
 $reader=[TreeIx]::Dup($binding.Source.Internal)
 if($reader.UseLocalPlayer -or $reader.WeaponSlot -ne -1 -or "$($reader.Realm)" -ne 'Realm_ClientAndServer'){throw 'weapon state donor'}
 Attach122 $reader $entity
 $script:D25Probe=@{Stance=$zp_heflt}
 $q=[TreeIx]::Dup($binding);$q.Source=Ptr122 $reader;$q.Target=Ptr122 $primary;$links.Add($q)
 $ev=@($stock.RootObject.EventConnections|Where-Object {[object]::ReferenceEquals($_.Target.Internal,$binding.Source.Internal) -and $_.SourceEvent.Id -eq 1577401599})[0]
 if("$($ev.TargetType)" -ne 'EventConnectionTargetType_ClientAndServer'){throw 'weapon query realm'}
 foreach($pair in @(@('OnPlayerEnter','ContinuousQueryStart'),@('OnPlayerExit','ContinuousQueryStop'))){
  $q=[TreeIx]::Dup($ev);$q.Source=Ptr122 $zg_zk;$q.Target=Ptr122 $reader
  foreach($name in 'SourceEvent','TargetEvent'){
   $spec=[TreeIx]::Dup($ev.$name)
   $spec.Id=Get-Id32 $pair[[int]($name -eq 'TargetEvent')]
   if($spec.GetType().GetProperty('Name')){$spec.Name='0x{0:x8}' -f $spec.Id}
   $q.$name=$spec
  }
  $ze.Add($q)
 }
 # Mirror the mortar one-shot queries as well as continuous sampling.
 $reloadEdges=@($pc|Where-Object {[object]::ReferenceEquals($_.Source.Internal,$primary) -and $_.SourceFieldId -eq 1864307444 -and $_.Target.Internal -is [FrostySdk.Ebx.CompareBoolEntityData]})
 if($reloadEdges.Count -ne 1 -or !$reloadEdges[0].Target.Internal.TriggerOnPropertyChange){throw 'D25 reload edge'}
 function Sample122($src,$eventName){
  $sample=[TreeIx]::Dup($ev)
  $sample.Source=Ptr122 $src;$sample.Target=Ptr122 $reader
  $spec=[TreeIx]::Dup($ev.SourceEvent);$spec.Id=Get-Id32 $eventName
  if($spec.GetType().GetProperty('Name')){$spec.Name='0x{0:x8}' -f $spec.Id}
  $sample.SourceEvent=$spec
  if($sample.TargetEvent.Id -ne -1190793141){throw 'D25 OneShotQuery'}
  $ze.Add($sample)
 }
 Sample122 $zg_zk 'OnPlayerEnter'
 Sample122 $reloadEdges[0].Target.Internal 'OnFalse'
 foreach($g in $guns.Values){Sample122 $g 'OnProjectileSpawned'}
 # Estimate the load only when Ammo is outside 1..3. Restart all thresholds
 # on a real projectile, never on mouse input, seat changes or weapon changes.
 function ClockEvent122($src,$nameA,$dst,$nameB){
  $edge=[TreeIx]::Dup($ev)
  $edge.Source=Ptr122 $src;$edge.Target=Ptr122 $dst;$edge.TargetType='EventConnectionTargetType_Server'
  foreach($field in 'SourceEvent','TargetEvent'){
   $spec=[TreeIx]::Dup($ev.$field)
   $spec.Id=if($field -eq 'SourceEvent'){Get-Id32 $nameA}else{Get-Id32 $nameB}
   if($spec.GetType().GetProperty('Name')){$spec.Name='0x{0:x8}' -f $spec.Id}
   $edge.$field=$spec
  }
  $ze.Add($edge)
 }
 $timerSrc=@($fx|Where-Object {$_.Target.Internal -is [FrostySdk.Ebx.DelayEntityData] -and $_.TargetEvent.Id -eq 1303794898})[0].Target.Internal
 if(!$timerSrc.RemoveDuplicateEvents -or $timerSrc.AutoStart -or $timerSrc.RunOnce){throw 'native restart timer'}
 # The shot event reaches the server only (12 of 12 stock timers), so the server counts and synced switches carry the result to the client.
 $syncSrc=@([TreeIx]::Kind($before,'SyncedBoolEntityData'))+@($pc|Where-Object {$_.Target.Internal -is [FrostySdk.Ebx.SyncedBoolEntityData]}|ForEach-Object {$_.Target.Internal})|Select-Object -First 1
 if(!$syncSrc -or ([uint32]$syncSrc.Flags -shr 25) -ne 8 -or !$syncSrc.GetInstanceGuid().IsExported){throw 'synced switch donor'}
 $script:D25Synced=@()
 # The rack starts loading 1 s after a shot (60 rounds a minute, which also stops a double shot), then takes 6 s a pack: 7, 13, 19 s.
 $loaded=@{};$packTimers=@{};$packReady=@{}
 foreach($level in 1..3){
  $timer=[TreeIx]::Dup($timerSrc)
  $timer.Flags=Sides122 ($timerSrc.Flags+7919*$level) 2
  $timer.Realm='Realm_Server';$timer.Delay=[single](1+6*$level)
  $ready=[FrostySdk.Ebx.BoolEntityData]::new()
  $ready.Flags=Sides122 (126889911+$level) 2;$ready.Realm='Realm_Server';$ready.DefaultValue=$true
  $sync=[TreeIx]::Dup($syncSrc);$sync.Flags=Sides122 ($syncSrc.Flags+7919*$level) 8
  foreach($node in $timer,$ready,$sync){Attach122 $node $entity}
  foreach($g in $guns.Values){
   ClockEvent122 $g OnProjectileSpawned $ready SetFalse
   ClockEvent122 $g OnProjectileSpawned $timer Restart
  }
  ClockEvent122 $timer Out $ready SetTrue
  Wire122 $active $ready 225375086 $sync 5862146 $pc;$pc[$pc.Count-1].Flags=3
  $packTimers[$level]=$timer;$packReady[$level]=$ready;$loaded[$level]=$sync;$script:D25Probe["R$level"]=$sync;$script:D25Synced+=$sync
 }
 # FT-17 uses a zero-scale driver input modifier to suppress an action.
 # Enabled means blocked. The native rack still prevents firing when empty.
 $template=@($links|Where-Object {
  [object]::ReferenceEquals($_.Source.Internal,$zg_zk) -and $_.SourceFieldId -eq -773028713 -and
  $_.Target.Internal -is [FrostySdk.Ebx.InputModifierEntityData] -and $_.Target.Internal.Action -eq 1942541400 -and
  $_.Target.Internal.Scale -eq 0 -and $_.Target.Internal.Offset -eq 0 -and "$($_.Target.Internal.Realm)" -eq 'Realm_ClientAndServer'
 })[0]
 if(!$template){throw 'D25 driver modifier template'}

 foreach($tier in 1..3){
  $block=[TreeIx]::Dup($template.Target.Internal)
  # Stock driver modifiers are internal, link-owned and share the donor flags.
  $block.Enabled=($tier -ne 3)
  $block.Action=$script:D25Actions[$tier]
  # AddRootObject retains link-only nodes through Update. Keep the assigned
  # internal index but remove the generated export GUID as in the stock car.
  $vehicle.AddRootObject($block)
  $block.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([int]$block.GetInstanceGuid().InternalId))
  if(@($vehicle.RootObjects) -notcontains $block){throw 'modifier root missing'}
  if($block.GetInstanceGuid().IsExported -or $block.Flags -ne 503316480){throw 'driver modifier identity'}
  $q=[TreeIx]::Dup($template);$q.Target=Ptr122 $block;$links.Add($q)
  $m=[FrostySdk.Ebx.MathEntityData]::new()
  $m.Flags=Sides122 (142690000+$tier) 12;$m.Realm='Realm_ClientAndServer'
  $m.EvaluateOnEvent=$false;$m.Assembly=[FrostySdk.Ebx.MathEntityAssembly]::new()
  # Switches only. Whole numbers never arrived in 4412-4414: tier N is open while switch N is on and switch N+1 is off.
  if($tier -lt 3){
   $ops=@(@('InputB',0,177604,0),@('InputB',1,177607,0),@('NotB',1,1,0),@('AndB',0,0,1),
          @('InputB',1,1010522579,0),@('AndB',0,0,1),@('NotB',0,0,0),@('Return',0,1,0))
  }else{
   $ops=@(@('InputB',0,177604,0),@('NotB',0,0,0),@('InputB',1,1010522579,0),@('AndB',0,0,1),@('Return',0,1,0))
  }
  foreach($op in $ops){
   $inst=[FrostySdk.Ebx.MathEntityInstruction]::new()
   $inst.Code='MathOpCode_'+$op[0];$inst.Result=$op[1];$inst.Param1=$op[2];$inst.Param2=$op[3]
   $m.Assembly.Instructions.Add($inst)
  }
  Attach122 $m $entity
  $script:D25Probe[$tier]=$m
  Wire122 $active $zp_heflt 1010522579 $m 1010522579 $pc
  Wire122 $active $loaded[$tier] 193453899 $m 177604 $pc
  if($tier -lt 3){Wire122 $active $loaded[$tier+1] 193453899 $m 177607 $pc}
  Wire122 $active $m 193453899 $block 2662400 $pc
 }
 # Slot 5, burst load. The weapon part knows no "add ammo" command (its four commands all take rounds away), so the rack is
 # filled by its own reload with ReloadTimeMultiplier near zero. Pressing 5 only arms it: the pack being loaded keeps its 6 s,
 # and when that pack is in, the rest follows at once and all three charge switches go on. Armed on a full rack, it waits for the next shot.
 $cmpSrc=$null;foreach($o in $vehicle.Objects){if($o -is [FrostySdk.Ebx.CompareBoolEntityData] -and ([uint32]$o.Flags -shr 25) -eq 10 -and "$($o.Realm)" -eq 'Realm_Server' -and !$o.TriggerOnPropertyChange -and !$o.TriggerOnStart){$cmpSrc=$o;break}}
 $cfSrc=$null;foreach($o in $vehicle.Objects){if($o -is [FrostySdk.Ebx.ConditionalFloatEntityData]){$cfSrc=$o;break}}
 if(!$cmpSrc -or !$cfSrc){throw 'burst donors'}
 function Bool122($n){$b=[FrostySdk.Ebx.BoolEntityData]::new();$b.Flags=Sides122 (126889911+$n) 2;$b.Realm='Realm_Server';$b.DefaultValue=$false;Attach122 $b $entity;return $b}
 function Sync122($src,$n){$s=[TreeIx]::Dup($syncSrc);$s.Flags=Sides122 ($syncSrc.Flags+7919*$n) 8;Attach122 $s $entity
  Wire122 $active $src 225375086 $s 5862146 $pc;$pc[$pc.Count-1].Flags=3;$script:D25Synced+=$s;return $s}
 function Timer122($delay,$n){$t=[TreeIx]::Dup($timerSrc);$t.Flags=Sides122 ($timerSrc.Flags+7919*$n) 2;$t.Realm='Realm_Server';$t.Delay=[single]$delay;Attach122 $t $entity;return $t}
 function Ask122($src,$n){$c=[TreeIx]::Dup($cmpSrc);$c.Bool=$false;$c.Flags=Sides122 ($cmpSrc.Flags+7919*$n) 10;Attach122 $c $entity
  Wire122 $active $src 225375086 $c 2088812747 $pc;$pc[$pc.Count-1].Flags=3;return $c}
 $armed=Bool122 4;$fast=Bool122 5
 $armedSync=Sync122 $armed 4;$fastSync=Sync122 $fast 5
 $askFull=Ask122 $armed 2
 $fastEnd=Timer122 1 4
 ClockEvent122 $zp_w OnProjectileSpawned $armed SetTrue
 # The multiplier acts on the pack being loaded at that moment (seen in game, v0.4418), so it goes on when a pack is in, not before
 ClockEvent122 $askFull OnTrue $fast SetTrue
 ClockEvent122 $askFull OnTrue $fastEnd Restart
 ClockEvent122 $fastEnd Out $fast SetFalse
 foreach($g in $guns.Values){ClockEvent122 $g OnProjectileSpawned $fast SetFalse}
 foreach($level in 1..3){
  # slightly late on purpose: early would finish the pack still being loaded. Own timers, so a shot cancels a pending one.
  $late=Timer122 (1.3+6*$level) ($level+4)
  foreach($g in $guns.Values){ClockEvent122 $g OnProjectileSpawned $late Restart}
  ClockEvent122 $late Out $askFull In
  ClockEvent122 $askFull OnTrue $packReady[$level] SetTrue
 }
 ClockEvent122 $askFull OnTrue $armed SetFalse
 $speed=[TreeIx]::Dup($cfSrc);$speed.Flags=Sides122 ($cfSrc.Flags+7919) 12;$speed.Realm='Realm_ClientAndServer'
 $speed.ValueIfTrue=[single]0.01;$speed.ValueIfFalse=[single]1;$speed.Condition=$false
 Attach122 $speed $entity
 Wire122 $active $fastSync 193453899 $speed 1800624758 $pc
 foreach($g in $guns.Values){if($g.ReloadTimeMultiplier -ne 1){throw 'reload multiplier'};Wire122 $active $speed -1399230854 $g -1720614198 $pc}
 $script:D25Probe['Armed']=$armedSync;$script:D25Probe['Fast']=$fastSync
 'D25T burst: slot 5 arms, next pack fills the rack'
 $after=[TreeIx]::All($entity)
 if([TreeIx]::Moved($before,$after,'PartComponentData') -or $after.Count -ne $before.Count+25){throw 'D25T part order'}
 'D25T: 3 separate actions, 3 driver input modifiers, 9 unload edges, zero parts moved'
}






