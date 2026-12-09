@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0绑定AGY快捷方式.ps1"
echo.
pause
