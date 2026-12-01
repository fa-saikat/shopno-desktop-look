#!/bin/bash
# Runs the installed shopno-ui-mode against a real xfconf daemon; no X
# server and no systemd user session, so the colors are tested with
# --no-compositor and glass itself must refuse cleanly. Run under
# dbus-run-session.
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }
xq() { xfconf-query "$@"; }
xset() { # channel property value: set, or create if missing
  xq -c "$1" -p "$2" -s "$3" 2> /dev/null || xq -c "$1" -p "$2" -n -t string -s "$3"
}
U="$HOME/.local/share/themes"
THEMES=(Padma "Padma Dark" Krishnachura "Krishnachura Dark" Borsha "Borsha Dark")
before="$(sha256sum /usr/share/themes/Padma/gtk-3.0/shell.css)"
xset xsettings /Net/ThemeName Padma

# 1. Glass colors: a copy of each theme with its own shell.css
shopno-ui-mode glass --no-compositor > /dev/null
for t in "${THEMES[@]}"; do
  [[ -f "$U/$t/.shopno-overlay" ]] || fail "no copy of $t"
  grep -q '@define-color shopno_shell @shopno_bg_shell_glass;' "$U/$t/gtk-3.0/shell.css" || fail "$t not glass"
  grep -q 'window.csd.popup decoration' "$U/$t/gtk-3.0/shell.css" || fail "$t lacks the popup fix"
  [[ -L "$U/$t/gtk-3.0/gtk.css" && -e "$U/$t/gtk-3.0/gtk.css" ]] || fail "$t gtk.css not linked"
  [[ -L "$U/$t/xfwm4" ]] || fail "$t xfwm4 not linked"
done

# 2. Accent taskbar (mode kept from the state)
shopno-ui-mode --accent-taskbar --no-compositor > /dev/null
grep -q 'shopno_taskbar alpha(@shopno_accent_taskbar' "$U/Padma/gtk-3.0/shell.css" || fail "no accent taskbar"
grep -qx 'UI mode: glass, accent taskbar' <<< "$(shopno-ui-mode)" || fail "status"

# 3. Solid accent: copies stay, solid shell
shopno-ui-mode solid --no-compositor > /dev/null
grep -q '@define-color shopno_shell @shopno_bg_shell;' "$U/Padma/gtk-3.0/shell.css" || fail "not solid"
grep -q '@define-color shopno_taskbar @shopno_accent_taskbar;' "$U/Padma/gtk-3.0/shell.css" || fail "accent lost"
if grep -q 'window.csd.popup' "$U/Padma/gtk-3.0/shell.css"; then fail "popup fix without picom"; fi

# 4. The default removes every copy
shopno-ui-mode solid --plain-taskbar --no-compositor > /dev/null
for t in "${THEMES[@]}"; do [[ ! -e "$U/$t" ]] || fail "copy of $t left"; done

# 5. A theme the user installed in ~/.local/share/themes: rewritten in place, kept
mkdir -p "$U"; cp -r /usr/share/themes/Borsha "$U/Borsha"
shopno-ui-mode glass --no-compositor > /dev/null
[[ ! -e "$U/Borsha/.shopno-overlay" ]] || fail "user's Borsha replaced"
grep -q 'shopno_bg_shell_glass' "$U/Borsha/gtk-3.0/shell.css" || fail "user's Borsha not glass"
shopno-ui-mode solid --plain-taskbar --no-compositor > /dev/null
[[ -d "$U/Borsha" ]] || fail "user's Borsha deleted"
grep -q '@define-color shopno_shell @shopno_bg_shell;' "$U/Borsha/gtk-3.0/shell.css" || fail "user's Borsha not restored"

# 6. Glass needs a systemd user session; without one it refuses
if out="$(shopno-ui-mode glass 2>&1)"; then fail "glass ran without systemd"; fi
grep -q 'no systemd user session' <<< "$out" || fail "unexpected: $out"

# 7. The installed theme is never changed
[[ "$(sha256sum /usr/share/themes/Padma/gtk-3.0/shell.css)" == "$before" ]] || fail "installed theme changed"

echo "shopno-ui-mode: all checks passed"
