#!/usr/bin/env python3
"""Generate the fixed palettes for the shipped wallpapers.

Writes src/colors/palettes/<name>/colors.css and colors-dark.css.

Values given by the design system (accent, accent-soft, and the tinted
bg-window / bg-sidebar / bg-shell) are used as they are. The tokens the
design system only gives for Padma (ink, lines, field, glass, on-accent) are
moved to the palette's hue, keeping their lightness and saturation, so text
and edges carry the same slight tint as the surfaces. accent-hover is darker
than accent in light and lighter in dark, matching Padma's ratio.

Run from anywhere:  python3 src/colors/make-palettes.py
"""

import colorsys
import os

HERE = os.path.dirname(os.path.abspath(__file__))

# Padma is the reference palette: every other palette derives from it.
PADMA = {
    'light': {
        'accent': '#0f766e', 'accent_hover': '#0b5f59', 'on_accent': '#ffffff',
        'accent_soft': '#d3e8e2', 'accent_taskbar': '#0b4a45', 'on_accent_taskbar': '#ffffff',
        'bg_shell': '#e9f1ee', 'bg_shell_glass': (237, 246, 243, 0.70),
        'bg_sidebar': '#e6efec', 'bg_window': '#f4f8f7', 'bg_field': '#ffffff',
        'bg_hover': 'rgba(0, 0, 0, 0.05)', 'bg_pressed': 'rgba(0, 0, 0, 0.09)',
        'ink': '#15201f', 'ink_muted': '#4a5755', 'ink_disabled': '#8a9694',
        'line': 'rgba(0, 0, 0, 0.10)', 'line_strong': '#7d8a88',
        'line_highlight': 'rgba(255, 255, 255, 0.70)',
        'success': '#15803d', 'warning': '#b45309', 'danger': '#b91c1c',
        'shadow': (16, 24, 23),
    },
    'dark': {
        'accent': '#5eead4', 'accent_hover': '#99f6e4', 'on_accent': '#0b1211',
        'accent_soft': '#1e3b37', 'accent_taskbar': '#0b4a45', 'on_accent_taskbar': '#ffffff',
        'bg_shell': '#1b2928', 'bg_shell_glass': (18, 30, 28, 0.66),
        'bg_sidebar': '#101918', 'bg_window': '#152120', 'bg_field': '#1e2b2a',
        'bg_hover': 'rgba(255, 255, 255, 0.06)', 'bg_pressed': 'rgba(255, 255, 255, 0.10)',
        'ink': '#e9efee', 'ink_muted': '#a9b6b4', 'ink_disabled': '#66726f',
        'line': 'rgba(255, 255, 255, 0.09)', 'line_strong': '#6e7c7a',
        'line_highlight': 'rgba(255, 255, 255, 0.07)',
        'success': '#4ade80', 'warning': '#fbbf24', 'danger': '#f87171',
        'shadow': (0, 0, 0),
    },
}

# From the Shopno Design System: accent light/dark, then
# base (bg-window), side (bg-sidebar), soft (accent-soft), shell (bg-shell).
PALETTES = {
    'padma': {
        'accent': ('#0f766e', '#5eead4'), 'accent_taskbar': ('#0b4a45', '#0b4a45'),
        'bg_window': ('#f4f8f7', '#152120'), 'bg_sidebar': ('#e6efec', '#101918'),
        'accent_soft': ('#d3e8e2', '#1e3b37'), 'bg_shell': ('#e9f1ee', '#1b2928'),
    },
    'krishnachura': {
        'accent': ('#c2410c', '#fdba74'), 'accent_taskbar': ('#7a2a10', '#7a2a10'),
        'bg_window': ('#fbf6f3', '#221614'), 'bg_sidebar': ('#f4e8e1', '#1a100e'),
        'accent_soft': ('#f6d8c7', '#43231a'), 'bg_shell': ('#f6ebe4', '#2b1b17'),
    },
    'borsha': {
        'accent': ('#3b5bdb', '#a5b4fc'), 'accent_taskbar': ('#26398f', '#26398f'),
        'bg_window': ('#f4f5fb', '#151826'), 'bg_sidebar': ('#e7eaf7', '#10131f'),
        'accent_soft': ('#d9dff7', '#252c4d'), 'bg_shell': ('#e9ecf8', '#1c2033'),
    },
}

# Tokens that take the palette's hue (only when the palette isn't Padma).
HUE_SHIFTED = ['on_accent', 'bg_field', 'ink', 'ink_muted', 'ink_disabled',
               'line_strong', 'bg_shell_glass', 'shadow']


