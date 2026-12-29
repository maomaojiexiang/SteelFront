# Tarnopol 1944 operation mod (map/operation only, no vehicles). Usage: Build.ps1 -Ver 0.8001 [-Probe] [-NoPack]
# operation 7 keeps only Galicia (MP_Valley), 2 attacker battalions, menu factions German Empire / Red Army; in-game teams unchanged unless -Teams
param([Parameter(Mandatory=$true)][string]$Ver,[switch]$NoDetailFac,[switch]$NoSweep,[switch]$NoLiveCount,[switch]$NoSpawnCap,[switch]$NoHeavyCap,[switch]$Dry,[switch]$TestWave,[string]$Pack='',[string]$Header='',[switch]$LoadWait,[switch]$NoMusic,[switch]$FTTest,[switch]$BhTest,[switch]$Maus,[switch]$BhNoInit,[switch]$BhOff,[switch]$BhCamFix,[switch]$BhCarry,[switch]$BhFT,[switch]$BhNoUnlock,[switch]$BhNoReg,[ValidateSet('Full','NoSwap','KeepConn','TrainShell')][string]$BhMode='Full',[switch]$Probe,[switch]$NoPack,[switch]$CheckRaw,[ValidateSet('None','Resave','Clone','CloneKeep','CloneKits','CloneKitsFac','CloneKitsFacLv','CloneKitsGB','CloneKitsGBRes','CloneIcons','GER-BOL','GER-AHU','RUS-BOL','AHU-RUS')][string]$Teams='None',[string]$GameDir="$env:STEEL_GAME")
$ErrorActionPreference='Stop'
$StdRoot=Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent
$StdGameDir=$GameDir
$StdTag=$Ver -replace '^0\.','';if($StdTag -notmatch '^\d+$'){throw "version $Ver"}
$StdLatin1=$true
. "$StdRoot\fw\lib\Bootstrap.ps1"
$ErrorActionPreference='Stop'
# (0.8128) -Pack VehiclePack\v9015.fbmod: the vehicle pack is the base, the map is built on top, fuse_map.py joins both into one file. Without -Pack the map alone is built as before
if($Pack){if(!(Test-Path "$StdRoot\$Pack")){throw "no $Pack"};if(Test-Path "$StdRoot\Tarnopol\v$StdTag.fbmod"){throw "v$StdTag exists"}
 $StdCfg=@{BaseMods=@("$StdRoot\$Pack")};. "$StdRoot\fw\lib\BaseMods.ps1";$pkI=Import-BaseMods -Apply;"pack: base $Pack, stock tables $($pkI.Edited), own ebx $($pkI.Added.Count)"
 $pkS=[IO.File]::OpenRead("$StdRoot\$Pack");$pkR=[Frosty.Core.IO.FrostyModReader]::new($pkS);$null=$pkR.ReadModDetails();$pkC=@($pkR.ReadResources()|?{"$($_.Type)" -eq 'Chunk' -and $_.IsModified -and $_.Name -eq '61e026ba-7c56-120c-326a-c3b9f5014d9b'});if($pkC.Count -ne 1){throw 'pack: icon atlas'}
 $pkB=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($pkR.GetResourceData($pkC[0])))).Read();$pkS.Close();if(!$am.ModifyChunk([guid]$pkC[0].Name,$pkB,$null)){'pack: atlas note'};"pack: icon atlas $($pkB.Length) bytes"}
