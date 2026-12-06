#!/bin/bash
#
# Install the Shopno Kvantum (Qt) themes: one folder per palette, each with
# its light and dark theme, as Kvantum expects:
#
#   Padma/Padma.{kvconfig,svg}  Padma/PadmaDark.{kvconfig,svg}
#   Krishnachura/...  Borsha/...
#
# and the matching KDE color schemes (Padma.colors, ...) that KDE apps need
# besides Kvantum, in COLORS. No Bohurupi yet: its colors come from the
# wallpaper, which these fixed themes can't follow.
#
#   ./install-kvantum.sh [-d DEST] [-c COLORS]
#
# DEST defaults to /usr/share/Kvantum as root, ~/.config/Kvantum otherwise;
# COLORS to /usr/share/color-schemes, ~/.local/share/color-schemes.
# Pick a theme in Kvantum Manager, or with shopno-palette-switcher.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC_DIR="$REPO_DIR/src"

if [[ "$UID" -eq 0 ]]; then
  dest="/usr/share/Kvantum"
  colors="/usr/share/color-schemes"
else
  dest="${XDG_CONFIG_HOME:-$HOME/.config}/Kvantum"
  colors="${XDG_DATA_HOME:-$HOME/.local/share}/color-schemes"
fi

while [[ "$#" -gt 0 ]]; do
  case "$1" in
    -d|--dest) dest="$2"; shift 2 ;;
    -c|--colors) colors="$2"; shift 2 ;;
    -h|--help) sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "ERROR: Unrecognized option '$1'." >&2; exit 1 ;;
  esac
done

python3 -c 'import cairo' 2> /dev/null || { echo "ERROR: python3-cairo is required." >&2; exit 1; }

for palette in padma krishnachura borsha; do
  name="${palette^}"
  colors_dir="$SRC_DIR/colors/palettes/$palette"
  dir="$dest/$name"
  echo "Installing '$dir'..."
  rm -rf "${dir:?}"
  python3 "$SRC_DIR/kvantum/build.py" "$colors_dir/colors.css" light "$name" "$dir"
  python3 "$SRC_DIR/kvantum/build.py" "$colors_dir/colors-dark.css" dark "${name}Dark" "$dir"
  install -Dm644 -t "$colors" "$dir/$name.colors" "$dir/${name}Dark.colors"
  rm "$dir/$name.colors" "$dir/${name}Dark.colors"
done

echo
echo "Done."
