#!/bin/bash
#
# Install the Shopno test bundle for the current user and switch Xfce to it.
# Run inside an Xfce session, as your normal user (not root).
#
#   ./setup.sh            install and apply Shopno (light, Padma)
#   ./setup.sh --revert   restore the theme you had before and remove Shopno

set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
THEMES_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/themes"
BIN_DIR="$HOME/.local/bin"
WALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/backgrounds/shopno"
STATE="$THEMES_DIR/.shopno-previous"

if [[ "$UID" -eq 0 ]]; then
  echo "Run this as your desktop user, not root." >&2
  exit 1
fi

if ! xfconf-query -c xsettings -p /Net/ThemeName > /dev/null 2>&1; then
  echo "No Xfce session found (xfconf-query failed). Run this inside the VM's Xfce desktop." >&2
  exit 1
fi

if [[ "${1:-}" == "--revert" ]]; then
  if [[ -f "$STATE" ]]; then
    # shellcheck disable=SC1090
    source "$STATE"
    xfconf-query -c xsettings -p /Net/ThemeName -s "$PREV_GTK"
    xfconf-query -c xfwm4 -p /general/theme -s "$PREV_XFWM"
    xfconf-query -c xfwm4 -p /general/button_layout -s "$PREV_BUTTONS"
    if [[ -f "$STATE.wallpapers" ]]; then
      while IFS='=' read -r prop value; do
        if [[ -n "$prop" ]]; then
          xfconf-query -c xfce4-desktop -p "$prop" -s "$value"
        fi
      done < "$STATE.wallpapers"
    fi
    rm -f "$STATE" "$STATE.wallpapers"
  fi
  rm -rf "$THEMES_DIR/Shopno" "$THEMES_DIR/Shopno-Dark" "$THEMES_DIR/Shopno-xhdpi" "$THEMES_DIR/Shopno-Dark-xhdpi" "$BIN_DIR/shopno-palette" "$WALL_DIR"
  echo "Reverted."
  exit 0
fi

mkdir -p "$THEMES_DIR" "$BIN_DIR"

if [[ ! -f "$STATE" ]]; then
  {
    echo "PREV_GTK='$(xfconf-query -c xsettings -p /Net/ThemeName)'"
    echo "PREV_XFWM='$(xfconf-query -c xfwm4 -p /general/theme)'"
    echo "PREV_BUTTONS='$(xfconf-query -c xfwm4 -p /general/button_layout)'"
  } > "$STATE"
  : > "$STATE.wallpapers"
  for prop in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep '/last-image$' || true); do
    echo "$prop=$(xfconf-query -c xfce4-desktop -p "$prop")" >> "$STATE.wallpapers"
  done
fi

rm -rf "$THEMES_DIR/Shopno" "$THEMES_DIR/Shopno-Dark" "$THEMES_DIR/Shopno-xhdpi" "$THEMES_DIR/Shopno-Dark-xhdpi"
cp -r "$HERE/themes/"Shopno* "$THEMES_DIR/"
install -m 755 "$HERE/shopno-palette" "$BIN_DIR/shopno-palette"
mkdir -p "$WALL_DIR"
cp -f "$HERE/wallpapers/"*.jpg "$WALL_DIR/"

# Title, then minimize / maximize / close on the right (no menu button).
xfconf-query -c xfwm4 -p /general/button_layout -s "|HMC"
# On a 2x screen, use the -xhdpi window frames.
if [[ "$(xfconf-query -c xsettings -p /Gdk/WindowScalingFactor 2> /dev/null || echo 1)" -ge 2 ]]; then
  xfconf-query -c xfwm4 -p /general/theme -s Shopno-xhdpi
fi
# Padma, light: sets the GTK + xfwm4 theme and the wallpaper.
"$BIN_DIR/shopno-palette" padma light

if ! dpkg -s gtk2-engines-murrine > /dev/null 2>&1; then
  echo "Note: gtk2-engines-murrine isn't installed; GTK 2 apps will look unstyled."
fi

cat << MSG

Shopno installed to $THEMES_DIR and applied.

HiDPI (2x) window frames: Settings > Window Manager > Shopno-xhdpi
(shopno-palette keeps whichever you pick).

Switch palette and variant (colors, theme and wallpaper together):
  shopno-palette padma light
  shopno-palette krishnachura dark
  shopno-palette borsha            # keeps the current light/dark

Undo everything:
  $HERE/setup.sh --revert
MSG
