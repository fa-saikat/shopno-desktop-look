# Shopno GTK theme

GTK 3 and xfwm4 theme for ShopnoOS (Debian, Xfce, X11). It implements the
Shopno Design System: a 4px radius, three elevation levels, and an accent
color with surface tints that follow the wallpaper.

Shopno is a fork of [Fluent gtk theme](https://github.com/vinceliuice/Fluent-gtk-theme)
by vinceliuice, licensed GPL-3.0 (see `COPYING`).

## Variants

- `Shopno`: light
- `Shopno-Dark`: dark

## Colors are runtime tokens

The compiled CSS has no literal colors. Every widget rule references a GTK
named color such as `@shopno_accent` or `@shopno_bg_window`. The values live
in two small files next to `gtk.css`:

- `gtk-3.0/colors.css`: light
- `gtk-3.0/colors-dark.css`: dark

Their sources are in `src/colors/`. To change a color, edit those files. You
don't need to rebuild the SASS. `shopno-accent` (planned) will rewrite them
from the current wallpaper.

## Requirements

- GTK `>= 3.24`
- `sassc` (build only)
- `gtk2-engines-murrine` (GTK 2 apps only)

## Install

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

## Known limits

- GTK 4: the CSS is built from the same tokens, but some widgets are still
  drawn from Fluent's PNG assets, and libadwaita apps use their own fixed
  accent colors.
- GTK 2, the xfwm4 decorations and the thumbnails still use Fluent's colors.
- Qt apps need Kvantum with matching values.
