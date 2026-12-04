# Panduan Kontribusi & Pengembangan (Contributing Guide)

Terima kasih telah berkontribusi atau memodifikasi **ULOS** *(Road to HedgehogOS)*! Dokumen ini menjelaskan alur kerja pengembangan untuk menambah fitur, mengubah tampilan, dan merilis paket pembaruan.

---

## Alur Pengembangan

1. **Mengubah Identitas atau Versi Rilis**
   Sunting variabel pada [`ulos.conf`](ulos.conf) (seperti `DISTRO_NAME`, `DISTRO_VERSION`, atau `ISO_FILENAME`).

2. **Menambah atau Menghapus Paket Bawaan ISO**
   - Paket sistem dasar & *driver*: [`chroot-steps/01-base-nosnap.sh`](chroot-steps/01-base-nosnap.sh)
   - Paket tampilan GNOME & aplikasi harian: [`chroot-steps/02-gnome-minimal.sh`](chroot-steps/02-gnome-minimal.sh)
   - Paket *gaming* & *driver* grafis: [`chroot-steps/03-gaming-stack.sh`](chroot-steps/03-gaming-stack.sh)
   - Branding & *installer* Calamares: [`chroot-steps/04-branding-installer.sh`](chroot-steps/04-branding-installer.sh)

3. **Mengubah Tema, Wallpaper, atau Konfigurasi Sistem**
   Tempatkan file konfigurasi sesuai hierarki Linux di dalam folder [`overlays/`](overlays/).
   - Tema default GNOME diatur melalui [`overlays/usr/share/glib-2.0/schemas/99_ulos-settings.gschema.override`](overlays/usr/share/glib-2.0/schemas/99_ulos-settings.gschema.override).

4. **Merilis Update Paket via Repositori APT (Tanpa Rebuild ISO)**
   - Perbarui file dan nomor `Version:` di [`packaging/ulos-system/DEBIAN/control`](packaging/ulos-system/DEBIAN/control) atau [`packaging/ulos-artwork/DEBIAN/control`](packaging/ulos-artwork/DEBIAN/control).
   - Jalankan `./scripts/repo/build-apt-repo.sh` (atau *push* ke cabang `main` agar GitHub Actions mempublikasikan paket terbaru ke GitHub Pages secara otomatis).

---

## Standar Kode
- Seluruh skrip Bash wajib diawali dengan `set -euo pipefail` dan menggunakan baris baru berformat Unix (`LF`).
- Pastikan tidak ada paket yang menarik `snapd` sebagai dependensi paksa.
- Uji hasil ISO menggunakan `.\scripts\windows\test-vbox.ps1` (atau QEMU/KVM di Linux) sebelum membuat *GitHub Release*.
