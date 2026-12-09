$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$backupDir = Join-Path $root "backup_shortcuts"
$desktopDir = [Environment]::GetFolderPath("Desktop")
$fallbackAgyExe = Join-Path $env:LOCALAPPDATA "Programs\antigravity\Antigravity.exe"
$ws = New-Object -ComObject WScript.Shell

$shortcuts = @(
    @{ Name = "Desktop.lnk"; Path = (Join-Path $desktopDir "Antigravity.lnk") },
    @{ Name = "StartMenu.lnk"; Path = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Antigravity.lnk" },
    @{ Name = "TaskBar.lnk"; Path = "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar\Antigravity.lnk" }
)

foreach ($item in $shortcuts) {
    $lnkPath = $item.Path
    $backupPath = Join-Path $backupDir $item.Name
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
