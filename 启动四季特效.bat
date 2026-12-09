@echo off
chcp 65001 >nul
if not exist "%~dp0dist\agy-seasons-overlay.exe" (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build.ps1"
    if errorlevel 1 (
        echo 编译失败，请检查上方错误信息。
        pause
        exit /b 1
    )
)
start "" "%~dp0dist\agy-seasons-overlay.exe"
