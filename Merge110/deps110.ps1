param([string]$Mod,[string]$Out)
. "$PSScriptRoot\c110.ps1"
$PM=Open-Mod $Mod;$g=@{};$DA=@{}
foreach($k in $PM.Ebx.Keys){if($PM.Ebx[$k].HasHandler){continue};$x=Read-ModEbx $PM.Rd $PM.Ebx[$k];$g["$($x.FileGuid)"]=$k;$DA[$k]=@($x.Dependencies|%{"$_"})}
$o=foreach($k in $DA.Keys){$own=@($DA[$k]|?{$g[$_]}|%{$g[$_]});"$k`t$(if($PM.Ebx[$k].IsAdded){1}else{0})`t$($own -join ';')"};[IO.File]::WriteAllLines("$PSScriptRoot\$Out",[string[]]@($o));"deps $($DA.Count)"
