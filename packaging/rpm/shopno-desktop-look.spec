Name:           shopno-desktop-look
Version:        0.4.1
Release:        1%{?dist}
Summary:        ShopnoOS desktop look (metapackage)

License:        GPL-3.0-or-later
URL:            https://github.com/fa-saikat/shopno-desktop-look
Source0:        %{url}/archive/v%{version}/%{name}-%{version}.tar.gz
BuildArch:      noarch

BuildRequires:  python3
BuildRequires:  python3-cairo
BuildRequires:  sassc
BuildRequires:  systemd-rpm-macros

Requires:       shopno-gtk-themes = %{version}-%{release}
Requires:       shopno-kvantum-themes = %{version}-%{release}
Requires:       shopno-wallpapers = %{version}-%{release}
Recommends:     shopno-theme-tools = %{version}-%{release}

%description
Installs the ShopnoOS desktop look: the Padma, Krishnachura and Borsha GTK,
xfwm4 and Kvantum (Qt) themes, light and dark, and their wallpapers.

%package -n shopno-gtk-themes
Summary:        Padma, Krishnachura, Borsha and Bohurupi GTK and xfwm4 themes
Recommends:     gtk-murrine-engine

%description -n shopno-gtk-themes
The ShopnoOS desktop themes, each in light and dark: Padma, Padma Dark,
Krishnachura, Krishnachura Dark, Borsha and Borsha Dark. Each theme covers
GTK 2, 3 and 4 and xfwm4, with 4px corners and an accent color and surface
tint taken from its matching wallpaper.

Bohurupi and Bohurupi Dark start with Padma's colors and take the colors
of the user's own wallpaper with shopno-accent-watcher (shopno-theme-tools).

Based on the Fluent GTK theme by vinceliuice.

%package -n shopno-kvantum-themes
Summary:        Padma, Krishnachura and Borsha Kvantum (Qt) themes
Recommends:     kvantum
# Qt draws SVG icon themes (Papirus, Qogir, ...) only with the SVG plugins
Recommends:     qt6-qtsvg
Recommends:     qt5-qtsvg

%description -n shopno-kvantum-themes
The ShopnoOS themes for Qt apps, for the Kvantum style engine, each in light
and dark: Padma, PadmaDark, Krishnachura, KrishnachuraDark, Borsha and
BorshaDark. They match the GTK themes in shopno-gtk-themes: the same
palette, 4px corners, and selection in the soft accent. Bohurupi has no Qt
theme yet.

Each comes with the matching KDE color scheme, which KDE apps need besides
Kvantum. shopno-palette-switcher (shopno-theme-tools) selects both; Qt apps
use them when Kvantum is their style (for example through qt5ct and qt6ct).

Based on the Fluent KDE theme by vinceliuice.

%package -n shopno-wallpapers
Summary:        Padma, Krishnachura and Borsha wallpapers

%description -n shopno-wallpapers
The ShopnoOS wallpapers, each in light and dark, in /usr/share/backgrounds.
They match the Padma, Krishnachura and Borsha themes in shopno-gtk-themes.

%package -n shopno-theme-tools
Summary:        Tools for the ShopnoOS desktop look
Requires:       shopno-gtk-themes = %{version}-%{release}
Requires:       shopno-wallpapers = %{version}-%{release}
Requires:       gdk-pixbuf2
Requires:       picom
Requires:       python3
Requires:       python3-cairo
Requires:       python3-gobject
Requires:       systemd
Requires:       xfconf
Requires:       xrandr
Recommends:     gtk-update-icon-cache

%description -n shopno-theme-tools
shopno-palette-switcher switches Xfce to one of the Shopno palettes (Padma,
Krishnachura, Borsha; light or dark): the GTK theme, the xfwm4 window
frames (2x on scaled screens) and the matching wallpaper together.

shopno-icon-accent recolors the current icon pack's folders (Qogir,
Papirus, Adwaita, Breeze) to the theme's accent, in a per-user overlay;
the palette switcher runs it after each switch unless it is turned off.

shopno-ui-mode switches the panel, menus and notifications between solid
and glass (translucent, blurred by picom as a systemd user service), with
an optional taskbar in the palette's deep accent.

shopno-accent-watcher gives the Bohurupi theme the colors of the user's
own wallpaper and follows wallpaper changes, as a systemd user service.
When one of the six fixed themes is picked in Settings › Appearance, it
sets that theme's wallpaper, window frames, folder colors and Qt theme.

%prep
%autosetup

%build
# install.sh compiles the SASS and renders the xfwm4 frames itself.

