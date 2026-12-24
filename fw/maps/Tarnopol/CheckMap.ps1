# merged file check, in a clean process: field order of every ebx, dead references, shared tables hold both sides, pack tables unchanged. usage: CheckMap.ps1 -File x.fbmod [-Pack p.fbmod -Delta d.fbmod]
param([string]$File,[string]$Pack='',[string]$Delta='')
$ErrorActionPreference='Stop';[Console]::OutputEncoding=[Text.Encoding]::UTF8
$StdRoot=Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent;$StdGameDir="$env:STEEL_BF1";$StdLatin1=$true;$PkDir="$StdRoot\fw\pack"
. "$StdRoot\fw\lib\Bootstrap.ps1"|Out-Null
. "$StdRoot\fw\lib\BaseMods.ps1"
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition ((Get-Content "$PkDir\Merge3.cs" -Raw)+"`n"+((Get-Content "$PkDir\Check.cs" -Raw) -replace '(?m)^using .*$',''))
Add-Type -TypeDefinition (Get-Content "$PkDir\Layout.cs" -Raw)
function OpenM($p){$rd=[Frosty.Core.IO.FrostyModReader]::new([IO.File]::OpenRead($p));$null=$rd.ReadModDetails();$m=@{Rd=$rd;Ebx=@{}};foreach($x in $rd.ReadResources()){if($x.IsModified -and "$($x.Type)" -eq 'Ebx' -and !$x.HasHandler){$m.Ebx[$x.Name.ToLower()]=$x}};$m}
$f=OpenM $File;$bad=0;$sh=0;$r=[Collections.Generic.HashSet[string]]::new();$ids=[Collections.Generic.HashSet[string]]::new();$who=@{}
foreach($n in $f.Ebx.Keys){$q=[Layout]::Shuffled(([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($f.Rd.GetResourceData($f.Ebx[$n])))).Read());if($q.Count){$sh++;"  shuffled $n : $($q -join ',')"}
 $a=Read-ModEbx $f.Rd $f.Ebx[$n];$one=[Collections.Generic.HashSet[string]]::new();[Check]::Refs($a,$one);foreach($k in $one){if($r.Add($k)){$who[$k]=$n}};[Check]::Ids($a,$ids)}
$own=[Collections.Generic.HashSet[string]]::new();foreach($i in $ids){$null=$own.Add($i.Split('/')[0])}
$dead=@($r|?{!$ids.Contains($_) -and ($own.Contains($_.Split('/')[0]) -or !$am.GetEbxEntry([guid]$_.Split('/')[0]))})
"field order: $($f.Ebx.Count) files, shuffled $sh";"references $($r.Count), pointing nowhere $($dead.Count)";$dead|select -First 15|%{"  $_ <- $($who[$_])"};if($sh){$bad++}
if($Pack){$p=OpenM $Pack;$d=OpenM $Delta;$same=0
 foreach($n in $p.Ebx.Keys){if(!$d.Ebx[$n]){continue};$pa=Read-ModEbx $p.Rd $p.Ebx[$n];$da=Read-ModEbx $d.Rd $d.Ebx[$n];if($pa.FileGuid -ne $da.FileGuid -or "$($pa.RootObject.Name)" -ne "$($da.RootObject.Name)" -or $pa.RootInstanceGuid -ne $da.RootInstanceGuid){$bad++;"  CHANGED identity of $n : $($da.RootObject.Name)"};$x=[Check]::Entries($pa);$y=[Check]::Entries($da);$lost=[Check]::Minus($x,$y);$more=[Check]::Minus($y,$x)
  if(!$lost.Count -and !$more.Count){$same++;continue};$tab=$n -in 'ui/metadata/uivehicleaccessorymetadata','ui/metadata/uivehiclemetadata','ui/static/sharedicons','xpack2/levels/mp/mp_valley/mp_valley','xpack2/levels/mp/mp_valley/mp_valley_networkregistry_win32'
  "  $(if($tab){'table'}else{'CHANGED'}) $n lost $($lost.Count) added $($more.Count)";@($lost.Keys)|select -First 3|%{"     lost $($_.Substring(0,[Math]::Min(220,$_.Length)))"};if(!$tab -or $lost.Count){$bad++}}
 "pack tables the map build carries unchanged: $same"}
"RESULT $(if($bad){"FAILED $bad"}else{'ok'})";exit [int]($bad -gt 0)
