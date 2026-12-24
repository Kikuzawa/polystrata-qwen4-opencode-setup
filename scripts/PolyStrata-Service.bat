@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul
title PolyStrata service

set "TERM=C:\Users\Kikuzen\PolyStrata\terminal"
set "PY=%TERM%\.venv\Scripts\python.exe"
set "XL=%TERM%\strata-qwen4-q2kxl.json"
set "XS=%TERM%\strata-qwen4-ud-iq2_xs.json"

:menu
cls
echo ============================================
echo   PolyStrata dual servers
echo   XL: 127.0.0.1:8080   XS: 127.0.0.1:8081
echo ============================================
echo   1. Start XL  (port 8080, 64k)
echo   2. Start XS  (port 8081, 32k)
echo   3. Stop XL
echo   4. Stop XS
echo   5. Stop both
echo   6. Status (both ports)
echo   7. Switch  (stop running, start the other one)
echo   0. Exit
echo ============================================
set "choice="
set /p choice=Choice: || exit /b 0
if "%choice%"=="1" goto start_xl
if "%choice%"=="2" goto start_xs
if "%choice%"=="3" goto stop_xl
if "%choice%"=="4" goto stop_xs
if "%choice%"=="5" goto stop_both
if "%choice%"=="6" goto status
if "%choice%"=="7" goto switch
if "%choice%"=="0" exit /b 0
goto menu

:start_xl
call :isrunning 8080
if "!RUNNING!"=="1" (
    echo.
    echo XL server is already running on port 8080. Stop it first ^(option 3^).
    pause
    goto menu
)
echo Starting XL (64k) on port 8080...
pushd "%TERM%"
start "PolyStrata XL" /min "%PY%" "%TERM%\serve\server.py" --engine strata --config "%XL%" --port 8080
popd
timeout /t 3 /nobreak >nul
pause
goto menu

:start_xs
call :isrunning 8081
if "!RUNNING!"=="1" (
    echo.
    echo XS server is already running on port 8081. Stop it first ^(option 4^).
    pause
    goto menu
)
rem Guard: two 35B models do not fit in 6 GB of VRAM.
rem If XL is listening on 8080, refuse to start XS next to it.
call :isrunning 8080
if "!RUNNING!"=="1" (
    echo.
    echo WARNING: XL server is running and holds the VRAM.
    echo Two 35B models do not fit in 6 GB. Use option 7 ^(Switch^) or stop XL first ^(option 3^).
    pause
    goto menu
)
echo Starting XS (32k) on port 8081...
pushd "%TERM%"
start "PolyStrata XS" /min "%PY%" "%TERM%\serve\server.py" --engine strata --config "%XS%" --port 8081
popd
timeout /t 3 /nobreak >nul
pause
goto menu

:stop_xl
call :stopport 8080
if not defined STOPPED echo XL server ^(8080^) is not running.
timeout /t 2 /nobreak >nul
pause
goto menu

:stop_xs
call :stopport 8081
if not defined STOPPED echo XS server ^(8081^) is not running.
timeout /t 2 /nobreak >nul
pause
goto menu

:stop_both
call :stopport 8080
call :stopport 8081
if not defined STOPPED echo No servers are running.
timeout /t 2 /nobreak >nul
pause
goto menu

:switch
call :isrunning 8080
if "!RUNNING!"=="1" goto switch_to_xs
call :isrunning 8081
if "!RUNNING!"=="1" goto switch_to_xl
echo.
echo No server is running. Starting XL...
echo.
goto start_xl

:switch_to_xs
echo Switching: stopping XL ^(8080^), then starting XS ^(8081^)...
call :stopport 8080
call :waitfree 8080
call :start_xs_noguard
goto after_switch

:switch_to_xl
echo Switching: stopping XS ^(8081^), then starting XL ^(8080^)...
call :stopport 8081
call :waitfree 8081
call :start_xl_noguard
goto after_switch

:after_switch
echo.
echo Switch done. Model loading takes 1-3 minutes; check with option 6.
pause
goto menu

:status
call :isrunning 8080
if "!RUNNING!"=="1" (
    echo.
    echo XL  server: running, port 8080, PID=!RUNPID!:
    powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter 'ProcessId=!RUNPID!' | Select-Object -ExpandProperty CommandLine"
) else (
    echo.
    echo XL  server: stopped, port 8080 is free.
)
call :isrunning 8081
if "!RUNNING!"=="1" (
    echo.
    echo XS  server: running, port 8081, PID=!RUNPID!:
    powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter 'ProcessId=!RUNPID!' | Select-Object -ExpandProperty CommandLine"
) else (
    echo.
    echo XS  server: stopped, port 8081 is free.
)
echo.
pause
goto menu

rem --- helpers ---
rem %1 = port; sets RUNNING (0/1) and RUNPID
:isrunning
set "RUNNING=0"
set "RUNPID="
for /f "tokens=5" %%p in ('netstat -aon ^| findstr /c:":%~1 " ^| findstr /c:"LISTENING"') do (
    set "RUNNING=1"
    set "RUNPID=%%p"
)
exit /b 0

rem %1 = port; sets STOPPED=1 if something was killed; /T kills the engine child too
:stopport
set "STOPPED="
for /f "tokens=5" %%p in ('netstat -aon ^| findstr /c:":%~1 " ^| findstr /c:"LISTENING"') do (
    echo Stopping PID %%p on port %~1 ...
    taskkill /F /T /PID %%p >nul 2>&1
    set "STOPPED=1"
)
exit /b 0

rem %1 = port; waits until the port is free (max ~60 s)
:waitfree
set /a WAITS=0
:waitfree_loop
call :isrunning %1
if not "!RUNNING!"=="1" exit /b 0
set /a WAITS+=1
if !WAITS! GEQ 30 (
    echo WARNING: port %1 is still busy after 60 s.
    exit /b 0
)
ping -n 3 127.0.0.1 >nul
goto waitfree_loop

rem Start XL without the guards (used by Switch)
:start_xl_noguard
echo Starting XL (64k) on port 8080...
pushd "%TERM%"
start "PolyStrata XL" /min "%PY%" "%TERM%\serve\server.py" --engine strata --config "%XL%" --port 8080
popd
exit /b 0

rem Start XS without the guards (used by Switch)
:start_xs_noguard
echo Starting XS (32k) on port 8081...
pushd "%TERM%"
start "PolyStrata XS" /min "%PY%" "%TERM%\serve\server.py" --engine strata --config "%XS%" --port 8081
popd
exit /b 0
