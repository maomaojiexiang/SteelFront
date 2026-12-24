# standard build: lib (shared) + vehicles\<Car> (config, stages, texts). Output: <Dir>\v<tag>.fbproject / .fbmod
# usage: Build.ps1 -Car TigerE -Ver 0.77 [-WorkRoot <work folder>]
# variables of this file start with Std so they never meet the stage variables (PowerShell names ignore case)
param([string]$Car='TigerE',[Parameter(Mandatory=$true)][string]$Ver,[string]$WorkRoot)
$ErrorActionPreference='Stop'
$StdLib="$PSScriptRoot\lib";$StdCarDir="$PSScriptRoot\vehicles\$Car"
$StdRoot=$(if($WorkRoot){$WorkRoot}else{Split-Path $PSScriptRoot -Parent})
$StdGameDir="$env:STEEL_GAME"
$StdTag=$Ver -replace '^0\.',''
if($StdTag -notmatch '^\d+$'){throw "version $Ver"}
. "$StdCarDir\vehicle.ps1"
if(!(Test-Path "$StdRoot\Tools\FrostyEditor\FrostyEditor\FrostySdk.dll")){throw "work folder $StdRoot"}
$StdLatin1=$true
. "$StdLib\Bootstrap.ps1"
$dir="$StdRoot\$($StdCfg.Dir)"
if(!$proj.Load("$dir\$($StdCfg.BaseProject)")){throw 'load failed'}
$name=$StdCfg.Donor
$ErrorActionPreference='Stop'
$bn=$StdCfg.Bundle
$newName=$StdCfg.Asset
$bid=$am.GetBundleId('win32/'+$bn.ToLowerInvariant())
$src=$am.GetBundleEntry($StdCfg.DonorBundle)
if($src.Name -notlike $StdCfg.DonorBundleLike){throw 'bundle mismatch'}
. "$StdLib\Common.ps1"
. "$StdLib\Localization.ps1"
. "$StdLib\Own.ps1"
. "$StdLib\BaseMods.ps1"
# merge build: edits of the base mods first, the vehicle's additive stages append to them
$StdBase=Import-BaseMods -Apply:(!$StdCfg.BaseAlreadyMerged)
# stages in the order of vehicle.ps1, each dot-sourced at this level (a for statement opens no scope) so they share one scope like the old single script
for($StdI=0;$StdI -lt $StdCfg.Stages.Count;$StdI++){"== stage $($StdCfg.Stages[$StdI])";. "$StdCarDir\stages\$($StdCfg.Stages[$StdI])"}
$StdMs=$proj.ModSettings;"mod details before: title=$($StdMs.Title) version=$($StdMs.Version) category=$($StdMs.Category)"
$StdMs.Title=$StdCfg.ModTitle;$StdMs.Category=$StdCfg.ModCategory;$StdMs.Version=$Ver;$StdMs.Description=$StdCfg.ModDescription
if($StdBase.Files.Count){$StdMs.Description+=" Merged with: "+(($StdBase.Files|%{Split-Path ($_.Split("`t")[0]) -Leaf}) -join ', ')+'. Load those mods before this one.'
 # what a base mod keeps to itself but the vehicle also changes: the later mod (the vehicle) wins there
 $StdCf=@();foreach($StdL in $StdBase.Left){$StdK,$StdN,$StdP=$StdL.Split("`t")
  $StdHit=switch($StdK){'Ebx'{$q=$am.GetEbxEntry($StdN);$q -and ($q.IsAdded -or $q.HasModifiedData)}'Res'{$q=$am.GetResEntry($StdN);$q -and ($q.IsAdded -or $q.HasModifiedData)}'Chunk'{$q=$am.GetChunkEntry([guid]$StdN);$q -and ($q.IsAdded -or $q.HasModifiedData)}}
  if($StdHit){$StdCf+=$StdL}}
 @($StdBase.Files)+@('--- not mergeable, the vehicle wins:')+$StdCf|Set-Content "$dir\v$StdTag-basemods.txt" -Encoding UTF8
 "base mods $($StdBase.Files.Count): stock edits merged $($StdBase.Edited), not mergeable overlaps $($StdCf.Count)"
 if($StdCf.Count -and !$StdCfg.BaseOverlapOk){throw "base mods: $($StdCf.Count) assets changed by both and not mergeable, see v$StdTag-basemods.txt"}}
