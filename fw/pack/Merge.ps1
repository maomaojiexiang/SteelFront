# vehicle pack, step 1: work out every data table that more than one car changes, and the fixes every car gets.
# Nothing is written into the car files. Output: <root>\<Out>\work\<cars>\*.bin + changes.json, read by fuse.py (step 2).
# usage: Merge.ps1 -Cars TigerE,T3485   (order of pack.json; the first car is the base the others are added to)
param([string]$Cars='')
$ErrorActionPreference='Stop';[Console]::OutputEncoding=[Text.Encoding]::UTF8;$ProgressPreference='SilentlyContinue'
$PkDir=$PSScriptRoot;$PkFw=Split-Path $PkDir -Parent;$StdRoot=Split-Path $PkFw -Parent;$StdGameDir="$env:STEEL_BF1";$StdLatin1=$true
. "$PkFw\lib\Bootstrap.ps1" | Out-Null
. "$PkFw\lib\Common.ps1";. "$PkFw\lib\BaseMods.ps1"
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition (Get-Content "$PkDir\Merge3.cs" -Raw)
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition (Get-Content "$PkDir\Fixes.cs" -Raw)
Add-Type -TypeDefinition (Get-Content "$PkDir\Atlas.cs" -Raw)
. "$PkDir\icons.ps1"
Add-Type -TypeDefinition (Get-Content "$PkDir\Layout.cs" -Raw)
$cfg=Get-Content "$PkDir\pack.json" -Raw -Encoding UTF8|ConvertFrom-Json
$want=@($Cars -split '[, ]+'|?{$_});$use=@($cfg.Cars|?{!$want.Count -or $want -contains $_.Id});if($want.Count -and $use.Count -ne $want.Count){throw "unknown car in '$Cars'"}
if($use[0].Base){throw "the first car must stand on the stock game: $($use[0].Id)"}
$out="$StdRoot\$($cfg.Out)\work\$(@($use|%{$_.Id}) -join '+')";$null=New-Item -ItemType Directory -Force $out;Get-ChildItem $out -File|Remove-Item
$rows=[Collections.Generic.List[object]]::new();$fixes=[Collections.Generic.List[string]]::new()
$sha=[Security.Cryptography.SHA1]::Create()
function Read-Raw($rd,$x){,([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($rd.GetResourceData($x)))).Read()}
$script:rewrites=0
function To-Bytes($a){for($i=0;$i -lt 8;$i++){$ms=[IO.MemoryStream]::new();$w=[FrostySdk.IO.EbxBaseWriter]::CreateWriter($ms,[FrostySdk.IO.EbxWriteFlags]::None);$w.WriteAsset($a);$b=$ms.ToArray();if(![Layout]::Shuffled($b).Count){return ,$b};$script:rewrites++};Write-Host 'the writer shuffles fields in this process, a new one is needed';exit 7;throw "the writer keeps shuffling fields: $([Layout]::Shuffled($b) -join ',')"}
function From-Bytes([byte[]]$b){$r=[FrostySdk.IO.EbxReader]::CreateReader([IO.MemoryStream]::new($b),$fs,$true);$mi=@($r.GetType().GetMethods()|?{$_.Name -eq 'ReadAsset'})[0];if($mi.IsGenericMethodDefinition){$mi=$mi.MakeGenericMethod([FrostySdk.IO.EbxAsset])};$mi.Invoke($r,$null)}
function Put($type,$name,[byte[]]$plain,$why,$newName){
 $c=[FrostySdk.Utils]::CompressFile($plain);$back=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($c))).Read();if(![Atlas]::Same($back,$plain)){throw "compression of $name"}
 $f="$($rows.Count).bin";[IO.File]::WriteAllBytes("$out\$f",$c)
 $rows.Add([ordered]@{type=$type;name=$name;newName=$newName;file=$f;size=$(if($type -eq 'Ebx'){$plain.Length}else{0});sha1=([BitConverter]::ToString($sha.ComputeHash($c)) -replace '-','').ToLower();why=$why})}
