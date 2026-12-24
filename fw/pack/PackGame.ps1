
param([Parameter(Mandatory=$true)][string]$Ver)
$ErrorActionPreference='Stop';$tag=$Ver -replace '^0\.','';$PkDir=$PSScriptRoot;$PkFw=Split-Path $PkDir -Parent;$StdRoot=Split-Path $PkFw -Parent;$StdGameDir="$env:STEEL_GAME"
$cfg=Get-Content "$PkDir\pack.json" -Raw -Encoding UTF8|ConvertFrom-Json;$dir="$StdRoot\$($cfg.Out)";if(!(Test-Path "$dir\v$tag.fbmod")){throw 'run MakePack.ps1 first'}
$cars=((Get-Content "$dir\v$tag.txt")[1] -replace '^cars ','') -split ','
$StdLatin1=$false;. "$PkFw\lib\Bootstrap.ps1"
$null=[Reflection.Assembly]::LoadFrom("$StdRoot\fw\maps\Tarnopol\packer\Offline.dll")
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll" -TypeDefinition 'using System;public class PackLog:FrostySdk.Interfaces.ILogger {public void Log(string s,params object[] p){if(!s.StartsWith("progress:"))Console.WriteLine(s);} public void LogWarning(string s,params object[] p){Log(s);} public void LogError(string s,params object[] p){Log(s);} }'
$log=[PackLog]::new();[Frosty.Core.App]::Logger=$log
$name='TigerTest_'+(Get-Date -Format yyyyMMdd_HHmmss);$path="$StdGameDir\ModData\$name";if(Test-Path $path){throw 'exists'}
try{$code=[Frosty.ModSupport.FrostyModExecutor]::new().Run($fs,[Threading.CancellationToken]::None,$log,$dir,$name,'',[string[]]@("v$tag.fbmod"))}catch{$_.Exception.InnerException.ToString();throw}
if($code -ne 0 -or !(Test-Path "$path\Patch\mods.json")){throw 'not built'}
$null=New-Item -ItemType Junction -Path "$path\Data" -Target "$StdGameDir\Data"
foreach($c in $cars){$v=@{T3485='T3485_3422'}[$c];if(!$v){$v=$c};"check $c";& "$env:STEEL_PYTHON" "$PkFw\lib\Check-Bundle.py" $path "$PkFw\vehicles\$v\check.json" "$dir\work\chunkmap-$c.tsv";if($LASTEXITCODE){throw "bundle of $c"}}
$path|Set-Content "$StdRoot\v$tag-pack.txt" -Encoding ascii;"PACKED $path"
