# ==============================================================================
# ULOS / HedgehogOS - Interactive GitHub & APT Repository Setup Wizard
# Configures Git metadata, updates repo URLs, generates optional GPG signing
# key (kept safely outside Git!), and prepares your initial commit for push.
# ==============================================================================
param(
    [string]$GhUser,
    [string]$RepoName,
    [string]$MaintainerName,
    [string]$MaintainerEmail,
    [switch]$GenerateGpg,
    [switch]$SkipGpg
)
$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ConfFile    = Join-Path $ProjectRoot "ulos.conf"
$ReadmeFile  = Join-Path $ProjectRoot "README.md"
$SysCtrl     = Join-Path $ProjectRoot "packaging\ulos-system\DEBIAN\control"
$ArtCtrl     = Join-Path $ProjectRoot "packaging\ulos-artwork\DEBIAN\control"

$BuildDrive    = "D:"
$WslDistroName = "ULOS-Builder"
if (Test-Path $ConfFile) {
    Get-Content $ConfFile | ForEach-Object {
        if ($_ -match '^WINDOWS_BUILD_DRIVE="([^"]+)"') { $BuildDrive = $Matches[1] }
        if ($_ -match '^WSL_DISTRO_NAME="([^"]+)"') { $WslDistroName = $Matches[1] }
    }
}

Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "      ULOS / HedgehogOS — Persiapan Upload GitHub & APT Repo      " -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host ""

if ([string]::IsNullOrWhiteSpace($GhUser)) {
    $GhUser = (Read-Host "1. Masukkan Username GitHub Anda (contoh: alka-id)").Trim()
}
if ([string]::IsNullOrWhiteSpace($GhUser)) { throw "Username GitHub tidak boleh kosong." }

if ([string]::IsNullOrWhiteSpace($RepoName)) {
    $RepoName = (Read-Host "2. Nama Repository GitHub [Enter = ulos-distro]").Trim()
    if ([string]::IsNullOrWhiteSpace($RepoName)) { $RepoName = "ulos-distro" }
}

if ([string]::IsNullOrWhiteSpace($MaintainerName)) {
    $MaintainerName = (Read-Host "3. Nama Anda (untuk Git commit & Maintainer .deb) [Enter = $GhUser]").Trim()
    if ([string]::IsNullOrWhiteSpace($MaintainerName)) { $MaintainerName = $GhUser }
}

if ([string]::IsNullOrWhiteSpace($MaintainerEmail)) {
    $MaintainerEmail = (Read-Host "4. Email GitHub Anda (untuk Git commit & Kunci GPG)").Trim()
}
if ([string]::IsNullOrWhiteSpace($MaintainerEmail)) { throw "Email tidak boleh kosong." }

$WantGpg = $false
if ($GenerateGpg) {
    $WantGpg = $true
} elseif (-not $SkipGpg) {
    $GenGpgInput = (Read-Host "5. Buat Kunci GPG otomatis untuk keamanan APT Repo? (y/N)").Trim()
    $WantGpg = ($GenGpgInput -match '^[yY]')
}

$GitRepoUrl = "https://github.com/$GhUser/$RepoName.git"
$AptRepoUrl = "https://$GhUser.github.io/$RepoName"

Write-Host "`n[1/4] Memperbarui metadata proyek & URL repositori..." -ForegroundColor Cyan

# Update README.md placeholders idempotently
$RawReadme = [System.IO.File]::ReadAllText($ReadmeFile)
$RawReadme = $RawReadme -replace 'https://github\.com/[^/\s]+/[^/\s]+\.git', $GitRepoUrl
$RawReadme = $RawReadme -replace 'https://[a-zA-Z0-9-]+\.github\.io/[^/\s`"''\)]+', $AptRepoUrl
$RawReadme = $RawReadme -replace "`r`n", "`n"
[System.IO.File]::WriteAllText($ReadmeFile, $RawReadme, (New-Object System.Text.UTF8Encoding($false)))

# Update ulos.conf APT_REPO_URL
$RawConf = [System.IO.File]::ReadAllText($ConfFile)
$RawConf = $RawConf -replace 'APT_REPO_URL="[^"]*"', "APT_REPO_URL=`"$AptRepoUrl`""
$RawConf = $RawConf -replace "`r`n", "`n"
[System.IO.File]::WriteAllText($ConfFile, $RawConf, (New-Object System.Text.UTF8Encoding($false)))

# Update Maintainer in Debian control files
foreach ($ctrl in @($SysCtrl, $ArtCtrl)) {
    $raw = [System.IO.File]::ReadAllText($ctrl)
    $raw = $raw -replace '(?m)^Maintainer: .*$', "Maintainer: $MaintainerName <$MaintainerEmail>"
    $raw = $raw -replace "`r`n", "`n"
    [System.IO.File]::WriteAllText($ctrl, $raw, (New-Object System.Text.UTF8Encoding($false)))
}

$WslRoot = (wsl.exe -d $WslDistroName -u root -- wslpath -a ($ProjectRoot -replace '\\', '/')).Trim()

