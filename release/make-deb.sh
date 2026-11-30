#!/bin/bash
#
# Build the shopno-gtk-themes .deb into release/.
# Needs: dpkg-dev debhelper sassc python3-cairo
#
#   release/make-deb.sh

set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

mkdir "$WORK/src"
git -C "$REPO_DIR" ls-files -z --cached --others --exclude-standard \
  | (cd "$REPO_DIR" && xargs -0 cp --parents -t "$WORK/src")
cp -r "$WORK/src/packaging/debian" "$WORK/src/debian"

(cd "$WORK/src" && dpkg-checkbuilddeps && dpkg-buildpackage -b -us -uc > "$WORK/build.log" 2>&1) \
  || { tail -30 "$WORK/build.log" >&2; exit 1; }

cp "$WORK/"*.deb "$REPO_DIR/release/"
ls -l "$REPO_DIR/release/"*.deb
