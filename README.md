# Shopno GTK theme

GTK 3 and xfwm4 theme for ShopnoOS (Debian, Xfce, X11). It implements the
Shopno Design System: a 4px radius, three elevation levels, and an accent
color with surface tints that follow the wallpaper.

Shopno is a fork of [Fluent gtk theme](https://github.com/vinceliuice/Fluent-gtk-theme)
by vinceliuice, licensed GPL-3.0 (see `COPYING`).

## Variants

- `Shopno`: light
- `Shopno-Dark`: dark
- `Shopno-xhdpi`, `Shopno-Dark-xhdpi`: window frames only, for 2x screens
  (pick them in Settings › Window Manager)

## Colors are runtime tokens

The compiled CSS has no literal colors. Every widget rule references a GTK
named color such as `@shopno_accent` or `@shopno_bg_window`. The values live
in two small files next to `gtk.css`:

- `gtk-3.0/colors.css`: light
- `gtk-3.0/colors-dark.css`: dark

Their sources are in `src/colors/`. To change a color, edit those files. You
don't need to rebuild the SASS.

## Accent from the wallpaper

`tools/shopno-accent` takes the accent and surface tint from the Xfce
wallpaper and recolors GTK 3/4 and the xfwm4 frames:

```sh
shopno-accent                  # apply once, from the current wallpaper
shopno-accent --watch          # keep following wallpaper changes (autostart this)
shopno-accent --image FILE     # apply from a file
shopno-accent --dry-run -v --image FILE   # print the tokens, write nothing
shopno-accent --stop           # stop the watcher
```

- It picks the wallpaper's characteristic hue (coverage and colorfulness),
  makes an accent for each variant that passes 4.5:1 on `bg-window` and with
  its on-accent text, and tints surfaces and text toward that hue.
- The shipped wallpapers (`shopno-<padma|krishnachura|borsha>-<light|dark>`)
  use the fixed palettes from `src/colors/palettes/`. A grey wallpaper falls
  back to Padma.
- It writes `~/.config/shopno/colors.css` and `colors-dark.css` (for applets)
  and the theme's colors files. A theme installed in `~/.local/share/themes`
  is updated in place. For a system-wide install it creates a per-user overlay
  in `~/.local/share/themes` (symlinks plus our own colors and frames), which
  GTK and xfwm4 use first. It reloads by toggling the theme names.
- Folder icons follow the accent with any icon pack whose folders are flat
  SVGs (Qogir, Papirus, Adwaita, Breeze, Tela, Fluent, ...). It detects the
  pack's folder color family, moves it to the accent's hue at the pack's
  own lightness, and writes the recolored folders into a per-user overlay
  in `~/.local/share/icons/<pack>` (and its -Dark/-Light siblings). Every
  other icon still comes from the pack. Switching packs in Appearance
  settings recolors the new one. `shopno-accent --remove-icons` restores
  the pack's own folders.
  The pack itself must live in `~/.icons` or `/usr/share/icons`: one in
  `~/.local/share/icons` can't be overlaid (that's where overlays go).
- It needs `python3-gi` (GdkPixbuf) and `python3-cairo` (frames for extracted
  colors; the palettes ship pre-rendered frames).

`tools/shopno-palette <palette> [light|dark]` switches to a shipped
wallpaper and variant.

## Shell modes

```sh
shopno-shell-mode solid                  # default: opaque shell, xfwm4 compositor
shopno-shell-mode blur                   # glass shell, picom with dual_kawase blur
shopno-shell-mode blur --accent-taskbar  # taskbar in the palette's taskbar accent
shopno-shell-mode solid --picom          # solid look, picom instead of xfwm4's compositor
shopno-shell-mode                        # show the current mode
```

- Shell surfaces (taskbar, Whisker/Shopno menu, applets, notifications) use
  four named colors from `gtk-3.0/shell.css`: `shopno_shell`,
  `shopno_taskbar`, `shopno_on_taskbar`, `shopno_taskbar_indicator`. The mode
  only rewrites that file; app content never uses them and stays opaque.
- Blur mode turns the xfwm4 compositor off and runs picom (v12+) with
  `src/picom/picom-blur.conf`: only the panel, notifications and panel
  plugin popups (`Wrapper-2.0`) are blurred, with 4px corners on the popups.
  No fading. It adds picom to autostart; solid mode removes it.
- Whenever picom runs, `shell.css` also turns off the CSS shadow of GTK
  popup menus. Otherwise GTK reserves a transparent margin for that shadow,
  and picom shades and blurs the whole margin as a box around the menu.
  picom draws the menu's shadow instead.
- The panel follows the theme only with Background style "None (use system
  style)" and Dark mode off; `shopno-shell-mode` says so if not.
