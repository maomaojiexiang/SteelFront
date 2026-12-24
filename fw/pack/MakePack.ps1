# one vehicle pack file out of the finished car files listed in pack.json, with every check. Does not touch the game.
# usage: MakePack.ps1 -Ver 0.9001 [-Cars TigerE,T3485]    result: <root>\VehiclePack\v9001.fbmod, only when all checks pass
param([Parameter(Mandatory=$true)][string]$Ver,[string]$Cars='')
$ErrorActionPreference='Stop';$tag=$Ver -replace '^0\.','';if($tag -notmatch '^\d+$'){throw "version $Ver"}
$root=Split-Path (Split-Path $PSScriptRoot -Parent) -Parent;$cfg=Get-Content "$PSScriptRoot\pack.json" -Raw -Encoding UTF8|ConvertFrom-Json
if(!$Cars){$Cars=@($cfg.Cars|%{$_.Id}) -join ','}
$dir="$root\$($cfg.Out)";$final="$dir\v$tag.fbmod";if(Test-Path $final){throw "$final exists: use a new version number"}
$work="$dir\work\$($Cars -replace '[, ]+','+')";$try="$dir\work\v$tag.fbmod";$py="$env:STEEL_PYTHON"
$ps={param($f,$a)& powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PSScriptRoot\$f" @a;if($LASTEXITCODE){throw "$f failed"}}
# the field order of the writer is fixed for the life of a process, so a shuffled one needs a new process
for($t=1;$t -le 6;$t++){& powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PSScriptRoot\Merge.ps1" -Cars $Cars;if($LASTEXITCODE -ne 7){break}};if($LASTEXITCODE){throw "Merge.ps1 failed after $t tries"}
if(!(Test-Path "$work\changes.json")){throw 'Merge.ps1 left no list'}
& $py "$PSScriptRoot\fuse.py" $root $work $try $Ver;if($LASTEXITCODE){throw 'fuse.py failed'}
& $py "$PSScriptRoot\verify.py" $root $work $try;if($LASTEXITCODE){throw 'verify.py found differences'}
& $ps 'Tables.ps1' @('-Cars',$Cars,'-Pack',$try)
$sim="$dir\work\hud$tag.txt";$sc=@($cfg.Cars|?{($Cars -split '[, ]+') -contains $_.Id});& $ps 'HudSim.ps1' @('-Out',$sim,'-Files',((@("pack=$try")+@($sc|%{"$($_.Id)=$root\$($_.Mod)"})) -join ','))
& $py "$PSScriptRoot\hudsim.py" $sim @($sc|%{"$($_.Id)=$($_.Slot5)"});if($LASTEXITCODE){throw 'hudsim.py: the weapon bar works differently'}
Move-Item $try $final
@("version $Ver","cars $Cars")+@($cfg.Cars|?{($Cars -split ',') -contains $_.Id}|%{"$($_.Id) $($_.Mod) $((Get-FileHash "$root\$($_.Mod)" -Algorithm SHA256).Hash.Substring(0,16))"})+"pack $((Get-FileHash $final -Algorithm SHA256).Hash.Substring(0,16))"|Set-Content "$dir\v$tag.txt" -Encoding UTF8
"READY $final"
