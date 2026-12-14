param(
    [switch]$NoLaunch
)

$ErrorActionPreference = "Stop"
$BundleDir = Split-Path -Parent $MyInvocation.MyCommand.Path

$OpenDeckDir = Join-Path $env:LOCALAPPDATA "OpenDeck"
$OpenDeckExe = Join-Path $OpenDeckDir "opendeck.exe"
$PluginsRoot = Join-Path $env:APPDATA "opendeck\plugins"

$SrcExe = Join-Path $BundleDir "opendeck.exe"
$SrcPluginsDir = Join-Path $BundleDir "plugins"

if (-not (Test-Path -LiteralPath $SrcExe)) {
    throw "opendeck.exe not found next to install.ps1 ($SrcExe)"
}

Write-Host "[1/4] Stopping running OpenDeck processes..." -ForegroundColor Cyan
Get-Process -Name "opendeck", "opendeck-akp05-win", "opendeck-youtube-background-win", "opendeck-starterpack" -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 600

Write-Host "[2/4] Installing opendeck.exe..." -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $OpenDeckDir | Out-Null
$OrigBackup = "$OpenDeckExe.orig.bak"
if ((Test-Path -LiteralPath $OpenDeckExe) -and -not (Test-Path -LiteralPath $OrigBackup)) {
    Copy-Item -LiteralPath $OpenDeckExe -Destination $OrigBackup -Force
    Write-Host "  Saved original backup to $OrigBackup"
}

$copied = $false
for ($i = 0; $i -lt 20; $i++) {
    try {
        Copy-Item -LiteralPath $SrcExe -Destination $OpenDeckExe -Force -ErrorAction Stop
        $copied = $true
        break
    } catch {
        Start-Sleep -Milliseconds 500
    }
}
if (-not $copied) {
    throw "Failed to overwrite $OpenDeckExe (file locked)"
}

Write-Host "[3/4] Installing plugins..." -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $PluginsRoot | Out-Null
if (Test-Path -LiteralPath $SrcPluginsDir) {
    Get-ChildItem -LiteralPath $SrcPluginsDir -Directory | ForEach-Object {
        $destPlugin = Join-Path $PluginsRoot $_.Name
        New-Item -ItemType Directory -Force -Path $destPlugin | Out-Null
        # Copy files recursively without deleting user config files (e.g. config.toml)
        Copy-Item -Path (Join-Path $_.FullName "*") -Destination $destPlugin -Recurse -Force
        Write-Host "  Updated plugin: $($_.Name)"
    }
}

if (-not $NoLaunch) {
    Write-Host "[4/4] Launching OpenDeck..." -ForegroundColor Cyan
    Start-Process -FilePath $OpenDeckExe
}

Write-Host "Done! Installed custom OpenDeck build." -ForegroundColor Green
