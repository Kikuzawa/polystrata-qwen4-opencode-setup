@echo off
title Qwen4 stop
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0stop_qwen4.ps1" %*
