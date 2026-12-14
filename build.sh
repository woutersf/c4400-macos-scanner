#!/bin/bash
# Build and install the HPLIP "hpaio" SANE backend on macOS (Apple Silicon or Intel).
# Unofficial, not affiliated with or endorsed by HP.
set -euo pipefail

HPLIP_VERSION=3.25.8
HPLIP_SHA256=1cf6d6c28735435c8eb6646e83bcfb721e51c4b1f0e8cf9105a6faf96dc9ad25
HERE="$(cd "$(dirname "$0")" && pwd)"
BREW="$(brew --prefix)"
HPLIP_HOME="$BREW/hplip"
CONF_DIR="$BREW/etc/hp"
WORK="${WORK:-$(mktemp -d)}"
INSTALL="${INSTALL:-1}"

echo "==> Installing dependencies with Homebrew"
brew install sane-backends libusb jpeg-turbo net-snmp autoconf automake libtool pkg-config python

PY="$(brew --prefix python)/bin/python3"
PYINC="$("$PY" -c 'import sysconfig;print(sysconfig.get_paths()["include"])')"
PYVER="$("$PY" -c 'import sys;print("%d.%d"%sys.version_info[:2])')"
# HPLIP configure truncates the Python version when it looks for Python.h
mkdir -p "$WORK/pyshim"
ln -sfn "$PYINC" "$WORK/pyshim/python3.1"
ln -sfn "$PYINC" "$WORK/pyshim/python$PYVER"

echo "==> Downloading HPLIP $HPLIP_VERSION"
curl -fL -o "$WORK/hplip.tar.gz" \
  "https://downloads.sourceforge.net/project/hplip/hplip/$HPLIP_VERSION/hplip-$HPLIP_VERSION.tar.gz"
echo "$HPLIP_SHA256  $WORK/hplip.tar.gz" | shasum -a 256 -c -
tar xzf "$WORK/hplip.tar.gz" -C "$WORK"
cd "$WORK/hplip-$HPLIP_VERSION"

echo "==> Applying macOS patch"
patch -p1 < "$HERE/macos-hpaio.patch"

echo "==> Configuring"
export PKG_CONFIG_PATH="$BREW/lib/pkgconfig"
PYTHON="$PY" ./configure --prefix="$HPLIP_HOME" \
  --disable-network-build --disable-fax-build --disable-doc-build \
  --disable-qt4 --disable-qt5 --disable-gui-build --disable-pp-build \
  --disable-hpcups-install --disable-hpps-install --disable-cups-drv-install \
  --disable-cups-ppd-install --disable-foomatic-ppd-install \
  --disable-foomatic-drv-install --disable-foomatic-rip-hplip-install \
  --disable-imageProcessor-build --disable-dbus-build --disable-lite-build \
  --disable-libusb01_build --disable-udev_sysfs_rules --disable-policykit \
  --enable-scan-build \
  CPPFLAGS="-I$WORK/pyshim -I$BREW/include -I$BREW/include/libusb-1.0" \
  LDFLAGS="-L$BREW/lib" >/dev/null

# Keep config under the Homebrew prefix so no root is needed.
sed -i '' "s|/etc/hp|$CONF_DIR|g" Makefile

echo "==> Building"
make -j"$(sysctl -n hw.ncpu)" \
  CFLAGS="-include unistd.h -DCONFDIR=\\\"$CONF_DIR\\\" -Wno-implicit-function-declaration -Wno-deprecated-non-prototype" \
  libsane-hpaio.la >/dev/null

if [ "$INSTALL" != "1" ]; then
  echo "Build done, install skipped. Output: $WORK/hplip-$HPLIP_VERSION/.libs"
  exit 0
fi

echo "==> Installing"
mkdir -p "$HPLIP_HOME/lib" "$HPLIP_HOME/data/models" "$CONF_DIR"
cp -a .libs/libhpip.0.dylib .libs/libhpmud.0.dylib .libs/libhpipp.0.dylib "$HPLIP_HOME/lib/"
cp .libs/libsane-hpaio.1.so "$BREW/lib/sane/"
ln -sf libsane-hpaio.1.so "$BREW/lib/sane/libsane-hpaio.so"
cp data/models/models.dat "$HPLIP_HOME/data/models/"
printf '[hplip]\nversion=%s\n\n[dirs]\nhome=%s\nrun=/tmp\ndata=%s/data\n' \
  "$HPLIP_VERSION" "$HPLIP_HOME" "$HPLIP_HOME" > "$CONF_DIR/hplip.conf"
grep -q '^hpaio' "$BREW/etc/sane.d/dll.conf" || echo hpaio >> "$BREW/etc/sane.d/dll.conf"

echo "==> Done. Detected scanners:"
scanimage -L