def hex_to_rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def rgb_to_hex(rgb):
    return '#%02x%02x%02x' % tuple(max(0, min(255, round(c))) for c in rgb)


def hue_of(h):
    r, g, b = (c / 255 for c in hex_to_rgb(h))
    return colorsys.rgb_to_hls(r, g, b)[0]


def set_hue(rgb, hue):
    r, g, b = (c / 255 for c in rgb)
    _, l, s = colorsys.rgb_to_hls(r, g, b)
    return tuple(c * 255 for c in colorsys.hls_to_rgb(hue, l, s))


def mix(rgb, other, t):
    return tuple(a + (b - a) * t for a, b in zip(rgb, other))


def luminance(h):
    def ch(c):
        c /= 255
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = hex_to_rgb(h)
    return 0.2126 * ch(r) + 0.7152 * ch(g) + 0.0722 * ch(b)


def contrast(a, b):
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def build(name, spec, mode):
    i = 0 if mode == 'light' else 1
    tokens = dict(PADMA[mode])
    for key, pair in spec.items():
        tokens[key] = pair[i]

    if name != 'padma':
        hue = hue_of(tokens['accent'])
        for key in HUE_SHIFTED:
            v = tokens[key]
            if isinstance(v, str):
                tokens[key] = rgb_to_hex(set_hue(hex_to_rgb(v), hue))
            elif len(v) == 4:
                tokens[key] = (*set_hue(v[:3], hue), v[3])
            else:
                tokens[key] = set_hue(v, hue)
        acc = hex_to_rgb(tokens['accent'])
        if mode == 'light':
            tokens['accent_hover'] = rgb_to_hex(mix(acc, (0, 0, 0), 0.2))
        else:
            tokens['accent_hover'] = rgb_to_hex(mix(acc, (255, 255, 255), 0.4))
    return tokens


def fmt(v):
    if isinstance(v, str):
        return v
    if len(v) == 4:
        return 'rgba(%d, %d, %d, %.2f)' % (round(v[0]), round(v[1]), round(v[2]), v[3])
    return 'rgb(%d, %d, %d)' % tuple(round(c) for c in v)


ORDER = [
    ('Live tokens', ['accent', 'accent_hover', 'on_accent', 'accent_soft']),
    ('Accent taskbar (optional shell mode)', ['accent_taskbar', 'on_accent_taskbar']),
    ('Surfaces (tinted toward the wallpaper hue)',
     ['bg_shell', 'bg_shell_glass', 'bg_sidebar', 'bg_window', 'bg_field',
      'bg_hover', 'bg_pressed']),
    ('Text', ['ink', 'ink_muted', 'ink_disabled']),
    ('Lines', ['line', 'line_strong', 'line_highlight']),
    ('Status', ['success', 'warning', 'danger']),
    ('Elevation shadow base; the theme applies the per-level alpha.', ['shadow']),
]


def write(name, mode, tokens):
    out_dir = os.path.join(HERE, 'palettes', name)
    os.makedirs(out_dir, exist_ok=True)
    fname = 'colors.css' if mode == 'light' else 'colors-dark.css'
    lines = ['/* Shopno named colors: %s, %s.' % (name.capitalize(), mode),
             ' * Generated by src/colors/make-palettes.py; edit that, not this. */', '']
    for title, keys in ORDER:
        lines.append('/* %s */' % title)
        lines += ['@define-color shopno_%s %s;' % (k, fmt(tokens[k])) for k in keys]
        lines.append('')
    with open(os.path.join(out_dir, fname), 'w') as f:
        f.write('\n'.join(lines))


def main():
    ok = True
    for name, spec in PALETTES.items():
        for mode in ('light', 'dark'):
            t = build(name, spec, mode)
            write(name, mode, t)
            a_bg = contrast(t['accent'], t['bg_window'])
            on_a = contrast(t['on_accent'], t['accent'])
            ink = contrast(t['ink'], t['bg_window'])
            tb = contrast(t['on_accent_taskbar'], t['accent_taskbar'])
            muted = contrast(t['ink_muted'], t['bg_window'])
            flag = '' if min(a_bg, on_a, ink, muted, tb) >= 4.5 else '  << below 4.5:1'
            ok &= not flag
            print('%-13s %-5s accent/window %.2f  on-accent/accent %.2f  '
                  'ink %.2f  ink-muted %.2f  taskbar %.2f%s'
                  % (name, mode, a_bg, on_a, ink, muted, tb, flag))
    return 0 if ok else 1


if __name__ == '__main__':
    raise SystemExit(main())
