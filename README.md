# Shopno desktop look

The ShopnoOS desktop look: GTK, xfwm4 and Qt (Kvantum) themes, wallpapers
and desktop tools for Xfce on X11. The themes
implement the Shopno Design System: a 4px radius, three elevation levels, and an accent color
with surface tints taken from a wallpaper.

The themes are a fork of [Fluent gtk theme](https://github.com/vinceliuice/Fluent-gtk-theme)
by vinceliuice, licensed GPL-3.0 (see `COPYING`); the Qt themes take their
shapes from his [Fluent KDE theme](https://github.com/vinceliuice/Fluent-kde).

## Themes

One per wallpaper, each light and dark:

| theme | accent | wallpaper |
|---|---|---|
| `Padma`, `Padma Dark` | teal | `shopno-padma-{light,dark}.jpg` |
| `Krishnachura`, `Krishnachura Dark` | orange | `shopno-krishnachura-{light,dark}.jpg` |
| `Borsha`, `Borsha Dark` | blue | `shopno-borsha-{light,dark}.jpg` |
| `Bohurupi`, `Bohurupi Dark` | from your wallpaper | any |

Each covers GTK 2, 3 and 4, xfwm4 and labwc. Pick one in Settings ›
Appearance and Window Manager, or:

```sh
xfconf-query -c xsettings -p /Net/ThemeName -s "Padma Dark"
xfconf-query -c xfwm4 -p /general/theme -s "Padma Dark"
```

With `shopno-theme-tools` installed, one command switches the GTK theme, the
window frames and the matching wallpaper together:

```sh
shopno-palette-switcher padma dark      # Padma Dark, its frames and wallpaper
shopno-palette-switcher borsha          # keeps the current light/dark
shopno-palette-switcher                 # shows the current palette
```

Picking one of the six fixed themes in Settings › Appearance does the same:
`shopno-accent-watcher` sees the change and sets that theme's wallpaper,
window frames, folder colors and Qt theme (`shopno-palette-switcher
--from-theme`). A reload through another theme and back doesn't count, so a
wallpaper you set afterwards stays until you pick another theme.

It picks the `HiDPI` frames on 2x screens, and if `~/.config/gtk-4.0/gtk.css`
links to a theme's `libadwaita.css` (see below), it points it at the new
theme.

Folder icons follow the theme's accent too: after each switch it runs
`shopno-icon-accent`, which recolors the current icon pack's folders (and
the other place icons drawn in the folder color: home, desktop, network)
to the accent, at the pack's own shading. It works with packs that draw
folders as flat-colored SVGs (Qogir, Papirus, Adwaita, Breeze), writes only
a per-user copy of those icons to `~/.local/share/icons/<pack>`, and never
changes the pack itself.

```sh
shopno-icon-accent             # recolor now (and turn it on)
shopno-icon-accent --off       # back to the pack's own folders; stays off
shopno-icon-accent --status
```

A pack installed in `~/.local/share/icons` can't be recolored this way (the
copy would go in the same place); install it system-wide or in `~/.icons`.

On 2x screens, pick the matching `HiDPI` theme in Settings › Window Manager
(`Padma HiDPI`, `Padma Dark HiDPI`, ...): the same window frames at twice
the size. An xfwm4 theme holds only one size, so these are window-manager
themes only and don't appear in Appearance.

GTK 4 apps follow the theme. libadwaita apps (most GNOME apps) ignore
GTK themes; each theme ships `gtk-4.0/libadwaita.css`, which sets
libadwaita's colors from the palette. It's opt-in per user:

```sh
mkdir -p ~/.config/gtk-4.0
ln -sf "/usr/share/themes/Padma/gtk-4.0/libadwaita.css" ~/.config/gtk-4.0/gtk.css
```

With GTK 4.18 (Debian 13, Ubuntu 24.04) it changes the accent, in light and
dark mode; GTK 4.20 and later also tint libadwaita's surfaces to match.

### Qt apps: Kvantum

