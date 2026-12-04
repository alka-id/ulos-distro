# ==============================================================================
# ULOS - Automated VirtualBox VM Creator & Launcher
# Creates a ready-to-boot VirtualBox VM attached to ulos-1.0-amd64.iso on Drive D:
# ==============================================================================
param(
    [string]$VmName = "ULOS-1.0-Test",
    [switch]$Uefi
)
$ErrorActionPreference = "Stop"

$VBoxManage = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
if (-not (Test-Path $VBoxManage)) {
    throw "VirtualBox tidak ditemukan di $VBoxManage"
}

$ProjectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ConfFile    = Join-Path $ProjectRoot "ulos.conf"
$BuildDrive  = "D:"
$IsoName     = "ulos-1.0-amd64.iso"

if (Test-Path $ConfFile) {
    Get-Content $ConfFile | ForEach-Object {
        if ($_ -match '^WINDOWS_BUILD_DRIVE="([^"]+)"') { $BuildDrive = $Matches[1] }
        if ($_ -match '^ISO_FILENAME="([^"]+)"') { $IsoName = $Matches[1] }
    }
}

$IsoPath = "$BuildDrive\ULOS-ISO\$IsoName"
if (-not (Test-Path $IsoPath)) {
    throw "File ISO belum ditemukan di $IsoPath. Jalankan .\scripts\windows\run-build.ps1 terlebih dahulu."
}

$VmBaseFolder = "$BuildDrive\ULOS-ISO\VirtualBox-VMs"
$DiskPath     = "$VmBaseFolder\$VmName\$VmName.vdi"
New-Item -ItemType Directory -Force -Path $VmBaseFolder | Out-Null

$ExistingVms = & $VBoxManage list vms
if ($ExistingVms -match "`"$VmName`"") {
    Write-Host "[Info] VM '$VmName' sudah ada. Memastikan ISO terbaru terpasang dan menyalakan VM..." -ForegroundColor Cyan
    & $VBoxManage storageattach $VmName --storagectl "IDE" --port 0 --device 0 --type dvddrive --medium $IsoPath
    & $VBoxManage startvm $VmName --type gui
    exit 0
}

Write-Host "[VirtualBox] Membuat VM uji coba '$VmName' di $VmBaseFolder..." -ForegroundColor Cyan
& $VBoxManage createvm --name $VmName --ostype "Ubuntu_64" --basefolder $VmBaseFolder --register
& $VBoxManage modifyvm $VmName `
    --memory 4096 `
    --cpus 4 `
    --vram 128 `
    --graphicscontroller vmsvga `
    --accelerate3d on `
    --audio-enabled on `
    --nic1 nat `
    --rtcuseutc on `
    --boot1 dvd --boot2 disk --boot3 none --boot4 none

if ($Uefi) {
    & $VBoxManage modifyvm $VmName --firmware efi
}

& $VBoxManage createmedium disk --filename $DiskPath --size 25600 --format VDI
& $VBoxManage storagectl $VmName --name "SATA" --add sata --controller IntelAhci
& $VBoxManage storageattach $VmName --storagectl "SATA" --port 0 --device 0 --type hdd --medium $DiskPath

& $VBoxManage storagectl $VmName --name "IDE" --add ide
& $VBoxManage storageattach $VmName --storagectl "IDE" --port 0 --device 0 --type dvddrive --medium $IsoPath

Write-Host "[OK] Menyalakan '$VmName' di VirtualBox..." -ForegroundColor Green
& $VBoxManage startvm $VmName --type gui
