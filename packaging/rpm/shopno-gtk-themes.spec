Name:           shopno-gtk-themes
Version:        0.1.0
Release:        1%{?dist}
Summary:        Padma, Krishnachura and Borsha GTK and xfwm4 themes

License:        GPL-3.0-or-later
URL:            https://github.com/fa-saikat/shopno-gtk-theme
Source0:        %{url}/archive/v%{version}/shopno-gtk-theme-%{version}.tar.gz
BuildArch:      noarch

BuildRequires:  python3
BuildRequires:  python3-cairo
BuildRequires:  sassc

Recommends:     gtk-murrine-engine

%description
The ShopnoOS desktop themes, each in light and dark: Padma, Padma Dark,
Krishnachura, Krishnachura Dark, Borsha and Borsha Dark. Each theme covers
GTK 2, 3 and 4 and xfwm4, with 4px corners and an accent color and surface
tint taken from its matching wallpaper.

The six wallpapers are installed in /usr/share/backgrounds.

Based on the Fluent GTK theme by vinceliuice.

%prep
%autosetup -n shopno-gtk-theme-%{version}

%build
# install.sh compiles the SASS and renders the xfwm4 frames itself.

%install
./install.sh -d %{buildroot}%{_datadir}/themes
rm -f %{buildroot}%{_datadir}/themes/*/COPYING
install -Dm644 -t %{buildroot}%{_datadir}/backgrounds src/wallpapers/*.jpg

%files
%license COPYING
%doc README.md
%{_datadir}/themes/Padma
%{_datadir}/themes/Padma\ Dark
%{_datadir}/themes/Krishnachura
%{_datadir}/themes/Krishnachura\ Dark
%{_datadir}/themes/Borsha
%{_datadir}/themes/Borsha\ Dark
%{_datadir}/backgrounds/shopno-*.jpg

%changelog
* Mon Nov 30 2026 FA Saikat <fahimabrar.saikat@gmail.com> - 0.1.0-1
- Initial release: Padma, Krishnachura and Borsha GTK and xfwm4 themes,
  light and dark, and their wallpapers
