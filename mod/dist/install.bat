@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul
title Dice A Million Coop - Installer

echo ================================================
echo   Dice A Million CO-OP installer
echo ================================================
echo.

set "HERE=%~dp0"
set "COOP=%HERE%game"

REM Find the Steam install of Dice A Million.
REM Use call to sub-routine to avoid cmd getting confused by parens in "Program Files (x86)".
set "GAME="
call :try "C:\Program Files (x86)\Steam\steamapps\common\Dice A Million"
call :try "C:\Program Files\Steam\steamapps\common\Dice A Million"
call :try "D:\Steam\steamapps\common\Dice A Million"
call :try "D:\SteamLibrary\steamapps\common\Dice A Million"
call :try "E:\Steam\steamapps\common\Dice A Million"
call :try "E:\SteamLibrary\steamapps\common\Dice A Million"
call :try "F:\Steam\steamapps\common\Dice A Million"
call :try "F:\SteamLibrary\steamapps\common\Dice A Million"
goto :after_probe

:try
if defined GAME goto :eof
if exist "%~1\data.win" set "GAME=%~1"
goto :eof

:after_probe

if not defined GAME (
    echo Auto-detect failed. Enter full path to your Dice A Million folder.
    echo Example: C:\Program Files ^(x86^)\Steam\steamapps\common\Dice A Million
    echo.
    set /p GAME="Path: "
)

if not exist "%GAME%\data.win" (
    echo.
    echo ERROR: no data.win in "%GAME%".
    pause
    exit /b 1
)

echo Game found at: %GAME%
echo Installing to: %COOP%
echo.

if not exist "%COOP%" mkdir "%COOP%"

echo [1/3] Copying game files (this may take ~15 seconds for audio)...
robocopy "%GAME%" "%COOP%" /E /XF data.win /R:1 /W:1 > "%HERE%install_copy.log" 2>&1
set ROBO_ERR=%ERRORLEVEL%
REM robocopy returns 0-7 on success/warnings; 8+ is real error.
if %ROBO_ERR% GEQ 8 (
    echo ERROR: robocopy failed with code %ROBO_ERR%. See install_copy.log for details.
    pause
    exit /b 1
)

echo [2/3] Verifying copy...
if not exist "%COOP%\dice a million.exe" (
    echo ERROR: "dice a million.exe" is missing from "%COOP%" after copy.
    echo See install_copy.log for robocopy output.
    pause
    exit /b 1
)
if not exist "%COOP%\steam_api64.dll" (
    echo ERROR: steam_api64.dll missing after copy.
    pause
    exit /b 1
)

echo [3/3] Applying coop patch...
copy /Y "%HERE%data.win"             "%COOP%\data.win"             >nul || goto :copy_fail
copy /Y "%HERE%steam_appid.txt"      "%COOP%\steam_appid.txt"      >nul || goto :copy_fail
copy /Y "%HERE%run_coop.bat"         "%COOP%\run_coop.bat"         >nul || goto :copy_fail
copy /Y "%HERE%run_coop_debug.bat"   "%COOP%\run_coop_debug.bat"   >nul || goto :copy_fail

echo.
echo ================================================
echo   Done! Launch with:
echo   %COOP%\run_coop.bat
echo   (Steam must be running.)
echo ================================================
echo.
pause
exit /b 0

:copy_fail
echo ERROR: failed to apply patched files.
pause
exit /b 1