function Put-Ebx($name,$a,$why){$n0=@($a.Objects).Count;$b=To-Bytes $a;$r=From-Bytes $b;if(@($r.Objects).Count -ne $n0){throw "$name lost objects while writing"};Put 'Ebx' $name $b $why $null}
# ---- read the car files once; the bases only where a table is shared
$files=@{}
function Open-Mod($p,$all){if($files[$p]){return $files[$p]}
 $st=[IO.File]::OpenRead("$StdRoot\$p");$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails()
 $m=@{Rd=$rd;St=$st;Ebx=@{};Chunk=@{};Res=@{}};foreach($x in $rd.ReadResources()){if($x.IsModified){if("$($x.Type)" -eq 'Ebx'){$m.Ebx[$x.Name.ToLower()]=$x}elseif("$($x.Type)" -eq 'Chunk'){$m.Chunk[$x.Name.ToLower()]=$x}elseif("$($x.Type)" -eq 'Res'){$m.Res[$x.Name.ToLower()]=$x}}}
 $files[$p]=$m;return $m}
$first=Open-Mod $use[0].Mod
# ---- shared tables: start from the first car's copy, replay the additions of the others
$names=@($first.Ebx.Keys|?{!$first.Ebx[$_].IsAdded -and !$first.Ebx[$_].HasHandler}|sort)
$merged=@{};$uv=@{}
if($use.Count -gt 1){
 foreach($c in $use){foreach($n in (Open-Mod $c.Mod).Ebx.Keys){$x=(Open-Mod $c.Mod).Ebx[$n];if(!$x.IsAdded -and !$x.HasHandler -and $names -notcontains $n){throw "$($c.Id) changes $n, which the first car does not: add it to the first car or teach Merge.ps1"}}}
 foreach($n in $names){if($cfg.HudAssets -contains $n){continue}
  $m=Read-ModEbx $first.Rd $first.Ebx[$n];$k=0;$touched=0
  for($i=1;$i -lt $use.Count;$i++){$c=$use[$i];$f=Open-Mod $c.Mod;$b=Open-Mod $c.Base
   if(!$f.Ebx[$n]){throw "$($c.Id) does not carry $n"}
   $log=[Merge3]::Apply($n,(Read-ModEbx $b.Rd $b.Ebx[$n]),(Read-ModEbx $f.Rd $f.Ebx[$n]),$m,$k);if($log.Count){$touched++};$k++}
  if($touched){$merged[$n]=$m}}
 "shared tables merged: $($merged.Count) of $($names.Count)"
 # ---- slot 5 gadgets that are always ready get their own category, so the weapon bar can tell them from the selectable slot 5 shells
 $pas=@($use|?{$_.Slot5 -eq 'passive'});if($pas.Count){
  $n='ui/metadata/uivehicleaccessorymetadata';$m=$merged[$n]
  foreach($c in $pas){$b=Open-Mod $c.Base;$f=Open-Mod $c.Mod;$old=@((Read-ModEbx $b.Rd $b.Ebx[$n]).Objects|?{"$($_.Category)" -eq 'ID_P_CAT_SLOT5'}|%{"$($_.Name)"})
   $new=@((Read-ModEbx $f.Rd $f.Ebx[$n]).Objects|?{"$($_.Category)" -eq 'ID_P_CAT_SLOT5' -and $old -notcontains "$($_.Name)"}|%{"$($_.Name)"});if($new.Count -ne 1){throw "$($c.Id) slot 5 items $($new.Count)"}
   $o=@($m.Objects|?{"$($_.Name)" -eq $new[0]});if($o.Count -ne 1){throw "slot 5 item $new"};$o[0].Category='ID_P_CAT_SLOT5P';"slot 5 always ready: $($c.Id) $new"}
  $n='ui/ingame/customization/logic/vehicleinventoryloadoutconfiguration';if($merged[$n]){throw 'slot list already merged'};$m=Read-ModEbx $first.Rd $first.Ebx[$n];$x=(Read-ModEbx $first.Rd $first.Ebx[$n]).RootObject.Slots
  if($x.Count -ne 5 -or "$($x[4].Sid)" -ne 'ID_P_CAT_SLOT5'){throw 'slot list'};$y=$x[4];$y.Sid='ID_P_CAT_SLOT5P';$m.RootObject.Slots.Add($y);if("$($m.RootObject.Slots[4].Sid)" -ne 'ID_P_CAT_SLOT5' -or $m.RootObject.Slots.Count -ne 6){throw 'slot list add'};$merged[$n]=$m}
 # ---- icon atlases: 4x4 blocks each car painted; an icon whose place is taken moves to a free one
 foreach($at in $cfg.Atlases){$bw=$at.Width/4;$m=$merged[$at.Asset];$cid=$at.Chunk
  $base=Read-Raw $first.Rd $first.Chunk[$cid];$at0=[Atlas]::new($base,$bw)
  $list=if($m.RootObject.Output){$m.RootObject.Output}else{$m.RootObject.Icons};$n0=$list.Count-($use.Count-1)
  for($i=0;$i -lt $n0;$i++){$e=$list[$i];if($e.Min){$at0.Keep($e.Min.x,$e.Min.y,$e.Max.x,$e.Max.y)}else{foreach($s in $e.States){foreach($t in $s.TextureInfos){$at0.Keep($t.MinUv.x,$t.MinUv.y,$t.MaxUv.x,$t.MaxUv.y)}}}}
  # places of the later cars count as occupied when one icon has to move
  for($i=$n0;$i -lt $list.Count;$i++){$e=$list[$i];if($e.Min){$at0.Keep($e.Min.x,$e.Min.y,$e.Max.x,$e.Max.y)}}
  for($i=1;$i -lt $use.Count;$i++){$c=$use[$i];$f=Open-Mod $c.Mod;$b=Open-Mod $c.Base;$e=$list[$n0+$i-1]
   $o=if($e.Min){$e}else{$e.States[0].TextureInfos[0]};$p=if($e.Min){'Min','Max'}else{'MinUv','MaxUv'}
   $lo=$o.($p[0]);$hi=$o.($p[1])
   $mv=$at0.Add((Read-Raw $b.Rd $b.Chunk[$cid]),(Read-Raw $f.Rd $f.Chunk[$cid]),$lo.x,$lo.y,$hi.x,$hi.y)
   if($mv){if(!$e.Min){throw "icon of $($c.Id) in $($at.Asset) needs a new place"}
    $lo.x=[single]$mv[0];$lo.y=[single]$mv[1];$hi.x=[single]$mv[2];$hi.y=[single]$mv[3];$o.Min=$lo;$o.Max=$hi;$list[$n0+$i-1]=$o
    if($list[$n0+$i-1].Min.x -ne [single]$mv[0]){throw 'icon move not kept'};"icon moved: $($c.Id) in $($at.Asset) to $($mv -join ',')"}}
  for($i=0;$i -lt $use.Count;$i++){$pic=(Get-IconSet $use[$i]).Atlas[$at.Asset.Split('/')[-1]];if(!$pic){continue};$e=$list[$n0+$i-1];$o=if($e.Min){$e}else{$e.States[0].TextureInfos[0]};$lo=if($e.Min){$o.Min}else{$o.MinUv};$hi=if($e.Min){$o.Max}else{$o.MaxUv}
   if($e.Min){if("$($e.Id)$($e.Name)" -notmatch "$($use[$i].Id)$"){throw "icon entry $($e.Id)$($e.Name) for $($use[$i].Id)"}}elseif("$($e.Name)" -ne "vehicles.$($use[$i].Id)"){throw "icon entry $($e.Name)"}
   [Atlas]::Paint($at0.Data,$bw,[IO.File]::ReadAllBytes($pic[0]),$lo.x,$lo.y,$hi.x,$hi.y);"icon repainted: $($use[$i].Id) in $($at.Asset.Split('/')[-1])"}
  Put 'Chunk' $cid $at0.Data 'atlas' $null}
 $n='ui/metadata/uivehicleaccessorymetadata';foreach($c in $use){if($c.ApShellItem){Set-ShellIcon $merged[$n] $c.ApShellItem;"shell icon: $($c.ApShellItem) shows an armor-piercing shell"}}
 foreach($c in $use){$f=Open-Mod $c.Mod;$s=(Get-IconSet $c).Tex;foreach($n in ($s.Keys|sort)){$id=Get-TexChunk $f $n;$old=Read-Raw $f.Rd $f.Chunk[$id];$b=[IO.File]::ReadAllBytes($s[$n]);if($old.Length -ne $b.Length){throw "$n $($old.Length) bytes, new picture $($b.Length)"};Put 'Chunk' $id $b 'icon' $null};"pictures of $($c.Id): $($s.Count)"}
 # ---- weapon bar: the edits are scripts that must run once, on the first car's version
 $wid=@{};foreach($n in $cfg.HudAssets){$a=Read-ModEbx $first.Rd $first.Ebx[$n];$e=$am.GetEbxEntry($n);if($e.Guid -ne $a.FileGuid){throw "hud guid $n"};$am.ModifyEbx($e.Name,$a);$wid[$n]=$e.Name}
 function Get-Id32([string]$str){$h=[long]5381;foreach($ch in $str.ToCharArray()){$h=(($h*33) -bxor [int]$ch) -band 4294967295L};return [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$h),0)}
 function Hx([uint32]$u){[BitConverter]::ToInt32([BitConverter]::GetBytes($u),0)}
 $tr=(Get-Content "$PkFw\vehicles\T3457\stages\50-crew-kit.ps1" -Raw -Encoding UTF8);$q0=$tr.IndexOf('public static class TreeIx{');$q1=$tr.IndexOf("`n`"@",$q0)
 Add-Type -TypeDefinition ("using System;using System.Collections;using System.Collections.Generic;using System.Reflection;`n"+$tr.Substring($q0,$q1-$q0))
 $StdCfg=@{DriverLeakProbe=$false;DriverStatusChannel=$false}
 # only the scripts of the cars in this pack, each once, in pack.json order
 foreach($s in @($use|%{$_.Hud}|?{$_}|select -Unique)){. "$PkFw\$($s -replace '/','\')"}
 . "$PkFw\pack\hud-init.ps1"
 foreach($n in $cfg.HudAssets){$merged[$n]=$am.GetEbx($wid[$n])}
 foreach($n in $merged.Keys|sort){Put-Ebx $n $merged[$n] 'merged'}
}
# ---- fixes, same rules for every car
# a car with TurretNotice gets new objects, so its file is written anew first; every later step works on that version
$noticed=@{};function Get-CarRaw($c,$f){if($noticed[$c.Id]){return ,$noticed[$c.Id]};$r0=Read-Raw $f.Rd $f.Ebx[$c.Vehicle];if(!$c.TurretNotice){return ,$r0}
 $x=From-Bytes $r0;$ok=$false;$r1=To-Bytes (From-Bytes $r0)
 # every write swaps two like objects (written twice, the file is the old one again), so the additions go onto a version written once. Only a result with nothing but additions is taken
 for($try=0;$try -lt 20 -and !$ok;$try++){$a=From-Bytes $(if($try%2){$r0}else{$r1});$say=[Fixes]::TurretNotice($a,$am.GetEbx('Gameplay/Vehicles/GER_A7V/GER_A7V'),$c.Id);$lm='';if($c.LeakMark){$lm=[Fixes]::LeakMark($a,$c.Id)};$b=To-Bytes $a;$y=From-Bytes $b;$d=@([Merge3]::Diff($x,$y));$ok=!@($d|?{$_ -notmatch "^(ADD (SyncedBool|Math|Or|ConditionalFloat)EntityData\+\d+ |APPEND (VehicleBlueprint#0\.(Event|Property)Connections|VehicleEntityData#0\.Components) at $(if($c.LeakMark){'|SET SpottingTargetComponentData#0\.Flags 156641324 > 425076780$'}))"}).Count}
 if(!$ok){Write-Host "$($c.Id) turret notice: the writer swaps objects in this process, a new one is needed: $($d -join ' | ')";exit 7}
 $na=if($c.LeakMark){5}else{2};if($c.LeakMark -and @($d|?{$_ -like 'SET SpottingTarget*'}).Count -ne 1){throw "$($c.Id) marking target listens on the client only"};if($lm){$fixes.Add("$($c.Id): marked longer while the artillery radio leaks, $lm")};if(@($y.Objects).Count -ne @($x.Objects).Count+$na -or $y.FileGuid -ne $x.FileGuid -or @($d|?{$_ -like 'ADD *'}).Count -ne $na){throw "$($c.Id) turret notice objects"}
 if($c.DropFrames){$ok=$false;$b1=To-Bytes (From-Bytes $b);for($t2=0;$t2 -lt 20 -and !$ok;$t2++){$a=From-Bytes $(if($t2%2){$b}else{$b1});$sd=[Fixes]::DropFrames($a);$z=To-Bytes $a;$w=From-Bytes $z;$dd=@([Merge3]::Diff($w,$y));$ok=!@($dd|?{$_ -notmatch '^(ADD (BFUIDynamicHudWidgetReference|BFUIDynamicWidgetReference|And)EntityData\+\d+ |(APPEND|INSERT) (VehicleBlueprint#0\.PropertyConnections|VehicleEntityData#0\.Components) )'}).Count}
  if(!$ok){Write-Host "$($c.Id) frames: the writer swaps objects in this process, a new one is needed: $($dd -join ' | ')";exit 7}
  if(@($w.Objects).Count -ne @($y.Objects).Count-3 -or $w.FileGuid -ne $y.FileGuid -or @($dd|?{$_ -like 'ADD *'}).Count -ne 3){throw "$($c.Id) frames objects"}
  Write-Host "$($c.Id) taken out: $($dd -join ' | ')";$b=$z;$fixes.Add("$($c.Id): home made leak frames taken out, $sd")}
 Write-Host "$($c.Id) turret notice, try ${try}: $($d -join ' | ')";$script:noticed[$c.Id]=$b;$fixes.Add("$($c.Id): turret knocked out is shown and scored, $say");return ,$b}
