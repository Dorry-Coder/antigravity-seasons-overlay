param(
    [ValidateSet("build", "start", "stop", "bind", "restore", "test")]
    [string]$Action = "start"
)

$ErrorActionPreference = "Stop"

$WinRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$SrcDir = Join-Path $WinRoot "src"
$DistDir = Join-Path $WinRoot "dist"
$BackupDir = Join-Path $WinRoot "backup_shortcuts"
$OutExe = Join-Path $DistDir "agy-seasons-overlay.exe"

function Invoke-Build {
    if (-not (Test-Path $DistDir)) {
        New-Item -ItemType Directory -Path $DistDir | Out-Null
    }
    $fx = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319"
    $csc = Join-Path $fx "csc.exe"
    if (-not (Test-Path $csc)) {
        throw "Compiler not found: $csc"
    }
    $sources = Get-ChildItem $SrcDir -Filter "*.cs" | ForEach-Object { $_.FullName }
    $cscArgs = @(
        "/nologo",
        "/codepage:65001",
        "/target:winexe",
        "/platform:x64",
        "/optimize+",
        "/out:$OutExe",
        "/r:$fx\WPF\PresentationFramework.dll",
        "/r:$fx\WPF\PresentationCore.dll",
        "/r:$fx\WPF\WindowsBase.dll",
        "/r:$fx\System.Xaml.dll",
        "/r:$fx\System.Windows.Forms.dll",
        "/r:$fx\System.Drawing.dll",
        "/r:$fx\System.Web.Extensions.dll"
    ) + $sources

    & $csc @cscArgs
    if ($LASTEXITCODE -ne 0) {
        throw "csc.exe failed with exit code $LASTEXITCODE"
    }
    $info = Get-Item $OutExe
    Write-Host ("Built: " + $info.FullName + " (" + [math]::Round($info.Length / 1024, 1) + " KB)")
}

function Get-ShortcutEntries {
    $desktopDir = [Environment]::GetFolderPath("Desktop")
    return @(
        @{ Name = "Desktop.lnk"; Path = (Join-Path $desktopDir "Antigravity.lnk") },
        @{ Name = "StartMenu.lnk"; Path = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Antigravity.lnk" },
        @{ Name = "TaskBar.lnk"; Path = "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar\Antigravity.lnk" }
    )
}

function Resolve-AgyExe($ws, $lnkPath, $backupPath) {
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
    foreach ($fb in @(
        (Join-Path $env:LOCALAPPDATA "Programs\antigravity\Antigravity.exe"),
        (Join-Path $env:ProgramFiles "Antigravity\Antigravity.exe")
    )) {
        if ($fb -and (Test-Path $fb)) {
            return $fb
        }
    }
    return $null
}

switch ($Action) {
    "build" {
        Invoke-Build
    }
    "start" {
        if (-not (Test-Path $OutExe)) {
            Invoke-Build
        }
        Start-Process -FilePath $OutExe
    }
    "stop" {
        Stop-Process -Name "agy-seasons-overlay" -Force -ErrorAction SilentlyContinue
        Write-Host "Stopped agy-seasons-overlay."
    }
    "bind" {
        if (-not (Test-Path $OutExe)) {
            Invoke-Build
        }
        if (-not (Test-Path $BackupDir)) {
            New-Item -ItemType Directory -Path $BackupDir | Out-Null
        }
        $ws = New-Object -ComObject WScript.Shell
        $boundCount = 0
        foreach ($item in (Get-ShortcutEntries)) {
            $lnkPath = $item.Path
            if (-not (Test-Path $lnkPath)) { continue }
            $backupPath = Join-Path $BackupDir $item.Name
            $agyExe = Resolve-AgyExe $ws $lnkPath $backupPath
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
            $sc.TargetPath = $OutExe
            $sc.Arguments = "--launch-agy=`"$agyExe`""
            $sc.IconLocation = $origIcon
            $sc.WorkingDirectory = $origWorkDir
            $sc.Save()

            $boundCount++
            Write-Host ("已绑定快捷方式: " + $lnkPath + " -> " + $agyExe)
        }
        if ($boundCount -eq 0) {
            Write-Host "未在桌面 / 开始菜单 / 任务栏检测到 Antigravity.lnk；你仍可以直接双击 windows\start.bat 使用。"
        }
    }
    "restore" {
        $ws = New-Object -ComObject WScript.Shell
        $fallbackAgyExe = Join-Path $env:LOCALAPPDATA "Programs\antigravity\Antigravity.exe"
        foreach ($item in (Get-ShortcutEntries)) {
            $lnkPath = $item.Path
            $backupPath = Join-Path $BackupDir $item.Name
            if (Test-Path $backupPath) {
                Copy-Item -Path $backupPath -Destination $lnkPath -Force
                Write-Host ("已从备份还原: " + $lnkPath)
            }
            elseif (Test-Path $lnkPath) {
                $agyExe = $fallbackAgyExe
                $runningProc = Get-Process -Name "Antigravity" -ErrorAction SilentlyContinue | Select-Object -First 1
                if ($runningProc -and $runningProc.Path -and (Test-Path $runningProc.Path)) {
                    $agyExe = $runningProc.Path
                }
                if (Test-Path $agyExe) {
                    $sc = $ws.CreateShortcut($lnkPath)
                    $sc.TargetPath = $agyExe
                    $sc.Arguments = ""
                    $sc.IconLocation = "$agyExe,0"
                    $sc.WorkingDirectory = Split-Path -Parent $agyExe
                    $sc.Save()
                    Write-Host ("已重置快捷方式目标: " + $lnkPath)
                }
            }
        }
    }
    "test" {
        Invoke-Build
        $tmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("agy-win-test-" + [Guid]::NewGuid().ToString("N"))
        New-Item -ItemType Directory -Path $tmpDir | Out-Null
        try {
            $testLog = Join-Path $tmpDir "self_test.log"
            $p1 = Start-Process -FilePath $OutExe -ArgumentList "--self-test=$testLog" -Wait -PassThru
            if ($p1.ExitCode -ne 0) { throw "Windows self-test failed: $($p1.ExitCode)" }
            Get-Content $testLog -Encoding UTF8

            $smokeDir = Join-Path $tmpDir "smoke"
            $p2 = Start-Process -FilePath $OutExe -ArgumentList "--render-smoke=$smokeDir" -Wait -PassThru
            if ($p2.ExitCode -ne 0) { throw "Windows render-smoke failed: $($p2.ExitCode)" }
            Get-Content (Join-Path $smokeDir "smoke.log") -Encoding UTF8
        }
        finally {
            Remove-Item -Path $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}
