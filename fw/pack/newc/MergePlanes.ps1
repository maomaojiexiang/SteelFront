# plane pack, step 1: work out every shared table that more than one plane changes. Nothing is written into the plane files.
# every plane stands on the stock game, so its additions are replayed one after the other. Output: <Out>\work\*.bin + changes.json, read by fuse_planes.py
. "$PSScriptRoot\common.ps1"
$out="$StdRoot\$($cfg.Out)\work\merge";$null=New-Item -ItemType Directory -Force $out;Get-ChildItem $out -File|Remove-Item
$rows=[Collections.Generic.List[object]]::new();$sha=[Security.Cryptography.SHA1]::Create()
function To-Bytes($a){for($i=0;$i -lt 8;$i++){$ms=[IO.MemoryStream]::new();$w=[FrostySdk.IO.EbxBaseWriter]::CreateWriter($ms,[FrostySdk.IO.EbxWriteFlags]::None);$w.WriteAsset($a);$b=$ms.ToArray();if(![Layout]::Shuffled($b).Count){return ,$b}};Write-Host 'the writer shuffles fields in this process, a new one is needed';exit 7}
function From-Bytes([byte[]]$b){$r=[FrostySdk.IO.EbxReader]::CreateReader([IO.MemoryStream]::new($b),$fs,$true);$mi=@($r.GetType().GetMethods()|?{$_.Name -eq 'ReadAsset'})[0];if($mi.IsGenericMethodDefinition){$mi=$mi.MakeGenericMethod([FrostySdk.IO.EbxAsset])};$mi.Invoke($r,$null)}
function Put($type,$name,[byte[]]$plain,$why){
 $c=[FrostySdk.Utils]::CompressFile($plain);$back=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($c))).Read();if(![Atlas]::Same($back,$plain)){throw "compression of $name"}
 $f="$($rows.Count).bin";[IO.File]::WriteAllBytes("$out\$f",$c)
 $rows.Add([ordered]@{type=$type;name=$name;file=$f;size=$(if($type -eq 'Ebx'){$plain.Length}else{0});sha1=([BitConverter]::ToString($sha.ComputeHash($c)) -replace '-','').ToLower();why=$why})}
# the writer swaps two like objects on every write; take the base in the state (written once more or not) that matches the member's file
function Base-Like($i,$n){$v=Read-ModEbx $F[$i].Rd $F[$i].Ebx[$n];$best=$null;$bc=1e9;foreach($t in 1,0){$b=if($t){From-Bytes (To-Bytes (Base-Ebx $i $n))}else{Base-Ebx $i $n};$c=@([Merge3]::Diff($b,$v)|?{$_ -match '^(SET|SHRINK|LOST)'}).Count;if($c -lt $bc){$best=$b;$bc=$c};if(!$c){break}};$best}
$F=@($use|%{Open-Mod "$StdRoot\$($_.Mod)"});$who=Get-Who $F;$names=@($who.Keys)
$merged=@{}
foreach($n in $names){$w=$who[$n]
 if($once.ContainsKey($n)){$t=$once[$n];if(!$w.Contains($t)){throw "$n is not in $($use[$t].Id)"} # the same edits in every member: one copy, which must hold all of them
  $e0=No-Var ([Check]::Entries((Read-ModEbx $F[$t].Rd $F[$t].Ebx[$n])));$b0=No-Var ([Check]::Entries((Stock $n)));foreach($i in $w){$add=[Check]::Minus((No-Var ([Check]::Entries((Read-ModEbx $F[$i].Rd $F[$i].Ebx[$n])))),$b0);$miss=[Check]::Minus($add,[Check]::Minus($e0,$b0));"weapon bar $($n.Split('/')[-1]): $($use[$i].Id) adds $($add.Count), not in $($use[$t].Id): $($miss.Count)";@($miss.Keys)|select -First 3|%{"    $($_.Substring(0,[Math]::Min(300,$_.Length)))"}}
  $merged[$n]=Read-ModEbx $F[$t].Rd $F[$t].Ebx[$n];continue}
 # one write swaps like objects, so the base side must have been written once too, as the member files were
 $k0=if(Base-Shift $w[0] $n){0}else{1};$m=if($k0){Read-ModEbx $F[$w[0]].Rd $F[$w[0]].Ebx[$n]}else{From-Bytes (To-Bytes (Stock $n))}
 for($k=$k0;$k -lt $w.Count;$k++){$i=$w[$k];$b=Base-Like $i $n;$log=[Merge3]::Apply($n,$b,(Read-ModEbx $F[$i].Rd $F[$i].Ebx[$n]),$m,$k-(Base-Shift $i $n));if(!$log.Count){throw "$($use[$i].Id) adds nothing to $n"}}
 $merged[$n]=$m}
