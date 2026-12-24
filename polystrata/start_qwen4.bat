@echo off
title Qwen4-35B-A3B (PolyStrata)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0start_qwen4.ps1" %*
if errorlevel 1 pause
