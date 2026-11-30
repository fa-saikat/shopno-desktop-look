#!/bin/bash
#
# Shopno GTK theme installer.
# Based on the Fluent gtk theme installer by vinceliuice (GPL-3.0).

set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC_DIR="$REPO_DIR/src"

ROOT_UID=0

if [[ "$UID" -eq "$ROOT_UID" ]]; then
  DEST_DIR="/usr/share/themes"
elif [[ -n "${XDG_DATA_HOME:-}" ]]; then
  DEST_DIR="$XDG_DATA_HOME/themes"
elif [[ -d "$HOME/.themes" ]]; then
  DEST_DIR="$HOME/.themes"
else
  DEST_DIR="$HOME/.local/share/themes"
fi

SASSC_OPT=('-M' '-t' 'expanded')

THEME_NAME=Shopno
COLOR_VARIANTS=('' '-Dark')

usage() {
cat << EOF
Usage: $0 [OPTION]...

OPTIONS:
  -d, --dest DIR          Destination directory (Default: $DEST_DIR)
  -n, --name NAME         Theme name (Default: $THEME_NAME)
  -c, --color VARIANT     Color variant(s) [light|dark] (Default: both)
  -l, --libadwaita        Link gtk-4.0 into ~/.config/gtk-4.0 for libadwaita
  -u, --uninstall         Remove the installed theme(s) (with -l: remove the link)
  -h, --help              Show help
EOF
}

has_command() {
  command -v "$1" > /dev/null
}

require_cairo() {
  if ! python3 -c 'import cairo' 2> /dev/null; then
    echo "python3-cairo is required to render the xfwm4 theme."
    if has_command apt-get; then
      sudo apt-get install -y python3-cairo
    else
      echo "Install pycairo and re-run." >&2
      exit 1
    fi
  fi
}

require_sassc() {
  if ! has_command sassc; then
    echo "sassc is required to build the CSS."
    if has_command apt-get; then
      sudo apt-get install -y sassc
    else
      echo "Install sassc and re-run." >&2
      exit 1
    fi
  fi
}

# Compile the SASS for one color variant into a build directory.
# The CSS only references @shopno_* named colors; the values live in
# colors.css / colors-dark.css next to it.
build_css() {
  local color="$1"
  local out="$2"

  cp -f "$SRC_DIR/_sass/_tweaks.scss" "$SRC_DIR/_sass/_tweaks-temp.scss"
  mkdir -p "$out/gtk-3.0" "$out/gtk-4.0"

  sassc "${SASSC_OPT[@]}" "$SRC_DIR/gtk/3.0/gtk$color.scss"  "$out/gtk-3.0/gtk.css"
  sassc "${SASSC_OPT[@]}" "$SRC_DIR/gtk/3.0/gtk-Dark.scss"   "$out/gtk-3.0/gtk-dark.css"
  sassc "${SASSC_OPT[@]}" "$SRC_DIR/gtk/4.0/gtk$color.scss"  "$out/gtk-4.0/gtk.css"
  sassc "${SASSC_OPT[@]}" "$SRC_DIR/gtk/4.0/gtk-Dark.scss"   "$out/gtk-4.0/gtk-dark.css"
}

