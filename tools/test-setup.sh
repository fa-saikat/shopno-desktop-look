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
AUTOSTART="${XDG_CONFIG_HOME:-$HOME/.config}/autostart/shopno-accent-test.desktop"
ACCENT_STATE="${XDG_CONFIG_HOME:-$HOME/.config}/shopno"
TOOLS=(shopno-palette shopno-accent shopno-shell-mode shopno-xfwm4-render.py)
PICOM_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/shopno/picom"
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
    if [[ -n "${PREV_COMPOSITING:-}" ]]; then
      xfconf-query -c xfwm4 -p /general/use_compositing -s "$PREV_COMPOSITING"
    fi
    if [[ -f "$STATE.wallpapers" ]]; then
      while IFS='=' read -r prop value; do
        if [[ -n "$prop" ]]; then
          xfconf-query -c xfce4-desktop -p "$prop" -s "$value"
        fi
      done < "$STATE.wallpapers"
    fi
    rm -f "$STATE" "$STATE.wallpapers"
  fi
  "$BIN_DIR/shopno-accent" --stop > /dev/null 2>&1 || true
  "$BIN_DIR/shopno-shell-mode" solid --plain-taskbar > /dev/null 2>&1 || true
  "$BIN_DIR/shopno-accent" --remove-icons > /dev/null 2>&1 || true
  rm -rf "$THEMES_DIR/Shopno" "$THEMES_DIR/Shopno-Dark" "$THEMES_DIR/Shopno-xhdpi" "$THEMES_DIR/Shopno-Dark-xhdpi" "$WALL_DIR" "$AUTOSTART" "$ACCENT_STATE" "$PICOM_DIR"
  for tool in "${TOOLS[@]}"; do rm -f "$BIN_DIR/$tool"; done
  echo "Reverted."
  exit 0
fi

mkdir -p "$THEMES_DIR" "$BIN_DIR"

if [[ ! -f "$STATE" ]]; then
  {
    echo "PREV_GTK='$(xfconf-query -c xsettings -p /Net/ThemeName)'"
    echo "PREV_XFWM='$(xfconf-query -c xfwm4 -p /general/theme)'"
    echo "PREV_BUTTONS='$(xfconf-query -c xfwm4 -p /general/button_layout)'"
    echo "PREV_COMPOSITING='$(xfconf-query -c xfwm4 -p /general/use_compositing 2> /dev/null || echo true)'"
  } > "$STATE"
  : > "$STATE.wallpapers"
  for prop in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep '/last-image$' || true); do
    echo "$prop=$(xfconf-query -c xfce4-desktop -p "$prop")" >> "$STATE.wallpapers"
  done
fi

rm -rf "$THEMES_DIR/Shopno" "$THEMES_DIR/Shopno-Dark" "$THEMES_DIR/Shopno-xhdpi" "$THEMES_DIR/Shopno-Dark-xhdpi"
cp -r "$HERE/themes/"Shopno* "$THEMES_DIR/"
for tool in "${TOOLS[@]}"; do install -m 755 "$HERE/$tool" "$BIN_DIR/$tool"; done
mkdir -p "$PICOM_DIR"
cp -f "$HERE/picom/"*.conf "$PICOM_DIR/"
mkdir -p "$WALL_DIR"
cp -f "$HERE/wallpapers/"*.jpg "$WALL_DIR/"

# Title, then minimize / maximize / close on the right (no menu button).
xfconf-query -c xfwm4 -p /general/button_layout -s "|HMC"
# On a 2x screen, use the -xhdpi window frames.
if [[ "$(xfconf-query -c xsettings -p /Gdk/WindowScalingFactor 2> /dev/null || echo 1)" -ge 2 ]]; then
  xfconf-query -c xfwm4 -p /general/theme -s Shopno-xhdpi
fi
# Padma, light: sets the GTK + xfwm4 theme and the wallpaper.
[[ -x "$BIN_DIR/shopno-accent" ]] && "$BIN_DIR/shopno-accent" --stop > /dev/null 2>&1 || true
"$BIN_DIR/shopno-palette" padma light

# Follow wallpaper changes: now, and at every login.
mkdir -p "$(dirname "$AUTOSTART")"
cat > "$AUTOSTART" << DESKTOP
[Desktop Entry]
Type=Application
Name=Shopno accent (test bundle)
Comment=Take the accent color from the wallpaper
Exec=$BIN_DIR/shopno-accent --watch
OnlyShowIn=XFCE;
X-GNOME-Autostart-enabled=true
DESKTOP
setsid -f "$BIN_DIR/shopno-accent" --watch > "$ACCENT_STATE/watch.log" 2>&1 < /dev/null

# Folder icons: say what happened with the current icon pack.
note="$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("folders") and "recolored to " + d["folders"] or d.get("folders_note", ""))' "$ACCENT_STATE/state.json" 2> /dev/null || true)"
if [[ -n "$note" ]]; then
  echo "Folder icons: $note"
fi

if ! python3 -c 'import cairo' 2> /dev/null; then
  echo "Note: python3-cairo isn't installed, so window frames won't follow"
  echo "      non-Shopno wallpapers. Fix: sudo apt install python3-cairo"
fi

if ! dpkg -s gtk2-engines-murrine > /dev/null 2>&1; then
  echo "Note: gtk2-engines-murrine isn't installed; GTK 2 apps will look unstyled."
fi

cat << MSG

Shopno installed to $THEMES_DIR and applied.

HiDPI (2x) window frames: Settings > Window Manager > Shopno-xhdpi
(shopno-palette keeps whichever you pick).

Any wallpaper now recolors the theme: pick one in Desktop settings and
the accent, surface tint and folder icons follow it (any icon pack with
flat SVG folders: Qogir, Papirus, Adwaita, Breeze, ...; switching packs in
Appearance settings recolors the new one too) (log: $ACCENT_STATE/watch.log).
Apply by hand / check what it picked:
  shopno-accent -v
  cat $ACCENT_STATE/state.json

Shell mode (taskbar, menu, applets, notifications):
  shopno-shell-mode blur                  # picom + blur, glass shell
  shopno-shell-mode solid                 # xfwm4 compositor, opaque shell
  shopno-shell-mode blur --accent-taskbar # taskbar in the accent (either mode)
  shopno-shell-mode                       # show the current mode
  (blur needs picom: sudo apt install picom)

Switch to a shipped wallpaper, light or dark:
  shopno-palette padma light
  shopno-palette krishnachura dark
  shopno-palette borsha            # keeps the current light/dark

Undo everything:
  $HERE/setup.sh --revert
MSG
