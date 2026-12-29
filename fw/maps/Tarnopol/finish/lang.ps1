# finished text of every language, made by the official handler, for bake_text.py
param([Parameter(Mandatory=$true)][string]$Mod,[Parameter(Mandatory=$true)][string]$Out)
$ErrorActionPreference='Stop';$StdRoot=(Resolve-Path "$PSScriptRoot\..\..\..\..").Path;$StdGameDir="$env:STEEL_BF1";$StdLatin1=$false
. "$StdRoot\fw\lib\Bootstrap.ps1" | Out-Null
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll" -TypeDefinition 'using System;public class QL:FrostySdk.Interfaces.ILogger {public void Log(string s,params object[] p){} public void LogWarning(string s,params object[] p){} public void LogError(string s,params object[] p){} }'
[Frosty.Core.App]::Logger=[QL]::new()
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll","$pwd\FrostyCore.dll",'WindowsBase','PresentationFramework','PresentationCore','System.Xaml' -TypeDefinition @'
using System;using Frosty.Core.Mod;using FrostySdk.Managers;
public static class HM{ public static byte[] Modify(ICustomActionHandler h,AssetEntry e,AssetManager am,RuntimeResources r,object d){byte[] o;h.Modify(e,am,r,d,out o);return o;} }
'@
$F="$env:STEEL_FROSTY"
$as=[Reflection.Assembly]::LoadFrom("$F\FrostyModSupport.dll");$ty=$as.GetType('Frosty.ModSupport.FrostyModExecutor');$b=[Reflection.BindingFlags]'Instance,NonPublic,Public'
$x=[Activator]::CreateInstance($ty);foreach($p in @{am=$am;rm=$rm;fs=$fs}.GetEnumerator()){ $ty.GetField($p.Key,$b).SetValue($x,$p.Value) }
function FV($n){,$ty.GetField($n,$b).GetValue($x)}
$mi=$ty.GetMethod('ProcessModResources',$b);$m=[Frosty.Core.Mod.FrostyMod]::new($Mod);$null=$mi.Invoke($x,@($m))
$rr=[Frosty.Core.Mod.RuntimeResources]::new();$rows=@();$nh=0
$Dump=$true;if($Dump){$null=New-Item -ItemType Directory -Force $out}
foreach($e in @((FV 'modifiedEbx').Values)){ if($e.ExtraData -isnot [Frosty.Core.Mod.HandlerExtraData]){continue}
 $nh++;$c0=@($rr.Resources).Count;$d=[HM]::Modify($e.ExtraData.Handler,$e,$am,$rr,$e.ExtraData.Data);$new=@($rr.Resources)
 if($Dump){ $n=($e.Name -split '/')[-1]
  if($new.Count -eq $c0){"no text chunk in game: $($e.Name)"} else {
  $ce=[FrostySdk.Managers.ChunkAssetEntry]::new();$q=$new[-1];$q.FillAssetEntry($ce);$cd=$rr.GetResourceData($q)
  [IO.File]::WriteAllBytes("$out\$n.ebx",$d);[IO.File]::WriteAllBytes("$out\$n.chunk",$cd)
  $rows+="$($e.Name)`t$n`t$($e.OriginalSize)`t$($ce.Id)`t$($ce.OriginalSize)`t$($ce.LogicalOffset)`t$($ce.LogicalSize)`t$($ce.RangeStart)`t$($ce.RangeEnd)`t$($ce.H32)`t$($ce.FirstMip)`t$($ce.IsTocChunk)`t$($ce.IsInline)" } }
}
$null=$mi.Invoke($x,@($rr))
if($Dump){[IO.File]::WriteAllLines("$out\list.tsv",[string[]]$rows);"texts $($rows.Count)";exit}
