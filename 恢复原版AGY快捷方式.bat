@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0恢复原版AGY快捷方式.ps1"
echo.
echo 已恢复原版 Antigravity 快捷方式。
pause
