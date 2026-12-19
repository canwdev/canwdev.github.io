@echo off
setlocal enabledelayedexpansion
title Clear Windows Icon Cache

:: ==========================================================
::  Clear Windows icon cache / thumbnail cache
::
::  Usage:
::      Clear-IconCache.bat          icon cache + thumbnail cache
::      Clear-IconCache.bat icon     icon cache only
::
::  Notes:
::      - No administrator rights required (user-level cache).
::      - Explorer is terminated and restarted; desktop flashes
::        for 1-2 seconds and open Explorer windows are closed.
::      - Thumbnails are rebuilt on demand on first browse.
:: ==========================================================

set "CACHE=%LOCALAPPDATA%\Microsoft\Windows\Explorer"
set "LEGACY=%LOCALAPPDATA%\IconCache.db"

:: Win10 1809+ may keep IconCache.db inside the Explorer folder,
:: where the wildcard below already covers it. Avoid double counting.
if exist "%CACHE%\IconCache.db" set "LEGACY="

set "MODE=%~1"
if /i "%MODE%"=="icon" (set "WITH_THUMB=0") else (set "WITH_THUMB=1")

if not exist "%CACHE%\" goto :NODIR

echo ==========================================================
echo   Windows Icon Cache Cleaner
echo ----------------------------------------------------------
if "%WITH_THUMB%"=="1" (
    echo   Target : icon cache + thumbnail cache
) else (
    echo   Target : icon cache only
)
echo   Path   : %CACHE%
echo ==========================================================
echo.

call :MEASURE BEFORE
echo   Before : !BEFORE_N! files, !BEFORE_KB! KB
echo.
echo   Explorer will be restarted. Press Ctrl+C to cancel...
timeout /t 3 /nobreak >nul 2>&1
echo.

:: ---------- stop shell and delete, retry if files are locked ----------
set /a TRY=0
:RETRY
set /a TRY+=1
taskkill /f /im explorer.exe >nul 2>&1
ping -n 2 127.0.0.1 >nul
call :DELFILES
if !FAIL! EQU 0 goto :DELETED
if !TRY! LSS 5 (
    echo   Some files are locked, retry !TRY!/5...
    goto :RETRY
)

:DELETED
call :MEASURE AFTER
set /a FREED=BEFORE_KB-AFTER_KB
if %FREED% LSS 0 set /a FREED=0

:: ---------- bring the shell back ----------
tasklist /fi "imagename eq explorer.exe" 2>nul | find /i "explorer.exe" >nul
if errorlevel 1 start "" explorer.exe
ping -n 3 127.0.0.1 >nul
ie4uinit.exe -show >nul 2>&1

echo   After  : !AFTER_N! files, !AFTER_KB! KB
echo   Freed  : %FREED% KB
echo.
if !FAIL! GTR 0 (
    echo   [WARN] !FAIL! file^(s^) still locked. Reboot to finish.
) else (
    echo   [ OK ] Icon cache cleared, Explorer restarted.
)
goto :END

:: ==========================================================
:: Subroutines
:: ==========================================================

:DELFILES
set /a FAIL=0
for %%f in ("%CACHE%\iconcache*.db") do (
    if exist "%%~ff" (
        attrib -h -r -s "%%~ff" >nul 2>&1
        del /f /q "%%~ff" >nul 2>&1
        if exist "%%~ff" set /a FAIL+=1
    )
)
if defined LEGACY for %%f in ("%LEGACY%") do (
    if exist "%%~ff" (
        attrib -h -r -s "%%~ff" >nul 2>&1
        del /f /q "%%~ff" >nul 2>&1
        if exist "%%~ff" set /a FAIL+=1
    )
)
if "%WITH_THUMB%"=="1" (
    for %%f in ("%CACHE%\thumbcache*.db") do (
        if exist "%%~ff" (
            attrib -h -r -s "%%~ff" >nul 2>&1
            del /f /q "%%~ff" >nul 2>&1
            if exist "%%~ff" set /a FAIL+=1
        )
    )
)
exit /b

:MEASURE
set /a %~1_N=0
set /a %~1_KB=0
for %%f in ("%CACHE%\iconcache*.db") do (
    if exist "%%~ff" (
        set /a %~1_N+=1
        set /a %~1_KB+=%%~zf/1024
    )
)
if defined LEGACY for %%f in ("%LEGACY%") do (
    if exist "%%~ff" (
        set /a %~1_N+=1
        set /a %~1_KB+=%%~zf/1024
    )
)
if "%WITH_THUMB%"=="1" (
    for %%f in ("%CACHE%\thumbcache*.db") do (
        if exist "%%~ff" (
            set /a %~1_N+=1
            set /a %~1_KB+=%%~zf/1024
        )
    )
)
exit /b

:NODIR
echo [ERROR] Cache directory not found:
echo         %CACHE%
echo.
goto :END

:END
echo.
pause >nul
endlocal
