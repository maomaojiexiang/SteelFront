# vehicle pack, step 4: look inside the merged tables of the finished file. usage: Tables.ps1 -Cars A,B -Pack <file.fbmod>
param([string]$Cars,[string]$Pack)
$ErrorActionPreference='Stop';[Console]::OutputEncoding=[Text.Encoding]::UTF8;$ProgressPreference='SilentlyContinue'
$PkDir=$PSScriptRoot;$PkFw=Split-Path $PkDir -Parent;$StdRoot=Split-Path $PkFw -Parent;$StdGameDir="$env:STEEL_BF1";$StdLatin1=$true
. "$PkFw\lib\Bootstrap.ps1" | Out-Null
. "$PkFw\lib\BaseMods.ps1"
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition ((Get-Content "$PkDir\Merge3.cs" -Raw)+"`n"+((Get-Content "$PkDir\Check.cs" -Raw) -replace '(?m)^using .*$',''))
$cfg=Get-Content "$PkDir\pack.json" -Raw -Encoding UTF8|ConvertFrom-Json;$want=@($Cars -split '[, ]+'|?{$_});$use=@($cfg.Cars|?{$want -contains $_.Id})
Add-Type -TypeDefinition (Get-Content "$PkDir\Atlas.cs" -Raw)
. "$PkDir\icons.ps1"
function Open-Mod($p){$st=[IO.File]::OpenRead($p);$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails();$m=@{Rd=$rd;Ebx=@{};Chunk=@{};Res=@{}};foreach($x in $rd.ReadResources()){if($x.IsModified -and "$($x.Type)" -eq 'Res'){$m.Res[$x.Name.ToLower()]=$x};if($x.IsModified -and "$($x.Type)" -eq 'Chunk'){$m.Chunk[$x.Name.ToLower()]=$x};if($x.IsModified -and "$($x.Type)" -eq 'Ebx' -and !$x.HasHandler){$m.Ebx[$x.Name.ToLower()]=$x}};$m}
$pk=Open-Mod $Pack;$bad=0;$F=@{};foreach($c in $use){foreach($p in $c.Mod,$c.Base){if($p -and !$F[$p]){$F[$p]=Open-Mod "$StdRoot\$p"}}}
$one=$F[$use[0].Mod];$names=@($one.Ebx.Keys|?{!$one.Ebx[$_].IsAdded -and $cfg.HudAssets -notcontains $_}|sort);$ne=0
# the own category of always ready slot 5 gadgets is the one wanted change
$np=@($use|?{$_.Slot5 -eq 'passive'}).Count
function Own5($n,$d){if(!$np -or $n -notmatch 'vehicleinventoryloadoutconfiguration$'){return $d};$k=@($d.Keys|?{$_ -match 'ID_P_CAT_SLOT5P'});if($k.Count -ne 1 -or $d[$k[0]] -ne 1){$script:bad++;Write-Host "slot list without the own category"}else{$null=$d.Remove($k[0])};$d}
$own=@{};$n='ui/metadata/uivehicleaccessorymetadata';foreach($o in (Read-ModEbx $pk.Rd $pk.Ebx[$n]).Objects){if("$($o.Category)" -match '^ID_P_CAT_SLOT5P?$'){$own["$($o.Name)"]="$($o.Category)"}}
foreach($c in $use){$b=if($c.Base){@((Read-ModEbx $F[$c.Base].Rd $F[$c.Base].Ebx[$n]).Objects|?{"$($_.Category)" -eq 'ID_P_CAT_SLOT5'}|%{"$($_.Name)"})}else{@()}
 $i5=@((Read-ModEbx $F[$c.Mod].Rd $F[$c.Mod].Ebx[$n]).Objects|?{"$($_.Category)" -eq 'ID_P_CAT_SLOT5' -and $b -notcontains "$($_.Name)"}|%{"$($_.Name)"});$w5=if($c.Slot5 -eq 'passive'){'ID_P_CAT_SLOT5P'}else{'ID_P_CAT_SLOT5'}
 if($i5.Count -ne 1 -or $own[$i5[0]] -ne $w5){$bad++;"SLOT5 $($c.Id) $i5 = $($own["$($i5[0])"]), wanted $w5"}else{"slot 5 of $($c.Id): $($i5[0]) $w5"}}