Each fixed palette has a Kvantum theme for Qt apps, without the space in its name:
`Padma`, `PadmaDark`, `Krishnachura`, `KrishnachuraDark`, `Borsha`,
`BorshaDark` (`shopno-kvantum-themes`, in `/usr/share/Kvantum`). They use the same
palette as the GTK theme: field-colored controls with a hairline edge,
checked buttons in the accent, selection in the soft accent with normal
text, opaque windows and menus, 4px corners.

Qt apps use them when Kvantum is their style, for example with qt5ct and
qt6ct (`QT_QPA_PLATFORMTHEME=qt5ct`, then Style: kvantum in both, and no
custom palette).

KDE apps (Dolphin, Kate, Okular, ...) also need a KDE color scheme: they take
their text and list colors from it, not from Kvantum, and outside Plasma
they fall back to Breeze's light one (dark text on a dark window). Each
Kvantum theme comes with its color scheme, in
`/usr/share/color-schemes/PadmaDark.colors`, ....

`shopno-palette-switcher` selects both: the palette's Kvantum theme in
`~/.config/Kvantum/kvantum.kvconfig` and its color scheme in
`~/.config/kdeglobals` (`[UiSettings] ColorScheme`), keeping the rest of
those files. Without it, pick the theme in Kvantum Manager and the color
scheme in each KDE app (Settings › Window Color Scheme). `Bohurupi` has no
Qt theme yet: with it selected, Qt apps keep the theme they had.

