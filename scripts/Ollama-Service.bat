@echo off
setlocal
title Ollama Server Control
rem Context window for all models served by this script (default 4096 is too small)
set OLLAMA_CONTEXT_LENGTH=16384
rem Quantized KV cache + flash attention: keeps qwen3.5:4b fully in 6 GB VRAM
set OLLAMA_KV_CACHE_TYPE=q8_0
set OLLAMA_FLASH_ATTENTION=1

:menu
cls
echo ================================
echo   OLLAMA SERVER CONTROL
echo ================================
echo.
tasklist /FI "IMAGENAME eq ollama.exe" 2>NUL | find /I "ollama.exe" >NUL
if %errorlevel%==0 (echo Status: RUNNING) else (echo Status: STOPPED)
echo.
echo  1. Start server
echo  2. Stop server
echo  3. Restart server
echo  4. Show models
echo  5. Exit
echo.
set /p choice="Choose (1-5): "

if "%choice%"=="1" goto start
if "%choice%"=="2" goto stop
if "%choice%"=="3" goto restart
if "%choice%"=="4" goto models
if "%choice%"=="5" exit /b 0
goto menu

:start
tasklist /FI "IMAGENAME eq ollama.exe" 2>NUL | find /I "ollama.exe" >NUL
if not %errorlevel%==0 (
    echo Starting ollama server...
    start "" /MIN ollama serve
    timeout /t 3 /nobreak >NUL
    echo Done.
) else (
    echo Server is already running.
)
pause
goto menu

:stop
echo Stopping ollama...
taskkill /IM ollama.exe /F >NUL 2>&1
taskkill /IM "ollama app.exe" /F >NUL 2>&1
echo Done.
pause
goto menu

:restart
call :stop
timeout /t 2 /nobreak >NUL
call :start
pause
goto menu

:models
ollama list
pause
goto menu