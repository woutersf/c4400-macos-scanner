#!/bin/bash
# Build AirSane and start it at login, so the scanner shows up in Preview and
# Image Capture whenever it is plugged in. No sudo needed.
# Unofficial, not affiliated with or endorsed by HP.
set -euo pipefail

AIRSANE_REPO=https://github.com/SimulPiscator/AirSane.git
AIRSANE_COMMIT=ac02199dbbef29ce77153e9aa27e360c9031f472
LABEL=io.github.c4400-macos-scanner.airsaned
BREW="$(brew --prefix)"
BIN="$BREW/bin/airsaned"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/airsaned.log"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "==> Installing build dependencies"
brew install cmake sane-backends jpeg-turbo libpng libusb

echo "==> Building AirSane ${AIRSANE_COMMIT:0:7}"
git clone -q "$AIRSANE_REPO" "$TMP/src"
git -C "$TMP/src" checkout -q "$AIRSANE_COMMIT"
mkdir "$TMP/build"
( cd "$TMP/build" && cmake -DCMAKE_BUILD_TYPE=Release ../src >/dev/null && make -j"$(sysctl -n hw.ncpu)" >/dev/null )

echo "==> Stopping any running copy"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true

echo "==> Installing $BIN and the login agent"
# Fresh file plus ad-hoc signature: overwriting a signed binary in place makes macOS kill it
rm -f "$BIN"
cp "$TMP/build/airsaned" "$BIN"
codesign --force --sign - "$BIN"
mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$BIN</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ThrottleInterval</key><integer>10</integer>
  <key>StandardErrorPath</key><string>$LOG</string>
</dict>
</plist>
PLIST
launchctl bootstrap "gui/$(id -u)" "$PLIST"

sleep 6
echo "==> Done. Status:"
launchctl print "gui/$(id -u)/$LABEL" | grep -E "^\s+(state|pid) =" | head -2
echo "If macOS asks whether airsaned may accept incoming connections, click Allow."
echo "Plug in the scanner, then use File > Import from Scanner... in Preview."
echo "Log: $LOG"