$opName='Xpack2/Levels/Operation7_BrusilovOffensive'
$lvName='Xpack2/Levels/MP/MP_Valley/MP_Valley/Description'
$op=$am.GetEbx($opName);$r=$op.RootObject
$ft=$r.Team1Faction.GetType()
"factions: "+([Enum]::GetNames($ft) -join ', ')
"before: battalions $($r.BattalionCount) team1 $($r.Team1Faction) team2 $($r.Team2Faction)"
if($Probe){return}
$ger=@([Enum]::GetNames($ft)|?{$_ -match '(?i)FactionGER$'});$red=@([Enum]::GetNames($ft)|?{$_ -match '(?i)Faction(BOL|RED|SOV)'})
if($ger.Count -ne 1 -or $red.Count -ne 1){throw "faction names: ger=$($ger -join ',') red=$($red -join ',')"}
$FacG=[Enum]::Parse($ft,$ger[0]);$FacR=[Enum]::Parse($ft,$red[0])
# keep only the Galicia battle
$bl=$r.GetType().GetProperty('Battles').GetValue($r);$gi=$bl.GetType().GetMethod('get_Item');function BL($i){$x=$gi.Invoke($bl,@($i));"$($x.GetType().GetProperty('LevelName').GetValue($x))"};$b0=BL 0;$b1=BL 1;"battle levels: $b0 | $b1"
if($b0 -notlike '*MP_Valley/MP_Valley' -or $b1 -notlike '*MP_Bridge/MP_Bridge'){throw 'battle order'}
$bl.GetType().GetMethod('RemoveAt').Invoke($bl,@(1))
if($bl.Count -ne 1){throw "battles $($bl.Count)"}
function SetP($o,$n,$v){$o.GetType().GetProperty($n).SetValue($o,$v)}
$T1=if($Teams -like 'GER-*' -or $Teams -in 'AHU-RUS','None','Resave','Clone','CloneKeep','CloneKits','CloneKitsFac','CloneKitsFacLv','CloneKitsGB','CloneKitsGBRes','CloneIcons'){$FacG}else{[Enum]::Parse($ft,'BFFactionId_FactionRUS')};$T2=if($Teams -like '*-BOL' -or $Teams -in 'AHU-RUS','None','Resave','Clone','CloneKeep','CloneKits','CloneKitsFac','CloneKitsFacLv','CloneKitsGB','CloneKitsGBRes','CloneIcons'){$FacR}else{[Enum]::Parse($ft,'BFFactionId_FactionAHU')}
SetP $r 'BattalionCount' ([int]2);SetP $r 'Team1Faction' $T1;SetP $r 'Team2Faction' $T2
$am.ModifyEbx($opName,$op)
$lv=$am.GetEbx($lvName);$n=0
foreach($o in $lv.Objects){if($o.GetType().Name -eq 'VeniceGameplayLevelDescriptionComponent'){SetP $o 'DefaultTeam1Faction' $T1;SetP $o 'DefaultTeam2Faction' $T2;$n++}}
if($n -ne 1){throw "level faction component $n"}
$am.ModifyEbx($lvName,$lv)
. "$StdRoot\fw\lib\Common.ps1"
# (0.8128) an asset the pack already changed comes back from the asset manager as the live object, so a "copy" of it was the original itself
#   (the Soviet team got the German kits). With -Pack such an asset is written out and read back first
if($Pack){function Copy-Ebx($from,$to){
 $copy=$am.GetEbx($from)
 if($am.GetEbxEntry($from).HasModifiedData){$ms9=[IO.MemoryStream]::new();$w9=[FrostySdk.IO.EbxBaseWriter]::CreateWriter($ms9,[FrostySdk.IO.EbxWriteFlags]::None);$w9.WriteAsset($copy)
  $r9=[FrostySdk.IO.EbxReader]::CreateReader([IO.MemoryStream]::new($ms9.ToArray()),$fs,$true);$m9=@($r9.GetType().GetMethods()|?{$_.Name -eq 'ReadAsset'})[0];if($m9.IsGenericMethodDefinition){$m9=$m9.MakeGenericMethod([FrostySdk.IO.EbxAsset])}
  $n9=$m9.Invoke($r9,$null);if([object]::ReferenceEquals($n9.RootObject,$copy.RootObject) -or @($n9.Objects).Count -ne @($copy.Objects).Count){throw "copy of $from"};$copy=$n9;Write-Host "copy of a pack table: $from -> $to"}
 $copy.SetFileGuid([guid]::NewGuid());$copy.RootObject.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),0));$copy.RootObject.Name=$to
 return $copy}}
