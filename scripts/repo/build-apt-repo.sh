#!/usr/bin/env bash
# ==============================================================================
# ULOS / HedgehogOS - Automated DEB Packager & APT Repository Generator
# Builds ulos-system.deb & ulos-artwork.deb from overlays/ and generates a
# static APT repository (ready for GitHub Pages!) in ./apt-repo
# ==============================================================================
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT_REPO="${1:-${ROOT_DIR}/apt-repo}"
REPO_BASE_URL="${REPO_BASE_URL:-https://USERNAME.github.io/REPO_NAME}"
REPO_BASE_URL="${REPO_BASE_URL%/}"
STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT

echo "[APT Repo] Building .deb packages into ${OUT_REPO}..."
rm -rf "${OUT_REPO}/pool" "${OUT_REPO}/dists"
mkdir -p "${OUT_REPO}/pool/main" "${OUT_REPO}/dists/noble/main/binary-amd64" "${OUT_REPO}/dists/noble/main/binary-i386"

# 1. Stage & Build ulos-system.deb
SYS_STAGE="${STAGE_DIR}/ulos-system"
mkdir -p "${SYS_STAGE}/DEBIAN" \
         "${SYS_STAGE}/etc/apt/preferences.d" \
         "${SYS_STAGE}/etc/sysctl.d" \
         "${SYS_STAGE}/etc/udev/rules.d" \
         "${SYS_STAGE}/etc/ulos" \
         "${SYS_STAGE}/usr/share/ulos" \
         "${SYS_STAGE}/usr/local/bin" \
         "${SYS_STAGE}/usr/share/applications"

cp -a "${ROOT_DIR}/packaging/ulos-system/DEBIAN/." "${SYS_STAGE}/DEBIAN/"
cp -f "${ROOT_DIR}/overlays/etc/apt/preferences.d/nosnap.pref" "${SYS_STAGE}/etc/apt/preferences.d/"
cp -f "${ROOT_DIR}/overlays/etc/sysctl.d/99-ulos-gaming.conf" "${SYS_STAGE}/etc/sysctl.d/"
cp -f "${ROOT_DIR}/overlays/etc/udev/rules.d/60-ulos-io-scheduler.rules" "${SYS_STAGE}/etc/udev/rules.d/"
cp -f "${ROOT_DIR}/overlays/etc/gamemode.ini" "${SYS_STAGE}/etc/"
cp -f "${ROOT_DIR}/overlays/etc/default/zramswap" "${SYS_STAGE}/usr/share/ulos/zramswap.conf"
cp -f "${ROOT_DIR}/overlays/etc/ulos/ascii-logo.txt" "${SYS_STAGE}/etc/ulos/"
mkdir -p "${SYS_STAGE}/etc/hedgehogos"
cp -f "${ROOT_DIR}/overlays/etc/hedgehogos/ascii-logo.txt" "${SYS_STAGE}/etc/hedgehogos/"
cp -f "${ROOT_DIR}/overlays/usr/local/bin/ulos-gpu-setup" "${SYS_STAGE}/usr/local/bin/"
cp -f "${ROOT_DIR}/overlays/usr/local/bin/ulos-update" "${SYS_STAGE}/usr/local/bin/"
cp -f "${ROOT_DIR}/overlays/usr/local/bin/hedgehog-gpu-setup" "${SYS_STAGE}/usr/local/bin/"
cp -f "${ROOT_DIR}/overlays/usr/local/bin/hedgehog-update" "${SYS_STAGE}/usr/local/bin/"
cp -f "${ROOT_DIR}/overlays/usr/share/applications/hedgehog-gpu-setup.desktop" "${SYS_STAGE}/usr/share/applications/"

if [ -f "${ROOT_DIR}/overlays/etc/apt/keyrings/ulos-archive-keyring.gpg" ]; then
    mkdir -p "${SYS_STAGE}/etc/apt/keyrings"
    cp -f "${ROOT_DIR}/overlays/etc/apt/keyrings/ulos-archive-keyring.gpg" "${SYS_STAGE}/etc/apt/keyrings/"
fi

find "$SYS_STAGE" -type d -exec chmod 0755 {} +
find "$SYS_STAGE" -type f -exec chmod 0644 {} +
chmod 0755 "${SYS_STAGE}/DEBIAN/postinst" "${SYS_STAGE}/usr/local/bin/"*

