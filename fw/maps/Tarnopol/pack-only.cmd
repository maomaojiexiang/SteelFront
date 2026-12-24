@echo off
cd /d %STEEL_ROOT%
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "fw\maps\Tarnopol\PackOnly.ps1" -Ver 0.8058 > "Tarnopol\pack-run.log" 2>&1
echo EXIT %errorlevel% >> "Tarnopol\pack-run.log"
