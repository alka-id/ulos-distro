# ==============================================================================
# ULOS / HedgehogOS - Git Push Helper from Windows via WSL2
# Saves GitHub credentials securely inside WSL2 (/root/.git-credentials)
# after your first login so future pushes require zero prompts.
# Usage:
#   .\scripts\windows\push-github.ps1
#   .\scripts\windows\push-github.ps1 -ResetLogin
# ==============================================================================
param(
    [switch]$ResetLogin
)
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

if ($ResetLogin) {
    Write-Host "[Info] Menghapus kredensial GitHub tersimpan..." -ForegroundColor Yellow
    & wsl.exe -d $WslDistroName -u root -- rm -f /root/.git-credentials
}

& wsl.exe -d $WslDistroName -u root -- test -s /root/.git-credentials
$HasCreds = ($LASTEXITCODE -eq 0)
if (-not $HasCreds) {
    Write-Host "Login pertama kali: masukkan Username GitHub (alka-id) & Personal Access Token." -ForegroundColor Yellow
    Write-Host "Setelah berhasil 1x, login tersimpan otomatis di WSL2 untuk push berikutnya!" -ForegroundColor Green
    Write-Host ""
}

# Verify remote and commit without hijacking stdin so GitHub HTTPS prompt works interactively
$CheckCmd = "set -euo pipefail; git config --global --add safe.directory '$WslRoot'; git config --global credential.helper store; cd '$WslRoot'; git remote get-url origin >/dev/null && git rev-parse --verify HEAD >/dev/null"
& wsl.exe -d $WslDistroName -u root -- bash -c $CheckCmd
if ($LASTEXITCODE -ne 0) {
    Write-Host "[Error] Remote 'origin' atau commit awal belum siap. Jalankan .\scripts\windows\setup-github.ps1 terlebih dahulu." -ForegroundColor Red
    exit 1
}

& wsl.exe -d $WslDistroName -u root -- bash -c "cd '$WslRoot' && git push -u origin main"
$PushExit = $LASTEXITCODE

if ($PushExit -eq 0) {
    & wsl.exe -d $WslDistroName -u root -- chmod 600 /root/.git-credentials 2>$null
    Write-Host "`n[OK] Berhasil di-upload ke GitHub! (Login tersimpan untuk push berikutnya)." -ForegroundColor Green
} else {
    Write-Host "`n[Info] Jika login gagal, cek ulang Token Anda atau jalankan dengan -ResetLogin." -ForegroundColor Yellow
}
