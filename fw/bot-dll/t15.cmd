@echo off
cd /d "%~dp0"
copy /y ..\bot-dll-1.3\bot_code.bin . >nul
call build.cmd test
if errorlevel 1 exit /b 1
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul
cl /nologo /O2 /W3 /MT live15.c /link psapi.lib /OUT:live15.exe || exit /b 1
live15.exe
powershell -NoProfile -ExecutionPolicy Bypass -File runtest.ps1
