Name:           shopno-desktop-look
Version:        0.2.0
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
Requires:       shopno-wallpapers = %{version}-%{release}
Recommends:     shopno-theme-tools = %{version}-%{release}

%description
Installs the ShopnoOS desktop look: the Padma, Krishnachura and Borsha GTK
and xfwm4 themes, light and dark, and their wallpapers.

%package -n shopno-gtk-themes
Summary:        Padma, Krishnachura and Borsha GTK and xfwm4 themes
Recommends:     gtk-murrine-engine

%description -n shopno-gtk-themes
The ShopnoOS desktop themes, each in light and dark: Padma, Padma Dark,
Krishnachura, Krishnachura Dark, Borsha and Borsha Dark. Each theme covers
GTK 2, 3 and 4 and xfwm4, with 4px corners and an accent color and surface
tint taken from its matching wallpaper.

Based on the Fluent GTK theme by vinceliuice.

%package -n shopno-wallpapers
Summary:        Padma, Krishnachura and Borsha wallpapers

%description -n shopno-wallpapers
The ShopnoOS wallpapers, each in light and dark, in /usr/share/backgrounds.
They match the Padma, Krishnachura and Borsha themes in shopno-gtk-themes.

%package -n shopno-theme-tools
Summary:        Tools for the ShopnoOS desktop look
Requires:       shopno-gtk-themes = %{version}-%{release}
Requires:       shopno-wallpapers = %{version}-%{release}
Requires:       picom
Requires:       python3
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

%prep
%autosetup

%build
# install.sh compiles the SASS and renders the xfwm4 frames itself.

%install
./install.sh -d %{buildroot}%{_datadir}/themes
rm -f %{buildroot}%{_datadir}/themes/*/COPYING
install -Dm644 -t %{buildroot}%{_datadir}/backgrounds src/wallpapers/*.jpg
install -Dm755 -t %{buildroot}%{_bindir} bin/shopno-palette-switcher bin/shopno-icon-accent \
  bin/shopno-ui-mode
install -Dm644 src/picom/picom-blur.conf %{buildroot}%{_datadir}/shopno/picom.conf
install -Dm644 -t %{buildroot}%{_userunitdir} src/systemd/shopno-picom.service
install -Dm644 -t %{buildroot}%{_sysconfdir}/xdg/autostart src/autostart/shopno-picom.desktop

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

%files -n shopno-wallpapers
%license COPYING
%{_datadir}/backgrounds/shopno-*.jpg

%files -n shopno-theme-tools
%license COPYING
%{_bindir}/shopno-palette-switcher
%{_bindir}/shopno-icon-accent
%{_bindir}/shopno-ui-mode
%dir %{_datadir}/shopno
%{_datadir}/shopno/picom.conf
%{_userunitdir}/shopno-picom.service
%config(noreplace) %{_sysconfdir}/xdg/autostart/shopno-picom.desktop

%changelog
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
