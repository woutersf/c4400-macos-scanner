#!/bin/bash
# Remove everything c4400-macos-scanner installed.
set -uo pipefail
BREW="$(brew --prefix)"
LABEL=io.github.c4400-macos-scanner.airsaned
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist" "$BREW/bin/airsaned" "$HOME/Library/Logs/airsaned.log"
rm -rf "$BREW/hplip" "$BREW/etc/hp"
rm -f "$BREW"/lib/sane/libsane-hpaio*
sed -i '' '/^hpaio$/d' "$BREW/etc/sane.d/dll.conf" 2>/dev/null
echo "Removed. (Homebrew packages such as sane-backends were left in place.)"
