#!/bin/bash
# Checks installed shopno-desktop-look packages: the metapackage,
# shopno-gtk-themes (the six themes) and shopno-wallpapers, and nothing else.
set -euo pipefail

for pkg in shopno-desktop-look shopno-gtk-themes shopno-wallpapers; do
  if command -v dpkg-query > /dev/null; then
    dpkg-query -W "$pkg" > /dev/null
  elif command -v rpm > /dev/null; then
    rpm -q "$pkg" > /dev/null
  else
    pacman -Q "$pkg" > /dev/null
  fi
done

for theme in Padma Krishnachura Borsha; do
  for name in "$theme" "$theme Dark"; do
    dir="/usr/share/themes/$name"
    test -f "$dir/index.theme"
    grep -qx "Name=$name" "$dir/index.theme"
    for f in gtk-2.0/gtkrc gtk-3.0/gtk.css gtk-3.0/colors.css gtk-4.0/gtk.css gtk-4.0/libadwaita.css xfwm4/themerc; do
      test -f "$dir/$f" || { echo "missing: $dir/$f" >&2; exit 1; }
    done
    # GTK 2 is recolored from the palette: no Fluent blue left
    ! grep -qi '#0078D4' "$dir/gtk-2.0/gtkrc"
    test "$(ls "$dir/gtk-2.0/assets" | wc -l)" -gt 100
  done
done

# 2x window frames: window-manager-only themes, so no GTK directories
for theme in Padma Krishnachura Borsha; do
  for name in "$theme HiDPI" "$theme Dark HiDPI"; do
    test -f "/usr/share/themes/$name/xfwm4/themerc" || { echo "missing: $name" >&2; exit 1; }
    test ! -e "/usr/share/themes/$name/gtk-3.0"
  done
done

test "$(ls -d /usr/share/themes/*/ | grep -cE '/(Padma|Krishnachura|Borsha)( Dark)?/$')" = 6
test "$(ls -d /usr/share/themes/*/ | grep -cE '/(Padma|Krishnachura|Borsha)( Dark)? HiDPI/$')" = 6
test "$(ls /usr/share/backgrounds/shopno-*.jpg | wc -l)" = 6
! ls /usr/share/themes | grep -qi shopno
! ls /usr/bin | grep -q '^shopno-'
echo "shopno-desktop-look: 3 packages, 6 themes (+6 HiDPI frames) and 6 wallpapers installed"
