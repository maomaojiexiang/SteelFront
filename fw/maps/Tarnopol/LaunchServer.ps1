# Dedicated server mode of BF1BOT v0.5.1 with one of our packs. -Role Server: windowless host; -Role Join: the game connects to it.
# The bot's own UseDedicatedServer=1 starts "<exe> -server" without -dataPath, so the pack is passed here by hand. -Client.ServerIp goes before -dataPath.
param([Parameter(Mandatory=$true)][string]$Ver,[ValidateSet('Server','Join')][string]$Role='Server',[string]$Ip='127.0.0.1:25200')
$ErrorActionPreference='Stop'
$g=(Get-Item $PSScriptRoot).Parent.Parent.Parent.FullName
$d=Get-Content "$g\v$($Ver -replace '^0\.','')-pack.txt" -First 1
if($d -notmatch ('^'+[regex]::Escape($env:STEEL_GAME)+'\\ModData\\[A-Za-z0-9]+_\d{8}_\d{6}$') -or !(Test-Path "$d\Patch\mods.json")){throw 'pack'}
if($Ip -notmatch '^\d{1,3}(\.\d{1,3}){3}:\d{2,5}$'){throw 'ip'}
$dp='-dataPath "ModData/'+(Split-Path $d -Leaf)+'"'
$run=@(Get-CimInstance Win32_Process -Filter "Name='bf1_no_drm.exe' or Name='bf1.exe'")
$srv=@($run|?{$_.CommandLine -match '\s-server(\s|$)'});$cli=@($run|?{$_.CommandLine -notmatch '\s-server(\s|$)'})
if($Role -eq 'Server'){if($run.Count){throw 'game or server already running'};$a="-server $dp"}
else{if($cli.Count){throw 'game already running'}
 if($Ip -like '127.0.0.1:*'){if(!$srv.Count){throw 'start the server first'};if($srv[0].CommandLine -notlike "*$(Split-Path $d -Leaf)*"){throw 'server runs another pack'}}
 $a="-Client.ServerIp $Ip $dp"}
if(!$env:ALLUSERSPROFILE){$env:ALLUSERSPROFILE=[Environment]::GetFolderPath('CommonApplicationData')}
foreach($n in 'TEMP','TMP'){$v=[Environment]::GetEnvironmentVariable($n,'User');if($v){[Environment]::SetEnvironmentVariable($n,$v,'Process')}}
# On a server the game shows the Windows computer name, not config.txt Name. GetComputerName answers with this variable when it is set; only the started game sees it.
if($Role -eq 'Join'){$m=Get-Content "$env:STEEL_GAME\config.txt" -Encoding UTF8|Select-String '^\s*Name\s*=\s*([A-Za-z0-9_-]{1,15})\s*$'|Select-Object -First 1
 if($m){[Environment]::SetEnvironmentVariable('_CLUSTER_NETWORK_NAME_',$m.Matches[0].Groups[1].Value,'Process')}else{Write-Warning 'config.txt Name must be 1-15 letters, digits, _ or -; the computer name will be shown'}}
Start-Process -FilePath "$env:STEEL_GAME\bf1_no_drm.exe" -WorkingDirectory "$env:STEEL_GAME" -ArgumentList $a -PassThru|Select-Object Id,ProcessName