"mod details: $($StdMs.Title) $($StdMs.Version) [$($StdMs.Category)] author kept"
$proj.Save("$dir\v$StdTag.fbproject",$false)

try{$proj.WriteToMod("$dir\v$StdTag.fbmod",$proj.ModSettings,$false,[Threading.CancellationToken]::None)}catch{$_.Exception.InnerException.ToString();throw}

# verify written .fbmod EBX serialization matches in-memory object counts and has zero Sound Null PointerRefs
$StdFmod=[Frosty.Core.Mod.FrostyMod]::new("$dir\v$StdTag.fbmod")
$StdRead=([FrostySdk.IO.EbxReader].GetMethods()|?{$_.Name -eq 'ReadAsset' -and $_.IsGenericMethod})[0].MakeGenericMethod([FrostySdk.IO.EbxAsset])
$StdChecked=0
$StdCreditVehicle=$null
$StdCreditCategories=$null
foreach($StdR in $StdFmod.Resources){
 if("$($StdR.Type)" -ne 'Ebx' -or $StdR.Name -like 'localization/*'){continue}
 $StdRaw=$StdFmod.GetResourceData($StdR);if(!$StdRaw){continue}
 $StdChecked++
 $StdCr=[FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($StdRaw))
 $StdDec=$StdCr.Read();$StdCr.Dispose()
 $StdEr=[FrostySdk.IO.EbxReader]::CreateReader([IO.MemoryStream]::new($StdDec),$am.fs,$true)
 $StdModA=$StdRead.Invoke($StdEr,@())
 if($StdR.Name -eq $StdCfg.Asset){$StdCreditVehicle=$StdModA}
 if($StdR.Name -eq 'Persistence/StatCategories/VehicleCategories'){$StdCreditCategories=$StdModA}
 $StdModObjs=@($StdModA.Objects)
 $StdMemA=$am.GetEbx($StdR.Name)
 if($StdMemA -and $StdModObjs.Count -ne @($StdMemA.Objects).Count){throw "fbmod object drop in $($StdR.Name): mem=$(@($StdMemA.Objects).Count) mod=$($StdModObjs.Count)"}
 if($StdR.Name -like 'Sound/*'){
  foreach($StdO in $StdModObjs){
   $StdTn=$StdO.GetType().Name
   if($StdTn -eq 'SoundGraphData'){for($StdNi=0;$StdNi -lt $StdO.Nodes.Count;$StdNi++){if($StdO.Nodes[$StdNi].Type -eq 'Null'){throw "fbmod Null SoundGraphData.Nodes[$StdNi] in $($StdR.Name)"}}}
   elseif($StdTn -in 'ReceiveNodeData','SendNodeData','MixerNodeData'){for($StdNi=0;$StdNi -lt $StdO.Entries.Count;$StdNi++){if($StdO.Entries[$StdNi].Type -eq 'Null'){throw "fbmod Null $StdTn.Entries[$StdNi] in $($StdR.Name)"}}}
   elseif($StdTn -eq 'WaveSwitcherNodeData'){for($StdNi=0;$StdNi -lt $StdO.Waves.Count;$StdNi++){if($StdO.Waves[$StdNi].Type -eq 'Null'){throw "fbmod Null WaveSwitcherNodeData.Waves[$StdNi] in $($StdR.Name)"}}}
  }
 }
}
if($StdFmod -is [IDisposable]){$StdFmod.Dispose()}
. "$StdLib\VehicleCredit.ps1"
Assert-VehicleCredit $StdCreditVehicle $StdCreditCategories ($StdCfg.Asset -split '/')[-1]
"verified fbmod: $StdChecked Ebx serialized intact, 0 Sound Null refs"