$smoke='cdfffb34-b998-4ea1-a33a-9f3cfee9ec33';$smokeIds=@('2401e4b4-f225-4f91-a9e3-ae7c8b79067a','f344b921-30f3-484c-9647-22ea506d4fe2')
foreach($c in $use){$f=Open-Mod $c.Mod;$own=@($f.Ebx.Keys|?{$f.Ebx[$_].IsAdded}|sort);$seen=@{}
 foreach($n in $own){
  if($n -eq $c.Vehicle){
   $raw=Get-CarRaw $c $f;$a=From-Bytes $raw;if([Fixes]::Spawner($a) -ne 'VehicleSpawnerType_NoSpawner'){throw "$($c.Id) spawner is $([Fixes]::Spawner($a))"}
   # the writer swaps equal objects now and then, so try until the two versions differ in the one value only
   $new=[byte[]]$raw.Clone();$at=@();for($try=0;$try -lt 20;$try++){$a=From-Bytes $raw;$s0=To-Bytes $a;$null=[Fixes]::SetSpawner($a,'VehicleSpawnerType_TeamSpawner');$s1=To-Bytes $a;$at=[Atlas]::Differ($s0,$s1);if($at.Count -le 4){break}}
   if($at.Count -lt 1 -or $at.Count -gt 4 -or $at[$at.Count-1]-$at[0] -gt 3){throw "$($c.Id) spawner bytes $($at.Count)"}
   foreach($i in $at){if($raw[$i] -ne $s0[$i]){throw "$($c.Id) spawner place"};$new[$i]=$s1[$i]}
   $gd=0;if($c.MainGunGate){$b0=[byte[]]$new.Clone();$gd=[Fixes]::MainGunGate((From-Bytes $raw),$new,[uint32]$c.MainGunGate);$k=[Atlas]::Differ($b0,$new).Count;if($k -lt 2 -or $k -gt 8){throw "$($c.Id) gate bytes $k"};$fixes.Add("$($c.Id): main gun crosshair follows its own gun, $k bytes")}
   # every place is tried on a copy and read back: only the one that changes the wanted value is taken
   $was=[Fixes]::Seats((From-Bytes $raw));$want=$was -replace "\b0:$([Fixes]::KeyOld)\b","0:$([Fixes]::KeyNew)";if($want -eq $was){throw "$($c.Id) driver seat: $was"};$hit=@()
   foreach($i in [Fixes]::Places($new,[Fixes]::KeyOld)){$b=[byte[]]$new.Clone();[BitConverter]::GetBytes([Fixes]::KeyNew).CopyTo($b,$i);if([Fixes]::Seats((From-Bytes $b)) -eq $want){$hit+=$i}}
   if($hit.Count -ne 1){throw "$($c.Id) driver key places $($hit.Count)"};[BitConverter]::GetBytes([Fixes]::KeyNew).CopyTo($new,$hit[0]);$fixes.Add("$($c.Id): driver seat key like the A7V, bots can repair ($want)")
   $mg=0;if($c.HullMgPart){$to=[int]$c.HullMgPart;$ref=From-Bytes $new;$u0="$([Fixes]::PartUse($ref,43)) $([Fixes]::PartUse($ref,$to))";if($u0 -ne '2/3 0/0'){throw "$($c.Id) part 43 / $to use: $u0"};$hit=@()
    foreach($i in [Fixes]::Places($new,43)){$b=[byte[]]$new.Clone();[BitConverter]::GetBytes($to).CopyTo($b,$i);try{$t=From-Bytes $b}catch{continue};if("$([Fixes]::PartUse($t,43)) $([Fixes]::PartUse($t,$to))" -eq '1/2 1/1'){$hit+=$i}}
    if($hit.Count -ne 2){throw "$($c.Id) gun part places $($hit.Count)"};foreach($i in $hit){[BitConverter]::GetBytes($to).CopyTo($new,$i)}
    $t=From-Bytes $new;if("$([Fixes]::PartUse($t,43)) $([Fixes]::PartUse($t,$to))" -ne '0/1 2/2'){throw "$($c.Id) gun part readback"};$mg=2;$fixes.Add("$($c.Id): hull gun is part $to, part 43 belongs to the hull alone")}
   # opened on spawn: the hull gun (in no package, so on a server nobody owns it; stock guns like that, A7V 3432694443 and Mark V 1520028773, are unlocked on spawn)
   # and OpenLocks: gear borrowed from the Renault that is in this car's package. It is not AutoAvailable, and on a server some cars came out with it locked for good
   $lk=0;$todo=@();if($c.HullMgUnlock){$todo+=,@([uint32]$c.HullMgUnlock,'True')};foreach($q in @($c.OpenLocks|?{$_})){$todo+=,@([uint32]$q,'False')}
   foreach($q in $todo){$id=$q[0];$was=[Fixes]::Locks((From-Bytes $new));$want=$was.Replace("${id}:SpawnLock_Ignore:$($q[1]):False","${id}:SpawnLock_Unlocked:$($q[1]):False");if([regex]::Matches($was,"\b${id}:").Count -ne 1 -or $want -eq $was){throw "$($c.Id) lock ${id}: $was"}
    $o0=[Fixes]::SpawnLock($a,'SpawnLock_Ignore');$o1=[Fixes]::SpawnLock($a,'SpawnLock_Unlocked');$ip=@([Fixes]::Places($new,[BitConverter]::ToInt32([BitConverter]::GetBytes($id),0)));if(!$ip.Count){throw "$($c.Id) lock $id not found"};$hit=@()
    foreach($i in [Fixes]::Places($new,$o0)){if(!@($ip|?{[Math]::Abs($i-$_) -le 64}).Count){continue};$b=[byte[]]$new.Clone();[BitConverter]::GetBytes($o1).CopyTo($b,$i);try{$t=From-Bytes $b}catch{continue};if([Fixes]::Locks($t) -eq $want){$hit+=$i}}
    if($hit.Count -ne 1){throw "$($c.Id) lock $id places $($hit.Count)"};[BitConverter]::GetBytes($o1).CopyTo($new,$hit[0]);$lk++;$fixes.Add("$($c.Id): $id unlocked on spawn")}
   $ob=0;if($c.ObserverSquadSpot){$at=@();for($try=0;$try -lt 20;$try++){$a2=From-Bytes $raw;$s0=To-Bytes $a2;$k=[Fixes]::ObserverSpot($a2);if($k -ne 1){throw "$($c.Id) observer seats $k"};$s1=To-Bytes $a2;$at=@([Atlas]::Differ($s0,$s1));if($at.Count -eq 2){break}}
    if($at.Count -ne 2){throw "$($c.Id) observer bytes $($at.Count)"};foreach($i in $at){if($new[$i] -ne 0 -or $s0[$i] -ne 0 -or $s1[$i] -ne 1){throw "$($c.Id) observer byte $i"};$new[$i]=1};$ob=2;$fixes.Add("$($c.Id): observer marks with the red outline")}
   # only the folder is renamed: the last part of the path is also stored as a hash in the vehicle and in the ui tables (v0.9001 crashed on Customize)
   $pp=$n.Split('/');$old=$pp[$pp.Count-2];if($old.Length -ne $c.BotFolder.Length){throw "$($c.Id) bot folder must have $($old.Length) letters"}
   $pn=$pp.Clone();$pn[$pp.Count-2]=$c.BotFolder;$newName=($pn -join '/').ToLower();$k=[Atlas]::Rename($new,$n,$old.ToLower()+'/',$c.BotFolder);if($k -ne 1){throw "$($c.Id) path found $k times"}
   $chk=From-Bytes $new;if([Fixes]::Spawner($chk) -ne 'VehicleSpawnerType_TeamSpawner' -or "$($chk.RootObject.Name)".ToLower() -ne $newName -or $chk.FileGuid -ne $a.FileGuid){throw "$($c.Id) vehicle check"}
   $dl=@([Merge3]::Diff((From-Bytes $raw),$chk));$gl=@($dl|?{$gd -and $_ -match 'PropertyConnections'});$dl=@($dl|?{$gl -notcontains $_});if($gd){"$($c.Id) gate: $($gl -join ' | ')";if(!$gl.Count -or $gl.Count -gt 4){throw "$($c.Id) gate links $($gl.Count)"}};$xl=@($dl|?{$_ -match '^SET DiceShooterVehicleEntryComponentData#\d+\.TriggerEventOnKey '});$yl=@($dl|?{$_ -match '^SET HealthStateData#\d+\.PartIndex '});$ol=@($dl|?{$_ -match '^SET SpottingComponentData#\d+\.Use(Active|Passive)SquadSpotting False > True$'});$zl=@($dl|?{$_ -match '^SET BFUnlockComponentData#\d+\.UnlockOnSpawn SpawnLock_Ignore > SpawnLock_Unlocked$'});if($xl.Count -ne 1 -or $yl.Count -ne $mg -or $zl.Count -ne $lk -or $ol.Count -ne $ob){throw "$($c.Id) key/part changes: $($dl -join ' | ')"};"$($c.Id) $(@($xl+$yl+$zl+$ol) -join ' | ')";$dl=@($dl|?{$xl -notcontains $_ -and $yl -notcontains $_ -and $zl -notcontains $_ -and $ol -notcontains $_});if($dl.Count -ne 3 -or @($dl|?{$_ -notmatch '^SET (VehicleBlueprint#0\.Name|VehicleEntityData#0\.(SpawnerType|ControllableType)) '}).Count){throw "$($c.Id) vehicle differs in more than the name (kept in two fields) and the spawner: $($dl -join ' | ')"}
   $d=[Atlas]::Differ($raw,$new).Count;Put 'Ebx' $n $new 'vehicle' $newName;$fixes.Add("$($c.Id): $newName, team spawn on, $d of $($raw.Length) bytes changed");$seen.vehicle=1}
  elseif($n -like '*networkregistry*'){$a=Read-ModEbx $f.Rd $f.Ebx[$n];$k=[Fixes]::Register($a,$smoke,$smokeIds);if($c.RegisterStates){$car=From-Bytes (Get-CarRaw $c $f);$k2=[Fixes]::Register($a,"$($car.FileGuid)",[Fixes]::SyncedBools($car));if($k2 -ne $c.RegisterStates){throw "$($c.Id) states $k2"};$fixes.Add("$($c.Id): own synced states registered +$k2");$k+=$k2};if($k){Put-Ebx $n $a 'registry'};$fixes.Add("$($c.Id): stock smoke registered +$k");$seen.registry=1}
  elseif($n -like 'sound/*' -and $n -notlike '*_wave'){$a=Read-ModEbx $f.Rd $f.Ebx[$n];$k=[Fixes]::Sound($n,$a);if($k){Put-Ebx $n $a 'sound';$fixes.Add("$($c.Id): $k $($n.Split('/')[-1])");$seen[$k]=1}}}
 foreach($k in 'vehicle','registry','shot','tail','loop'){if(!$seen[$k]){throw "$($c.Id): nothing found for the $k fix"}}}
foreach($m in $files.Values){$m.St.Close()}
[ordered]@{cars=@($use|%{$_.Id});changes=$rows}|ConvertTo-Json -Depth 5|Set-Content "$out\changes.json" -Encoding UTF8
$fixes;"changed assets: $($rows.Count) -> $out"
"files written again because of shuffled fields: $script:rewrites"
