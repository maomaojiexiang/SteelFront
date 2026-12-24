# standard pack: <Dir>\v<tag>.fbmod -> <game>\ModData\<PackPrefix><time>, bundle check, <work>\v<tag>-pack.txt
param([string]$Car='TigerE',[Parameter(Mandatory=$true)][string]$Ver,[string]$WorkRoot)
$StdCarDir="$PSScriptRoot\vehicles\$Car"
$StdRoot=$(if($WorkRoot){$WorkRoot}else{Split-Path $PSScriptRoot -Parent})
$StdGameDir="$env:STEEL_GAME"
$StdTag=$Ver -replace '^0\.',''
if($StdTag -notmatch '^\d+$'){throw "version $Ver"}
. "$StdCarDir\vehicle.ps1"
$StdLatin1=$false
. "$PSScriptRoot\lib\Bootstrap.ps1"
$dll=[Reflection.Assembly]::LoadFrom("$StdRoot\fw\maps\Tarnopol\packer\Offline.dll")
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll" -TypeDefinition 'using System;public class PackLog:FrostySdk.Interfaces.ILogger {public void Log(string s,params object[] p){if(!s.StartsWith("progress:"))Console.WriteLine(s);} public void LogWarning(string s,params object[] p){if(!s.StartsWith("progress:"))Console.WriteLine(s);} public void LogError(string s,params object[] p){if(!s.StartsWith("progress:"))Console.WriteLine(s);} }'
$logger=[PackLog]::new()
[Frosty.Core.App]::Logger=$logger
$pack=$StdCfg.PackPrefix+(Get-Date -Format yyyyMMdd_HHmmss)
$path="$StdGameDir\ModData\$pack"
if(Test-Path $path){throw 'exists'}
$exec=[Frosty.ModSupport.FrostyModExecutor]::new()
$path
# merge build: base mods load first, the vehicle mod (merged with them) last
$StdList=@();$StdN=0;foreach($StdP in @($StdCfg.BaseMods)){if(!$StdP){continue};$StdN++;$StdF="base$StdN-$(Split-Path $StdP -Leaf)";Copy-Item $StdP "$StdRoot\$($StdCfg.Dir)\$StdF" -Force;$StdList+=$StdF}
$StdList+="v$StdTag.fbmod";"mods in load order: $($StdList -join ', ')"
try{$code=$exec.Run($fs,[Threading.CancellationToken]::None,$logger,"$StdRoot\$($StdCfg.Dir)",$pack,'',[string[]]$StdList)}catch{$_.Exception.InnerException.ToString();throw}
if($code -ne 0 -or !(Test-Path "$path\Patch\mods.json")){throw 'not built'}
New-Item -ItemType Junction -Path "$path\Data" -Target "$StdGameDir\Data" | Out-Null
$StdCheckFile=if($StdCfg.BundleCheck){$StdCfg.BundleCheck}else{'check.json'}
& "$env:STEEL_PYTHON" "$PSScriptRoot\lib\Check-Bundle.py" "$path" "$StdCarDir\$StdCheckFile" "$StdRoot\$($StdCfg.Dir)\chunkmap.tsv"
if($LASTEXITCODE -ne 0){throw "Bundle validation failed"}
$path |Set-Content "$StdRoot\v$StdTag-pack.txt" -Encoding ascii