foreach($n in $names){$m=Own5 $n ([Check]::Entries((Read-ModEbx $pk.Rd $pk.Ebx[$n])));$sum=[Check]::Entries((Read-ModEbx $one.Rd $one.Ebx[$n]))
 for($i=1;$i -lt $use.Count;$i++){$c=$use[$i];$ca=Read-ModEbx $F[$c.Mod].Rd $F[$c.Mod].Ebx[$n];if($c.ApShellItem -and $n -eq 'ui/metadata/uivehicleaccessorymetadata'){Set-ShellIcon $ca $c.ApShellItem};$add=[Check]::Minus([Check]::Entries($ca),[Check]::Entries((Read-ModEbx $F[$c.Base].Rd $F[$c.Base].Ebx[$n])));$ne+=$add.Count;[Check]::Plus($sum,$add)}
 $lost=[Check]::Minus($sum,$m);$more=[Check]::Minus($m,$sum);if($lost.Count -or $more.Count){$bad++;"TABLE $n lost $($lost.Count) extra $($more.Count): $(@($lost.Keys)+@($more.Keys)|select -First 2|%{$_.Substring(0,[Math]::Min(260,$_.Length))})"}}
"tables $($names.Count), entries added by later cars $ne, tables with a difference $bad"
foreach($n in 'gameplay/vehiclespawnerprefabs/spawnerprefab_tanker','ui/ingame/deploy/logic/vehiclepresentationprefab'){"positions $($n.Split('/')[-1]): $([Check]::Mapped((Read-ModEbx $pk.Rd $pk.Ebx[$n])))"}
foreach($n in 'gameplay/blueprintbundles/vehicles_tank_class','gameplay/blueprintbundles/vehicles_spawnable_all'){$l=(Read-ModEbx $pk.Rd $pk.Ebx[$n]).RootObject.Bundles;"list $($n.Split('/')[-1]) $($l.Count): $(@($l|select -Last $use.Count|%{"$($_.Name)".Split('/')[-1]}) -join ', ')"}
"seat picture: $([Check]::Hud((Read-ModEbx $pk.Rd $pk.Ebx['ui/hud/vehiclehud/vehiclehudroot'])))"
# weapon bar: with one set of scripts it must equal the finished file of the car that brought them
$hs=@($use|?{@($_.Hud).Count});$src=if($hs.Count){$hs[0]}else{$use[0]}
if(@($hs|%{$_.Hud}|select -Unique).Count -le 1){foreach($n in $cfg.HudAssets){$x=[Check]::Entries((Read-ModEbx $pk.Rd $pk.Ebx[$n]));$y=[Check]::Entries((Read-ModEbx $F[$src.Mod].Rd $F[$src.Mod].Ebx[$n]));$more=[Check]::Minus($x,$y);$init=0;$d=[Check]::Minus($y,$x).Count;foreach($k in $more.Keys){if($k -match '^UIWidgetBlueprint\.PropertyConnections: \{Source=@InterfaceDescriptorData;Target=@MathEntityData;'){$init+=$more[$k]}else{$d++}};if($d){$bad++};"weapon bar $($n.Split('/')[-1]): $d differences from $($src.Mod), start values added $init"}}else{"weapon bar: several scripts, compared by HudSim"}
function Raw($m,$id){,([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($m.Rd.GetResourceData($m.Chunk[$id])))).Read()}
function Uv($m,$n,$i){$o=(Read-ModEbx $m.Rd $m.Ebx[$n]).RootObject;$l=if($o.Output){$o.Output}else{$o.Icons};$e=$l[$l.Count+$i];if($e.Min){$a=$e.Min;$b=$e.Max}else{$a=$e.States[0].TextureInfos[0].MinUv;$b=$e.States[0].TextureInfos[0].MaxUv};,[double[]]@($a.x,$a.y,$b.x,$b.y)}
foreach($at in $cfg.Atlases){$p=Raw $pk $at.Chunk;$bw=$at.Width/4;$rs=[Collections.Generic.List[double[]]]::new();$res=@();$rn=@()
 for($i=0;$i -lt $use.Count;$i++){$ru=Uv $pk $at.Asset ($i-$use.Count);$cu=Uv $F[$use[$i].Mod] $at.Asset (-1);$pic=(Get-IconSet $use[$i]).Atlas[$at.Asset.Split('/')[-1]];if($i -or $pic){$rs.Add($ru);$rn+=$use[$i].Id};$d=if($pic){[Check]::Icon([IO.File]::ReadAllBytes($pic[0]),[double[]]@(0,0,1,1),$p,$ru,$bw,$pic[1]/16)}else{[Check]::Icon((Raw $F[$use[$i].Mod] $at.Chunk),$cu,$p,$ru,$bw,$bw)};if($d){$bad++};$res+="$($use[$i].Id)=$d"}
 for($i=0;$i -lt $rs.Count;$i++){for($j=0;$j -lt $i;$j++){if($rs[$i][0] -lt $rs[$j][2] -and $rs[$j][0] -lt $rs[$i][2] -and $rs[$i][1] -lt $rs[$j][3] -and $rs[$j][1] -lt $rs[$i][3]){$bad++;"ICONS OVERLAP $($rn[$i]) $($rn[$j])"}}}
 $o=[Check]::Outside((Raw $one $at.Chunk),$p,$rs,$bw);if($o){$bad++};"icons $($at.Asset.Split('/')[-1]): different blocks $($res -join ' '), rest of the picture $o"}
