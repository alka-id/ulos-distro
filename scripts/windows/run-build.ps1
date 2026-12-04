# ==============================================================================
# ULOS - One-Command Windows Build Runner
# Sets up WSL2 if needed and executes build.sh to produce ulos-1.0-amd64.iso
# ==============================================================================
param(
    [switch]$Clean
)
$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$SetupScript = Join-Path $PSScriptRoot "setup-wsl.ps1"
$ConfFile    = Join-Path $ProjectRoot "ulos.conf"

& $SetupScript
if ($LASTEXITCODE -eq 100) {
    exit 0
} elseif ($LASTEXITCODE -ne 0) {
    throw "Persiapan WSL2 gagal dengan kode keluar $LASTEXITCODE"
}

$BuildDrive = "D:"
$WslDistroName = "ULOS-Builder"
if (Test-Path $ConfFile) {
    Get-Content $ConfFile | ForEach-Object {
        if ($_ -match '^WINDOWS_BUILD_DRIVE="([^"]+)"') { $BuildDrive = $Matches[1] }
        if ($_ -match '^WSL_DISTRO_NAME="([^"]+)"') { $WslDistroName = $Matches[1] }
    }
}

$IsoOutputWin = "$BuildDrive\ULOS-ISO"
New-Item -ItemType Directory -Force -Path $IsoOutputWin | Out-Null

# Convert Windows paths (e.g. C:\Users\... and D:\ULOS-ISO) to /mnt/c/... and /mnt/d/...
$WslProjectPath = (wsl.exe -d $WslDistroName -u root -- wslpath -a ($ProjectRoot -replace '\\', '/')).Trim()
$WslOutputPath  = (wsl.exe -d $WslDistroName -u root -- wslpath -a ($IsoOutputWin -replace '\\', '/')).Trim()

$BuildShWin = Join-Path $ProjectRoot "build.sh"
$RawBuildSh = [System.IO.File]::ReadAllText($BuildShWin) -replace "`r`n", "`n"
[System.IO.File]::WriteAllText($BuildShWin, $RawBuildSh, (New-Object System.Text.UTF8Encoding($false)))

$WslArgs = @("-d", $WslDistroName, "-u", "root", "--", "bash", "$WslProjectPath/build.sh", "--output-dir", $WslOutputPath)
if ($Clean) {
    $WslArgs += "--clean"
}

Write-Host "`n[Build] Memulai perakitan ISO ULOS di dalam WSL2 ($WslDistroName)..." -ForegroundColor Cyan
Write-Host "        Output ISO akan disimpan di: $IsoOutputWin`n" -ForegroundColor Cyan

& wsl.exe @WslArgs

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n==========================================================" -ForegroundColor Green
    Write-Host " SELESAI! File ISO ULOS siap dites di: $IsoOutputWin" -ForegroundColor Green
    Write-Host " Jalankan .\scripts\windows\test-vbox.ps1 untuk uji coba di VirtualBox!" -ForegroundColor Green
    Write-Host "==========================================================" -ForegroundColor Green
} else {
    throw "Proses build ISO gagal dengan kode keluar $LASTEXITCODE"
}