if($Teams -eq 'Resave'){
 # test (0.8024): read the Galicia team prefab and store it back unchanged, nothing else. Crash = Frosty's writer breaks it.
 $tn='Gameplay/GameModes/Teams/Teams_RUSvsAUH';$te=$am.GetEbx($tn);$n0=@($te.Objects).Count;$am.ModifyEbx($tn,$te)
 $n1=@($am.GetEbx($tn).Objects).Count;if($n1 -ne $n0){throw "resave objects $n0 -> $n1"};"teams: $tn re-saved unchanged ($n0 objects)"
}elseif($Teams -like 'Clone*'){. "$PSScriptRoot\stages\clone.ps1"}elseif($Teams -ne 'None'){. "$PSScriptRoot\stages\teams.ps1"}
# art: strings, operation screens, big map direction
. "$PSScriptRoot\stages\art.ps1"
if($Teams -eq 'CloneIcons'){. "$PSScriptRoot\stages\mapstock.ps1"}
if($Teams -eq 'CloneIcons' -and -not $NoDetailFac){. "$PSScriptRoot\stages\detailfac.ps1"}
if($Teams -eq 'CloneIcons' -and -not $NoMusic){. "$PSScriptRoot\stages\music.ps1"}
if($FTTest){. "$PSScriptRoot\stages\ftspawn.ps1"}   # (0.8055) test: Renault spawners 10/5
. "$PSScriptRoot\stages\tickets.ps1"   # (0.8059) 200 attacker reinforcements per wave
. "$PSScriptRoot\stages\fieldguns.ps1"
if($BhTest){. "$PSScriptRoot\stages\behemoth.ps1"}   # (0.8071 test) attackers get a Char 2C behemoth, 50 tickets per wave   # (0.8060) 9 extra FK96 field guns on the Soviet side
if($FTTest -and -not $NoSweep){. "$PSScriptRoot\stages\sweep.ps1"}   # (0.8126) destroy vehicles left in the old sector
if($Pack){. "$PSScriptRoot\stages\meshpool.ps1"}   # (0.8133) Galicia model streaming pool
if($Pack){. "$PSScriptRoot\stages\packspawn.ps1"}   # (0.8128) our cars instead of the Renault
if($Pack -and $FTTest -and -not $NoSweep -and -not $NoLiveCount){. "$PSScriptRoot\stages\livecount.ps1"}   # (0.8140 test) deploy number counts tanks of earlier sectors
if($Pack -and $FTTest -and -not $NoSweep -and -not $NoLiveCount -and -not $NoSpawnCap){. "$PSScriptRoot\stages\spawncap.ps1"}   # (0.8143 test) spawn points close when a team has 10/5 living tanks
if($Pack -and $FTTest -and -not $NoSweep -and -not $NoLiveCount -and -not $NoSpawnCap -and -not $NoHeavyCap){. "$PSScriptRoot\stages\heavycap.ps1"}   # (0.8145 test) at most 4 living Tigers
if($LoadWait){. "$PSScriptRoot\stages\loadwait.ps1"}   # (0.8050) test: operations loading screen waits   # (0.8043) Galicia EOR music = German theme climax   # (0.8042) detail page: our faction names/icons via widget copies   # bigmap.ps1 (overlay bitmap, 0.8037) did not show
if($Dry){'DRY OK';return}
$chk=$am.GetEbx($opName).RootObject
$cb=$chk.GetType().GetProperty('Battles').GetValue($chk);$c0=$cb.GetType().GetMethod('get_Item').Invoke($cb,@(0))
"after: battles $($cb.Count) ($($c0.GetType().GetProperty('LevelName').GetValue($c0))) battalions $($chk.BattalionCount) team1 $($chk.Team1Faction) team2 $($chk.Team2Faction)"
$dir="$StdRoot\Tarnopol";New-Item -ItemType Directory -Force $dir|Out-Null
$ms=$proj.ModSettings;$ms.Title='Tarnopol 1944 operation';$ms.Category='Gameplay';$ms.Version=$Ver;$ms.Description='Operation Brusilov Offensive reworked as Tarnopol 1944 (test build).'
if(!$Pack){$proj.Save("$dir\v$StdTag.fbproject",$false)}
$pkOut=if($Pack){"$dir\v$StdTag-delta.fbmod"}else{"$dir\v$StdTag.fbmod"}
try{$proj.WriteToMod($pkOut,$ms,$false,[Threading.CancellationToken]::None)}catch{$_.Exception.InnerException.ToString();throw}
if($Pack){$pkPy="$env:STEEL_PYTHON"
 & $pkPy -X utf8 "$PSScriptRoot\fuse_map.py" $StdRoot "$StdRoot\$Pack" $pkOut "$dir\v$StdTag-try.fbmod" $Ver $(if($Header){"$StdRoot\$Header"}else{''});if($LASTEXITCODE){throw 'fuse_map.py'}
 & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\CheckMap.ps1" -File "$dir\v$StdTag-try.fbmod" -Pack "$StdRoot\$Pack" -Delta $pkOut;if($LASTEXITCODE){throw 'CheckMap.ps1'}
 # embed unreadable stock data, bake texts, complete the seat panels, then all release checks (official loader dll included)
 & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\finish\Finish.ps1" -In "$dir\v$StdTag-try.fbmod" -Out "$dir\v$StdTag.fbmod";if($LASTEXITCODE){throw 'Finish.ps1'}
 Remove-Item "$dir\v$StdTag-try.fbmod"}
"mod: $dir\v$StdTag.fbmod"
if($NoPack){return}
# pack in a fresh process (0.8058: in-process packing fails once the build has made many edits; the same fbmod packs fine in a clean process)
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\PackOnly.ps1" -Ver $Ver -GameDir $GameDir
if($LASTEXITCODE -ne 0){throw "PackOnly failed ($LASTEXITCODE)"}
