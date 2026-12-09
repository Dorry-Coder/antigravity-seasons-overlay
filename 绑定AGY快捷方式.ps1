$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$overlayExe = Join-Path $root "dist\agy-seasons-overlay.exe"
if (-not (Test-Path $overlayExe)) {
    Write-Host "未检测到已编译的程序，正在为你自动编译..."
    & (Join-Path $root "build.ps1")
}

$desktopDir = [Environment]::GetFolderPath("Desktop")
$shortcuts = @(
    @{ Name = "Desktop.lnk"; Path = (Join-Path $desktopDir "Antigravity.lnk") },
    @{ Name = "StartMenu.lnk"; Path = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Antigravity.lnk" },
    @{ Name = "TaskBar.lnk"; Path = "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar\Antigravity.lnk" }
)

$backupDir = Join-Path $root "backup_shortcuts"
if (-not (Test-Path $backupDir)) {
    New-Item -ItemType Directory -Path $backupDir | Out-Null
}

$ws = New-Object -ComObject WScript.Shell

function Resolve-AgyExePath($lnkPath, $backupPath) {
    foreach ($candidateLnk in @($backupPath, $lnkPath)) {
        if ($candidateLnk -and (Test-Path $candidateLnk)) {
            $sc = $ws.CreateShortcut($candidateLnk)
            if ($sc.TargetPath -and (Test-Path $sc.TargetPath) -and ($sc.TargetPath -notlike "*agy-seasons-overlay.exe")) {
                return $sc.TargetPath
            }
        }
    }

    $runningProc = Get-Process -Name "Antigravity" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($runningProc -and $runningProc.Path -and (Test-Path $runningProc.Path)) {
        return $runningProc.Path
    }

    $fallbacks = @(
        (Join-Path $env:LOCALAPPDATA "Programs\antigravity\Antigravity.exe"),
        (Join-Path $env:ProgramFiles "Antigravity\Antigravity.exe")
    )
    foreach ($fb in $fallbacks) {
        if ($fb -and (Test-Path $fb)) {
            return $fb
        }
    }
    return $null
}

$boundCount = 0
foreach ($item in $shortcuts) {
    $lnkPath = $item.Path
    if (-not (Test-Path $lnkPath)) { continue }

    $backupPath = Join-Path $backupDir $item.Name
    $agyExe = Resolve-AgyExePath $lnkPath $backupPath
    if (-not $agyExe) {
        Write-Warning "未找到 Antigravity.exe，跳过快捷方式: $lnkPath"
        continue
    }

    if (-not (Test-Path $backupPath)) {
        Copy-Item -Path $lnkPath -Destination $backupPath -Force
    }

    $orig = $ws.CreateShortcut($backupPath)
    $origIcon = if ($orig.IconLocation -and $orig.IconLocation -ne ",0") { $orig.IconLocation } else { "$agyExe,0" }
    $origWorkDir = if ($orig.WorkingDirectory) { $orig.WorkingDirectory } else { Split-Path -Parent $agyExe }

    $sc = $ws.CreateShortcut($lnkPath)
    $sc.TargetPath = $overlayExe
    $sc.Arguments = "--launch-agy=`"$agyExe`""
    $sc.IconLocation = $origIcon
    $sc.WorkingDirectory = $origWorkDir
    $sc.Save()

    $boundCount++
    Write-Host ("已绑定快捷方式: " + $lnkPath + " -> " + $agyExe)
}

if ($boundCount -eq 0) {
    Write-Host "未在桌面 / 开始菜单 / 任务栏检测到 Antigravity.lnk 快捷方式；你仍可以直接双击 启动四季特效.bat 使用。"
}
