#!/usr/bin/env bash
# ==============================================================================
# ULOS Automated ISO Builder (Runs inside WSL2 Ubuntu 24.04 ext4 filesystem)
# Usage: sudo ./build.sh [--clean] [--output-dir /mnt/d/ULOS-ISO]
# ==============================================================================
set -euo pipefail

CLEAN_BUILD=false
OUTPUT_DIR="/var/tmp/ulos-output"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --clean)
            CLEAN_BUILD=true
            shift
            ;;
        --output-dir)
            OUTPUT_DIR="$2"
            shift 2
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

if [ "$(id -u)" -ne 0 ]; then
    echo "Error: build.sh must be run as root."
    exit 1
fi

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="/var/tmp/ulos-build"
STAGE_SRC="${WORK_DIR}/src"
CHROOT_DIR="${WORK_DIR}/chroot"
ISO_DIR="${WORK_DIR}/iso"

echo "=================================================================="
echo "           ULOS 1.0 - Automated Linux Distro Builder              "
echo "=================================================================="

if [ "$CLEAN_BUILD" = true ] && [ -d "$WORK_DIR" ]; then
    echo "[Init] Cleaning previous build directory (${WORK_DIR})..."
    umount -lf "${CHROOT_DIR}/dev/pts" 2>/dev/null || true
    umount -lf "${CHROOT_DIR}/dev"     2>/dev/null || true
    umount -lf "${CHROOT_DIR}/proc"    2>/dev/null || true
    umount -lf "${CHROOT_DIR}/sys"     2>/dev/null || true
    rm -rf "$WORK_DIR"
fi

mkdir -p "$WORK_DIR" "$STAGE_SRC" "$ISO_DIR" "$OUTPUT_DIR"

# Copy project sources into native Linux ext4 dir, strip Windows CRLF (\r), and sanitize NTFS 0777 permissions!
rsync -rlptD --delete --chmod=Du=rwx,Dg=rx,Do=rx,Fu=rw,Fg=r,Fo=r "$SRC_DIR/" "$STAGE_SRC/"
find "$STAGE_SRC" -type f \( -name "*.sh" -o -name "*.conf" -o -name "*.pref" -o -name "*.desktop" -o -name "*.rules" -o -name "*.override" -o -name "*.yaml" -o -name "*.xml" -o -name "*.plymouth" -o -name "*.script" -o -name "theme.txt" -o -name "ulos-gpu-setup" -o -name "ulos-update" -o -name "ulos-hub" -o -name "hedgehog-gpu-setup" -o -name "hedgehog-update" -o -name "hedgehog-hub" \) -exec sed -i 's/\r$//' {} +
chmod 755 "${STAGE_SRC}/build.sh" "${STAGE_SRC}/chroot-steps/"*.sh "${STAGE_SRC}/overlays/usr/local/bin/"*
chmod 600 "${STAGE_SRC}/overlays/etc/netplan/"*.yaml 2>/dev/null || true

source "${STAGE_SRC}/ulos.conf"

if ! command -v grub-mkrescue >/dev/null 2>&1 || ! command -v mksquashfs >/dev/null 2>&1 || ! command -v debootstrap >/dev/null 2>&1; then
    echo "[Host] Installing ISO build dependencies in WSL2..."
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y \
        debootstrap \
        squashfs-tools \
        xorriso \
        grub-pc-bin \
        grub-efi-amd64-bin \
        mtools \
        dosfstools \
        rsync \
        curl \
        ca-certificates
else
    echo "[Host] WSL2 ISO build dependencies already installed."
fi

cleanup_mounts() {
    echo "[Cleanup] Unmounting chroot virtual filesystems safely..."
    rm -f "${CHROOT_DIR}/usr/sbin/policy-rc.d" 2>/dev/null || true
    umount -lf "${CHROOT_DIR}/dev/pts" 2>/dev/null || true
    umount -lf "${CHROOT_DIR}/dev"     2>/dev/null || true
    umount -lf "${CHROOT_DIR}/proc"    2>/dev/null || true
    umount -lf "${CHROOT_DIR}/sys"     2>/dev/null || true
}
trap cleanup_mounts EXIT INT TERM

# 1. Bootstrap Ubuntu Base if not already bootstrapped
if [ ! -f "${CHROOT_DIR}/bin/bash" ]; then
    echo "[Step 0/5] Running debootstrap (${UBUNTU_SUITE} ${TARGET_ARCH})..."
    mkdir -p "$CHROOT_DIR"
    debootstrap --arch="${TARGET_ARCH}" "${UBUNTU_SUITE}" "$CHROOT_DIR" "${UBUNTU_MIRROR}"
else
    echo "[Step 0/5] Existing debootstrap rootfs found; reusing (use --clean for fresh bootstrap)."
fi

# 2. Prepare chroot mounts, DNS, policy-rc.d, and initial overlays
echo "[Chroot] Preparing virtual filesystems and overlays..."
mount --bind /dev "${CHROOT_DIR}/dev"
mount -t devpts devpts "${CHROOT_DIR}/dev/pts"
mount -t proc proc "${CHROOT_DIR}/proc"
mount -t sysfs sysfs "${CHROOT_DIR}/sys"

