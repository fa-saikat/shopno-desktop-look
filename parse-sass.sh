#!/bin/bash
#
# Compile the GTK SASS to check it builds. Output goes to build/ (ignored);
# install.sh compiles its own copy, so nothing here is committed.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="$REPO_DIR/build"
SASSC_OPT=('-M' '-t' 'expanded')

command -v sassc > /dev/null || { echo "sassc is required." >&2; exit 1; }

cp -f "$REPO_DIR/src/_sass/_tweaks.scss" "$REPO_DIR/src/_sass/_tweaks-temp.scss"
mkdir -p "$OUT_DIR"

for gtk in 3.0 4.0; do
  for color in '' '-Dark'; do
    echo "== gtk-$gtk gtk$color.css"
    sassc "${SASSC_OPT[@]}" "$REPO_DIR/src/gtk/$gtk/gtk$color.scss" "$OUT_DIR/gtk-$gtk$color.css"
  done
done

echo "== done!"
