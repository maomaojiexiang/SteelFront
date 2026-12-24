# pack an already written Tarnopol\vNNNN.fbmod into a fresh ModData pack, in a clean process
# (0.8058: packing inside Build.ps1 failed with NullReference once the 48 spawner copies were in the asset manager; a clean process packs the same fbmod fine)
param([Parameter(Mandatory=$true)][string]$Ver,[string]$GameDir="$env:STEEL_GAME")
$ErrorActionPreference='Stop'
$StdRoot=Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent
$StdGameDir=$GameDir
$StdTag=$Ver -replace '^0\.','';if($StdTag -notmatch '^\d+$'){throw "version $Ver"}
$StdLatin1=$true
. "$StdRoot\fw\lib\Bootstrap.ps1" | Out-Null
$dir="$StdRoot\Tarnopol";if(!(Test-Path "$dir\v$StdTag.fbmod")){throw "no $dir\v$StdTag.fbmod"}
$dll=[Reflection.Assembly]::LoadFrom("$PSScriptRoot\packer\Offline.dll")
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll" -TypeDefinition 'using System;public class PackLogP:FrostySdk.Interfaces.ILogger {public void Log(string s,params object[] p){if(!s.StartsWith("progress:"))Console.WriteLine(s);} public void LogWarning(string s,params object[] p){Console.WriteLine("WARN "+s);} public void LogError(string s,params object[] p){Console.WriteLine("ERR "+s);}}'
$logger=[PackLogP]::new();[Frosty.Core.App]::Logger=$logger
$pack='TigerTest_'+(Get-Date -Format yyyyMMdd_HHmmss);$path="$StdGameDir\ModData\$pack";if(Test-Path $path){throw 'exists'}
$exec=[Frosty.ModSupport.FrostyModExecutor]::new()
try{$code=$exec.Run($fs,[Threading.CancellationToken]::None,$logger,$dir,$pack,'',[string[]]@("v$StdTag.fbmod"))}catch{$_.Exception.ToString();throw}
if($code -ne 0 -or !(Test-Path "$path\Patch\mods.json")){throw 'not built'}
New-Item -ItemType Junction -Path "$path\Data" -Target "$StdGameDir\Data" | Out-Null
$path|Set-Content "$StdRoot\v$StdTag-pack.txt" -Encoding ascii
"pack: $path"
