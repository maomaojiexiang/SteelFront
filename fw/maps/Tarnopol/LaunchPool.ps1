# TEST: larger model streaming pool. starts the offline game on the pack of one version: Launch.ps1 -Ver 0.77
param([Parameter(Mandatory=$true)][string]$Ver)
$d=Get-Content "$(Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent)\v$($Ver -replace '^0\.','')-pack.txt" -First 1;
if($d -notmatch '^.+\\ModData\\[A-Za-z0-9]+_\d{8}_\d{6}$' -or !(Test-Path "$d\Patch\mods.json")){throw "pack"};
if(Get-Process bf1,bf1Trial,BF1OFFLINE,bf1_no_drm -ErrorAction SilentlyContinue){throw 'running'};
if(!$env:ALLUSERSPROFILE){$env:ALLUSERSPROFILE=[Environment]::GetFolderPath('CommonApplicationData')};
foreach($name in @('TEMP','TMP')){$value=[Environment]::GetEnvironmentVariable($name,'User');
if($value){[Environment]::SetEnvironmentVariable($name,$value,'Process')}};
Start-Process -FilePath "$env:STEEL_GAME\bf1_no_drm.exe" -WorkingDirectory "$env:STEEL_GAME" -ArgumentList ('-dataPath "ModData/'+(Split-Path $d -Leaf)+'" -MeshStreaming.OverridePoolSizes true -MeshStreaming.PoolSize 600000') -WindowStyle Normal -PassThru |Select-Object Id,ProcessName

