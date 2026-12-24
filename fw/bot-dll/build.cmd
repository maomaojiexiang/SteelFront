@echo off
cd /d "%~dp0"
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul
rc /nologo steelbots.rc || exit /b 1
cl /nologo /O2 /W3 /MT /LD steelbots.c steelbots.res /link /DEF:dsound.def /OUT:dsound.dll psapi.lib /GUARD:CF /Brepro || exit /b 1
if "%1"=="test" (
 if not exist test mkdir test
 cl /nologo /O2 /MT /LD /DSELFTEST /Fotest\ steelbots.c /link /DEF:dsound.def /OUT:test\dsound.dll psapi.lib || exit /b 1
 cl /nologo /MT /LD /Fotest\ fakebot.c /link /OUT:test\bot-ok.dll || exit /b 1
 cl /nologo /MT /LD /DOTHER /Fotest\ fakebot.c /link /OUT:test\bot-other.dll || exit /b 1
 cl /nologo /MT /Fotest\ host.c /link /OUT:test\host.exe || exit /b 1
)
