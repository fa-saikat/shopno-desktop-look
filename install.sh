#!/bin/bash
#
# Shopno GTK themes installer.
# Based on the Fluent gtk theme installer by vinceliuice (GPL-3.0).
#
# By default it installs the six wallpaper themes: Padma, Krishnachura and
# Borsha, each light and dark ("Padma", "Padma Dark", ...), with the
# palette's colors and xfwm4 frames built in, plus "Bohurupi" and
# "Bohurupi Dark": Padma's colors until shopno-accent-watcher gives them
# the colors of the user's own wallpaper.
#
# --shopno installs Shopno / Shopno-Dark instead: the themes the tools in
# tools/ (shopno-accent, shopno-palette, shopno-shell-mode) rewrite at
# runtime, with every palette's frames and 2x xfwm4 themes.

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

PALETTES=(padma krishnachura borsha bohurupi)
COLOR_VARIANTS=('' '-Dark')

usage() {
cat << EOF
Usage: $0 [OPTION]...

OPTIONS:
  -d, --dest DIR          Destination directory (Default: $DEST_DIR)
  -p, --palette NAME...   Palette(s) [padma|krishnachura|borsha|bohurupi] (Default: all)
  -c, --color VARIANT...  Color variant(s) [light|dark] (Default: both)
  -s, --shopno            Install Shopno / Shopno-Dark for the tools instead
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
    echo "python3-cairo is required to render the xfwm4 theme." >&2
    exit 1
  fi
}

require_sassc() {
  if ! has_command sassc; then
    echo "sassc is required to build the CSS." >&2
    exit 1
  fi
}

# "Padma" + "-Dark" -> "Padma Dark"; "Shopno" + "-Dark" -> "Shopno-Dark".
theme_name() {
  local palette="$1"
  local color="$2"

  if [[ -z "$palette" ]]; then
    echo "Shopno$color"
  else
    echo "${palette^}${color:+ Dark}"
  fi
}

# Compile the SASS for one color variant into a theme directory.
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

# install_theme DEST PALETTE COLOR
#   PALETTE: padma|krishnachura|borsha|bohurupi, or '' for Shopno
#   COLOR:   '' (light) or '-Dark'
install_theme() {
  local dest="$1"
  local palette="$2"
  local color="$3"

  [[ "$color" == '-Dark' ]] && local ELSE_DARK="$color"
  [[ "$color" == '' ]] && local ELSE_LIGHT="-Light"

  local name
  name="$(theme_name "$palette" "$color")"
  local THEME_DIR="$dest/$name"

  # Colors: the palette's, or the Padma defaults for Shopno.
  # (Bohurupi starts with them too; its colors change at runtime.)
  local colors_dir="$SRC_DIR/colors"
  [[ -n "$palette" && "$palette" != bohurupi ]] && colors_dir="$SRC_DIR/colors/palettes/$palette"

  [[ -d "$THEME_DIR" ]] && rm -rf "${THEME_DIR:?}"

  echo "Installing '$THEME_DIR'..."

  mkdir -p "$THEME_DIR"
  cp -r "$REPO_DIR/COPYING" "$THEME_DIR"

  cat > "$THEME_DIR/index.theme" << EOF
[Desktop Entry]
Type=X-GNOME-Metatheme
Name=$name
Comment=Shopno theme for ShopnoOS, based on Fluent gtk theme
Encoding=UTF-8

[X-GNOME-Metatheme]
GtkTheme=$name
MetacityTheme=$name
IconTheme=Adwaita
CursorTheme=Adwaita
ButtonLayout=:minimize,maximize,close
EOF

  build_css "$color" "$THEME_DIR"

  # GTK 3 / 4: compiled CSS + named colors + recolorable assets
  for gtk in gtk-3.0 gtk-4.0; do
    cp -r "$colors_dir/colors.css" "$colors_dir/colors-dark.css" "$THEME_DIR/$gtk"
    mkdir -p "$THEME_DIR/$gtk/assets"
    cp -r "$SRC_DIR/gtk/scalable" "$THEME_DIR/$gtk/assets"
  done
  # libadwaita ignores GTK themes; this file maps its colors to the palette.
  # Opt-in per user: link it as ~/.config/gtk-4.0/gtk.css.
  python3 "$SRC_DIR/gtk/libadwaita.py" "$colors_dir/colors.css" "$colors_dir/colors-dark.css" \
    "${ELSE_DARK:+dark}${ELSE_LIGHT:+light}" "$THEME_DIR/gtk-4.0/libadwaita.css"

  # Shell surfaces: solid (tools/shopno-shell-mode rewrites it in Shopno)
  cp -r "$SRC_DIR/colors/shell.css" "$THEME_DIR/gtk-3.0"

  cp -r "$SRC_DIR/gtk/thumbnail${ELSE_DARK:-}.png" "$THEME_DIR/gtk-3.0/thumbnail.png"

  # xfwm4 and GTK 2 colors come from the variant's colors file.
  local colors_file="$colors_dir/colors${ELSE_DARK:+-dark}.css"

  # GTK 2 can't read named colors: gtkrc's color scheme and the images are
  # recolored from the palette (src/gtk-2.0/recolor.py).
  mkdir -p "$THEME_DIR/gtk-2.0"
  cp -r "$SRC_DIR/gtk-2.0/common/"{apps.rc,hacks.rc,main.rc} "$THEME_DIR/gtk-2.0"
  python3 "$SRC_DIR/gtk-2.0/recolor.py" "$colors_file" "${ELSE_DARK:+dark}${ELSE_LIGHT:+light}" "$THEME_DIR/gtk-2.0"

  # xfwm4: rendered from the same colors file. An xfwm4 theme holds
  # one size, so 2x frames go into a separate window-manager-only theme:
  # "<name> HiDPI" (pick it in Settings > Window Manager on 2x screens).
  python3 "$SRC_DIR/xfwm4/render.py" "$colors_file" "$THEME_DIR/xfwm4" --scale 1

  if [[ -n "$palette" ]]; then
    local HIDPI_DIR="$dest/$name HiDPI"
    [[ -d "$HIDPI_DIR" ]] && rm -rf "${HIDPI_DIR:?}"
    python3 "$SRC_DIR/xfwm4/render.py" "$colors_file" "$HIDPI_DIR/xfwm4" --scale 2
    cp -r "$REPO_DIR/COPYING" "$HIDPI_DIR"
  else
    # Shopno only: 2x frames in "<name>-xhdpi" (the tools look for that
    # name), and every palette with
    # pre-rendered frames, so tools/shopno-palette can switch without
    # python3-cairo at runtime.
    local XHDPI_DIR="$dest/$name-xhdpi"
    [[ -d "$XHDPI_DIR" ]] && rm -rf "${XHDPI_DIR:?}"
    python3 "$SRC_DIR/xfwm4/render.py" "$colors_file" "$XHDPI_DIR/xfwm4" --scale 2
    cp -r "$REPO_DIR/COPYING" "$XHDPI_DIR"

    cp -r "$SRC_DIR/colors/palettes" "$THEME_DIR/palettes"
    echo padma > "$THEME_DIR/palettes/current"
    local p pfile
    for p in padma krishnachura borsha; do
      pfile="$SRC_DIR/colors/palettes/$p/colors${ELSE_DARK:+-dark}.css"
      python3 "$SRC_DIR/xfwm4/render.py" "$pfile" "$THEME_DIR/palettes/$p/xfwm4" --scale 1
      python3 "$SRC_DIR/xfwm4/render.py" "$pfile" "$THEME_DIR/palettes/$p/xfwm4-xhdpi" --scale 2
    done
  fi

  # labwc (Xfce on Wayland)
  mkdir -p "$THEME_DIR/labwc"
  cp -r "$SRC_DIR/labwc/assets${ELSE_LIGHT:-}/"*.svg "$THEME_DIR/labwc"
  cp -r "$SRC_DIR/labwc/themerc${ELSE_DARK:-${ELSE_LIGHT:-}}" "$THEME_DIR/labwc/themerc"
}

