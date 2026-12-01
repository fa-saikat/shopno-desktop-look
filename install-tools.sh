#!/bin/bash
#
# Install the shopno-theme-tools files into DESTDIR (used by every package:
# Debian rules, the RPM spec, the PKGBUILD).
#
#   ./install-tools.sh DESTDIR
#
# The themes themselves come from install.sh.

set -euo pipefail

DEST="${1:?usage: install-tools.sh DESTDIR}"
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="$REPO_DIR/src"
SHARE="$DEST/usr/share/shopno"
UNITS="$DEST/usr/lib/systemd/user"

# Commands
install -Dm755 -t "$DEST/usr/bin" "$REPO_DIR"/bin/shopno-palette-switcher \
  "$REPO_DIR"/bin/shopno-icon-accent "$REPO_DIR"/bin/shopno-ui-mode \
  "$REPO_DIR"/bin/shopno-accent-watcher

# The per-user theme copies shared by shopno-ui-mode and shopno-accent-watcher
install -Dm644 -t "$SHARE/python" "$REPO_DIR/lib/shopno_overlay.py"

# The theme build scripts shopno-accent-watcher runs for the Wallpaper theme
# (same layout as src/, so their relative imports work)
install -Dm644 -t "$SHARE/build/xfwm4" "$SRC/xfwm4/render.py"
install -Dm644 -t "$SHARE/build/gtk" "$SRC/gtk/libadwaita.py"
install -Dm644 -t "$SHARE/build/gtk-2.0" "$SRC/gtk-2.0/recolor.py" "$SRC/gtk-2.0/gtkrc" "$SRC/gtk-2.0/gtkrc-Dark"
for a in assets assets-Dark; do
  install -Dm644 -t "$SHARE/build/gtk-2.0/assets-folder/$a" "$SRC/gtk-2.0/assets-folder/$a"/*
done

# UI mode: picom's config, copied to ~/.config/shopno/picom.conf on first use
install -Dm644 "$SRC/picom/picom-blur.conf" "$SHARE/picom.conf"

# User services. The watcher is enabled for everyone (idle unless the
# Wallpaper theme is selected); picom only by `shopno-ui-mode glass`.
install -Dm644 -t "$UNITS" "$SRC/systemd/shopno-picom.service" "$SRC/systemd/shopno-accent-watcher.service"
install -dm755 "$UNITS/graphical-session.target.wants"
ln -sf ../shopno-accent-watcher.service "$UNITS/graphical-session.target.wants/shopno-accent-watcher.service"

# Sessions without graphical-session.target (plain Xfce) start them from here
install -Dm644 -t "$DEST/etc/xdg/autostart" "$SRC/autostart/shopno-picom.desktop" \
  "$SRC/autostart/shopno-accent-watcher.desktop"
