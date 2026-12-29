# 1.1.0, step 1: tank line v8181 + new vehicles v7517 (both stand on the stock game). Writes work\*.bin + changes.json, read by fuse110.py. Neither input is touched.
. "$PSScriptRoot\c110.ps1"
$out="$PSScriptRoot\work";$null=New-Item -ItemType Directory -Force $out;Get-ChildItem $out -File|Remove-Item
$rows=[Collections.Generic.List[object]]::new();$sha=[Security.Cryptography.SHA1]::Create()
function Put($type,$name,[byte[]]$plain,$why){$c=[FrostySdk.Utils]::CompressFile($plain);$back=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($c))).Read();if(![Atlas]::Same($back,$plain)){throw "compression of $name"}
 $f="$($rows.Count).bin";[IO.File]::WriteAllBytes("$out\$f",$c);$rows.Add([ordered]@{type=$type;name=$name;file=$f;size=$(if($type -eq 'Ebx'){$plain.Length}else{0});sha1=([BitConverter]::ToString($sha.ComputeHash($c)) -replace '-','').ToLower();why=$why})}
$TK=Open-Mod $TANK;$NW=Open-Mod $NEWV
$bar='ui/ingame/hud/widgets/vehicleequipmentinventorylayoutwidget','ui/ingame/hud/widgets/vehicleinventorylayoutwidget','ui/ingame/hud/widgets/vehiclestatusinfowidget','ui/ingame/customization/logic/vehicleinventoryloadoutconfiguration'
$cnt=@{};foreach($p in 'vehicles_tank_class','vehicles_spawnable_all'){$q="gameplay/blueprintbundles/$p";$cnt[$p]=(Read-ModEbx $TK.Rd $TK.Ebx[$q]).RootObject.Bundles.Count-(Stock $q).RootObject.Bundles.Count};"tank rows: class $($cnt.vehicles_tank_class), all $($cnt.vehicles_spawnable_all)"
$merged=@{};$k6=0
foreach($p in @($NW.Ebx.Keys|?{$TK.Ebx[$_] -and !$NW.Ebx[$_].HasHandler}|sort)){if($bar -contains $p){continue}
 $tr=Read-Raw $TK.Rd $TK.Ebx[$p];$nr=Read-Raw $NW.Rd $NW.Ebx[$p];if([Atlas]::Same($tr,$nr)){continue}
 $v=From-Bytes $nr;$s0=Stock $p;$s1=From-Bytes (To-Bytes $s0);$c0=Sets $s0 $v;$c1=Sets $s1 $v;$b=if($c1 -le $c0){$s1}else{$s0}
 $m=From-Bytes $tr;$m1=From-Bytes (To-Bytes $m);if((Sets $b $m1) -lt (Sets $b $m)){$m=$m1}
 $k=if($p -like '*vehiclepresentationprefab'){$cnt.vehicles_spawnable_all}elseif($p -like '*spawnerprefab_tanker'){$cnt.vehicles_tank_class}elseif($p -like '*vehiclehudroot'){$x=@($m.Objects|?{$_.GetType().Name -eq 'BFMultiCompareStringEntityData'})[0].CompareCount-@($b.Objects|?{$_.GetType().Name -eq 'BFMultiCompareStringEntityData'})[0].CompareCount;$k6=$x;$x}else{0}
 $log=[Merge3]::Apply($p,$b,$v,$m,$k);if(!$log.Count){throw "nothing added to $p"};$merged[$p]=$m
 if($p -notmatch 'levels/|teamdata'){"$($p.Split('/')[-1]): shift $k, $($log.Count) steps, $(@($log|?{$_ -notlike 'object*'}|select -First 8) -join '; ')"}}
