#! /bin/bash
#
# Build the six themes (Padma, Krishnachura, Borsha; light and dark) and
# pack them into one tarball: release/shopno-gtk-themes.tar.xz

set -euo pipefail

RELEASE_DIR="$(cd "$(dirname "$0")" && pwd)"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

"$RELEASE_DIR/../install.sh" -d "$STAGE" > /dev/null
rm -f "$RELEASE_DIR/shopno-gtk-themes.tar.xz"
tar -C "$STAGE" -Jcf "$RELEASE_DIR/shopno-gtk-themes.tar.xz" .
echo "$RELEASE_DIR/shopno-gtk-themes.tar.xz"
