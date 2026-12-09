$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$srcDir = Join-Path $root "src"
$distDir = Join-Path $root "dist"
if (-not (Test-Path $distDir)) {
    New-Item -ItemType Directory -Path $distDir | Out-Null
}

$fx = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319"
$csc = Join-Path $fx "csc.exe"
if (-not (Test-Path $csc)) {
    throw "Compiler not found: $csc"
}

$outExe = Join-Path $distDir "agy-seasons-overlay.exe"
$sources = Get-ChildItem $srcDir -Filter "*.cs" | ForEach-Object { $_.FullName }

$args = @(
    "/nologo",
    "/codepage:65001",
    "/target:winexe",
    "/platform:x64",
    "/optimize+",
    "/out:$outExe",
    "/r:$fx\WPF\PresentationFramework.dll",
    "/r:$fx\WPF\PresentationCore.dll",
    "/r:$fx\WPF\WindowsBase.dll",
    "/r:$fx\System.Xaml.dll",
    "/r:$fx\System.Windows.Forms.dll",
    "/r:$fx\System.Drawing.dll",
    "/r:$fx\System.Web.Extensions.dll"
) + $sources

& $csc @args
if ($LASTEXITCODE -ne 0) {
    throw "csc.exe failed with exit code $LASTEXITCODE"
}

$info = Get-Item $outExe
Write-Host ("Built: " + $info.FullName + " (" + [math]::Round($info.Length / 1024, 1) + " KB)")
