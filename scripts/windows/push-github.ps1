# ==============================================================================
# ULOS / HedgehogOS - Git Push Helper from Windows via WSL2
# Safely pushes committed changes on branch 'main' to GitHub.
# ==============================================================================
$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ConfFile    = Join-Path $ProjectRoot "ulos.conf"
$WslDistroName = "ULOS-Builder"
if (Test-Path $ConfFile) {
    Get-Content $ConfFile | ForEach-Object {
        if ($_ -match '^WSL_DISTRO_NAME="([^"]+)"') { $WslDistroName = $Matches[1] }
    }
}

$WslRoot = (wsl.exe -d $WslDistroName -u root -- wslpath -a ($ProjectRoot -replace '\\', '/')).Trim()

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "        ULOS / HedgehogOS — Upload ke GitHub (Push)       " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "Tips: Jika diminta 'Password' oleh GitHub HTTPS," -ForegroundColor Yellow
Write-Host "      masukkan GitHub Personal Access Token (PAT), bukan password login biasa." -ForegroundColor Yellow
Write-Host ""

# Verify remote and commit without hijacking stdin so GitHub HTTPS prompt works interactively
$CheckCmd = "set -euo pipefail; git config --global --add safe.directory '$WslRoot'; cd '$WslRoot'; git remote get-url origin >/dev/null && git rev-parse --verify HEAD >/dev/null"
& wsl.exe -d $WslDistroName -u root -- bash -c $CheckCmd
if ($LASTEXITCODE -ne 0) {
    Write-Host "[Error] Remote 'origin' atau commit awal belum siap. Jalankan .\scripts\windows\setup-github.ps1 terlebih dahulu." -ForegroundColor Red
    exit 1
}

& wsl.exe -d $WslDistroName -u root -- bash -c "cd '$WslRoot' && git push -u origin main"

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n[OK] Berhasil di-upload ke GitHub!" -ForegroundColor Green
} else {
    Write-Host "`n[Info] Jika login gagal, Anda juga dapat memakai GitHub Desktop di Windows dan arahkan ke folder:" -ForegroundColor Yellow
    Write-Host "       $ProjectRoot" -ForegroundColor White
}
