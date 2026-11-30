#!/bin/bash
# Checks an installed shopno-gtk-themes package: the six themes and the
# wallpapers, and nothing else.
set -euo pipefail

for theme in Padma Krishnachura Borsha; do
  for name in "$theme" "$theme Dark"; do
    dir="/usr/share/themes/$name"
    test -f "$dir/index.theme"
    grep -qx "Name=$name" "$dir/index.theme"
    for f in gtk-2.0/gtkrc gtk-3.0/gtk.css gtk-3.0/colors.css gtk-4.0/gtk.css xfwm4/themerc; do
      test -f "$dir/$f" || { echo "missing: $dir/$f" >&2; exit 1; }
    done
  done
done

test "$(ls -d /usr/share/themes/*/ | grep -cE '/(Padma|Krishnachura|Borsha)( Dark)?/$')" = 6
test "$(ls /usr/share/backgrounds/shopno-*.jpg | wc -l)" = 6
! ls /usr/share/themes | grep -qi shopno
! ls /usr/bin | grep -q '^shopno-'
echo "shopno-gtk-themes: 6 themes and 6 wallpapers installed"