"shared tables merged: $($merged.Count) of $($names.Count)"
foreach($at in $cfg.Atlases){$bw=$at.Width/4;$m=$merged[$at.Asset];$st=Stock-Chunk $at.Chunk;$a0=[Atlas]::new($st,$bw)
 $l=if($m.RootObject.Output){$m.RootObject.Output}else{$m.RootObject.Icons};$n0=$l.Count-$F.Count
 for($i=0;$i -lt $n0;$i++){$e=$l[$i];if($e.Min){$a0.Keep($e.Min.x,$e.Min.y,$e.Max.x,$e.Max.y)}else{foreach($s in $e.States){foreach($t in $s.TextureInfos){$a0.Keep($t.MinUv.x,$t.MinUv.y,$t.MaxUv.x,$t.MaxUv.y)}}}}
 for($i=0;$i -lt $F.Count;$i++){$q=Get-Icon $m ($i-$F.Count);$u=Get-Uv $q;$so=Src-Of $at $i;$pl=if($at.Place){$at.Place.($use[$i].Id)}
  if($so -ne $i){if($so -gt $i){throw 'share order'};$mv=Get-Uv (Get-Icon $m ($so-$F.Count));"$($use[$i].Id) shows the small icon of $($use[$so].Id)"}elseif($pl){$mv=[Spot]::Put($a0.Data,(Read-Raw $F[$i].Rd $F[$i].Chunk[$at.Chunk]),$bw,$u,$pl[0],$pl[1])}else{$mv=$a0.Add((Base-Chunk $i $at.Chunk),(Read-Raw $F[$i].Rd $F[$i].Chunk[$at.Chunk]),$u[0],$u[1],$u[2],$u[3])}
  if($mv){$q[0].($q[1]).x=[single]$mv[0];$q[0].($q[1]).y=[single]$mv[1];$q[0].($q[2]).x=[single]$mv[2];$q[0].($q[2]).y=[single]$mv[3]
   $v=Get-Uv (Get-Icon $m ($i-$F.Count));for($k=0;$k -lt 4;$k++){if([Math]::Abs($v[$k]-$mv[$k]) -gt 1e-6){throw "icon move of $($use[$i].Id) in $($at.Asset) not kept"}};"icon moved: $($use[$i].Id) in $($at.Asset.Split('/')[-1])"}}
 Put 'Chunk' $at.Chunk $a0.Data 'atlas'}
foreach($n in $merged.Keys|sort){$c0=@($merged[$n].Objects).Count;$b=To-Bytes $merged[$n];if(@((From-Bytes $b).Objects).Count -ne $c0){throw "$n lost objects while writing"};Put 'Ebx' $n $b 'merged'}
. "$PSScriptRoot\CarFixes.ps1"
for($i=0;$i -lt $use.Count;$i++){Fix-Car $use[$i] $F[$i]}
foreach($m in $F){$m.St.Close()}
[ordered]@{cars=@($use|%{$_.Id});changes=$rows}|ConvertTo-Json -Depth 5|Set-Content "$out\changes.json" -Encoding UTF8
"changed assets: $($rows.Count) -> $out";exit 0