SYS_VER=$(grep '^Version:' "${SYS_STAGE}/DEBIAN/control" | awk '{print $2}')
dpkg-deb --build --root-owner-group "$SYS_STAGE" "${OUT_REPO}/pool/main/ulos-system_${SYS_VER}_all.deb"

# 2. Stage & Build ulos-artwork.deb (dynamically includes all wallpapers in backgrounds/ulos)
ART_STAGE="${STAGE_DIR}/ulos-artwork"
mkdir -p "${ART_STAGE}/DEBIAN" \
         "${ART_STAGE}/usr/share/backgrounds/ulos" \
         "${ART_STAGE}/usr/share/backgrounds/hedgehogos" \
         "${ART_STAGE}/usr/share/gnome-background-properties" \
         "${ART_STAGE}/usr/share/pixmaps" \
         "${ART_STAGE}/usr/share/glib-2.0/schemas"

cp -a "${ROOT_DIR}/packaging/ulos-artwork/DEBIAN/." "${ART_STAGE}/DEBIAN/"
cp -a "${ROOT_DIR}/overlays/usr/share/backgrounds/ulos/." "${ART_STAGE}/usr/share/backgrounds/ulos/"
cp -a "${ROOT_DIR}/overlays/usr/share/backgrounds/hedgehogos/." "${ART_STAGE}/usr/share/backgrounds/hedgehogos/"
cp -f "${ROOT_DIR}/overlays/usr/share/gnome-background-properties/ulos-wallpapers.xml" "${ART_STAGE}/usr/share/gnome-background-properties/"
cp -f "${ROOT_DIR}/overlays/usr/share/gnome-background-properties/hedgehogos-wallpapers.xml" "${ART_STAGE}/usr/share/gnome-background-properties/"
cp -f "${ROOT_DIR}/overlays/usr/share/pixmaps/ulos-logo.svg" "${ART_STAGE}/usr/share/pixmaps/"
cp -f "${ROOT_DIR}/overlays/usr/share/pixmaps/hedgehogos-logo.svg" "${ART_STAGE}/usr/share/pixmaps/"
cp -f "${ROOT_DIR}/overlays/usr/share/glib-2.0/schemas/99_ulos-settings.gschema.override" "${ART_STAGE}/usr/share/glib-2.0/schemas/"

find "$ART_STAGE" -type d -exec chmod 0755 {} +
find "$ART_STAGE" -type f -exec chmod 0644 {} +
chmod 0755 "${ART_STAGE}/DEBIAN/postinst"

ART_VER=$(grep '^Version:' "${ART_STAGE}/DEBIAN/control" | awk '{print $2}')
dpkg-deb --build --root-owner-group "$ART_STAGE" "${OUT_REPO}/pool/main/ulos-artwork_${ART_VER}_all.deb"

# 3. Stage & Build ulos-hub.deb
HUB_STAGE="${STAGE_DIR}/ulos-hub"
mkdir -p "${HUB_STAGE}/DEBIAN" \
         "${HUB_STAGE}/usr/local/bin" \
         "${HUB_STAGE}/usr/share/applications"

cp -a "${ROOT_DIR}/packaging/ulos-hub/DEBIAN/." "${HUB_STAGE}/DEBIAN/"
cp -f "${ROOT_DIR}/overlays/usr/local/bin/ulos-hub" "${HUB_STAGE}/usr/local/bin/"
cp -f "${ROOT_DIR}/overlays/usr/local/bin/hedgehog-hub" "${HUB_STAGE}/usr/local/bin/"
cp -f "${ROOT_DIR}/overlays/usr/share/applications/hedgehog-hub.desktop" "${HUB_STAGE}/usr/share/applications/"

find "$HUB_STAGE" -type d -exec chmod 0755 {} +
find "$HUB_STAGE" -type f -exec chmod 0644 {} +
chmod 0755 "${HUB_STAGE}/DEBIAN/postinst" "${HUB_STAGE}/usr/local/bin/"*

HUB_VER=$(grep '^Version:' "${HUB_STAGE}/DEBIAN/control" | awk '{print $2}')
dpkg-deb --build --root-owner-group "$HUB_STAGE" "${OUT_REPO}/pool/main/ulos-hub_${HUB_VER}_all.deb"

