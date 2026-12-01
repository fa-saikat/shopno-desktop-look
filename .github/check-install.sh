#!/bin/bash
# Checks installed shopno-desktop-look packages: the metapackage,
# shopno-gtk-themes (the six themes), shopno-wallpapers and
# shopno-theme-tools (shopno-palette-switcher, shopno-icon-accent,
# shopno-ui-mode, shopno-accent-watcher), and nothing else.
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

for pkg in shopno-desktop-look shopno-gtk-themes shopno-wallpapers shopno-theme-tools; do
  if command -v dpkg-query > /dev/null; then
    dpkg-query -W "$pkg" > /dev/null
  elif command -v rpm > /dev/null; then
    rpm -q "$pkg" > /dev/null
  else
    pacman -Q "$pkg" > /dev/null
  fi
done

for theme in Padma Krishnachura Borsha Wallpaper; do
  for name in "$theme" "$theme Dark"; do
    dir="/usr/share/themes/$name"
    test -f "$dir/index.theme"
    grep -qx "Name=$name" "$dir/index.theme"
    for f in gtk-2.0/gtkrc gtk-3.0/gtk.css gtk-3.0/colors.css gtk-4.0/gtk.css gtk-4.0/libadwaita.css xfwm4/themerc; do
      test -f "$dir/$f" || fail "missing: $dir/$f"
    done
    # GTK 2 is recolored from the palette: no Fluent blue left
    if grep -qi '#0078D4' "$dir/gtk-2.0/gtkrc"; then fail "Fluent blue in $dir/gtk-2.0/gtkrc"; fi
    assets=("$dir"/gtk-2.0/assets/*.png)
    [[ ${#assets[@]} -gt 100 ]] || fail "$dir/gtk-2.0/assets has ${#assets[@]} images"
  done
done

# 2x window frames: window-manager-only themes, so no GTK directories
for theme in Padma Krishnachura Borsha Wallpaper; do
  for name in "$theme HiDPI" "$theme Dark HiDPI"; do
    test -f "/usr/share/themes/$name/xfwm4/themerc" || fail "missing: $name"
    [[ ! -e "/usr/share/themes/$name/gtk-3.0" ]] || fail "$name has GTK files"
  done
done

count() { local n=0 f; for f in "$@"; do [[ -e "$f" ]] && n=$((n + 1)); done; echo "$n"; }
[[ $(count /usr/share/themes/{Padma,Krishnachura,Borsha,Wallpaper}{,\ Dark}) == 8 ]] || fail "not 8 themes"
[[ $(count /usr/share/themes/{Padma,Krishnachura,Borsha,Wallpaper}{,\ Dark}\ HiDPI) == 8 ]] || fail "not 8 HiDPI frame themes"
[[ $(count /usr/share/backgrounds/shopno-*.jpg) == 6 ]] || fail "not 6 wallpapers"
# Nothing from the tools' own themes (install.sh --shopno)
[[ $(count /usr/share/themes/Shopno*) == 0 ]] || fail "Shopno tool themes installed"
# The packaged tools, nothing else
tools=(/usr/bin/shopno-*)
[[ "${tools[*]}" == "/usr/bin/shopno-accent-watcher /usr/bin/shopno-icon-accent /usr/bin/shopno-palette-switcher /usr/bin/shopno-ui-mode" ]] \
  || fail "unexpected tools: ${tools[*]}"
# UI mode: picom config, user unit (not enabled for anyone), autostart fallback
[[ -f /usr/share/shopno/picom.conf ]] || fail "no picom.conf"
[[ -f /usr/lib/systemd/user/shopno-picom.service ]] || fail "no shopno-picom.service"
[[ -f /etc/xdg/autostart/shopno-picom.desktop ]] || fail "no picom autostart entry"
if compgen -G '/etc/systemd/user/*.wants/shopno-picom.service' > /dev/null; then
  fail "shopno-picom.service enabled globally"
fi
command -v picom > /dev/null || fail "picom not installed"
# Accent watcher: its service enabled for everyone, the shared copy builder,
# the build scripts it runs, its autostart fallback
[[ -L /usr/lib/systemd/user/graphical-session.target.wants/shopno-accent-watcher.service && \
   -f /usr/lib/systemd/user/graphical-session.target.wants/shopno-accent-watcher.service ]] \
  || fail "shopno-accent-watcher.service not enabled"
[[ ! -e /usr/lib/systemd/user/graphical-session.target.wants/shopno-picom.service ]] || fail "picom enabled"
for f in python/shopno_overlay.py build/xfwm4/render.py build/gtk/libadwaita.py build/gtk-2.0/recolor.py \
         build/gtk-2.0/gtkrc build/gtk-2.0/assets-folder/assets/checkbox-checked.png; do
  [[ -f "/usr/share/shopno/$f" ]] || fail "missing /usr/share/shopno/$f"
done
[[ -f /etc/xdg/autostart/shopno-accent-watcher.desktop ]] || fail "no watcher autostart entry"
echo "shopno-desktop-look: 4 packages, 8 themes (+8 HiDPI frames) and 6 wallpapers installed"