"merged tables $($merged.Count)"
# ---- weapon bar: the tank version already holds everything of the Tiger; the planes' own fix (key 2 not lit while the main gun is in hand) is run on it
$wn=$bar[1];$we=$am.GetEbxEntry($wn);$wa=Read-ModEbx $TK.Rd $TK.Ebx[$wn];if($we.Guid -ne $wa.FileGuid){throw 'hud guid'};$am.ModifyEbx($we.Name,$wa)
$hf="$StdRoot\fw\vehicles\PlaneTest\stages\85-hud.ps1";. $hf;$merged[$wn]=$am.GetEbx($we.Name)
# ---- icon sheets: the tank sheet stays as it is, every new icon goes to its old place when that is free, else to a free one
Add-Type -ReferencedAssemblies 'System.Core' -TypeDefinition (Get-Content "$PSScriptRoot\Sheet.cs" -Raw)
# places (4x4 pixel blocks) were searched so that no icon shows a piece of another one; -7.. are icons of the tanks that make room
$plan=@{uivehicleicons=@{'JU87G2'=96,61;'JU87D5'=1,112;'IL2M'=96,112;'IL2N'=64,112;'Kugel'=33,106;'ZSU37'=96,96}
 vehicledeploytexturestiny=@{'vehicles.T3457'=52,28;'vehicles.TigerE'=17,25;'vehicles.JU87G2'=6,9;'vehicles.JU87D5'=6,9;'vehicles.IL2M'=56,25;'vehicles.IL2N'=56,25;'vehicles.Kugel'=27,28;'vehicles.ZSU37'=22,28}
 sharedicons=@{'vehicles.JU87G2'=23,0;'vehicles.JU87D5'=244,16;'vehicles.IL2M'=244,44;'vehicles.IL2N'=235,28;'vehicles.Kugel'=235,0;'vehicles.ZSU37'=251,0}}
foreach($at in $cfg.Atlases){$bw=$at.Width/4;$sh=$at.Asset.Split('/')[-1];$pl=$plan[$sh];$m=$merged[$at.Asset];$d=Read-Raw $TK.Rd $TK.Chunk[$at.Chunk];$n=Read-Raw $NW.Rd $NW.Chunk[$at.Chunk];$st=Stock-Chunk $at.Chunk
 $l=if($m.RootObject.Output){$m.RootObject.Output}else{$m.RootObject.Icons};$h=[Sheet]::new($d,$bw);$rs=[Collections.Generic.List[double[]]]::new();$job=@()
 for($i=-14;$i -lt 0;$i++){$nm="$($l[$l.Count+$i].Id)$($l[$l.Count+$i].Name)";$u=Get-Uv (Get-Icon $m $i);if($i -ge -6){$rs.Add($u);if(!$pl[$nm]){throw "no place for $nm"}};if($pl[$nm]){$job+=,@($i,$nm,$u)}};if($job.Count -ne $pl.Count){throw "$sh icons $($job.Count) of $($pl.Count)"}
 foreach($j in $job){if($j[0] -lt -6){$h.Clear($st,$j[2])}}
 foreach($j in $job){$i=$j[0];$v=$h.Move($(if($i -lt -6){$d}else{$n}),$j[2],$pl[$j[1]][0],$pl[$j[1]][1],$st);$q=Get-Icon $m $i;$lo=$q[0].($q[1]);$hi=$q[0].($q[2]);$lo.x=[single]$v[0];$lo.y=[single]$v[1];$hi.x=[single]$v[2];$hi.y=[single]$v[3];$q[0].($q[1])=$lo;$q[0].($q[2])=$hi
  if($q[0].Min){$l[$l.Count+$i]=$q[0]};$z=Get-Uv (Get-Icon $m $i);for($k=0;$k -lt 4;$k++){if([Math]::Abs($z[$k]-$v[$k]) -gt 1e-6){throw "icon place of $($j[1]) not kept"}}}
 $o=[Check]::Outside($st,$n,$rs,$bw);if($o){throw "$sh painted outside its icons $o"};"$sh placed $($job.Count)";[IO.File]::WriteAllBytes("$out\$sh.sheet",$h.Data)
 $rw=0..($l.Count-1)|%{$u=Get-Uv (Get-Icon $m ($_-$l.Count));"$($l[$_].Id)$($l[$_].Name)`t$($u -join "`t")"};[IO.File]::WriteAllLines("$out\$sh.uv",[string[]]$rw)
 Put 'Chunk' $at.Chunk $h.Data 'atlas'}
foreach($p in $merged.Keys|sort){$c0=@($merged[$p].Objects).Count;$b=To-Bytes $merged[$p];if(@((From-Bytes $b).Objects).Count -ne $c0){throw "$p lost objects"};Put 'Ebx' $p $b 'merged'}
$TK.St.Close();$NW.St.Close()
[ordered]@{hudShift=$k6;changes=$rows}|ConvertTo-Json -Depth 5|Set-Content "$out\changes.json" -Encoding UTF8
"changed $($rows.Count) $(if($bad){'PROBLEM'}else{'MERGE OK'})";exit [int][bool]$bad
