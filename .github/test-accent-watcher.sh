#!/bin/bash
# Runs the installed shopno-accent-watcher (and the palette switcher and UI
# mode next to it) against a real xfconf daemon; no X server needed. Run
# under dbus-run-session.
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }
xq() { xfconf-query "$@"; }
xset() { # channel property value: set, or create if missing
  xq -c "$1" -p "$2" -s "$3" 2> /dev/null || xq -c "$1" -p "$2" -n -t string -s "$3"
}
U="$HOME/.local/share/themes"
IMG="$(mktemp -d)"
KEY=/backdrop/screen0/monitorVirtual-1/workspace0/last-image
accent() { sed -n 's/^@define-color shopno_accent \(#[0-9a-f]*\);/\1/p' "$U/$1/gtk-3.0/colors${2:-}.css"; }
wait_accent() { # theme value [-dark]: wait up to 15 s for the watcher
  local _
  for _ in $(seq 30); do
    [[ "$(accent "$1" "${3:-}" 2> /dev/null)" == "$2" ]] && return 0
    sleep 0.5
  done
  fail "$1 accent $(accent "$1" "${3:-}" 2> /dev/null || echo none), expected $2"
}

wait_prop() { # channel property value: wait up to 15 s
  local _
  for _ in $(seq 30); do
    [[ "$(xq -c "$1" -p "$2")" == "$3" ]] && return 0
    sleep 0.5
  done
  fail "$1 $2 = '$(xq -c "$1" -p "$2")', expected '$3'"
}

# Test images: a green gradient and a plain grey
python3 - "$IMG" << 'PY'
import cairo, sys
for name, stops in (('green.png', ((0.12, 0.44, 0.25), (0.66, 0.84, 0.69))),
                    ('grey.png', ((0.5, 0.5, 0.5), (0.5, 0.5, 0.5)))):
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, 400, 300)
    cr = cairo.Context(s)
    g = cairo.LinearGradient(0, 0, 400, 300)
    g.add_color_stop_rgb(0, *stops[0]); g.add_color_stop_rgb(1, *stops[1])
    cr.set_source(g); cr.paint()
    s.write_to_png(sys.argv[1] + '/' + name)
PY

# 1. Colors: shipped wallpapers -> their palette, grey -> Padma, else extracted
for p in padma krishnachura borsha; do
  grep -q "\"palette\": \"$p\"" <<< "$(shopno-accent-watcher --dry-run \
    --image "/usr/share/backgrounds/shopno-$p-light.jpg")" || fail "$p wallpaper not its palette"