cp -L /etc/resolv.conf "${CHROOT_DIR}/etc/resolv.conf"

# Prevent services from starting inside WSL2 chroot during package installation
cat > "${CHROOT_DIR}/usr/sbin/policy-rc.d" <<'EOF'
#!/bin/sh
exit 101
EOF
chmod +x "${CHROOT_DIR}/usr/sbin/policy-rc.d"

# Copy overlays (including nosnap.pref) before installing packages without clobbering system dir permissions
cp -a "${STAGE_SRC}/overlays/." "${CHROOT_DIR}/"
cp -f "${STAGE_SRC}/ulos.conf" "${CHROOT_DIR}/tmp/ulos.conf"
cp -rf "${STAGE_SRC}/chroot-steps" "${CHROOT_DIR}/tmp/"
chmod +x "${CHROOT_DIR}/tmp/chroot-steps/"*.sh

# 3. Execute modular chroot build steps (with resume checkpoints)
mkdir -p "${CHROOT_DIR}/var/lib/ulos-build"

if [ ! -f "${CHROOT_DIR}/var/lib/ulos-build/step-01.done" ]; then
    echo "[Step 1/5] Running 01-base-nosnap.sh..."
    chroot "$CHROOT_DIR" /tmp/chroot-steps/01-base-nosnap.sh
    touch "${CHROOT_DIR}/var/lib/ulos-build/step-01.done"
else
    echo "[Step 1/5] Checkpoint found: skipping 01-base-nosnap.sh."
fi

if [ ! -f "${CHROOT_DIR}/var/lib/ulos-build/step-02.done" ]; then
    echo "[Step 2/5] Running 02-gnome-minimal.sh..."
    chroot "$CHROOT_DIR" /tmp/chroot-steps/02-gnome-minimal.sh
    touch "${CHROOT_DIR}/var/lib/ulos-build/step-02.done"
else
    echo "[Step 2/5] Checkpoint found: skipping 02-gnome-minimal.sh."
fi

if [ ! -f "${CHROOT_DIR}/var/lib/ulos-build/step-03.done" ]; then
    echo "[Step 3/5] Running 03-gaming-stack.sh..."
    chroot "$CHROOT_DIR" /tmp/chroot-steps/03-gaming-stack.sh
    touch "${CHROOT_DIR}/var/lib/ulos-build/step-03.done"
else
    echo "[Step 3/5] Checkpoint found: skipping 03-gaming-stack.sh."
fi

# Re-sync overlays so ULOS custom configs win over any package defaults
cp -a "${STAGE_SRC}/overlays/." "${CHROOT_DIR}/"
cp -f "${STAGE_SRC}/ulos.conf" "${CHROOT_DIR}/tmp/ulos.conf"

# Normalize any 0777 permissions inherited from earlier Windows NTFS mounts
chmod 0755 "${CHROOT_DIR}" "${CHROOT_DIR}/etc" "${CHROOT_DIR}/usr" "${CHROOT_DIR}/var" "${CHROOT_DIR}/opt"
find "${CHROOT_DIR}/etc" "${CHROOT_DIR}/usr" -type d -perm 0777 -exec chmod 0755 {} +
find "${CHROOT_DIR}/etc" "${CHROOT_DIR}/usr/share" -type f -perm 0777 -exec chmod 0644 {} +
chmod 0755 "${CHROOT_DIR}/usr/local/bin/"*
chmod 0600 "${CHROOT_DIR}/etc/netplan/"*.yaml 2>/dev/null || true

chroot "$CHROOT_DIR" glib-compile-schemas /usr/share/glib-2.0/schemas/

echo "[Step 4/5] Running 04-branding-installer.sh..."
chroot "$CHROOT_DIR" /tmp/chroot-steps/04-branding-installer.sh

# Remove temporary chroot build files & unmount virtual filesystems
rm -rf "${CHROOT_DIR}/tmp/chroot-steps" "${CHROOT_DIR}/tmp/ulos.conf" "${CHROOT_DIR}/var/lib/ulos-build"
cleanup_mounts
trap - EXIT INT TERM

# Ensure essential root mountpoint directories and systemd-resolved DNS symlink exist cleanly
mkdir -p "${CHROOT_DIR}/proc" "${CHROOT_DIR}/sys" "${CHROOT_DIR}/dev" "${CHROOT_DIR}/run" "${CHROOT_DIR}/mnt" "${CHROOT_DIR}/media" "${CHROOT_DIR}/tmp" "${CHROOT_DIR}/var/tmp"
chmod 0755 "${CHROOT_DIR}/proc" "${CHROOT_DIR}/sys" "${CHROOT_DIR}/dev" "${CHROOT_DIR}/run" "${CHROOT_DIR}/mnt" "${CHROOT_DIR}/media"
chmod 1777 "${CHROOT_DIR}/tmp" "${CHROOT_DIR}/var/tmp"
ln -sf ../run/systemd/resolve/stub-resolv.conf "${CHROOT_DIR}/etc/resolv.conf"