%install
./install.sh -d %{buildroot}%{_datadir}/themes
rm -f %{buildroot}%{_datadir}/themes/*/COPYING
./install-kvantum.sh -d %{buildroot}%{_datadir}/Kvantum -c %{buildroot}%{_datadir}/color-schemes
install -Dm644 -t %{buildroot}%{_datadir}/backgrounds src/wallpapers/*.jpg
./install-tools.sh %{buildroot}

%files
%license COPYING

%files -n shopno-gtk-themes
%license COPYING
%doc README.md
%{_datadir}/themes/Padma
%{_datadir}/themes/Padma\ Dark
%{_datadir}/themes/Krishnachura
%{_datadir}/themes/Krishnachura\ Dark
%{_datadir}/themes/Borsha
%{_datadir}/themes/Borsha\ Dark
%{_datadir}/themes/Padma\ HiDPI
%{_datadir}/themes/Padma\ Dark\ HiDPI
%{_datadir}/themes/Krishnachura\ HiDPI
%{_datadir}/themes/Krishnachura\ Dark\ HiDPI
%{_datadir}/themes/Borsha\ HiDPI
%{_datadir}/themes/Borsha\ Dark\ HiDPI
%{_datadir}/themes/Bohurupi
%{_datadir}/themes/Bohurupi\ Dark
%{_datadir}/themes/Bohurupi\ HiDPI
%{_datadir}/themes/Bohurupi\ Dark\ HiDPI

%files -n shopno-kvantum-themes
%license COPYING
%{_datadir}/Kvantum/Padma
%{_datadir}/Kvantum/Krishnachura
%{_datadir}/Kvantum/Borsha
%{_datadir}/color-schemes/Padma*.colors
%{_datadir}/color-schemes/Krishnachura*.colors
%{_datadir}/color-schemes/Borsha*.colors

%files -n shopno-wallpapers
%license COPYING
%{_datadir}/backgrounds/shopno-*.jpg

%files -n shopno-theme-tools
%license COPYING
%{_bindir}/shopno-palette-switcher
%{_bindir}/shopno-icon-accent
%{_bindir}/shopno-ui-mode
%{_bindir}/shopno-accent-watcher
%{_datadir}/shopno
%{_userunitdir}/shopno-picom.service
%{_userunitdir}/shopno-accent-watcher.service
%dir %{_userunitdir}/graphical-session.target.wants
%{_userunitdir}/graphical-session.target.wants/shopno-accent-watcher.service
%config(noreplace) %{_sysconfdir}/xdg/autostart/shopno-picom.desktop
%config(noreplace) %{_sysconfdir}/xdg/autostart/shopno-accent-watcher.desktop

%changelog
* Mon Dec 07 2026 FA Saikat <fahimabrar.saikat@gmail.com> - 0.4.1-1
- New package shopno-kvantum-themes, installed by shopno-desktop-look:
  Padma, Krishnachura and Borsha, light and dark, as Kvantum themes for Qt
  apps, with matching KDE color schemes; recommends Kvantum and the Qt SVG
  plugins. Bohurupi has no Qt theme yet (#31).
- shopno-palette-switcher selects the palette's Kvantum theme and KDE color
  scheme.
- Picking one of the six fixed themes in Settings > Appearance sets its
  wallpaper, window frames, folder colors and Qt theme
  (shopno-palette-switcher --from-theme, run by shopno-accent-watcher).
- shopno-accent-watcher: a theme picked during its reload is no longer put
  back to Bohurupi (#32).

* Thu Dec 03 2026 FA Saikat <fahimabrar.saikat@gmail.com> - 0.4.0-1
- Rename the Wallpaper and Wallpaper Dark themes, whose colors follow the
  user's wallpaper, to Bohurupi and Bohurupi Dark (frames: Bohurupi HiDPI,
  Bohurupi Dark HiDPI). shopno-accent-watcher moves a selected 0.3.0
  Wallpaper theme to Bohurupi at login and keeps its colors;
  shopno-palette-switcher takes "bohurupi" and still accepts "wallpaper"
  (#27).
- shopno-accent-watcher: after an interrupted reload, don't put back the old
  theme if the theme was changed since (#30).

* Tue Dec 01 2026 FA Saikat <fahimabrar.saikat@gmail.com> - 0.3.0-1
- New package shopno-theme-tools, recommended by shopno-desktop-look.
- shopno-palette-switcher: switch the GTK theme, window frames and wallpaper
  together (#12).
- shopno-icon-accent: folder icons of the current icon pack in the theme's
  accent; the palette switcher runs it after each switch unless turned off
  (#14).
- shopno-ui-mode: solid or glass panel, menus and notifications, optional
  accent taskbar; glass runs picom as the systemd user service
  shopno-picom.service (#15).
- Wallpaper and Wallpaper Dark themes, whose colors follow the user's own
  wallpaper through shopno-accent-watcher, a systemd user service enabled
  for everyone and idle unless a Wallpaper theme is selected (#13).

* Tue Dec 01 2026 FA Saikat <fahimabrar.saikat@gmail.com> - 0.2.0-1
- Add 2x window frames: a window-manager-only "<theme> HiDPI" theme for each
  of the six themes (#10).
- GTK 2: colors and images from each theme's palette instead of Fluent's
  blue and greys (#7).
- GTK 4: draw the slider and selection-mode checkboxes in CSS from the
  palette; Fluent's PNGs are gone (#6).
- libadwaita: each theme ships gtk-4.0/libadwaita.css with the palette's
  colors, opt-in per user (#6).
- Workspace switcher: solid cell colors and an accent tint for the current
  workspace (#9).

* Mon Nov 30 2026 FA Saikat <fahimabrar.saikat@gmail.com> - 0.1.0-1
- Initial release: shopno-gtk-themes (Padma, Krishnachura and Borsha GTK
  and xfwm4 themes, light and dark), shopno-wallpapers, and the
  shopno-desktop-look metapackage