done
grep -q '"mode": "fallback"' <<< "$(shopno-accent-watcher --dry-run --image "$IMG/grey.png")" || fail "grey"
out="$(shopno-accent-watcher --dry-run --image "$IMG/green.png")"
grep -q '"mode": "extracted"' <<< "$out" || fail "green not extracted"
python3 - "$out" << 'PY' || fail "contrast below 4.5:1"
import json, sys
info = json.loads(sys.argv[1][:sys.argv[1].index('/*')])
assert 'problems' not in info, info['problems']
assert min(info['contrast'].values()) >= 4.5, info['contrast']
PY
GREEN="$(python3 -c 'import json,sys; t=sys.argv[1]; print(json.loads(t[:t.index("/*")])["accent_light"])' "$out")"

# 2. Applied through the palette switcher (no service here: it runs once)
xset xsettings /Net/ThemeName Adwaita
xset xfwm4 /general/theme "Bohurupi HiDPI"
xset xfce4-desktop "$KEY" "$IMG/green.png"
shopno-palette-switcher bohurupi light > /dev/null
[[ "$(xq -c xsettings -p /Net/ThemeName)" == Bohurupi ]] || fail "theme not Bohurupi"
[[ "$(xq -c xfce4-desktop -p "$KEY")" == "$IMG/green.png" ]] || fail "wallpaper changed"
wait_accent Bohurupi "$GREEN"
for t in Bohurupi "Bohurupi Dark" "Bohurupi HiDPI" "Bohurupi Dark HiDPI"; do
  [[ -f "$U/$t/.shopno-overlay" ]] || fail "no copy of $t"
done
[[ -f "$U/Bohurupi/xfwm4/themerc" && -f "$U/Bohurupi HiDPI/xfwm4/themerc" ]] || fail "no frames"
grep -q "selected_bg_color:$GREEN" "$U/Bohurupi/gtk-2.0/gtkrc" || fail "GTK 2 not recolored"
grep -q -- "--accent-bg-color: $GREEN" "$U/Bohurupi/gtk-4.0/libadwaita.css" || fail "libadwaita not recolored"
[[ "$(accent Padma 2> /dev/null || true)" == "" ]] || fail "Padma copied without a reason"

# 3. UI mode on top keeps the colors; its default leaves the Bohurupi copies
shopno-ui-mode glass --no-compositor > /dev/null
grep -q shopno_bg_shell_glass "$U/Bohurupi/gtk-3.0/shell.css" || fail "no glass"
wait_accent Bohurupi "$GREEN"
shopno-ui-mode solid --plain-taskbar --no-compositor > /dev/null
[[ ! -e "$U/Padma" && -f "$U/Bohurupi/.shopno-overlay" ]] || fail "copies after UI default"
wait_accent Bohurupi "$GREEN"

# 4. Watching: wallpaper changes apply; other themes are left alone
shopno-accent-watcher --watch > "$IMG/watch.log" 2>&1 &
WATCH=$!
trap 'kill $WATCH 2> /dev/null || true' EXIT
sleep 2
xset xfce4-desktop "$KEY" /usr/share/backgrounds/shopno-borsha-light.jpg
wait_accent Bohurupi '#3b5bdb'
# a fixed theme, as Settings › Appearance selects it: its wallpaper and frames
xset xsettings /Net/ThemeName Padma
wait_prop xfce4-desktop "$KEY" /usr/share/backgrounds/shopno-padma-light.jpg
wait_prop xfwm4 /general/theme "Padma HiDPI"
xset xsettings /Net/ThemeName "Borsha Dark"
wait_prop xfce4-desktop "$KEY" /usr/share/backgrounds/shopno-borsha-dark.jpg
wait_prop xfwm4 /general/theme "Borsha Dark HiDPI"
# a reload (through Adwaita and back) keeps the user's own wallpaper
xset xfce4-desktop "$KEY" "$IMG/grey.png"
xset xsettings /Net/ThemeName Adwaita; sleep 0.3; xset xsettings /Net/ThemeName "Borsha Dark"
sleep 3
[[ "$(xq -c xfce4-desktop -p "$KEY")" == "$IMG/grey.png" ]] || fail "a reload replaced the wallpaper"
xset xsettings /Net/ThemeName Padma
wait_prop xfce4-desktop "$KEY" /usr/share/backgrounds/shopno-padma-light.jpg
xset xfce4-desktop "$KEY" /usr/share/backgrounds/shopno-krishnachura-light.jpg
sleep 4
[[ "$(accent Bohurupi)" == '#3b5bdb' ]] || fail "watcher acted under Padma"
xset xsettings /Net/ThemeName "Bohurupi Dark"
wait_accent "Bohurupi Dark" '#fdba74' -dark
# (the state is written after the colors)
for _ in $(seq 20); do
  grep -q 'palette krishnachura' <<< "$(shopno-accent-watcher --status)" && break
  sleep 0.5
done
grep -q 'palette krishnachura' <<< "$(shopno-accent-watcher --status)" || fail "status"

# 5. Upgrading from 0.3.0, where Bohurupi was called Wallpaper: at start the
# watcher moves the theme settings and replaces the old copies
kill $WATCH; wait $WATCH 2> /dev/null || true
for t in "Wallpaper Dark" "Wallpaper Dark HiDPI"; do
  mkdir -p "$U/$t"; echo old > "$U/$t/.shopno-overlay"
done
mkdir -p "$U/Wallpaper Mine"        # not ours: kept
xset xsettings /Net/ThemeName "Wallpaper Dark"
xset xfwm4 /general/theme "Wallpaper Dark HiDPI"
# an interrupted reload of the frames, changed since: not put back
echo '{"channel": "xfwm4", "prop": "/general/theme", "value": "Bohurupi HiDPI", "other": "Default"}' \
  > "${XDG_CONFIG_HOME:-$HOME/.config}/shopno/accent-watcher-reloading.json"
shopno-accent-watcher --watch > "$IMG/watch2.log" 2>&1 &
WATCH=$!
for _ in $(seq 20); do
  [[ "$(xq -c xsettings -p /Net/ThemeName)" == "Bohurupi Dark" ]] && break
  sleep 0.5
done
[[ "$(xq -c xsettings -p /Net/ThemeName)" == "Bohurupi Dark" ]] || fail "theme not moved to Bohurupi Dark"
[[ "$(xq -c xfwm4 -p /general/theme)" == "Bohurupi Dark HiDPI" ]] || fail "frames not moved"
[[ ! -e "$U/Wallpaper Dark" && ! -e "$U/Wallpaper Dark HiDPI" ]] || fail "old copies left"
[[ -d "$U/Wallpaper Mine" ]] || fail "a theme of the user's removed"
[[ "$(accent "Bohurupi Dark" -dark)" == '#fdba74' ]] || fail "colors lost in the move"
# and the switcher still takes the old palette name
shopno-palette-switcher wallpaper light > /dev/null
[[ "$(xq -c xsettings -p /Net/ThemeName)" == Bohurupi ]] || fail "'wallpaper' not taken as bohurupi"

echo "shopno-accent-watcher: all checks passed"
