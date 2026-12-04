# Panduan Persiapan GitHub & Repositori Update APT (ULOS / HedgehogOS)

Dokumen ini menjelaskan langkah lengkap mengunggah proyek ke GitHub sekaligus mengaktifkan **Repositori APT Pribadi gratis di GitHub Pages** agar distro ULOS bisa menerima *update* kecil secara langsung melalui `ulos-update` atau `sudo apt upgrade`.

---

## Tahap 1 — Jalankan Wizard Persiapan (Di Windows)

Buka PowerShell di folder proyek `ulos-distro`, lalu jalankan:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\windows\setup-github.ps1
```
Skrip ini akan otomatis membantu kamu:
1. Mengisi username GitHub, nama *repository*, dan identitas *maintainer* pada `README.md`, `ulos.conf`, dan paket `.deb`.
2. Membuat **Kunci GPG RSA-4096** di dalam WSL2 *(opsional, disarankan)*:
   - Kunci publik (`ulos-archive-keyring.gpg`) disimpan ke folder proyek (`overlays/etc/apt/keyrings/`).
   - Kunci privat (`GPG_PRIVATE_KEY-RAHASIA.txt`) disimpan **di luar folder Git** (`D:\ULOS-ISO\`) agar tidak pernah ikut ter-*upload* ke repositori publik.
3. Membuat *commit* Git pertama dan menyiapkan alamat `remote origin`.

---

## Tahap 2 — Buat Repository & Upload ke GitHub

1. Buka [https://github.com/new](https://github.com/new).
2. Isi **Repository name** (misalnya `ulos-distro`).
3. **Jangan** mencentang *Add a README file*, *.gitignore*, atau *License* (semuanya sudah disiapkan di proyek ini).
4. Klik **Create repository**, lalu jalankan perintah push dari PowerShell:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\windows\push-github.ps1
   ```
   *(Catatan: Jika GitHub meminta password HTTPS, gunakan **Personal Access Token (Classic/Fine-grained)** dengan izin `repo` + `workflow`, atau gunakan aplikasi GitHub Desktop di Windows).*

---

## Tahap 3 — Aktifkan Repositori Update Distro (GitHub Pages + GPG)

1. Buka halaman repository kamu di GitHub → klik **Settings** → **Pages**.
2. Pada bagian **Build and deployment → Source**, ubah dari *Deploy from a branch* menjadi **GitHub Actions**.
3. *(Jika tadi kamu membuat Kunci GPG)*:
   - Buka **Settings** → **Secrets and variables** → **Actions** → **New repository secret**.
   - **Name**: `GPG_PRIVATE_KEY`
   - **Secret**: Salin seluruh isi file `D:\ULOS-ISO\GPG_PRIVATE_KEY-RAHASIA.txt` (mulai dari `-----BEGIN PGP PRIVATE KEY BLOCK-----` sampai `-----END PGP PRIVATE KEY BLOCK-----`).
4. Buka tab **Actions** → jalankan workflow **Deploy APT Repository to GitHub Pages** (atau tunggu otomatis jalan setelah *push* berikutnya).

Setelah centang hijau selesai, repositori APT resmimu langsung aktif di:
```text
https://<username-kamu>.github.io/<nama-repo>
```

---

## Tahap 4 — Menghubungkan Distro ULOS ke Repositori Update

Di dalam laptop atau VirtualBox yang sudah terinstal ULOS, jalankan sekali saja:
```bash
sudo ulos-update --set-repo https://<username-kamu>.github.io/<nama-repo>
```
Untuk selanjutnya, cukup jalankan `sudo ulos-update` (atau `sudo apt update && sudo apt upgrade`) untuk menerima seluruh pembaruan kecil dari GitHub-mu!

---

## Cara Merilis Update Kecil Berikutnya (`v1.0.1`, `v1.0.2`, dst.)

1. Ubah file kustomisasi di `overlays/` (misalnya menambah wallpaper baru atau memperbaiki `ulos-gpu-setup`).
2. Naikkan nomor versi paket dengan 1 perintah di WSL2:
   ```bash
   ./scripts/repo/bump-version.sh system 1.0.1 "Menambahkan konfigurasi gamemode.ini"
   ```
3. Commit dan upload ulang ke GitHub (`.\scripts\windows\push-github.ps1` atau `git push origin main`).
4. GitHub Actions otomatis mengemas `.deb` baru dan menerbitkannya ke GitHub Pages dalam ~30 detik!