- The Shopno applets (menu, quick settings, calendar) should draw their
  window background with `@shopno_shell` and use an RGBA visual.

## Requirements

- GTK `>= 3.24`
- `sassc` and `python3-cairo` (build only)
- `gtk2-engines-murrine` (GTK 2 apps only)

## Debian package

`shopno-gtk-theme` (Architecture: all) is the way ShopnoOS installs it:

Packages are built in GitHub CI (`.github/workflows/packages.yml`) for
Debian 13, Debian 12, Ubuntu 24.04 and Ubuntu 22.04, each test-installed,
on every pull request that touches the theme, tools or packaging. To
release: bump the version in `packaging/debian/changelog`, open a pull
request from `release/<version>`, and merge it into master; CI attaches the
packages to a draft release `v<version>`, and publishing the draft creates
the tag. For a local build: `release/make-deb.sh`.

It installs:

| path | what |
|---|---|
| `/usr/share/themes/Shopno{,-Dark}{,-xhdpi}` | GTK 2/3/4, xfwm4 (1x and 2x), labwc, palettes |
| `/usr/bin/shopno-accent`, `shopno-palette`, `shopno-shell-mode` | the tools |
| `/usr/share/shopno/xfwm4-render.py` | xfwm4 frames for extracted colors |
| `/usr/share/shopno/picom/picom-{blur,solid}.conf` | shell mode configs |
| `/usr/share/backgrounds/shopno/` | the six wallpapers |
| `/etc/xdg/autostart/shopno-accent.desktop` | `shopno-accent --watch` at Xfce login |

The watcher does nothing while the GTK theme isn't Shopno, and applies the
current wallpaper when a Shopno theme is picked. Per-user colors go into
overlays in `~/.local/share/themes`, so the system theme stays untouched.
The package doesn't change any settings: the theme names, the button layout
(`|HMC`) and the icon pack belong in the distribution's skel/xfconf
defaults. The packaging lives in `packaging/debian` (copied to `debian/` at
build time).

## Install from source

```sh
./install.sh                 # both variants into ~/.themes or ~/.local/share/themes
./install.sh -c dark         # only Shopno-Dark
sudo ./install.sh            # system-wide, /usr/share/themes
./install.sh -u              # uninstall
```

Options:

```
-d, --dest DIR          Destination directory
-n, --name NAME         Theme name (Default: Shopno)
-c, --color VARIANT     [light|dark] (Default: both)
-l, --libadwaita        Link gtk-4.0 into ~/.config/gtk-4.0
-u, --uninstall         Remove the installed theme(s)
```

Then pick the theme in Settings › Appearance and Window Manager, or run:

```sh
xfconf-query -c xsettings -p /Net/ThemeName -s Shopno
xfconf-query -c xfwm4 -p /general/theme -s Shopno
```

## Testing in an Xfce VM

```sh
tools/make-test-bundle.sh        # -> release/shopno-test.tar.xz
```

Copy the tarball into the VM, then in the VM's Xfce session:

```sh
tar -xJf shopno-test.tar.xz && cd shopno-test
./setup.sh                       # installs themes + wallpapers, applies Padma light
shopno-palette krishnachura dark # palette, variant and matching wallpaper at once
shopno-palette borsha            # keeps the current light/dark
# any other wallpaper (Desktop settings) recolors the theme via shopno-accent --watch
./setup.sh --revert              # restore the previous theme and wallpaper
```

Wallpapers live in `src/wallpapers/` (`shopno-<palette>-<light|dark>.jpg`).

The wallpaper palettes come from `src/colors/make-palettes.py`, which also
prints the contrast ratios.

## Development

`./parse-sass.sh` compiles every variant into `build/` to check that the
SASS builds.

- `src/_sass/_colors.scss` maps Fluent's color variables onto `@shopno_*`
  tokens. SASS can't do color math on runtime colors, so derived colors are
  written as GTK CSS expressions (`alpha()`, `mix()`, `shade()`) through
  `gtkalpha()`, `gtkmix()`, `gtkdarken()` and `gtklighten()`.
- `src/_sass/_variables.scss` holds the radius, motion and elevation values.
- `src/xfwm4/render.py` draws the xfwm4 window frame from a colors file
  (xfwm4 can't read GTK named colors), at 1x or 2x:
  `python3 src/xfwm4/render.py src/colors/colors.css /tmp/xfwm4 --scale 2`

## Known limits

- GTK 4: the CSS is built from the same tokens, but some widgets are still
  drawn from Fluent's PNG assets, and libadwaita apps use their own fixed
  accent colors.
- GTK 2, labwc (Wayland) decorations and the thumbnails still use Fluent's
  colors.
- xfwm4 draws one compositor shadow, so windows get an approximation of
  elevation 2.
- Qt apps need Kvantum with matching values.
