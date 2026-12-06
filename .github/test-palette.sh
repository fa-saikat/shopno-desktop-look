#!/bin/bash
# Runs the installed shopno-palette-switcher against a real xfconf daemon (no X
# server needed) and checks what it sets. Run under dbus-run-session.
set -euo pipefail

xq() { xfconf-query "$@"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
expect() { # channel property value
  local got
  got="$(xq -c "$1" -p "$2")"
  [[ "$got" == "$3" ]] || fail "$1 $2 = '$got', expected '$3'"
}

# A session as Xfce leaves it: a theme, frames and one backdrop key.
xq -c xsettings -p /Net/ThemeName -n -t string -s Adwaita
xq -c xfwm4 -p /general/theme -n -t string -s Default
KEY=/backdrop/screen0/monitorVirtual-1/workspace0/last-image
xq -c xfce4-desktop -p "$KEY" -n -t string -s /usr/share/backgrounds/none.png

grep -q 'not a Shopno palette' <<< "$(shopno-palette-switcher)" || fail "show before switching"

for p in padma krishnachura borsha; do
  for v in light dark; do
    theme="${p^}"; [[ $v == dark ]] && theme+=" Dark"
    shopno-palette-switcher "$p" "$v" > /dev/null
    expect xsettings /Net/ThemeName "$theme"
    expect xfwm4 /general/theme "$theme"
    expect xfce4-desktop "$KEY" "/usr/share/backgrounds/shopno-$p-$v.jpg"
    expect xfce4-desktop "${KEY%/last-image}/image-style" 5
    grep -qx "Palette: $p ($v)" <<< "$(shopno-palette-switcher)" || fail "show after $p $v"
  done
done

# Without light/dark the current variant is kept; at 2x the HiDPI frames.
shopno-palette-switcher padma > /dev/null
expect xsettings /Net/ThemeName "Padma Dark"
xq -c xsettings -p /Gdk/WindowScalingFactor -n -t int -s 2
shopno-palette-switcher borsha light > /dev/null
expect xfwm4 /general/theme "Borsha HiDPI"

# --from-theme: the rest for a theme selected elsewhere (Settings ›
# Appearance), without touching the GTK theme; nothing for others.
xq -c xsettings -p /Gdk/WindowScalingFactor -s 1
xq -c xfwm4 -p /general/theme -s Default
xq -c xsettings -p /Net/ThemeName -s "Krishnachura Dark"
shopno-palette-switcher --from-theme > /dev/null
expect xsettings /Net/ThemeName "Krishnachura Dark"
expect xfwm4 /general/theme "Krishnachura Dark"
expect xfce4-desktop "$KEY" /usr/share/backgrounds/shopno-krishnachura-dark.jpg
for t in Adwaita Bohurupi; do
  xq -c xsettings -p /Net/ThemeName -s "$t"
  shopno-palette-switcher --from-theme > /dev/null || fail "--from-theme failed under $t"
  expect xfwm4 /general/theme "Krishnachura Dark"
  expect xfce4-desktop "$KEY" /usr/share/backgrounds/shopno-krishnachura-dark.jpg
done
shopno-palette-switcher borsha light > /dev/null

# libadwaita: repoint a Shopno link, leave a user's own file alone.
mkdir -p "$HOME/.config/gtk-4.0"
ln -sf "/usr/share/themes/Padma/gtk-4.0/libadwaita.css" "$HOME/.config/gtk-4.0/gtk.css"
shopno-palette-switcher krishnachura dark > /dev/null
[[ "$(readlink "$HOME/.config/gtk-4.0/gtk.css")" == "/usr/share/themes/Krishnachura Dark/gtk-4.0/libadwaita.css" ]] \
  || fail "libadwaita link not repointed"
rm "$HOME/.config/gtk-4.0/gtk.css"; echo '/* mine */' > "$HOME/.config/gtk-4.0/gtk.css"
shopno-palette-switcher padma > /dev/null
[[ ! -L "$HOME/.config/gtk-4.0/gtk.css" && "$(cat "$HOME/.config/gtk-4.0/gtk.css")" == '/* mine */' ]] \
  || fail "user's gtk.css changed"

# Qt: the matching Kvantum theme and KDE color scheme, rest of both files kept
KV="$HOME/.config/Kvantum/kvantum.kvconfig"
KG="$HOME/.config/kdeglobals"
mkdir -p "$(dirname "$KV")"
printf '[General]\ntheme=KvFlat\n\n[Applications]\nKvFlat=okular\n' > "$KV"
printf '[KDE]\nSingleClick=false\n' > "$KG"
shopno-palette-switcher borsha dark > /dev/null
grep -qx 'theme=BorshaDark' "$KV" || fail "Kvantum theme not BorshaDark: $(cat "$KV")"
grep -qx 'KvFlat=okular' "$KV" || fail "kvantum.kvconfig lost its other settings"
[[ $(grep -c '^theme=' "$KV") == 1 ]] || fail "two Kvantum themes in kvantum.kvconfig"
sed -n '/^\[UiSettings\]/,/^\[/p' "$KG" | grep -qx 'ColorScheme=BorshaDark' || fail "KDE scheme not BorshaDark: $(cat "$KG")"
grep -qx 'SingleClick=false' "$KG" || fail "kdeglobals lost its other settings"
shopno-palette-switcher padma dark > /dev/null
[[ $(grep -c '^ColorScheme=' "$KG") == 1 ]] && grep -qx 'ColorScheme=PadmaDark' "$KG" || fail "KDE scheme not PadmaDark: $(cat "$KG")"
rm "$KV" "$KG"
shopno-palette-switcher padma light > /dev/null
grep -qx 'theme=Padma' "$KV" || fail "no kvantum.kvconfig written"
grep -qx 'ColorScheme=Padma' "$KG" || fail "no kdeglobals written"
# Bohurupi has no Qt theme yet: Qt is left as it is
shopno-palette-switcher bohurupi light > /dev/null
grep -qx 'theme=Padma' "$KV" && grep -qx 'ColorScheme=Padma' "$KG" || fail "Qt changed for Bohurupi"

# Errors
! shopno-palette-switcher nope 2> /dev/null || fail "accepted an unknown palette"
! shopno-palette-switcher padma grey 2> /dev/null || fail "accepted an unknown variant"

echo "shopno-palette-switcher: all checks passed"
