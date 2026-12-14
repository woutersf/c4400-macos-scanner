#!/bin/bash
# One-line installer:
#   curl -fsSL https://raw.githubusercontent.com/woutersf/c4400-macos-scanner/main/install.sh | bash
# Unofficial, not affiliated with or endorsed by HP.
set -euo pipefail

REPO=woutersf/c4400-macos-scanner
command -v brew >/dev/null || { echo "Homebrew is required: https://brew.sh" >&2; exit 1; }
if [ "$(uname -m)" != "arm64" ]; then
  echo "The prebuilt package is for Apple Silicon. On Intel, clone the repo and run ./build.sh" >&2
  exit 1
fi

BREW="$(brew --prefix)"
HPLIP_HOME="$BREW/hplip"
CONF_DIR="$BREW/etc/hp"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "==> Installing SANE and libusb"
brew install sane-backends libusb

echo "==> Downloading latest release"
curl -fL -o "$TMP/pkg.tar.gz" \
  "https://github.com/$REPO/releases/latest/download/c4400-macos-scanner-arm64.tar.gz"
tar xzf "$TMP/pkg.tar.gz" -C "$TMP"
P="$TMP/c4400-macos-scanner"

echo "==> Installing"
mkdir -p "$HPLIP_HOME/lib" "$HPLIP_HOME/data/models" "$CONF_DIR"
cp "$P"/lib/*.dylib "$HPLIP_HOME/lib/"
cp "$P/data/models/models.dat" "$HPLIP_HOME/data/models/"
cp "$P/sane/libsane-hpaio.1.so" "$BREW/lib/sane/"
ln -sf libsane-hpaio.1.so "$BREW/lib/sane/libsane-hpaio.so"
printf '[hplip]\nversion=3.25.8\n\n[dirs]\nhome=%s\nrun=/tmp\ndata=%s/data\n' \
  "$HPLIP_HOME" "$HPLIP_HOME" > "$CONF_DIR/hplip.conf"
grep -q '^hpaio' "$BREW/etc/sane.d/dll.conf" || echo hpaio >> "$BREW/etc/sane.d/dll.conf"

echo "==> Done. Detected scanners:"
scanimage -L || true
echo "Scan with: scanimage -d <device above> --format=png -o scan.png"
