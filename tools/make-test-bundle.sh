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
"$REPO_DIR/install.sh" --shopno -d "$BUNDLE/themes" > /dev/null
cp "$REPO_DIR/tools/shopno-palette" "$REPO_DIR/tools/shopno-accent" "$REPO_DIR/tools/shopno-shell-mode" "$BUNDLE/"
cp -r "$REPO_DIR/src/picom" "$BUNDLE/picom"
cp "$REPO_DIR/src/xfwm4/render.py" "$BUNDLE/shopno-xfwm4-render.py"
cp -r "$REPO_DIR/src/wallpapers" "$BUNDLE/wallpapers"
cp "$REPO_DIR/tools/test-setup.sh" "$BUNDLE/setup.sh"
chmod +x "$BUNDLE/setup.sh" "$BUNDLE/shopno-palette" "$BUNDLE/shopno-accent" "$BUNDLE/shopno-shell-mode"

mkdir -p "$REPO_DIR/release"
tar -C "$STAGE" -Jcf "$REPO_DIR/release/shopno-test.tar.xz" shopno-test
echo "$REPO_DIR/release/shopno-test.tar.xz"