# pictures of their own: the finished file must show the new ones, texture by texture
foreach($c in $use){$s=(Get-IconSet $c).Tex;$d=0;foreach($n in $s.Keys){if(![Atlas]::Same((Raw $pk (Get-TexChunk $pk $n)),[IO.File]::ReadAllBytes($s[$n]))){$d++;"PICTURE $n"}};if($d){$bad++};"pictures $($c.Id): $($s.Count) replaced, $d wrong"}
$r=[Collections.Generic.HashSet[string]]::new();$ids=[Collections.Generic.HashSet[string]]::new()
foreach($n in $pk.Ebx.Keys){$a=Read-ModEbx $pk.Rd $pk.Ebx[$n];[Check]::Refs($a,$r);[Check]::Ids($a,$ids)}
$own=[Collections.Generic.HashSet[string]]::new();foreach($i in $ids){$null=$own.Add($i.Split('/')[0])}
$dead=@($r|?{!$ids.Contains($_) -and ($own.Contains($_.Split('/')[0]) -or !$am.GetEbxEntry([guid]$_.Split('/')[0]))})
# the ui finds a vehicle by the hash of the last part of its path
foreach($c in $use){$x=Read-ModEbx $F[$c.Mod].Rd $F[$c.Mod].Ebx[$c.Vehicle];$leaf="$($x.RootObject.Name)".Split('/')[-1];$pn=$c.Vehicle.Split('/');$pn[$pn.Count-2]=$c.BotFolder.ToLower();$y=Read-ModEbx $pk.Rd $pk.Ebx[($pn -join '/')];$now="$($y.RootObject.Name)".Split('/')[-1]
 $h=@();foreach($n in 'ui/metadata/uivehiclemetadata','ui/metadata/uivehicleaccessorymetadata'){$p=[Check]::Hash((Read-ModEbx $pk.Rd $pk.Ebx[$n]),$now);$q=[Check]::Hash((Read-ModEbx $F[$c.Mod].Rd $F[$c.Mod].Ebx[$n]),$leaf);if($p -ne $q -or !$q){$bad++};$h+="$p of $q"}
 if($now -cne $leaf){$bad++};"name $($c.Id): $($y.RootObject.Name), ui rows found $($h -join ', ')"}
"references $($r.Count), pointing nowhere $($dead.Count)";if($dead.Count){$bad++
 foreach($n in $pk.Ebx.Keys){$q=[Collections.Generic.HashSet[string]]::new();[Check]::Refs((Read-ModEbx $pk.Rd $pk.Ebx[$n]),$q);foreach($d in $dead){if($q.Contains($d)){$e=$am.GetEbxEntry([guid]$d.Split('/')[0]);"  $n -> $d $($e.Name)"}}}}
Add-Type -TypeDefinition (Get-Content "$PkDir\Layout.cs" -Raw);$sh=0;$nl=0
foreach($n in $pk.Ebx.Keys){$nl++;$q=[Layout]::Shuffled(([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($pk.Rd.GetResourceData($pk.Ebx[$n])))).Read());if($q.Count){$sh++;"  shuffled fields in $n : $($q -join ',')"}}
"field order: $nl files, shuffled $sh";if($sh){$bad++}
"RESULT $(if($bad){"FAILED $bad"}else{'ok'})"
exit [int]($bad -gt 0)
