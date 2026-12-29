. "$PSScriptRoot\c110.ps1"
$TK=Open-Mod $TANK;$NW=Open-Mod $NEWV;$null=New-Item -ItemType Directory -Force "$PSScriptRoot\sheets";$rows=@()
foreach($at in $cfg.Atlases){foreach($q in @(,@('stock',$null))+@(,@('tank',$TK))+@(,@('new',$NW))){$t=$at.Asset.Split('/')[-1];$a=if($q[1]){Read-ModEbx $q[1].Rd $q[1].Ebx[$at.Asset]}else{Stock $at.Asset};$c=if($q[1]){Read-Raw $q[1].Rd $q[1].Chunk[$at.Chunk]}else{Stock-Chunk $at.Chunk}
 [IO.File]::WriteAllBytes("$PSScriptRoot\sheets\$t.$($q[0]).bin",$c);$l=if($a.RootObject.Output){$a.RootObject.Output}else{$a.RootObject.Icons};$i=0
 foreach($e in $l){if($e.Min){$rows+="$t`t$($q[0])`t$i`t$($e.Id)$($e.Name)`t$($e.Min.x)`t$($e.Min.y)`t$($e.Max.x)`t$($e.Max.y)"}else{foreach($s in $e.States){foreach($z in $s.TextureInfos){$rows+="$t`t$($q[0])`t$i`t$($e.Id)$($e.Name)`t$($z.MinUv.x)`t$($z.MinUv.y)`t$($z.MaxUv.x)`t$($z.MaxUv.y)"}}};$i++}}}
[IO.File]::WriteAllLines("$PSScriptRoot\sheets\uv.tsv",[string[]]$rows)
foreach($n in @($am.EnumerateRes()|?{$_.Name -match 'vehicledeploytexturestiny|uivehicleicons|static/sharedicons|minimapicon'}|%{"$($_.Name) $($_.Type)"})){$n}
$TK.St.Close();$NW.St.Close()
