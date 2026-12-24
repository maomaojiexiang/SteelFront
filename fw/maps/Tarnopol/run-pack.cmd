@echo off
cd /d %STEEL_ROOT%
for %%i in (1 2 3) do (
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "fw\maps\Tarnopol\PackOnly.ps1" -Ver %1 -GameDir %STEEL_GAME% > "Tarnopol\last-pack-%%i.log" 2>&1 && goto ok
)
echo PACKFAIL > "Tarnopol\last-pack.done"
exit /b 1
:ok
echo PACKOK > "Tarnopol\last-pack.done"
