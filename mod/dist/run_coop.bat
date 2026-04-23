@echo off
REM Portable coop launcher. Works both:
REM   - next to install.bat (pre-install, redirects into game\)
REM   - inside the game\ subfolder (post-install, launches directly)
if exist "%~dp0dice a million.exe" (
    set "TARGET=%~dp0"
) else if exist "%~dp0game\dice a million.exe" (
    set "TARGET=%~dp0game\"
) else (
    echo.
    echo ERROR: dice a million.exe not found.
    echo Did you run install.bat yet?
    echo.
    pause
    exit /b 1
)
cd /d "%TARGET%"
set SteamAppId=3430340
set SteamGameId=3430340
start "Dice A Million (Co-op)" "dice a million.exe"
