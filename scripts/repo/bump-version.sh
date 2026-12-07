#!/usr/bin/env bash
# ==============================================================================
# ULOS / HedgehogOS - Package Version Bump Helper for Incremental Updates
# Usage:
#   ./scripts/repo/bump-version.sh system 1.0.1 "Menambahkan /etc/gamemode.ini"
#   ./scripts/repo/bump-version.sh artwork 1.0.1 "Menambahkan wallpaper baru"
#   ./scripts/repo/bump-version.sh hub 1.0.1 "Menambahkan aplikasi ULOS Hub"
#   ./scripts/repo/bump-version.sh all 1.0.1 "Rilis update kecil v1.0.1"
# ==============================================================================
set -euo pipefail

TARGET="${1:-}"
NEW_VER="${2:-}"
NOTE="${3:-Pembaruan rutin paket ULOS}"

if [ -z "$TARGET" ] || [ -z "$NEW_VER" ]; then
    echo "Penggunaan: $0 <system|artwork|hub|all> <versi-baru> [catatan-perubahan]"
    echo "Contoh    : $0 hub 1.0.2 \"Perbaikan tampilan ULOS Hub\""
    exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

update_control() {
    local pkg="$1"
    local ctrl="${ROOT_DIR}/packaging/${pkg}/DEBIAN/control"
    if [ ! -f "$ctrl" ]; then
        echo "File tidak ditemukan: $ctrl"
        exit 1
    fi
    sed -i "s/^Version: .*/Version: ${NEW_VER}/" "$ctrl"
    echo "[OK] ${pkg} -> versi ${NEW_VER}"
}

case "$TARGET" in
    system)
        update_control "ulos-system"
        ;;
    artwork)
        update_control "ulos-artwork"
        ;;
    hub)
        update_control "ulos-hub"
        ;;
    all)
        update_control "ulos-system"
        update_control "ulos-artwork"
        update_control "ulos-hub"
        ;;
    *)
        echo "Target tidak dikenal: $TARGET (pilih: system, artwork, hub, atau all)"
        exit 1
        ;;
esac

TODAY=$(date +%Y-%m-%d)
CHANGELOG="${ROOT_DIR}/CHANGELOG.md"
if [ -f "$CHANGELOG" ] && ! grep -q "## \[${NEW_VER}\]" "$CHANGELOG"; then
    TMP_FILE=$(mktemp)
    awk -v ver="$NEW_VER" -v dt="$TODAY" -v target="$TARGET" -v note="$NOTE" '
        /## \[Unreleased\]/ {
            print;
            found=1;
            next;
        }
        found && /^---$/ && !inserted {
            print;
            print "";
            print "## [" ver "] - " dt;
            print "### Changed (" target ")";
            print "- " note;
            inserted=1;
            next;
        }
        { print }
    ' "$CHANGELOG" > "$TMP_FILE"
    mv "$TMP_FILE" "$CHANGELOG"
    echo "[OK] CHANGELOG.md diperbarui untuk versi ${NEW_VER}"
fi

echo ""
echo "Langkah selanjutnya untuk menerbitkan update:"
echo "  git add packaging/ CHANGELOG.md overlays/"
echo "  git commit -m \"chore(release): bump ${TARGET} to ${NEW_VER}\""
echo "  git push origin main"