# 4. Generate APT Packages & Release metadata using apt-ftparchive
(
    cd "$OUT_REPO"
    apt-ftparchive packages pool/main > dists/noble/main/binary-amd64/Packages
    gzip -9kf dists/noble/main/binary-amd64/Packages
    cp -f dists/noble/main/binary-amd64/Packages dists/noble/main/binary-i386/Packages
    gzip -9kf dists/noble/main/binary-i386/Packages

    apt-ftparchive \
        -o APT::FTPArchive::Release::Origin="ULOS" \
        -o APT::FTPArchive::Release::Label="ULOS Official Repository" \
        -o APT::FTPArchive::Release::Suite="noble" \
        -o APT::FTPArchive::Release::Codename="noble" \
        -o APT::FTPArchive::Release::Architectures="amd64 i386 all" \
        -o APT::FTPArchive::Release::Components="main" \
        -o APT::FTPArchive::Release::Description="Official APT Repository for ULOS / HedgehogOS" \
        release dists/noble > dists/noble/Release
)

# 4. Sign Repository if GPG key exists
GPG_STATUS="Unsigned (Development Mode)"
KEY_LINK=""
if [ -n "${GPG_KEY_ID:-}" ]; then
    echo "[APT Repo] Signing Release metadata with GPG key: ${GPG_KEY_ID}..."
    gpg --batch --yes --default-key "$GPG_KEY_ID" -abs -o "${OUT_REPO}/dists/noble/Release.gpg" "${OUT_REPO}/dists/noble/Release"
    gpg --batch --yes --default-key "$GPG_KEY_ID" --clearsign -o "${OUT_REPO}/dists/noble/InRelease" "${OUT_REPO}/dists/noble/Release"
    gpg --batch --yes --export "$GPG_KEY_ID" > "${OUT_REPO}/KEY.gpg"
    GPG_STATUS="GPG Signed (Verified)"
    KEY_LINK="<p>Public Key: <a href=\"./KEY.gpg\" style=\"color:#38bdf8\">KEY.gpg</a></p>"
fi

# 5. Create sleek GitHub Pages Portal index.html
cat > "${OUT_REPO}/index.html" <<EOF
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>ULOS / HedgehogOS — Official APT Repository</title>
  <style>
    body { background: #0b0f17; color: #e2e8f0; font-family: system-ui, -apple-system, sans-serif; max-width: 760px; margin: 56px auto; padding: 0 24px; line-height: 1.65; }
    h1 { color: #38bdf8; letter-spacing: 1.5px; margin-bottom: 8px; }
    .card { background: #111827; border: 1px solid #1e293b; border-radius: 12px; padding: 20px 24px; margin-top: 20px; }
    pre { background: #0f172a; padding: 14px 16px; border-radius: 8px; overflow-x: auto; border: 1px solid #334155; color: #7dd3fc; }
    .badge { display: inline-block; background: #0284c7; color: white; padding: 4px 12px; border-radius: 999px; font-size: 12px; font-weight: 600; margin-right: 8px; }
    .badge-ok { background: #059669; }
    table { width: 100%; border-collapse: collapse; margin-top: 8px; }
    th, td { text-align: left; padding: 8px 0; border-bottom: 1px solid #1e293b; }
    th { color: #94a3b8; font-weight: 600; }
  </style>
</head>
<body>
  <div>
    <span class="badge">Ubuntu 24.04 LTS (Noble)</span>
    <span class="badge badge-ok">${GPG_STATUS}</span>
  </div>
  <h1>ULOS Official APT Repository</h1>
  <p>Repositori resmi pembaruan sistem, artwork, dan optimasi gaming untuk distribusi <strong>ULOS</strong> <em>(Road to HedgehogOS)</em>.</p>

  <div class="card">
    <h3>Cara Menghubungkan Sistem ULOS Anda</h3>
    <pre>sudo ulos-update --set-repo ${REPO_BASE_URL}</pre>
    ${KEY_LINK}
  </div>

  <div class="card">
    <h3>Paket Tersedia Saat Ini</h3>
    <table>
      <tr><th>Nama Paket</th><th>Versi</th><th>Deskripsi</th></tr>
      <tr><td><code>ulos-system</code></td><td>${SYS_VER}</td><td>Kernel gaming tweaks, No-Snap policy, GPU setup &amp; updater</td></tr>
      <tr><td><code>ulos-artwork</code></td><td>${ART_VER}</td><td>Wallpaper minimalis gelap, logo, &amp; defaults GNOME</td></tr>
      <tr><td><code>ulos-hub</code></td><td>${HUB_VER}</td><td>Pusat kontrol grafis ULOS Hub (update, GPU, daya, wallpaper)</td></tr>
    </table>
  </div>
</body>
</html>
EOF

echo "[OK] APT Repository berhasil dibuat di: ${OUT_REPO}"