# 2. Optional GPG Signing Key Generation inside WSL2
$SecretExportWin = "$BuildDrive\ULOS-ISO\GPG_PRIVATE_KEY-RAHASIA.txt"
if ($WantGpg) {
    Write-Host "`n[2/4] Membuat Kunci GPG RSA-4096 di dalam WSL2 ($WslDistroName)..." -ForegroundColor Cyan
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $SecretExportWin) | Out-Null
    $KeyringRel = "overlays/etc/apt/keyrings/ulos-archive-keyring.gpg"
    $SecretWsl  = (wsl.exe -d $WslDistroName -u root -- wslpath -a ($SecretExportWin -replace '\\', '/')).Trim()

    # Single-quoted here-string avoids PowerShell parsing bash $() expressions
    $GpgScript = @'
set -euo pipefail
WSL_ROOT="$1"
KEYRING_REL="$2"
SECRET_WSL="$3"
M_NAME="$4"
M_EMAIL="$5"

mkdir -p "${WSL_ROOT}/overlays/etc/apt/keyrings" "$(dirname "$SECRET_WSL")"
EXISTING_KEY=$(gpg --list-secret-keys --with-colons "$M_EMAIL" 2>/dev/null | awk -F: '/^sec:/ {print $5; exit}' || true)
if [ -z "$EXISTING_KEY" ]; then
    chmod +x "${WSL_ROOT}/scripts/repo/generate-gpg-key.sh"
    "${WSL_ROOT}/scripts/repo/generate-gpg-key.sh" "$M_NAME" "$M_EMAIL"
    EXISTING_KEY=$(gpg --list-secret-keys --with-colons "$M_EMAIL" | awk -F: '/^sec:/ {print $5; exit}')
fi
gpg --batch --yes --export "$EXISTING_KEY" > "${WSL_ROOT}/${KEYRING_REL}"
gpg --batch --yes --armor --export-secret-keys "$EXISTING_KEY" > "$SECRET_WSL"
echo "GPG_KEY_ID=${EXISTING_KEY}"
# end
'@
    ($GpgScript -replace "`r`n", "`n") | wsl.exe -d $WslDistroName -u root -- bash -s -- "$WslRoot" "$KeyringRel" "$SecretWsl" "$MaintainerName" "$MaintainerEmail"
    if ($LASTEXITCODE -ne 0) { throw "Gagal membuat Kunci GPG di WSL2." }

    Write-Host "[OK] Kunci publik disimpan ke proyek ($KeyringRel)." -ForegroundColor Green
    Write-Host "[PENTING] Kunci privat RAHASIA disimpan di: $SecretExportWin" -ForegroundColor Yellow
    Write-Host "          (Jangan pernah upload kunci privat ke Git! Gunakan hanya di GitHub Secrets)." -ForegroundColor Yellow
} else {
    Write-Host "`n[2/4] Pembuatan Kunci GPG dilewati (bisa dibuat kapan saja nanti)." -ForegroundColor DarkGray
}

# 3. Configure Git author, origin remote, and create commit via WSL2
Write-Host "`n[3/4] Menyiapkan Git commit & remote origin..." -ForegroundColor Cyan
$GitPrep = @'
set -euo pipefail
WSL_ROOT="$1"
M_NAME="$2"
M_EMAIL="$3"
GIT_URL="$4"

git config --global --add safe.directory "$WSL_ROOT"
cd "$WSL_ROOT"
git config user.name "$M_NAME"
git config user.email "$M_EMAIL"
if git remote get-url origin >/dev/null 2>&1; then
    git remote set-url origin "$GIT_URL"
else
    git remote add origin "$GIT_URL"
fi
git add .
if ! git diff --cached --quiet; then
    if git rev-parse --verify HEAD >/dev/null 2>&1; then
        git commit -m "chore: configure GitHub repository and APT metadata"
    else
        git commit -m "feat: initial release of ULOS 1.0 Alpha distro builder & APT repo"
    fi
fi
git status -sb
git remote -v
# end
'@
($GitPrep -replace "`r`n", "`n") | wsl.exe -d $WslDistroName -u root -- bash -s -- "$WslRoot" "$MaintainerName" "$MaintainerEmail" "$GitRepoUrl"
if ($LASTEXITCODE -ne 0) { throw "Gagal menyiapkan commit Git." }

Write-Host "`n[4/4] SELESAI! Proyek Git Anda siap di-upload ke GitHub!" -ForegroundColor Green
Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "Langkah di Browser (https://github.com/new):" -ForegroundColor White
Write-Host "  1. Buat repository baru bernama: $RepoName" -ForegroundColor White
Write-Host "     (PENTING: JANGAN centang 'Add a README' atau 'Add .gitignore')" -ForegroundColor Yellow
Write-Host "  2. Jalankan skrip push: .\scripts\windows\push-github.ps1" -ForegroundColor White
Write-Host "  3. Di GitHub Repo -> Settings -> Pages -> Source: pilih 'GitHub Actions'" -ForegroundColor White
if ($WantGpg) {
    Write-Host "  4. Di GitHub Repo -> Settings -> Secrets -> Actions -> New secret:" -ForegroundColor White
    Write-Host "     Name  : GPG_PRIVATE_KEY" -ForegroundColor Cyan
    Write-Host "     Value : Salin seluruh isi file $SecretExportWin" -ForegroundColor Cyan
}
Write-Host "`nAlamat Repositori APT Update Distro Anda nantinya:" -ForegroundColor White
Write-Host "  $AptRepoUrl" -ForegroundColor Green
Write-Host "==================================================================" -ForegroundColor Cyan
