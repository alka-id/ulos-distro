<div align="center">

<img src="overlays/usr/share/pixmaps/ulos-logo.svg" alt="ULOS Logo" width="128" height="128" />

# ULOS

**Ubuntu Lightweight Operating System** *(Codename Alpha — Road to HedgehogOS)*

Distribusi Linux ringan berbasis **Ubuntu 24.04 LTS** — bersih untuk pemakaian harian, siap tempur untuk *gaming* tanpa *bloatware*.

[![Base](https://img.shields.io/badge/Base-Ubuntu%2024.04%20LTS-E95420?style=for-the-badge&logo=ubuntu&logoColor=white)](https://ubuntu.com/)
[![Desktop](https://img.shields.io/badge/Desktop-GNOME%20Minimal-4A86CF?style=for-the-badge&logo=gnome&logoColor=white)](https://www.gnome.org/)
[![Snap](https://img.shields.io/badge/Snap-0%25%20(Blocked)-ef4444?style=for-the-badge&logo=linux&logoColor=white)](#fitur-unggulan)
[![Gaming](https://img.shields.io/badge/Gaming-Steam%20%2B%20Vulkan-1b2838?style=for-the-badge&logo=steam&logoColor=white)](#gaming--hybrid-gpu-stack)
[![ISO Size](https://img.shields.io/badge/ISO%20Size-~2.0%20GB-10b981?style=for-the-badge)](#spesifikasi--perbandingan)
[![Status](https://img.shields.io/badge/Release-1.0%20Alpha-38bdf8?style=for-the-badge)](#roadmap-menuju-hedgehogos)

[Fitur Unggulan](#-fitur-unggulan) •
[Tangkapan Layar](#-tangkapan-layar) •
[Arsitektur Proyek](#-struktur-repositori) •
[Cara Build ISO](#-cara-merakit-iso-build-from-source) •
[Roadmap](#-roadmap-menuju-hedgehogos)

</div>

---

## Sekilas Tentang ULOS

**ULOS** adalah sistem perakit distribusi Linux (*reproducible custom spin*) berbasis **Ubuntu 24.04 LTS (Noble Numbat)** `amd64`. Proyek ini dirancang untuk menjawab masalah klasik pengguna laptop *gaming* modern: membutuhkan OS yang **hemat RAM & bebas *bloatware*** untuk aktivitas harian, tetapi memiliki fondasi grafis, *kernel tuning*, dan dukungan **Hybrid GPU (Intel/AMD + NVIDIA Optimus)** yang matang saat diajak bermain game.

> [!NOTE]
> **ULOS 1.0** merupakan rilis **Alpha** yang menjadi fondasi teknis menuju rilis penuh **HedgehogOS**.

---

## Tangkapan Layar

<div align="center">
  <img src="docs/screenshots/live-desktop.png" alt="ULOS 1.0 Live Desktop GNOME Minimal Dark Mode" width="90%" />
  <p><em>Sesi Live Desktop ULOS 1.0 dengan GNOME Minimalist Dark Mode dan utilitas deteksi pintar ULOS Hybrid GPU Setup.</em></p>
</div>

---

## Fitur Unggulan

### Ringan & Bebas Bloatware
- **Ukuran ISO ~2.0 GB**: Hingga **3x lebih ramping** dibandingkan ISO Ubuntu Desktop standar (~6.0 GB), dirakit murni dari nol menggunakan `debootstrap`.
- **100% Bebas Snap**: Paket `snapd` diblokir permanen melalui APT *pinning* (`Pin-Priority: -10`). Aplikasi dikelola lewat paket `.deb` murni (termasuk **Firefox `.deb` resmi Mozilla**) serta **Flatpak (Flathub)** yang langsung terintegrasi di *GNOME Software*.
- **GNOME Minimalist Dark Mode**: Pengalaman desktop modern dengan *default* tema gelap, *tap-to-click* touchpad aktif, indikator persentase baterai, serta dukungan sesi **Wayland** maupun **Xorg**.

### Gaming & Hybrid GPU Stack
- **Grafis 32-bit & 64-bit Siap Pakai**: Driver **Mesa** & **Vulkan** (`amd64` + `i386`) aktif dari bawaan untuk kompatibilitas penuh Wine/Proton.
- **Kernel & Memory Gaming Tweaks**:
  - `vm.max_map_count = 2147483642` (standar kompatibilitas game AAA modern di SteamOS).
  - `kernel.split_lock_mitigate = 0` (mencegah penurunan FPS drastis pada prosesor Intel Core saat menjalankan game Windows).
  - **ZRAM (`zstd`, 50% RAM)** & `vm.swappiness = 100` untuk manajemen memori ekstra responsif tanpa membebani umur SSD.
  - **Feral GameMode** (`gamemode` 32/64-bit) + `thermald` & `power-profiles-daemon`.
- **Platform Gaming Terpasang**: **Steam** (`.deb` native) dan **ProtonUp-Qt** tersedia langsung dari menu aplikasi untuk mengunduh **GE-Proton** dalam 1 klik.
- **ULOS GPU Setup (`ulos-gpu-setup`)**: Utilitas pendeteksi arsitektur GPU otomatis—mampu membedakan GPU NVIDIA generasi Pascal (seperti **GTX 1050 Ti** yang wajib memakai `nvidia-driver-550` *proprietary*) maupun seri RTX terbaru, lengkap dengan pengaturan **NVIDIA Prime On-Demand** & `switcheroo-control`.

### Installer Grafis Modern
- Dilengkapi **Calamares Installer** bertema gelap untuk kemudahan instalasi *Single Boot*, *Dual-Boot* bersama Windows, maupun partisi manual (`ext4` / `btrfs`) pada sistem **UEFI** dan **Legacy BIOS**.

---

## Spesifikasi & Perbandingan

| Kebutuhan | Minimum | Rekomendasi (Gaming) |
| :--- | :--- | :--- |
| **Prosesor (CPU)** | Dual-Core 64-bit (`x86_64`) | Quad-Core Intel Core i5/i7 atau AMD Ryzen |
| **Memori (RAM)** | 2 GB | 8 GB – 16 GB+ |
| **Penyimpanan** | 15 GB ruang kosong | 40 GB+ SSD / NVMe |
| **Kartu Grafis (GPU)** | Intel HD / AMD Radeon / NVIDIA | GPU mendukung Vulkan 1.1+ (Intel/AMD/NVIDIA Optimus) |

---

## Struktur Repositori

```text
ulos-distro/
├── .github/workflows/
│   ├── ci-validate.yml               # Validasi otomatis sintaks skrip & build paket .deb
│   ├── deploy-apt-pages.yml          # Publikasi otomatis Repositori APT ke GitHub Pages
│   └── release-iso.yml               # Cloud ISO Builder otomatis untuk GitHub Releases
├── build.sh                          # Pipeline utama perakit ISO (debootstrap -> chroot -> SquashFS -> xorriso)
├── ulos.conf                         # Konfigurasi terpusat (nama distro, versi, opsi paket, lokasi drive)
├── chroot-steps/
│   ├── 01-base-nosnap.sh             # Kernel HWE 24.04, firmware, ZRAM, Flathub, & blokir Snap
│   ├── 02-gnome-minimal.sh           # GNOME Minimal (Wayland/Xorg) & Firefox DEB resmi Mozilla
│   ├── 03-gaming-stack.sh            # Vulkan 32/64-bit, Feral GameMode, Steam, & ProtonUp-Qt
│   └── 04-branding-installer.sh      # Identitas OS, Fastfetch, & installer grafis Calamares
├── overlays/
│   ├── etc/apt/preferences.d/        # Aturan APT pinning anti-Snap (nosnap.pref)
│   ├── etc/calamares/                # Modul & branding kustom Calamares 3.3
│   ├── etc/sysctl.d/                 # Parameter optimasi kernel gaming (99-ulos-gaming.conf)
│   ├── usr/local/bin/                # Utilitas ulos-gpu-setup & OTA updater ulos-update
│   └── usr/share/                    # Schema GSettings Dark Mode, shortcut .desktop, & aset SVG
├── packaging/
│   ├── ulos-system/                  # Spesifikasi paket .deb sistem & gaming tweaks
│   ├── ulos-artwork/                 # Spesifikasi paket .deb wallpaper & tema GNOME
│   └── ulos-hub/                     # Spesifikasi paket .deb aplikasi kontrol grafis ULOS Hub
├── scripts/
│   ├── repo/                         # Generator APT Repo, bump-version.sh, & GPG helper
│   └── windows/                      # Otomasi WSL2, run-build.ps1, setup-github.ps1, & test-vbox.ps1
├── docs/
│   ├── GITHUB-SETUP.md               # Panduan lengkap upload GitHub & aktivasi APT Repo Pages
│   └── screenshots/                  # Tangkapan layar dokumentasi
├── CHANGELOG.md                      # Catatan riwayat rilis versi
├── CONTRIBUTING.md                   # Panduan pengembangan & kontribusi
└── LICENSE                           # Lisensi open-source proyek
```

---

## Cara Merakit ISO (Build from Source)

Proyek ini mendukung perakitan otomatis baik langsung dari **Windows 11 (via WSL2)** maupun dari **Linux (Ubuntu/Debian)**.

### Opsi A: Merakit dari Windows 11 (WSL2 + PowerShell)

1. **Clone repositori ini**:
   ```powershell
   git clone https://github.com/alka-id/ulos-distro.git
   cd ulos-distro
   ```
2. **Sesuaikan drive penyimpanan di `ulos.conf`** *(bawaan menggunakan Drive `D:` agar Drive `C:` tetap lega)*, lalu jalankan skrip perakit otomatis:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\windows\run-build.ps1
   ```
   *(Jika WSL2 belum aktif, skrip akan membantu mengaktifkannya terlebih dahulu—cukup restart Windows 1x lalu jalankan ulang perintah di atas).*
3. **Uji coba hasil ISO secara instan di VirtualBox**:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\windows\test-vbox.ps1
   ```

### Opsi B: Merakit Langsung di Ubuntu / Debian Linux

```bash
git clone https://github.com/alka-id/ulos-distro.git
cd ulos-distro
chmod +x build.sh
sudo ./build.sh --clean --output-dir ./out
```

File `.iso`, daftar paket `.manifest`, serta *checksum* `.sha256` akan otomatis tersedia di folder *output* dan siap di-*flash* ke USB menggunakan **Ventoy** atau **Rufus**.

---

## Kustomisasi (`ulos.conf`)

Kamu dapat mengatur fitur bawaan atau melakukan *rebranding* distro cukup dengan menyunting file [`ulos.conf`](ulos.conf):

```ini
DISTRO_NAME="ULOS"
DISTRO_ID="ulos"
DISTRO_VERSION="1.0"
DISTRO_PRETTY_NAME="ULOS 1.0 (Minimal Gaming Edition)"

# Toggle fitur bawaan ("true" / "false")
INSTALL_FIREFOX_DEB="true"
INSTALL_STEAM="true"
INSTALL_PROTONUP_QT="true"
```

---

## Pembaruan Distro & Repositori APT Pribadi

ULOS mendukung pembaruan paket kustom (*update* ringan tema, *wallpaper*, *tweak* gaming, dan utilitas sistem) langsung melalui **GitHub Pages APT Repository** tanpa perlu install ulang ISO.

```bash
# Hubungkan instalasi ULOS ke repositori update resmi (cukup sekali)
sudo ulos-update --set-repo https://alka-id.github.io/ulos-distro

# Pembaruan harian berikutnya (APT + Flatpak)
sudo ulos-update
```

> [!TIP]
> Panduan lengkap mengunggah proyek ini ke GitHub dan mengaktifkan repositori APT otomatis tersedia di [`docs/GITHUB-SETUP.md`](docs/GITHUB-SETUP.md).

---

## Roadmap (Menuju HedgehogOS)

- [x] **v1.0 Alpha (ULOS)**: Fondasi Ubuntu 24.04 LTS HWE, 100% bebas Snap, & *pipeline build* otomatis.
- [x] **Desktop Minimalis**: GNOME Minimalist Dark Mode dengan pemakaian RAM rendah.
- [x] **Gaming Ready**: Integrasi Vulkan 32/64-bit, GameMode, ZRAM, Steam, ProtonUp-Qt, & `ulos-gpu-setup`.
- [x] **Graphical Installer**: Konfigurasi penuh Calamares untuk UEFI & Legacy BIOS dengan 5 *slide* kustom.
- [x] **Private APT Repository & OTA Updater**: Otomasi paket `.deb`, indeks `apt-ftparchive`, tanda tangan GPG, serta publikasi ke GitHub Pages via `ulos-update`.
- [ ] **Rebranding ke HedgehogOS 1.0**: Identitas visual penuh, maskot & *wallpaper* resmi HedgehogOS, tema Plymouth *boot splash*, dan migrasi mulus dari ULOS Alpha.

---

## Lisensi

Kode skrip perakit dan konfigurasi di repositori ini didistribusikan di bawah lisensi **MIT / GPL-3.0**. Seluruh paket perangkat lunak di dalam ISO tunduk pada lisensi masing-masing proyek hulu (*Ubuntu, Linux Kernel, GNOME, Valve Steam, Calamares, dll.*).
