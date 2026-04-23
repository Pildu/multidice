@echo off
REM Debug launcher: same as run_coop.bat, but redirects ALL stdout/stderr from the game
REM to coop_log.txt so crash messages and Steamworks debug are captured. Use this when
REM something goes wrong and share coop_log.txt (plus coop_mod.log) when reporting.
if exist "%~dp0dice a million.exe" (
    set "TARGET=%~dp0"
) else if exist "%~dp0game\dice a million.exe" (
    set "TARGET=%~dp0game\"
) else (
    echo.
    echo ERROR: dice a million.exe not found.
    echo Run install.bat first.
    echo.
    pause
    exit /b 1
)
cd /d "%TARGET%"
set SteamAppId=3430340
set SteamGameId=3430340

echo [launcher] cwd = %CD% > coop_log.txt
echo [launcher] SteamAppId=%SteamAppId% >> coop_log.txt
echo [launcher] files: >> coop_log.txt
dir /b >> coop_log.txt
echo. >> coop_log.txt
echo [launcher] starting game at %date% %time% >> coop_log.txt
echo. >> coop_log.txt

"dice a million.exe" >> coop_log.txt 2>&1

echo. >> coop_log.txt
echo [launcher] game closed at %date% %time% >> coop_log.txt
echo.
echo Game closed. Log saved to coop_log.txt. Opening it now...
notepad coop_log.txt
