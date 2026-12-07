#!/usr/bin/env bash
# ==============================================================================
# Step 04: ULOS Branding, Fastfetch, Calamares Installer, & Final Cleanup
# ==============================================================================
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

source /tmp/ulos.conf

echo "[ULOS 04] Installing Calamares graphical OS installer..."
apt-get install -y \
    calamares \
    qml-module-qtquick2 \
    qml-module-qtquick-controls \
    qml-module-qtquick-controls2 \
    qml-module-qtquick-window2 \
    qml-module-qtquick-layouts

echo "[ULOS 04] Installing Fastfetch for ULOS system info..."
FASTFETCH_DEB_URL=$(curl -fsSL https://api.github.com/repos/fastfetch-cli/fastfetch/releases/latest \
    | grep -Eo 'https://[^"]+fastfetch-linux-amd64\.deb' | head -n 1 || true)
if [ -n "$FASTFETCH_DEB_URL" ]; then
    curl -fL "$FASTFETCH_DEB_URL" -o /tmp/fastfetch.deb
    apt-get install -y /tmp/fastfetch.deb
    rm -f /tmp/fastfetch.deb
else
    apt-get install -y neofetch || true
fi

mkdir -p /etc/skel/.config/fastfetch
cat > /etc/skel/.config/fastfetch/config.jsonc <<'EOF'
{
  "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
  "logo": {
    "type": "file",
    "source": "/etc/hedgehogos/ascii-logo.txt",
    "color": {
      "1": "cyan"
    }
  },
  "modules": [
    "title",
    "separator",
    "os",
    "host",
    "kernel",
    "uptime",
    "packages",
    "shell",
    "de",
    "wm",
    "cpu",
    "gpu",
    "memory",
    "disk",
    "break",
    "colors"
  ]
}
EOF

# Remove legacy ULOS desktop entries so App Grid shows clean HedgehogOS icons only
rm -f /usr/share/applications/install-ulos.desktop /usr/share/applications/ulos-hub.desktop /usr/share/applications/ulos-gpu-setup.desktop

# Place Install HedgehogOS & GPU Setup shortcuts onto Live User's Desktop
mkdir -p /etc/skel/Desktop
cp -f /usr/share/applications/install-hedgehogos.desktop /etc/skel/Desktop/
cp -f /usr/share/applications/hedgehog-gpu-setup.desktop /etc/skel/Desktop/
chmod +x /etc/skel/Desktop/*.desktop

echo "[ULOS 04] Configuring Casper Live session user..."
cat > /etc/casper.conf <<EOF
export USERNAME="${DISTRO_ID}"
export USERFULLNAME="${DISTRO_NAME} Live User"
export HOST="${DISTRO_ID}"
export BUILD_SYSTEM="Ubuntu"
export FLAVOUR="${DISTRO_NAME}"
EOF

echo "[ULOS 04] Writing ULOS OS identity (/etc/os-release & /etc/lsb-release)..."
cat > /etc/os-release <<EOF
PRETTY_NAME="${DISTRO_PRETTY_NAME}"
NAME="${DISTRO_NAME}"
VERSION_ID="${DISTRO_VERSION}"
VERSION="${DISTRO_VERSION} (${DISTRO_CODENAME})"
VERSION_CODENAME=${UBUNTU_SUITE}
ID=${DISTRO_ID}
ID_LIKE="ubuntu debian"
HOME_URL="https://ubuntu.com/"
UBUNTU_CODENAME=${UBUNTU_SUITE}
LOGO=hedgehogos-logo
EOF

cat > /etc/lsb-release <<EOF
DISTRIB_ID=${DISTRO_NAME}
DISTRIB_RELEASE=${DISTRO_VERSION}
DISTRIB_CODENAME=${UBUNTU_SUITE}
DISTRIB_DESCRIPTION="${DISTRO_PRETTY_NAME}"
EOF

echo "${DISTRO_PRETTY_NAME} \n \l" > /etc/issue

echo "[ULOS 04] Generating initramfs for Live USB boot..."
update-initramfs -c -k all

echo "[ULOS 04] Cleaning APT cache and temporary files..."
apt-get autoremove -y
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Configure official APT update repository in future ISOs when APT_REPO_URL is set
if [ -n "${APT_REPO_URL:-}" ]; then
    REPO_CLEAN="${APT_REPO_URL%/}"
    install -d -m 0755 /etc/apt/keyrings
    if [ -f /etc/apt/keyrings/ulos-archive-keyring.gpg ]; then
        cat > /etc/apt/sources.list.d/ulos-official.list <<EOF
deb [arch=amd64 signed-by=/etc/apt/keyrings/ulos-archive-keyring.gpg] ${REPO_CLEAN} ${UBUNTU_SUITE} main
EOF
    else
        cat > /etc/apt/sources.list.d/ulos-official.list <<EOF
deb [arch=amd64 trusted=yes] ${REPO_CLEAN} ${UBUNTU_SUITE} main
EOF
    fi
fi
