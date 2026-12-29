# one plane pack file out of the finished plane files listed in planes.json, with every check. Does not touch the game.
# usage: MakePlanePack.ps1 -Ver 0.5000    result: <root>\PlanePack\v5000.fbmod, only when all checks pass
param([Parameter(Mandatory=$true)][string]$Ver)
$ErrorActionPreference='Stop';$tag=$Ver -replace '^0\.','';if($tag -notmatch '^\d+$'){throw "version $Ver"}
$root=Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent;$cfg=Get-Content "$PSScriptRoot\planes.json" -Raw -Encoding UTF8|ConvertFrom-Json
$dir="$root\$($cfg.Out)";$null=New-Item -ItemType Directory -Force "$dir\work\merge";$final="$dir\v$tag.fbmod";if(Test-Path $final){throw "$final exists: use a new version number"}
$work="$dir\work\merge";$try="$dir\work\v$tag.fbmod";$py="$env:STEEL_PYTHON"
for($t=1;$t -le 6;$t++){& powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PSScriptRoot\MergePlanes.ps1";if($LASTEXITCODE -ne 7){break}};if($LASTEXITCODE){throw "MergePlanes.ps1 failed after $t tries"}
& $py "$PSScriptRoot\fuse_planes.py" $root $work $try $Ver;if($LASTEXITCODE){throw 'fuse failed'}
& $py "$PSScriptRoot\verify_planes.py" $root $work $try;if($LASTEXITCODE){throw 'verify found differences'}
& powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PSScriptRoot\TablesPlanes.ps1" $try;if($LASTEXITCODE){throw 'TablesPlanes.ps1 failed'}
Move-Item $try $final
@("version $Ver")+@($cfg.Cars|%{"$($_.Id) $($_.Mod) $((Get-FileHash "$root\$($_.Mod)" -Algorithm SHA256).Hash.Substring(0,16))"})+"pack $((Get-FileHash $final -Algorithm SHA256).Hash.Substring(0,16))"|Set-Content "$dir\v$tag.txt" -Encoding UTF8
"READY $final"
