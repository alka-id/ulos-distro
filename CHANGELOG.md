# Changelog

Seluruh perubahan penting pada proyek distribusi **ULOS** *(Codename Alpha menuju HedgehogOS)* dicatat dalam dokumen ini.

Format mengacu pada [Keep a Changelog](https://keepachangelog.com/id-ID/1.1.0/).

---

## [Unreleased] — Road to HedgehogOS
### Planned
- Rebranding identitas penuh dari **ULOS Alpha** menjadi **HedgehogOS 1.0**.
- Tema *boot splash* Plymouth kustom berlogo HedgehogOS.
- Integrasi otomatis *signing key* GPG pada GitHub Pages APT Repository.

---

## [1.0.5] - 2026-12-07
### Changed (system)
- Rebranding HedgehogOS 1.0, tambah /etc/gamemode.ini, irqbalance, dan utilitas hedgehog-*

## [1.0.4] - 2026-12-07
### Changed (system)
- Menambahkan firewall UFW aktif bawaan (deny incoming, allow outgoing) ala Linux Mint

## [1.0.3] - 2026-12-07
### Changed (system)
- Menambahkan aturan udev I/O scheduler tuning untuk NVMe dan SATA SSD

## [1.0.2] - 2026-12-07
### Changed (system)
- Perbaiki konflik /etc/default/zramswap dengan zram-tools saat instalasi ulos-system

## [1.0.1] - 2026-12-07
### Changed (all)
- Menambahkan aplikasi grafis ULOS Hub dan 3 wallpaper minimalis gelap tambahan

## [1.0.0-alpha] - 2026-12-03
### Added
- **Sistem Dasar**: Perakitan *reproducible* berbasis Ubuntu 24.04 LTS (`noble`) dengan kernel HWE (`linux-generic-hwe-24.04`).
- **Kebijakan Anti-Snap**: Pemblokiran permanen `snapd` menggunakan APT *pinning* (`nosnap.pref`), digantikan paket `.deb` murni (Firefox resmi Mozilla) dan **Flatpak (Flathub)**.
- **Desktop Minimalis**: **GNOME Minimalist Dark Mode** (dukungan sesi Wayland & Xorg) dengan konfigurasi otomatis *tap-to-click* touchpad dan indikator baterai.
- **Gaming & Hybrid GPU Stack**:
  - Dukungan penuh *multiarch* 64-bit & 32-bit **Mesa** dan **Vulkan**.
  - **Feral GameMode**, kompresi memori **ZRAM (`zstd`)**, serta optimasi parameter kernel gaming (`vm.max_map_count = 2147483642`, `kernel.split_lock_mitigate = 0`).
  - Paket bawaan **Steam** (`.deb`) dan **ProtonUp-Qt** (AppImage).
  - Utilitas interaktif **`ulos-gpu-setup`** untuk deteksi *Hybrid GPU* laptop (Intel/AMD + NVIDIA Optimus, termasuk arsitektur Pascal GTX 10xx via `nvidia-driver-550`).
- **Installer & Tooling**:
  - Konfigurasi penuh *graphical installer* **Calamares 3.3** untuk UEFI & Legacy BIOS.
  - Skrip otomasi build untuk Windows 11 + WSL2 (`setup-wsl.ps1`, `run-build.ps1`, `test-vbox.ps1`).
  - Kerangka pembuatan paket `.deb` kustom (`ulos-system`, `ulos-artwork`) dan Repositori APT GitHub Pages.
