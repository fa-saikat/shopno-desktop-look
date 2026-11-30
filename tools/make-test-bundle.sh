#!/bin/bash
#
# Build a self-contained tarball for trying the theme in an Xfce VM:
# both themes, all wallpaper palettes and wallpapers, the palette switcher
# and a setup
# script. Output: release/shopno-test.tar.xz

set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

BUNDLE="$STAGE/shopno-test"
mkdir -p "$BUNDLE/themes"

python3 "$REPO_DIR/src/colors/make-palettes.py" > /dev/null
"$REPO_DIR/install.sh" -d "$BUNDLE/themes" > /dev/null
cp "$REPO_DIR/tools/shopno-palette" "$BUNDLE/"
cp -r "$REPO_DIR/src/wallpapers" "$BUNDLE/wallpapers"
cp "$REPO_DIR/tools/test-setup.sh" "$BUNDLE/setup.sh"
chmod +x "$BUNDLE/setup.sh" "$BUNDLE/shopno-palette"

mkdir -p "$REPO_DIR/release"
tar -C "$STAGE" -Jcf "$REPO_DIR/release/shopno-test.tar.xz" shopno-test
echo "$REPO_DIR/release/shopno-test.tar.xz"
