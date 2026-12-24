# 看护启动 v2：起游戏后等 8 秒，挑出仍活着的那个 BF1OFFLINE 进程（父进程是 stub，会 4 秒退出），再盯它
param([Parameter(Mandatory=$true)][string]$Ver,[Parameter(Mandatory=$true)][string]$Root)
$tag=$Ver -replace '^0\.',''
$dir="$Root\T3457"; $log="$dir\logs"; New-Item -ItemType Directory -Path $log -Force | Out-Null
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss'
$out="$log\v$tag-$stamp.txt"
$pack=(Get-Content "$Root\v$tag-pack.txt" -First 1).Trim()
"ver $Ver" | Out-File $out -Encoding utf8
"pack $pack" | Out-File $out -Append -Encoding utf8
"start $(Get-Date -Format 'HH:mm:ss')" | Out-File $out -Append -Encoding utf8

$before=@(Get-ChildItem "$env:LOCALAPPDATA\CrashDumps" -Filter *.dmp -ErrorAction SilentlyContinue | %{$_.Name})
& powershell -NoProfile -ExecutionPolicy Bypass -File "$Root\fw\Launch.ps1" -Ver $Ver *>&1 | Out-File $out -Append -Encoding utf8

# 等真进程出现并稳定
$pid0=$null
for($i=0;$i -lt 12;$i++){
  Start-Sleep -Seconds 1
  $c=@(Get-Process BF1OFFLINE -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending)
  if($c.Count -gt 0){$pid0=$c[0].Id}
}
if(!$pid0){"NOT RUNNING after launch" | Out-File $out -Append -Encoding utf8; exit 1}
"pid $pid0" | Out-File $out -Append -Encoding utf8

$t0=Get-Date
while($true){
  Start-Sleep -Seconds 3
  if(!(Get-Process -Id $pid0 -ErrorAction SilentlyContinue)){break}
}
$sec=[int]((Get-Date)-$t0).TotalSeconds
"gone after ${sec}s at $(Get-Date -Format 'HH:mm:ss')" | Out-File $out -Append -Encoding utf8
$after=@(Get-ChildItem "$env:LOCALAPPDATA\CrashDumps" -Filter *.dmp -ErrorAction SilentlyContinue | %{$_.Name})
$new=@($after | ?{$before -notcontains $_})
"new dumps $($new.Count)" | Out-File $out -Append -Encoding utf8
$new | %{"  $_" | Out-File $out -Append -Encoding utf8}
"log $out" | Write-Host
