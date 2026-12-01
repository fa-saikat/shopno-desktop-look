#!/bin/bash
# Runs the installed shopno-icon-accent (and the palette switcher calling it)
# against Papirus and a real xfconf daemon; no X server needed. Run under
# dbus-run-session with papirus-icon-theme installed.
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }
xq() { xfconf-query "$@"; }
xset() { # channel property value: set, or create if missing
  xq -c "$1" -p "$2" -s "$3" 2> /dev/null || xq -c "$1" -p "$2" -n -t string -s "$3"
}
O="$HOME/.local/share/icons"
ORIG=/usr/share/icons/Papirus/48x48/places/folder.svg

# Hue (OKLCH) of the most saturated color in a folder icon, in degrees.
folder_hue() {
  python3 - "$1" << 'PY'
import math, re, sys
def lin(c): return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def lch(h):
    r, g, b = (lin(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))
    l = (0.4122214708*r + 0.5363325363*g + 0.0514459929*b) ** (1/3)
    m = (0.2119034982*r + 0.6806995451*g + 0.1073969566*b) ** (1/3)
    s = (0.0883024619*r + 0.2817188376*g + 0.6299787005*b) ** (1/3)
    a = 1.9779984951*l - 2.4285922050*m + 0.4505937099*s
    bb = 0.0259040371*l + 0.7827717662*m - 0.8086757660*s
    return math.hypot(a, bb), math.degrees(math.atan2(bb, a)) % 360
cols = set(c.lower() for c in re.findall(r'#([0-9a-fA-F]{6})\b', open(sys.argv[1]).read()))
print('%.0f' % max((lch(c) for c in cols), key=lambda x: x[0])[1])
PY
}
accent_hue() { # theme name
  local f="/usr/share/themes/$1/gtk-3.0/colors.css"
  [[ "$1" == *" Dark" ]] && f="/usr/share/themes/$1/gtk-3.0/colors-dark.css"
  local hex; hex="$(sed -n 's/^@define-color shopno_accent \(#[0-9a-f]*\);/\1/p' "$f")"
  printf '<svg fill="%s"/>' "$hex" > /tmp/accent.svg
  folder_hue /tmp/accent.svg
}
expect_folders() { # theme name
  local f want got d
  f="$(readlink -f "$O/Papirus/48x48/places/folder.svg")" || fail "no recolored folder.svg"
  want="$(accent_hue "$1")"; got="$(folder_hue "$f")"
  d=$(( (got - want + 540) % 360 - 180 )); d=${d#-}
  (( d <= 12 )) || fail "folder hue $got, $1's accent hue $want"
}

before="$(sha256sum "$ORIG")"
xset xsettings /Net/ThemeName Padma
xset xsettings /Net/IconThemeName Papirus
xset xfwm4 /general/theme Default

# 1. By hand: recolors to the current theme's accent
shopno-icon-accent
[[ -f "$O/Papirus/.shopno-overlay" ]] || fail "no overlay"
expect_folders Padma

# 2. The palette switcher recolors after switching
shopno-palette-switcher krishnachura dark > /dev/null
expect_folders "Krishnachura Dark"

# 3. Off: overlays gone and the switcher leaves folders alone
shopno-icon-accent --off > /dev/null
[[ ! -e "$O/Papirus" ]] || fail "overlay left after --off"
shopno-palette-switcher borsha light > /dev/null
[[ ! -e "$O/Papirus" ]] || fail "switcher recolored while off"
grep -qx 'Folder colors: off' <<< "$(shopno-icon-accent --status)" || fail "status not off"

# 4. On again by hand
shopno-icon-accent > /dev/null
expect_folders Borsha
grep -qx 'Folder colors: on' <<< "$(shopno-icon-accent --status)" || fail "status not on"

# 5. A non-Shopno GTK theme: refused by hand, silent from the switcher
xset xsettings /Net/ThemeName Adwaita
if shopno-icon-accent 2> /dev/null; then fail "recolored under Adwaita"; fi
shopno-icon-accent --auto || fail "--auto failed under Adwaita"

# 6. The installed pack itself is never touched
[[ "$(sha256sum "$ORIG")" == "$before" ]] || fail "Papirus changed"

echo "shopno-icon-accent: all checks passed"
