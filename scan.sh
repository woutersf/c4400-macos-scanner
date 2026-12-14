#!/bin/bash
# Usage: ./scan.sh output.png [resolution]
set -euo pipefail
out="${1:?usage: scan.sh output.png [dpi]}"
dpi="${2:-300}"
dev="$(scanimage -L | sed -n "s/^device \`\(hpaio:[^']*\)'.*/\1/p" | head -1)"
[ -n "$dev" ] || { echo "No hpaio scanner found. Is it on and plugged in?" >&2; exit 1; }
scanimage -d "$dev" --resolution "$dpi" --format=png -o "$out"
echo "Saved $out"
