param([string]$Mod)
$ErrorActionPreference='Stop';$StdRoot=(Resolve-Path "$PSScriptRoot\..\..\..\..").Path;$StdGameDir="$env:STEEL_BF1";$StdLatin1=$false
. "$StdRoot\fw\lib\Bootstrap.ps1" | Out-Null
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll" -TypeDefinition 'using System;public class QL:FrostySdk.Interfaces.ILogger {public void Log(string s,params object[] p){} public void LogWarning(string s,params object[] p){} public void LogError(string s,params object[] p){} }'
[Frosty.Core.App]::Logger=[QL]::new()
$F="$env:STEEL_FROSTY"
foreach($n in 'FrostySdk.dll','FrostyCore.dll'){ "$n same as manager: $((Get-FileHash "$pwd\$n").Hash -eq (Get-FileHash "$F\$n").Hash)" }
$as=[Reflection.Assembly]::LoadFrom("$F\FrostyModSupport.dll");$ty=$as.GetType('Frosty.ModSupport.FrostyModExecutor');$b=[Reflection.BindingFlags]'Instance,NonPublic,Public'
$x=[Activator]::CreateInstance($ty)
foreach($p in @{am=$am;rm=$rm;fs=$fs}.GetEnumerator()){ $ty.GetField($p.Key,$b).SetValue($x,$p.Value) }
$m=[Frosty.Core.Mod.FrostyMod]::new($Mod);$mi=$ty.GetMethod('ProcessModResources',$b)
$sw=[Diagnostics.Stopwatch]::StartNew()
try{$null=$mi.Invoke($x,@($m)); $c={param($f)$ty.GetField($f,$b).GetValue($x).Count}; "OK  $($m.ModDetails.Title): ebx $(& $c modifiedEbx) res $(& $c modifiedRes) chunks $(& $c modifiedChunks) bundles $(& $c modifiedBundles)  $([int]$sw.Elapsed.TotalSeconds)s"}
catch{ $e=$_.Exception.GetBaseException(); if($e -is [AggregateException]){$e=$e.Flatten().InnerExceptions[0]}; "FAIL $($m.ModDetails.Title): $($e.GetType().Name)"; ($e.StackTrace -split "`n")[0..3];exit 1 }
