#!/usr/bin/env bash
# ==============================================================================
# Step 03: Gaming Stack (32/64-bit Vulkan, Feral GameMode, Hybrid GPU, Steam, ProtonUp-Qt)
# ==============================================================================
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

source /tmp/ulos.conf

echo "[ULOS 03] Installing 64-bit & 32-bit Mesa/Vulkan drivers, GameMode, and Hybrid GPU tools..."
apt-get install -y \
    mesa-vulkan-drivers \
    mesa-vulkan-drivers:i386 \
    libgl1-mesa-dri \
    libgl1-mesa-dri:i386 \
    libglx-mesa0 \
    libglx-mesa0:i386 \
    vulkan-tools \
    mesa-utils \
    gamemode \
    gamemode-daemon \
    libgamemode0 \
    libgamemode0:i386 \
    libgamemodeauto0 \
    libgamemodeauto0:i386 \
    ubuntu-drivers-common \
    switcheroo-control \
    libfuse2t64

chmod +x /usr/local/bin/ulos-gpu-setup
systemctl enable switcheroo-control || true

if [ "${INSTALL_STEAM:-true}" = "true" ]; then
    echo "[ULOS 03] Pre-accepting Steam license and installing native Steam installer (.deb)..."
    echo steam steam/question select "I AGREE" | debconf-set-selections
    echo steam steam/license note '' | debconf-set-selections
    apt-get install -y steam-installer
fi

if [ "${INSTALL_PROTONUP_QT:-true}" = "true" ]; then
    echo "[ULOS 03] Downloading latest ProtonUp-Qt AppImage..."
    mkdir -p /opt/ulos/protonup-qt
    PROTONUP_URL=$(curl -fsSL https://api.github.com/repos/DavidoTek/ProtonUp-Qt/releases/latest \
        | grep -Eo 'https://[^"]+ProtonUp-Qt-[^"]+-x86_64\.AppImage' | head -n 1 || true)

    if [ -n "$PROTONUP_URL" ]; then
        curl -fL "$PROTONUP_URL" -o /opt/ulos/protonup-qt/ProtonUp-Qt.AppImage
        chmod +x /opt/ulos/protonup-qt/ProtonUp-Qt.AppImage
    else
        echo "[ULOS 03] Warning: GitHub API rate-limited; creating Flatpak auto-installer wrapper for ProtonUp-Qt..."
        cat > /opt/ulos/protonup-qt/ProtonUp-Qt.AppImage <<'EOF'
#!/usr/bin/env bash
if ! flatpak info net.davidotek.pupgui2 >/dev/null 2>&1; then
    zenity --info --title="ProtonUp-Qt" --text="Mengunduh ProtonUp-Qt pertama kali via Flathub..." || true
    flatpak install -y flathub net.davidotek.pupgui2
fi
exec flatpak run net.davidotek.pupgui2 "$@"
EOF
        chmod +x /opt/ulos/protonup-qt/ProtonUp-Qt.AppImage
    fi
fi
