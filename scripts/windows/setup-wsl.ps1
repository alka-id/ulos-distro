# ==============================================================================
# ULOS - WSL2 Builder Setup Script (Windows 11)
# Enables WSL2 if needed and imports Ubuntu 24.04 directly to Drive D:\ (not C:\)
# ==============================================================================
$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ConfFile = Join-Path $ProjectRoot "ulos.conf"

# Read WINDOWS_BUILD_DRIVE and WSL_DISTRO_NAME from ulos.conf
$BuildDrive = "D:"
$WslDistroName = "ULOS-Builder"
if (Test-Path $ConfFile) {
    Get-Content $ConfFile | ForEach-Object {
        if ($_ -match '^WINDOWS_BUILD_DRIVE="([^"]+)"') { $BuildDrive = $Matches[1] }
        if ($_ -match '^WSL_DISTRO_NAME="([^"]+)"') { $WslDistroName = $Matches[1] }
    }
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "     ULOS Builder - Persiapan Lingkungan WSL2 ($BuildDrive)      " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# 1. Check Windows Optional Features for WSL2
$Features = Get-CimInstance Win32_OptionalFeature -Filter "Name='Microsoft-Windows-Subsystem-Linux' OR Name='VirtualMachinePlatform'"
$DisabledFeatures = $Features | Where-Object { $_.InstallState -ne 1 }

if ($DisabledFeatures) {
    Write-Host "`n[Langkah 1] Fitur WSL2 belum aktif di Windows Anda." -ForegroundColor Yellow
    Write-Host "Membuka jendela Administrator untuk mengaktifkan WSL2 & Virtual Machine Platform..." -ForegroundColor Yellow

    $AdminCmd = "dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart; dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart; Write-Host '`nFitur WSL2 berhasil diaktifkan! Silakan RESTART laptop Anda satu kali.' -ForegroundColor Green; Start-Sleep -Seconds 4"
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", $AdminCmd -Wait

    Write-Host "`n[PENTING] Setelah jendela Admin selesai, silakan RESTART Windows Anda 1 kali," -ForegroundColor Magenta
    Write-Host "lalu jalankan kembali skrip run-build.ps1 untuk merakit ISO ULOS secara otomatis!" -ForegroundColor Magenta
    exit 100
}

# Ensure latest WSL kernel/platform is updated
wsl.exe --status *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "[Info] Memasang/memperbarui paket platform WSL2..." -ForegroundColor Cyan
    Start-Process wsl.exe -Verb RunAs -ArgumentList "--update" -Wait
}

# 2. Check if ULOS-Builder WSL2 container already exists on D:\
$ExistingDistros = (wsl.exe --list --quiet 2>$null) -replace "`0", "" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }
if ($ExistingDistros -contains $WslDistroName) {
    Write-Host "[OK] Container WSL2 '$WslDistroName' sudah siap digunakan." -ForegroundColor Green
    exit 0
}

$WslInstallDir = "$BuildDrive\WSL\$WslDistroName"
$IsoOutputDir  = "$BuildDrive\ULOS-ISO"

New-Item -ItemType Directory -Force -Path $WslInstallDir, $IsoOutputDir | Out-Null

Write-Host "`n[Install] Memasang Ubuntu 24.04 LTS langsung ke $WslInstallDir sebagai '$WslDistroName'..." -ForegroundColor Cyan
wsl.exe --install Ubuntu-24.04 --location $WslInstallDir --name $WslDistroName --no-launch
if ($LASTEXITCODE -ne 0) {
    Write-Host "[Fallback] Mencoba unduh image resmi dari releases.ubuntu.com..." -ForegroundColor Yellow
    $CacheDir = "$BuildDrive\WSL\cache"
    New-Item -ItemType Directory -Force -Path $CacheDir | Out-Null
    $LatestWsl = (curl.exe -fsSL https://releases.ubuntu.com/noble/ | Select-String -Pattern 'ubuntu-[0-9.]+-wsl-amd64\.wsl' -AllMatches | ForEach-Object { $_.Matches.Value } | Sort-Object | Select-Object -Last 1)
    $RootfsTar = Join-Path $CacheDir $LatestWsl
    if (-not (Test-Path $RootfsTar)) {
        curl.exe -fL "https://releases.ubuntu.com/noble/$LatestWsl" -o $RootfsTar
        if ($LASTEXITCODE -ne 0) { throw "Gagal mengunduh $LatestWsl" }
    }
    wsl.exe --import $WslDistroName $WslInstallDir $RootfsTar --version 2
    if ($LASTEXITCODE -ne 0) { throw "Gagal mengimpor $WslDistroName ke $WslInstallDir" }
}

Write-Host "[OK] Lingkungan build WSL2 '$WslDistroName' berhasil dibuat di $WslInstallDir!" -ForegroundColor Green
