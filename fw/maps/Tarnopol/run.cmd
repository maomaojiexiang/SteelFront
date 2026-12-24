@echo off
cd /d %STEEL_ROOT%
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "fw\maps\Tarnopol\Build.ps1" %* > "Tarnopol\last-run.log" 2>&1
echo EXIT %errorlevel% >> "Tarnopol\last-run.log"
