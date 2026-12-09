@echo off
chcp 65001 >nul
if not "%~1"=="" (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0manage.ps1" %*
    exit /b %errorlevel%
)

:menu
cls
echo ==========================================
echo   Antigravity Seasons Overlay 管理工具
echo ==========================================
echo   1. 启动四季特效 (首次自动编译)
echo   2. 绑定 Antigravity 快捷方式 (随 AGY 同启同退)
echo   3. 恢复原版 Antigravity 快捷方式
echo   4. 停止四季特效
echo   5. 重新编译并运行自检
echo   0. 退出
echo ==========================================
set /p choice=请输入序号 [1-5 / 0]: 

if "%choice%"=="1" (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0manage.ps1" start
    if errorlevel 1 goto done
    exit /b 0
)
if "%choice%"=="2" powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0manage.ps1" bind & goto done
if "%choice%"=="3" powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0manage.ps1" restore & goto done
if "%choice%"=="4" powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0manage.ps1" stop & goto done
if "%choice%"=="5" powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0manage.ps1" test & goto done
if "%choice%"=="0" exit /b 0
goto menu

:done
echo.
pause
