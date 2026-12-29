. "$PSScriptRoot\common.ps1"
$P=Open-Mod "$StdRoot\$($args[0]).fbmod";$g=@{};$A=@{}
foreach($k in $P.Ebx.Keys){$x=Read-ModEbx $P.Rd $P.Ebx[$k];$g["$($x.FileGuid)"]=$k;$A[$k]=@($x.Dependencies|%{"$_"})}
$o=foreach($k in $A.Keys){$own=@($A[$k]|?{$g[$_]}|%{$g[$_]});"$k`t$(if($P.Ebx[$k].IsAdded){1}else{0})`t$($own -join ';')"}
[IO.File]::WriteAllLines("$PSScriptRoot\deps.tsv",@($o));"deps $($A.Count)"