# 4. Assemble Live ISO Layout & Compress SquashFS
echo "[Step 5/5] Assembling ULOS bootable hybrid ISO (UEFI + Legacy BIOS)..."
rm -rf "$ISO_DIR"
mkdir -p "${ISO_DIR}/casper" "${ISO_DIR}/boot/grub" "${ISO_DIR}/.disk"

KERNEL_FILE=$(ls -1v "${CHROOT_DIR}"/boot/vmlinuz-* | tail -n 1)
INITRD_FILE=$(ls -1v "${CHROOT_DIR}"/boot/initrd.img-* | tail -n 1)
cp -f "$KERNEL_FILE" "${ISO_DIR}/casper/vmlinuz"
cp -f "$INITRD_FILE" "${ISO_DIR}/casper/initrd"

chroot "$CHROOT_DIR" dpkg-query -W --showformat='${Package} ${Version}\n' > "${ISO_DIR}/casper/filesystem.manifest"
printf "%s" "$(du -sx --block-size=1 "$CHROOT_DIR" | cut -f1)" > "${ISO_DIR}/casper/filesystem.size"

echo "${DISTRO_PRETTY_NAME} - Release ${TARGET_ARCH} ($(date +%Y%m%d))" > "${ISO_DIR}/.disk/info"

if [ -d "${CHROOT_DIR}/boot/grub/themes/hedgehogos" ]; then
    mkdir -p "${ISO_DIR}/boot/grub/themes"
    cp -a "${CHROOT_DIR}/boot/grub/themes/hedgehogos" "${ISO_DIR}/boot/grub/themes/"
fi

cat > "${ISO_DIR}/boot/grub/grub.cfg" <<EOF
set default="0"
set timeout=8

insmod all_video
insmod gfxterm
insmod png
terminal_output gfxterm
if [ -f /boot/grub/themes/hedgehogos/theme.txt ]; then
    set theme=/boot/grub/themes/hedgehogos/theme.txt
fi

set menu_color_normal=white/black
set menu_color_highlight=black/cyan

menuentry "Try or Install ${DISTRO_NAME} ${DISTRO_VERSION}" {
    set gfxpayload=keep
    linux   /casper/vmlinuz boot=casper quiet splash ---
    initrd  /casper/initrd
}

menuentry "${DISTRO_NAME} ${DISTRO_VERSION} (Safe Graphics / NVIDIA Fallback)" {
    set gfxpayload=keep
    linux   /casper/vmlinuz boot=casper nomodeset quiet splash ---
    initrd  /casper/initrd
}

menuentry "Boot from Next Volume" {
    exit 1
}

menuentry "UEFI Firmware Settings" {
    fwsetup
}
EOF

echo "[SquashFS] Compressing root filesystem with zstd..."
mksquashfs "$CHROOT_DIR" "${ISO_DIR}/casper/filesystem.squashfs" \
    -comp zstd -Xcompression-level 15 -b 1M -noappend \
    -wildcards -e "proc/*" "sys/*" "dev/*" "run/*" "tmp/*"

ISO_PATH="${OUTPUT_DIR}/${ISO_FILENAME}"
echo "[ISO] Building bootable image at ${ISO_PATH}..."
grub-mkrescue -o "$ISO_PATH" "$ISO_DIR" -- -volid "$ISO_VOLID"

cp -f "${ISO_DIR}/casper/filesystem.manifest" "${OUTPUT_DIR}/${ISO_FILENAME%.iso}.manifest"
(cd "$OUTPUT_DIR" && sha256sum "$ISO_FILENAME" > "${ISO_FILENAME}.sha256")

# 5. Automated Build Verification
echo ""
echo "=================================================================="
echo "               Running Automated ISO Verification                 "
echo "=================================================================="
if grep -q "^snapd " "${ISO_DIR}/casper/filesystem.manifest"; then
    echo "[FAIL] snapd was unexpectedly found in filesystem.manifest!"
    exit 1
else
    echo "[PASS] Zero snapd bloatware confirmed."
fi

for pkg in gnome-shell gamemode calamares timeshift ufw plymouth; do
    if grep -q "^${pkg} " "${ISO_DIR}/casper/filesystem.manifest"; then
        echo "[PASS] Core component verified: ${pkg}"
    else
        echo "[FAIL] Missing required component: ${pkg}"
        exit 1
    fi
done

for mp in dev proc run sys tmp; do
    if unsquashfs -ll "${ISO_DIR}/casper/filesystem.squashfs" "${mp}" | grep -q "squashfs-root/${mp}"; then
        echo "[PASS] Essential mountpoint directory verified in SquashFS: /${mp}"
    else
        echo "[FAIL] Missing essential mountpoint directory in SquashFS: /${mp}"
        exit 1
    fi
done

xorriso -indev "$ISO_PATH" -report_el_torito as_mkisofs | head -n 20 || true

echo ""
echo "=================================================================="
echo "SUCCESS! ULOS ISO is ready:"
echo "  ISO File : ${ISO_PATH}"
echo "  Size     : $(du -h "$ISO_PATH" | cut -f1)"
echo "  SHA256   : $(cat "${ISO_PATH}.sha256")"
echo "=================================================================="