install_theme() {
  local dest="$1"
  local name="$2"
  local color="$3"

  [[ "$color" == '-Dark' ]] && local ELSE_DARK="$color"
  [[ "$color" == '' ]] && local ELSE_LIGHT="-Light"

  local THEME_DIR="$dest/$name$color"

  [[ -d "$THEME_DIR" ]] && rm -rf "${THEME_DIR:?}"

  echo "Installing '$THEME_DIR'..."

  mkdir -p "$THEME_DIR"
  cp -r "$REPO_DIR/COPYING" "$THEME_DIR"

  cat > "$THEME_DIR/index.theme" << EOF
[Desktop Entry]
Type=X-GNOME-Metatheme
Name=$name$color
Comment=Shopno theme for ShopnoOS, based on Fluent gtk theme
Encoding=UTF-8

[X-GNOME-Metatheme]
GtkTheme=$name$color
MetacityTheme=$name$color
IconTheme=Adwaita
CursorTheme=Adwaita
ButtonLayout=:minimize,maximize,close
EOF

  build_css "$color" "$THEME_DIR"

  # GTK 3 / 4: compiled CSS + runtime named colors + recolorable assets
  for gtk in gtk-3.0 gtk-4.0; do
    cp -r "$SRC_DIR/colors/colors.css" "$SRC_DIR/colors/colors-dark.css" "$THEME_DIR/$gtk"
    mkdir -p "$THEME_DIR/$gtk/assets"
    cp -r "$SRC_DIR/gtk/scalable" "$THEME_DIR/$gtk/assets"
  done
  # Shell mode (solid by default; tools/shopno-shell-mode rewrites it)
  cp -r "$SRC_DIR/colors/shell.css" "$THEME_DIR/gtk-3.0"

  # Fixed palettes for the shipped wallpapers (switch with tools/shopno-palette)
  cp -r "$SRC_DIR/colors/palettes" "$THEME_DIR/palettes"
  echo padma > "$THEME_DIR/palettes/current"

  # GTK 4 still draws some widgets from PNG assets (not yet tokenized)
  cp -r "$SRC_DIR/gtk/assets/"*.png "$THEME_DIR/gtk-4.0/assets"
  cp -r "$SRC_DIR/gtk/thumbnail${ELSE_DARK:-}.png" "$THEME_DIR/gtk-3.0/thumbnail.png"

  # GTK 2 (legacy apps; fixed colors)
  mkdir -p "$THEME_DIR/gtk-2.0"
  cp -r "$SRC_DIR/gtk-2.0/common/"{apps.rc,hacks.rc,main.rc} "$THEME_DIR/gtk-2.0"
  cp -r "$SRC_DIR/gtk-2.0/assets-folder/assets${ELSE_DARK:-}" "$THEME_DIR/gtk-2.0/assets"
  cp -r "$SRC_DIR/gtk-2.0/gtkrc${ELSE_DARK:-}" "$THEME_DIR/gtk-2.0/gtkrc"

  # xfwm4: rendered from the variant's colors file. 2x lives in a
  # separate "<name>-xhdpi" theme that holds only xfwm4 (pick it in
  # Window Manager settings on HiDPI screens).
  local colors_file="$SRC_DIR/colors/colors${ELSE_DARK:+-dark}.css"
  local XHDPI_DIR="$dest/$name$color-xhdpi"
  [[ -d "$XHDPI_DIR" ]] && rm -rf "${XHDPI_DIR:?}"
  python3 "$SRC_DIR/xfwm4/render.py" "$colors_file" "$THEME_DIR/xfwm4" --scale 1
  python3 "$SRC_DIR/xfwm4/render.py" "$colors_file" "$XHDPI_DIR/xfwm4" --scale 2
  cp -r "$REPO_DIR/COPYING" "$XHDPI_DIR"

  # Pre-rendered frames for every palette, so shopno-palette can switch
  # without python3-cairo at runtime.
  local palette pfile
  for palette in "$SRC_DIR/colors/palettes/"*/; do
    palette="$(basename "$palette")"
    pfile="$SRC_DIR/colors/palettes/$palette/colors${ELSE_DARK:+-dark}.css"
    python3 "$SRC_DIR/xfwm4/render.py" "$pfile" "$THEME_DIR/palettes/$palette/xfwm4" --scale 1
    python3 "$SRC_DIR/xfwm4/render.py" "$pfile" "$THEME_DIR/palettes/$palette/xfwm4-xhdpi" --scale 2
  done

  # labwc (Xfce on Wayland)
  mkdir -p "$THEME_DIR/labwc"
  cp -r "$SRC_DIR/labwc/assets${ELSE_LIGHT:-}/"*.svg "$THEME_DIR/labwc"
  cp -r "$SRC_DIR/labwc/themerc${ELSE_DARK:-${ELSE_LIGHT:-}}" "$THEME_DIR/labwc/themerc"
}

uninstall_theme() {
  local dir

  for dir in "$1/$2$3" "$1/$2$3-xhdpi"; do
    if [[ -d "$dir" ]]; then
      echo "Removing '$dir'..."
      rm -rf "${dir:?}"
    fi
  done
}

uninstall_link() {
  rm -rf "${HOME}/.config/gtk-4.0/"{assets,gtk.css,gtk-dark.css,colors.css,colors-dark.css}
}

link_libadwaita() {
  local THEME_DIR="$1/$2$3"

  echo "Linking '$THEME_DIR/gtk-4.0' into '${HOME}/.config/gtk-4.0' for libadwaita..."

  mkdir -p "${HOME}/.config/gtk-4.0"
  for f in assets gtk.css gtk-dark.css colors.css colors-dark.css; do
    ln -sf "$THEME_DIR/gtk-4.0/$f" "${HOME}/.config/gtk-4.0/$f"
  done
}

dest="$DEST_DIR"
name="$THEME_NAME"
colors=()
libadwaita='false'
uninstall='false'

while [[ "$#" -gt 0 ]]; do
  case "$1" in
    -d|--dest)
      dest="$2"
      mkdir -p "$dest"
      shift 2
      ;;
    -n|--name)
      name="$2"
      shift 2
      ;;
    -c|--color)
      shift
      while [[ "$#" -gt 0 && "$1" != -* ]]; do
        case "$1" in
          light) colors+=('') ;;
          dark) colors+=('-Dark') ;;
          *)
            echo "ERROR: Unrecognized color variant '$1'." >&2
            exit 1
            ;;
        esac
        shift
      done
      ;;
    -l|--libadwaita)
      libadwaita='true'
      shift
      ;;
    -u|--uninstall|-r|--remove)
      uninstall='true'
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "ERROR: Unrecognized option '$1'." >&2
      echo "Try '$0 --help' for more information." >&2
      exit 1
      ;;
  esac
done

if [[ "${#colors[@]}" -eq 0 ]]; then
  colors=("${COLOR_VARIANTS[@]}")
fi

if [[ "$uninstall" == 'true' ]]; then
  if [[ "$libadwaita" == 'true' ]]; then
    uninstall_link
  else
    for color in "${colors[@]}"; do
      uninstall_theme "$dest" "$name" "$color"
    done
  fi
else
  require_sassc
  require_cairo
  for color in "${colors[@]}"; do
    install_theme "$dest" "$name" "$color"
  done

  if [[ "$libadwaita" == 'true' ]]; then
    uninstall_link
    link_libadwaita "$dest" "$name" "${colors[0]}"
  fi
fi

echo
echo "Done."