uninstall_theme() {
  local name
  name="$(theme_name "$2" "$3")"
  local dir

  for dir in "$1/$name" "$1/$name HiDPI" "$1/$name-xhdpi"; do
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
  local THEME_DIR="$1"

  echo "Linking '$THEME_DIR/gtk-4.0' into '${HOME}/.config/gtk-4.0' for libadwaita..."

  mkdir -p "${HOME}/.config/gtk-4.0"
  for f in assets gtk.css gtk-dark.css colors.css colors-dark.css; do
    ln -sf "$THEME_DIR/gtk-4.0/$f" "${HOME}/.config/gtk-4.0/$f"
  done
}

dest="$DEST_DIR"
palettes=()
colors=()
shopno='false'
libadwaita='false'
uninstall='false'

while [[ "$#" -gt 0 ]]; do
  case "$1" in
    -d|--dest)
      dest="$2"
      mkdir -p "$dest"
      shift 2
      ;;
    -p|--palette)
      shift
      while [[ "$#" -gt 0 && "$1" != -* ]]; do
        if [[ ! " ${PALETTES[*]} " == *" $1 "* ]]; then
          echo "ERROR: Unrecognized palette '$1'." >&2
          exit 1
        fi
        palettes+=("$1")
        shift
      done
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
    -s|--shopno)
      shopno='true'
      shift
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
if [[ "$shopno" == 'true' ]]; then
  palettes=('')
elif [[ "${#palettes[@]}" -eq 0 ]]; then
  palettes=("${PALETTES[@]}")
fi

if [[ "$uninstall" == 'true' ]]; then
  if [[ "$libadwaita" == 'true' ]]; then
    uninstall_link
  else
    for palette in "${palettes[@]}"; do
      for color in "${colors[@]}"; do
        uninstall_theme "$dest" "$palette" "$color"
      done
    done
  fi
else
  require_sassc
  require_cairo
  for palette in "${palettes[@]}"; do
    for color in "${colors[@]}"; do
      install_theme "$dest" "$palette" "$color"
    done
  done
  rm -f "$SRC_DIR/_sass/_tweaks-temp.scss"

  if [[ "$libadwaita" == 'true' ]]; then
    uninstall_link
    link_libadwaita "$dest/$(theme_name "${palettes[0]}" "${colors[0]}")"
  fi
fi

echo
echo "Done."
