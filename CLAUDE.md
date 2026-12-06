# shopno-desktop-look

GTK3 + xfwm4 theme for ShopnoOS (Debian, Xfce, X11), forked from vinceliuice/Fluent-gtk-theme (GPL-3.0; keep the license and credit). It implements the **Shopno Design System** (claude.ai artifact JZ4HWBwQZiJYpsR2bLYPqa). The values below are the source of truth: if code and this file disagree, this file wins.

## Goal

A desktop that feels alive like Windows 11 without copying it:
- Surfaces carry a slight tint of the current wallpaper, and the accent color comes from the wallpaper.
- Three elevation levels give depth.
- Corners are **4px everywhere**.

## Plan, in order

1. Fork Fluent. Keep the SASS source and `install.sh`; strip the variants we don't ship (keep light, dark and one accent slot; drop the extra color variants). Rename the theme to `Shopno` / `Shopno-Dark` (still built with `install.sh --shopno` for the tools; the shipped themes are the six in step 8).
2. Replace Fluent's color variables with the tokens below. Every color in the theme must come from a `shopno_*` named color (`@define-color shopno_accent ...`), so the live tokens can be swapped without rebuilding the SASS.
3. Set radius to 4px across widgets (buttons, entries, popovers, menus, tooltips, selection). Pills only for switches, slider thumbs, badges.
4. xfwm4 theme: titlebar `bg-sidebar`, controls on the right (minimize, maximize, close), close hover `danger`, 4px corners on all four sides (0 when maximized). Test at 1x and 2x.
5. `shopno-accent` script (Python): wallpaper path → dominant color → light/dark accent tuned to pass 4.5:1 on `bg-window` → surfaces tinted 4–8% toward the wallpaper hue → write `~/.config/shopno/colors.css` (and/or the theme's colors file) → reload by toggling the theme name through `xfconf-query -c xsettings -p /Net/ThemeName`. Hook it to wallpaper changes (watch `xfconf-query -c xfce4-desktop -m`). Shipped wallpapers (Padma, Krishnachura, Borsha) use the fixed palettes below instead of extraction.
6. Folder icons: recolor the icon theme's folder SVGs from the accent (same approach as `papirus-folders`), then refresh the icon cache. No separate Shopno icon theme: `shopno-accent` detects the current pack's folder colors and writes recolored folders into a per-user overlay in `~/.local/share/icons/<pack>`, so it works with any pack with flat SVG folders (Qogir is the preferred look; Papirus, Adwaita, Breeze also work).
7. Shell modes: **solid** (default, xfwm4 compositor shadows, no blur) and **blur** (xfwm4 compositor off, picom with `dual_kawase`, `bg-shell-glass` on panel/menu/notifications). Optional **accent taskbar**. Ship both picom configs.
8. Packages for Debian, Ubuntu, Fedora and Arch, built in GitHub CI from this repository (`shopno-desktop-look`): `shopno-gtk-themes` (the six themes `Padma`, `Padma Dark`, `Krishnachura`, `Krishnachura Dark`, `Borsha`, `Borsha Dark`, each with its fixed palette and xfwm4 frames, plus `Bohurupi` / `Bohurupi Dark` whose colors follow the wallpaper (called `Wallpaper` in 0.3.0), and window-manager-only `<theme> HiDPI` themes with 2x frames), `shopno-kvantum-themes` (the six fixed palettes as Kvantum themes for Qt apps, `Padma` / `PadmaDark` ... in `/usr/share/Kvantum`, built by `install-kvantum.sh` with `src/kvantum/build.py` from Fluent-kde's shapes, with their KDE color schemes in `/usr/share/color-schemes`, which KDE apps need besides Kvantum), `shopno-wallpapers` (the six wallpapers in `/usr/share/backgrounds`), the `shopno-desktop-look` metapackage that installs them, and `shopno-theme-tools` (recommended by the metapackage; so far `bin/shopno-palette-switcher`, which switches the GTK theme, xfwm4 theme and wallpaper together, and `bin/shopno-icon-accent`, which recolors the icon pack's folders to the theme's accent and which the switcher runs after each switch unless it is turned off, and `bin/shopno-ui-mode`, the step 7 shell modes as `solid` / `glass`: glass runs picom as the systemd user service `shopno-picom.service`; the colors go into per-user copies of the six themes with their own `shell.css`, since running apps only re-read theme files). The Hind Siliguri fonts come later as a package of its own.

Steps 5–7 are packaged in `shopno-theme-tools`, each tested under shopno-session before release: the palette switcher (#12), folder colors (#14), UI mode (#15) and the accent watcher (#13: `bin/shopno-accent-watcher` gives the `Bohurupi` / `Bohurupi Dark` themes the colors of the user's wallpaper, as the systemd user service `shopno-accent-watcher.service`, enabled for everyone and idle unless a Bohurupi theme is selected; when one of the six fixed themes is selected, in Settings › Appearance or elsewhere, it runs `shopno-palette-switcher --from-theme`, which sets that theme's wallpaper, frames, folder colors and Qt theme without touching the GTK theme). The switcher also selects the matching Kvantum theme and KDE color scheme (`~/.config/kdeglobals`); Bohurupi has no Qt theme yet (it would have to follow the wallpaper, #31), so the switcher leaves Qt alone for it. UI mode and the watcher share the per-user theme copies in `lib/shopno_overlay.py`; `install-tools.sh` installs the tools for every package. The older `tools/` scripts stay for the VM test bundle.

## Tokens

### Live tokens (rewritten by `shopno-accent`)
| token | light | dark | use |
|---|---|---|---|
| accent | #0f766e | #5eead4 | primary buttons, active indicators, focus, links |
| accent-hover | #0b5f59 | #99f6e4 | hover/pressed of accent fills |
| on-accent | #ffffff | #0b1211 | text/icons on accent |
| accent-soft | #d3e8e2 | #1e3b37 | selected row/place/file (text stays ink) |

### Surfaces and text (Padma defaults; tint follows the wallpaper)
| token | light | dark | use |
|---|---|---|---|
| bg-shell | #e9f1ee | #1b2928 | taskbar, menu, applets, notifications (solid mode) |
| bg-shell-glass | rgba(237,246,243,0.70) | rgba(18,30,28,0.66) | same, blur mode only |
| bg-sidebar | #e6efec | #101918 | titlebars, sidebars, header strips |
| bg-window | #f4f8f7 | #152120 | window content |
| bg-field | #ffffff | #1e2b2a | entries, cards, list containers |
| bg-hover | rgba(0,0,0,0.05) | rgba(255,255,255,0.06) | hover on flat controls |
| bg-pressed | rgba(0,0,0,0.09) | rgba(255,255,255,0.10) | pressed |
| ink | #15201f | #e9efee | text |
| ink-muted | #4a5755 | #a9b6b4 | secondary text (4.5:1) |
| ink-disabled | #8a9694 | #66726f | disabled only |
| line | rgba(0,0,0,0.10) | rgba(255,255,255,0.09) | hairlines, window/popover edges |
| line-strong | #7d8a88 | #6e7c7a | control borders (3:1) |
| line-highlight | rgba(255,255,255,0.70) | rgba(255,255,255,0.07) | 1px top inset on elevation 3 |
| success | #15803d | #4ade80 | |
| warning | #b45309 | #fbbf24 | |
| danger | #b91c1c | #f87171 | destructive actions, close hover |

### Wallpaper palettes
| wallpaper | accent light | accent dark | accent taskbar |
|---|---|---|---|
| Padma | #0f766e | #5eead4 | #0b4a45 |
| Krishnachura | #c2410c | #fdba74 | #7a2a10 |
| Borsha | #3b5bdb | #a5b4fc | #26398f |

Tinted surfaces per palette (light / dark):
- Padma: base #f4f8f7/#152120, side #e6efec/#101918, soft #d3e8e2/#1e3b37, shell #e9f1ee/#1b2928
- Krishnachura: base #fbf6f3/#221614, side #f4e8e1/#1a100e, soft #f6d8c7/#43231a, shell #f6ebe4/#2b1b17
- Borsha: base #f4f5fb/#151826, side #e7eaf7/#10131f, soft #d9dff7/#252c4d, shell #e9ecf8/#1c2033

### Type (Hind Siliguri, fallback Noto Sans Bengali; mono JetBrains Mono)
display 32/40 600 · title 20/28 600 · section 14/20 600 · body 13/20 400 · body-strong 13/20 500 · caption 12/16 400 · overline 11/16 600 +0.06em (Latin only). Sentence case everywhere. Ship fontconfig defaults: rgba=rgb, hintslight, and enable FreeType stem darkening.

### Spacing, size, shape
- 4px grid: 4, 8, 12, 16, 24, 32.
- Controls 32px tall, rows 36px, taskbar 48px, quick-settings tile 64px, applet popover 360px wide.
- Icons 16 (rows, tray), 20 (taskbar, toolbar), 40 (menu app grid).
- Radius 4px everywhere; 0 for maximized windows and the taskbar; full round only for switches, avatars, dots, slider thumbs, badges.

### Elevation
- 1 (cards, fields): `0 1px 3px rgba(16,24,23,0.12)` / dark `0 1px 3px rgba(0,0,0,0.40)`
- 2 (windows): `0 18px 48px rgba(16,24,23,0.24), 0 2px 6px rgba(16,24,23,0.10)` / dark `0 22px 56px rgba(0,0,0,0.55), 0 2px 8px rgba(0,0,0,0.35)`
- 3 (menu, popovers, notifications): `inset 0 1px 0 line-highlight, 0 28px 70px rgba(16,24,23,0.32), 0 4px 12px rgba(16,24,23,0.12)` / dark `..., 0 30px 80px rgba(0,0,0,0.60), 0 4px 14px rgba(0,0,0,0.35)`, plus a 1px `line` border.

### Motion
120ms hover/press, 200ms popovers; easing cubic-bezier(0.2, 0, 0, 1); popovers fade and rise 8px.

## Rules
- Never hard-code a color in a widget rule; use the `shopno_*` named colors.
- Glass (`bg-shell-glass`) only on shell surfaces and only when blur is running. App content is always opaque.
- One primary (accent-filled) button per surface. Selection is `accent-soft` with `ink` text, never an accent fill.
- `accent` must stay at 4.5:1 or better on `bg-window` in both themes after extraction.
- Applets (Shopno Menu, Quick Settings, Calendar) load the same named colors through a GtkCssProvider and follow the sizes above.

## Known limits
Qt apps follow the theme only with Kvantum as their style (qt5ct/qt6ct), and only when they start; KDE apps (KF ≥ 6.8) keep Breeze icons outside Plasma whatever qt5ct/qt6ct or kdeglobals say (upstream, KDE bug 496174), so we don't sync icon themes; libadwaita/GTK4 apps only follow their fixed accent set; no blur on Xfce Wayland (labwc) yet.
