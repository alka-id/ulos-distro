#!/usr/bin/env bash
# ==============================================================================
# Step 01: Base System, Kernel, Hardware Support, Flatpak & Anti-Snap Setup
# ==============================================================================
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

source /tmp/ulos.conf

echo "[ULOS 01] Configuring APT repositories (${UBUNTU_SUITE}) and No-Snap policy..."
cat > /etc/apt/sources.list <<EOF
deb ${UBUNTU_MIRROR} ${UBUNTU_SUITE} main restricted universe multiverse
deb ${UBUNTU_MIRROR} ${UBUNTU_SUITE}-updates main restricted universe multiverse
deb ${UBUNTU_MIRROR} ${UBUNTU_SUITE}-backports main restricted universe multiverse
deb http://security.ubuntu.com/ubuntu ${UBUNTU_SUITE}-security main restricted universe multiverse
EOF

# Enable 32-bit architecture early (required for Steam & 32-bit Vulkan/Mesa)
dpkg --add-architecture i386
apt-get update

# Purge snapd if anything pulled it in, nosnap.pref already pins it to -10
apt-get purge -y snapd || true

echo "[ULOS 01] Installing base system, locales, kernel HWE, Casper live boot, and laptop power tools..."
apt-get install -y \
    systemd-sysv \
    dbus-user-session \
    locales \
    sudo \
    ca-certificates \
    curl \
    wget \
    gnupg \
    apt-transport-https \
    software-properties-common \
    bash-completion \
    nano \
    less \
    pciutils \
    usbutils \
    lshw \
    dmidecode \
    laptop-detect \
    casper \
    linux-generic-hwe-24.04 \
    linux-firmware \
    intel-microcode \
    amd64-microcode \
    grub2-common \
    grub-pc-bin \
    grub-efi-amd64-bin \
    grub-efi-amd64-signed \
    shim-signed \
    efibootmgr \
    os-prober \
    dosfstools \
    e2fsprogs \
    btrfs-progs \
    ntfs-3g \
    parted \
    gdisk \
    rsync \
    squashfs-tools \
    network-manager \
    wireless-tools \
    wpasupplicant \
    rfkill \
    bluez \
    pipewire-audio \
    wireplumber \
    zram-tools \
    thermald \
    power-profiles-daemon \
    irqbalance \
    plymouth \
    plymouth-themes \
    ufw \
    flatpak

echo "[ULOS 01] Generating locales..."
locale-gen en_US.UTF-8 id_ID.UTF-8
update-locale LANG=en_US.UTF-8

echo "[ULOS 01] Registering Flathub repository..."
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true

systemctl enable NetworkManager
systemctl enable thermald || true
systemctl enable power-profiles-daemon || true
systemctl enable zramswap || true
systemctl enable irqbalance || true

if [ -f /usr/share/plymouth/themes/hedgehogos/hedgehogos.plymouth ]; then
    echo "[HedgehogOS 01] Setting custom Plymouth boot splash theme..."
    update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth \
        /usr/share/plymouth/themes/hedgehogos/hedgehogos.plymouth 200
    update-alternatives --set default.plymouth /usr/share/plymouth/themes/hedgehogos/hedgehogos.plymouth
fi

echo "[HedgehogOS 01] Enabling UFW firewall with safe desktop defaults..."
ufw default deny incoming || true
ufw default allow outgoing || true
ufw --force enable || true
systemctl enable ufw || true
