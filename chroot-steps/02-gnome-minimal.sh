#!/usr/bin/env bash
# ==============================================================================
# Step 02: GNOME Minimal Desktop (Dark Mode) + Optional Native Firefox DEB
# ==============================================================================
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

source /tmp/ulos.conf

echo "[ULOS 02] Installing minimal GNOME Desktop (Wayland + Xorg fallback for NVIDIA Optimus)..."
apt-get install -y --no-install-recommends \
    xorg \
    xserver-xorg-video-all \
    xserver-xorg-input-libinput \
    gdm3 \
    gnome-shell \
    gnome-session \
    xdg-desktop-portal \
    xdg-desktop-portal-gnome \
    xdg-desktop-portal-gtk \
    xdg-user-dirs \
    xdg-user-dirs-gtk \
    gnome-console \
    nautilus \
    gvfs-backends \
    gvfs-fuse \
    file-roller \
    gnome-control-center \
    gnome-text-editor \
    gnome-system-monitor \
    gnome-disk-utility \
    gnome-calculator \
    loupe \
    gnome-tweaks \
    gnome-shell-extension-appindicator \
    gnome-software \
    gnome-software-plugin-flatpak \
    network-manager-gnome \
    polkitd \
    pkexec \
    zenity \
    adwaita-icon-theme \
    papirus-icon-theme \
    bibata-cursor-theme \
    timeshift \
    ffmpeg \
    gstreamer1.0-libav \
    gstreamer1.0-plugins-bad \
    gstreamer1.0-plugins-ugly \
    fonts-cantarell \
    fonts-liberation2 \
    fonts-noto-core \
    fonts-noto-color-emoji \
    fonts-crosextra-carlito \
    fonts-crosextra-caladea

if [ "${INSTALL_FIREFOX_DEB:-true}" = "true" ]; then
    echo "[ULOS 02] Configuring official Mozilla APT repository for native Firefox .deb (No Snap)..."
    install -d -m 0755 /etc/apt/keyrings
    curl -fsSL https://packages.mozilla.org/apt/repo-signing-key.gpg -o /etc/apt/keyrings/packages.mozilla.org.asc
    cat > /etc/apt/sources.list.d/mozilla.list <<EOF
deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main
EOF
    cat > /etc/apt/preferences.d/mozilla <<EOF
Package: *
Pin: origin packages.mozilla.org
Pin-Priority: 1000
EOF
    apt-get update
    apt-get install -y --no-install-recommends firefox
fi

echo "[ULOS 02] Compiling ULOS GNOME Minimalist Dark Mode GSettings schemas..."
glib-compile-schemas /usr/share/glib-2.0/schemas/

systemctl set-default graphical.target
