#! /bin/bash
#
# Build Shopno and Shopno-Dark and pack them into one tarball.

set -euo pipefail

RELEASE_DIR="$(cd "$(dirname "$0")" && pwd)"
THEME_NAME=Shopno

cd "$RELEASE_DIR/.."
./install.sh -d "$RELEASE_DIR"

cd "$RELEASE_DIR"
rm -f "$THEME_NAME.tar.xz"
tar -Jcf "$THEME_NAME.tar.xz" "$THEME_NAME" "$THEME_NAME-Dark"
rm -rf "$THEME_NAME" "$THEME_NAME-Dark"