Qt draws SVG icon themes (Papirus, Qogir, ...) only with its SVG plugins:
`qt6-svg-plugins` and `libqt5svg5` on Debian, recommended by the package.
KDE apps such as Dolphin (KDE Frameworks 6.8 and later) show Breeze icons
whatever icon theme qt5ct / qt6ct or `kdeglobals` name: an upstream bug
([KDE bug 496174](https://bugs.kde.org/show_bug.cgi?id=496174)). Other Qt
apps use the chosen icons.

Qt apps read the theme when they start: restart a running app to see a
change.

### Colors from your own wallpaper: Bohurupi

`Bohurupi` and `Bohurupi Dark` (বহুরূপী, "one of many guises") take their
colors from whatever wallpaper is set. Select one (in Appearance, or
`shopno-palette-switcher bohurupi`, which keeps your wallpaper) and
`shopno-accent-watcher` does the rest:

- It picks the wallpaper's characteristic hue (by coverage and
  colorfulness), tunes a light and a dark accent to 4.5:1 on the window
  color, and tints the surfaces 4–8% toward the hue. The shipped
  wallpapers get their palette's exact colors; a wallpaper with no clear
  color gets Padma's.
- It writes the colors, the window frames (1x and 2x), GTK 2's colors and
  images, and `libadwaita.css` to `~/.local/share/shopno/wallpaper-theme`,
  points the per-user copies of the Bohurupi themes at them (the same
  copies UI mode uses), recolors the folder icons and reloads the themes.
- It runs as the systemd user service `shopno-accent-watcher.service`,
  enabled for everyone, which follows wallpaper and theme changes. With
  another theme selected it leaves the colors alone; for the six fixed
  themes it sets their wallpaper, frames, folders and Qt theme (above). It restarts if it stops, and
  catches changes made while it was down. Plain Xfce sessions start it
  from an XDG autostart entry.
- Bohurupi was called `Wallpaper` in 0.3.0. At login the watcher moves a
  selected `Wallpaper` theme and its frames to `Bohurupi` and keeps the
  colors; `shopno-palette-switcher wallpaper` still works.

```sh
shopno-accent-watcher                 # apply once, from the current wallpaper
shopno-accent-watcher --dry-run       # print the colors it would use
shopno-accent-watcher --status
systemctl --user mask shopno-accent-watcher.service   # never run it
```

### UI mode: solid or glass

`shopno-ui-mode` switches the panel, menus and notifications between solid
(the default) and glass:

```sh
shopno-ui-mode glass                   # translucent, blurred by picom
shopno-ui-mode solid                   # opaque; xfwm4 draws the shadows
shopno-ui-mode glass --accent-taskbar  # either mode: the taskbar in the palette's deep accent
shopno-ui-mode solid --plain-taskbar   # back to the default
shopno-ui-mode                         # show the current mode
```

- Glass turns off xfwm4's compositor and enables `shopno-picom.service`, a
  systemd user service that runs picom with `~/.config/shopno/picom.conf`
  (blur only behind the shell, no fading) and restarts it if it stops.
  Solid disables it and turns xfwm4's compositor back on. Sessions that
  don't start `graphical-session.target` (plain Xfce) start the service
  from a small XDG autostart entry.
- `~/.config/shopno/picom.conf` is copied from the shipped one the first
  time and is yours after that; `--reset-picom` restores it.
- The colors: running apps only re-read theme files, so the mode builds
  per-user copies of the six themes in `~/.local/share/themes` (symlinks to
  the installed theme, with their own `shell.css`) and reloads the theme;
  solid with the plain taskbar removes them.
- Already running your own picom? Glass refuses to start a second one;
  `--no-compositor` changes only the colors.

The Shopno applets turn to glass once they use the theme's shell colors
([#11](https://github.com/fa-saikat/shopno-desktop-look/issues/11)).

### Panel settings

The Xfce panel follows the theme only with two of its own settings
(Panel preferences):

- Appearance › Background style: "None (use system style)". Any other style
  paints the panel in its own color.
- Display › Dark mode: off to follow light and dark. Xfce 4.20's default
  panel has it on, which gives the panel the theme's dark colors (Padma's
  dark shell under Padma) even with a light theme.

## Packages

One source builds several packages, so each part can be installed alone:

| package | installs |
|---|---|
| `shopno-desktop-look` | metapackage: installs the three below |
| `shopno-gtk-themes` | the eight themes (six palettes, `Bohurupi`, `Bohurupi Dark`) and their `HiDPI` window frames in `/usr/share/themes` |
| `shopno-kvantum-themes` | the six Kvantum (Qt) themes (no Bohurupi yet) in `/usr/share/Kvantum` and their KDE color schemes; recommends Kvantum |
| `shopno-wallpapers` | the six wallpapers in `/usr/share/backgrounds` |
| `shopno-theme-tools` | `shopno-palette-switcher`, `shopno-icon-accent`, `shopno-ui-mode`, `shopno-accent-watcher` (recommended by the metapackage) |

`install-tools.sh` installs the tools' files and `install-kvantum.sh` the
Kvantum themes, for every package.

GitHub CI (`.github/workflows/packages.yml`) builds and test-installs them
on every pull request that touches the themes or packaging:

| distribution | format | packaging |
|---|---|---|
| Debian 13 | `.deb` | `packaging/debian` (copied to `debian/` at build time) |
| Ubuntu 24.04 | `.deb` | `packaging/debian` |
| Fedora | `.rpm` | `packaging/rpm/shopno-desktop-look.spec` (subpackages) |
| Arch Linux | `.pkg.tar.zst` | `packaging/arch/PKGBUILD` (split package) |

To release: bump the version in `packaging/debian/changelog`, the RPM spec
and the PKGBUILD, open a pull request from `release/<version>`, and merge
it into main. CI attaches the packages to a draft release `v<version>`;
publishing the draft creates the tag. For local `.deb` files:
`release/make-deb.sh`.

## Install from source

```sh
./install.sh                         # the six themes into ~/.themes or ~/.local/share/themes
./install.sh -p padma -c dark        # only Padma Dark
sudo ./install.sh                    # system-wide, /usr/share/themes
./install.sh -u                      # uninstall
```

Options:

```
-d, --dest DIR          Destination directory
-p, --palette NAME...   [padma|krishnachura|borsha] (Default: all)
-c, --color VARIANT...  [light|dark] (Default: both)
-s, --shopno            Install Shopno / Shopno-Dark for the tools instead
-l, --libadwaita        Link gtk-4.0 into ~/.config/gtk-4.0
-u, --uninstall         Remove the installed theme(s)
```

Requirements: GTK `>= 3.24`; `sassc` and `python3-cairo` to build;
`gtk2-engines-murrine` for GTK 2 apps.

The Kvantum themes install on their own:

```sh
./install-kvantum.sh                 # into ~/.config/Kvantum (and ~/.local/share/color-schemes)
sudo ./install-kvantum.sh            # system-wide, /usr/share/Kvantum (and /usr/share/color-schemes)
```

## Colors are runtime tokens

The compiled CSS has no literal colors. Every widget rule references a GTK
named color such as `@shopno_accent` or `@shopno_bg_window`. The values live
in two small files next to `gtk.css`:

- `gtk-3.0/colors.css`: light
- `gtk-3.0/colors-dark.css`: dark

Each theme gets its palette's files from `src/colors/palettes/<palette>/`,
generated by `src/colors/make-palettes.py` from the design system's values
(edit the script, not the files). The Padma defaults for `--shopno` are in
`src/colors/`. Changing a color needs no SASS rebuild; the xfwm4 frames are
rendered from the same files at install time.

## Older tools (test bundle)

These are the older tools the VM test bundle uses. The packaged ones in
`bin/` replace them: `shopno-palette-switcher` (`tools/shopno-palette`),
`shopno-icon-accent` and `shopno-accent-watcher` (`tools/shopno-accent`) and
`shopno-ui-mode` (`tools/shopno-shell-mode`). They work
on the `Shopno` / `Shopno-Dark` themes from `./install.sh --shopno`
(plus `Shopno-xhdpi`, `Shopno-Dark-xhdpi` for 2x window frames).

### Accent from the wallpaper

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

### Shell modes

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
- The panel follows the shell colors only with the panel settings under
  Themes; `shopno-shell-mode` says so if not.
- The Shopno applets (menu, quick settings, calendar) should draw their
  window background with `@shopno_shell` and use an RGBA visual.

### Testing the tools in an Xfce VM

```sh
tools/make-test-bundle.sh        # -> release/shopno-test.tar.xz
```

Copy the tarball into the VM, then in the VM's Xfce session:

```sh
tar -xJf shopno-test.tar.xz && cd shopno-test
./setup.sh                       # installs themes + wallpapers, applies Padma light
shopno-palette-switcher krishnachura dark # palette, variant and matching wallpaper at once
shopno-palette-switcher borsha            # keeps the current light/dark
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
- `src/gtk-2.0/recolor.py` builds each theme's GTK 2 directory from its
  colors file (GTK 2 can't read named colors): the `gtkrc` color scheme, and
  Fluent's images recolored by splitting each pixel into an accent part and
  a grey part and rebuilding both from the palette.
- `src/gtk/libadwaita.py` writes each theme's `gtk-4.0/libadwaita.css`
  (libadwaita's CSS variables from the palette).
- `src/xfwm4/render.py` draws the xfwm4 window frame from a colors file
  (xfwm4 can't read GTK named colors), at 1x or 2x:
  `python3 src/xfwm4/render.py src/colors/colors.css /tmp/xfwm4 --scale 2`
- `src/kvantum/build.py` builds a Kvantum theme from a colors file (Kvantum
  can't read named colors either). Both variants start from the same
  shapes, Fluent KDE's dark solid theme (`fluent.svg`, `fluent.kvconfig`),
  and each painted shape is recolored by the widget it belongs to and its
  role there, not by its old color:
  `python3 src/kvantum/build.py src/colors/colors-dark.css dark PadmaDark /tmp/Padma`
  It writes the matching KDE color scheme (`PadmaDark.colors`) next to it.
  To see it: `kvantumpreview` with `QT_STYLE_OVERRIDE=kvantum` and the
  theme selected in `kvantum.kvconfig`.

## Known limits

- libadwaita apps take the palette only through the opt-in
  `libadwaita.css` (see Themes), and only the accent with GTK 4.18.
- labwc (Wayland) decorations and the thumbnails still use Fluent's colors.
- xfwm4 draws one compositor shadow, so windows get an approximation of
  elevation 2.
- Qt apps follow the theme only with Kvantum as their style (qt5ct / qt6ct
  set up as above), and only when they start. KDE apps (Dolphin, ...) keep
  Breeze icons outside Plasma (KDE bug 496174).
