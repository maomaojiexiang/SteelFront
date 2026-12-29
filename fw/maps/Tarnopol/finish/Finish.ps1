# last steps of every build that players get: Finish.ps1 -In a.fbmod -Out b.fbmod   |   only the checks: Finish.ps1 -In a.fbmod -CheckOnly
param([Parameter(Mandatory=$true)][string]$In,[string]$Out='',[switch]$CheckOnly)
$ErrorActionPreference='Stop';$root=(Resolve-Path "$PSScriptRoot\..\..\..\..").Path;$map=Split-Path $PSScriptRoot -Parent
$py="$env:STEEL_PYTHON"
if(!(Test-Path $In)){throw "no $In"};if(!$CheckOnly -and (!$Out -or (Test-Path $Out))){throw "-Out missing or exists: $Out"}
$w="$env:TEMP\sf-finish-$PID";$null=New-Item -ItemType Directory $w
function RunPs($f,[string[]]$a){$ErrorActionPreference='Continue';& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\$f" @a 2>&1|%{"  $_"}|Out-Host;$script:rc=$LASTEXITCODE}
function RunPy($f,[string[]]$a){$ErrorActionPreference='Continue';& $py -X utf8 $f @a 2>&1|%{"  $_"}|Out-Host;$script:rc=$LASTEXITCODE}
function Need($n){if($script:rc){throw "$n failed ($script:rc)"}}
function Rows($d){@(Get-Content "$w\$d\list.tsv" -Encoding UTF8|?{$_}).Count}
try{
 $c=(Resolve-Path $In).Path
 if(!$CheckOnly){
  '1 stock data';RunPs 'nullscan.ps1' @('-Mod',$c,'-Out',"$w\null");Need 'nullscan'
  if(Rows 'null'){RunPy "$map\embed_stock.py" @($root,$c,"$w\null","$w\1.fbmod");Need 'embed_stock';$c="$w\1.fbmod"}
  '2 texts';RunPy "$PSScriptRoot\gate.py" @($root,$c)
  if($script:rc){RunPs 'lang.ps1' @('-Mod',$c,'-Out',"$w\lang");Need 'lang';RunPy "$map\bake_text.py" @($root,$c,"$w\lang","$w\2.fbmod");Need 'bake_text';$c="$w\2.fbmod"}
  '3 seat panels';RunPy "$PSScriptRoot\panels.py" @($root,$c)
  if($script:rc){RunPy "$PSScriptRoot\panels.py" @($root,$c,"$w\3.fbmod");Need 'panels';$c="$w\3.fbmod"}
 }
 'checks';RunPy "$PSScriptRoot\gate.py" @($root,$c);Need 'gate';RunPy "$PSScriptRoot\panels.py" @($root,$c);Need 'panels'
 RunPs 'nullscan.ps1' @('-Mod',$c,'-Out',"$w\null2");Need 'nullscan';if(Rows 'null2'){throw 'stock data official Frosty cannot read'}
 RunPs 'off.ps1' @('-Mod',$c);Need 'official loader'
 if(!$CheckOnly){Copy-Item $c $Out}
 "FINISH OK $(if($CheckOnly){$In}else{$Out})"
}catch{"FINISH FAILED: $($_.Exception.Message)";exit 1}finally{Remove-Item $w -Recurse -Force}
