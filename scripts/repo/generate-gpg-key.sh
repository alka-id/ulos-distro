#!/usr/bin/env bash
# ==============================================================================
# Helper: Generate Official GPG Signing Key for ULOS / HedgehogOS APT Repository
# Usage: ./scripts/repo/generate-gpg-key.sh "Your Name" "your-email@example.com"
# ==============================================================================
set -euo pipefail

MAINTAINER_NAME="${1:-HedgehogOS Archive Signing Key}"
MAINTAINER_EMAIL="${2:-maintainer@hedgehogos.local}"

echo "Membuat kunci kriptografi GPG RSA-4096 untuk: ${MAINTAINER_NAME} <${MAINTAINER_EMAIL}>..."

gpg --batch --generate-key <<EOF
%no-protection
Key-Type: RSA
Key-Length: 4096
Subkey-Type: RSA
Subkey-Length: 4096
Name-Real: ${MAINTAINER_NAME}
Name-Email: ${MAINTAINER_EMAIL}
Expire-Date: 0
%commit
EOF

KEY_ID=$(gpg --list-secret-keys --with-colons "${MAINTAINER_EMAIL}" | awk -F: '/^sec:/ {print $5; exit}')

echo ""
echo "=================================================================="
echo "Kunci GPG berhasil dibuat! Key ID: ${KEY_ID}"
echo "=================================================================="
echo "1. Untuk menandatangani repositori lokal:"
echo "   export GPG_KEY_ID=${KEY_ID}"
echo "   ./scripts/repo/build-apt-repo.sh"
echo ""
echo "2. Untuk GitHub Actions otomatis (Settings -> Secrets -> Actions):"
echo "   Buat secret bernama GPG_PRIVATE_KEY berisi hasil perintah berikut:"
echo "   gpg --armor --export-secret-keys ${KEY_ID}"
echo "=================================================================="
