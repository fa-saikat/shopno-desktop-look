#!/usr/bin/env python3
"""Build a GTK 2 theme directory in a palette's colors.

    recolor.py COLORS_CSS VARIANT OUT_DIR
      COLORS_CSS  a palette's colors.css or colors-dark.css
      VARIANT     light | dark (which Fluent sources to start from)
      OUT_DIR     the theme's gtk-2.0 directory (gtkrc and assets/)

GTK 2 can't read GTK 3 named colors, so its colors are baked in here:

- gtkrc: the gtk-color-scheme lines take the palette's tokens. main.rc
  draws selections as a 24% mix of selected_bg_color with normal text, so
  selected_bg_color is the full accent (the mix comes out near accent-soft,
  with ink text, as in GTK 3).
- assets/: Fluent's PNGs are drawn in Fluent blue (#0078D4) and untinted
  greys. Each pixel is split into an accent part and a grey part (least
  squares), and rebuilt from the palette: the accent part from the accent,
  the grey part from a ramp through the palette's surfaces. Antialiased
  edges, which are linear mixes, stay smooth. In checked and mixed
  checkboxes and radios, the white glyph becomes on-accent.

Needs pycairo; parsing the colors comes from src/xfwm4/render.py.
"""

import os
import re
import shutil
import sys

import cairo

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'xfwm4'))
from render import load_tokens, over, to_hex  # noqa: E402

FLUENT_ACCENT = (0x00 / 255, 0x78 / 255, 0xD4 / 255)

# Fluent's greys (as one sRGB level) -> the palette token they stand for.
GREY_RAMP = {
    'light': [(0.0, 'black'), (0xF2 / 255, 'bg_window'), (1.0, 'bg_field')],
    'dark': [(0.0, 'black'), (0x2B / 255, 'bg_field'), (0x33 / 255, 'bg_window'),
             (1.0, 'white')],
}

# Images whose white is a glyph drawn on the accent.
GLYPH_RE = re.compile(r'(checkbox|radio)-(checked|mixed)')


def opaque(tokens, name):
    if name == 'black':
        return (0.0, 0.0, 0.0)
    if name == 'white':
        return (1.0, 1.0, 1.0)
    c = tokens[name]
    if c[3] < 1:
        c = over(c, tokens['bg_window'])
    return c[:3]


def ramp(points, n):
    """Piecewise-linear map of a grey level n to a color."""
    for (n0, c0), (n1, c1) in zip(points, points[1:]):
        if n <= n1:
            t = 0.0 if n1 == n0 else (n - n0) / (n1 - n0)
            return tuple(a + (b - a) * t for a, b in zip(c0, c1))
    return points[-1][1]


def split(c, accent):
    """c ~ t * accent + (1 - t) * grey(n): least squares for t and n."""
    aa = sum(a * a for a in accent)
    a1 = sum(accent)
    ac = sum(a * b for a, b in zip(accent, c))
    c1 = sum(c)
    det = aa * 3 - a1 * a1
    t = (ac * 3 - a1 * c1) / det
    u = (aa * c1 - a1 * ac) / det
    if t < 0.02:
        return 0.0, c1 / 3
    t = min(t, 1.0)
    n = u / (1 - t) if t < 0.999 else 0.0
    return t, min(max(n, 0.0), 1.0)


def recolor_png(src, dst, accent, points):
    s = cairo.ImageSurface.create_from_png(src)
    w, h = s.get_width(), s.get_height()
    # Work on ARGB32 whatever the PNG's format (RGB24 has no alpha byte).
    out = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    cr = cairo.Context(out)
    cr.set_source_surface(s)
    cr.paint()
    out.flush()
    data = bytearray(bytes(out.get_data()))
    stride = out.get_stride()
    cache = {}
    for y in range(h):
        row = y * stride
        for x in range(w):
            i = row + x * 4
            b, g, r, a = data[i:i + 4]
            if a == 0:
                continue
            key = (r, g, b, a)
            if key not in cache:
                c = (r / a, g / a, b / a)         # premultiplied -> straight
                t, n = split(c, FLUENT_ACCENT)
                grey = ramp(points, n)
                new = tuple(t * p + (1 - t) * q for p, q in zip(accent, grey))
                cache[key] = bytes(max(0, min(255, round(v * a)))
                                   for v in (new[2], new[1], new[0])) + bytes([a])
            data[i:i + 4] = cache[key]
    out.get_data()[:] = data
    out.mark_dirty()
    out.write_to_png(dst)


def gtkrc(src, tokens):
    hexes = {k: to_hex(opaque(tokens, k)) for k in
             ('ink', 'bg_field', 'bg_window', 'accent', 'on_accent', 'bg_sidebar',
              'accent_hover')}
    scheme = {
        'text_color': 'ink', 'base_color': 'bg_field',
        'fg_color': 'ink', 'bg_color': 'bg_window',
        'selected_fg_color': 'on_accent', 'selected_bg_color': 'accent',
        'titlebar_fg_color': 'ink', 'titlebar_bg_color': 'bg_sidebar',
        'menu_color': 'bg_field',
        'tooltip_fg_color': 'ink', 'tooltip_bg_color': 'bg_field',
        'link_color': 'accent', 'visited_link_color': 'accent_hover',
    }
    with open(src) as f:
        text = f.read()

    def sub(m):
        pairs = [p.split(':') for p in m.group(1).split('\\n')]
        return 'gtk-color-scheme = "%s"' % '\\n'.join(
            '%s:%s' % (k, hexes[scheme[k]]) for k, _ in pairs)
    text, count = re.subn(r'gtk-color-scheme = "([^"]*)"', sub, text)
    if count != 7:
        sys.exit('%s: expected 7 gtk-color-scheme lines, found %d' % (src, count))
    return text


def main():
    if len(sys.argv) != 4 or sys.argv[2] not in ('light', 'dark'):
        sys.exit(__doc__.strip().split('\n\n')[1])
    colors, variant, out = sys.argv[1:]
    tokens = load_tokens(colors)
    suffix = '-Dark' if variant == 'dark' else ''
    src_rc = os.path.join(HERE, 'gtkrc' + suffix)
    src_assets = os.path.join(HERE, 'assets-folder', 'assets' + suffix)

    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, 'gtkrc'), 'w') as f:
        f.write(gtkrc(src_rc, tokens))

    accent = opaque(tokens, 'accent')
    points = [(n, opaque(tokens, name)) for n, name in GREY_RAMP[variant]]
    glyph_points = [(0.0, (0.0, 0.0, 0.0)), (1.0, opaque(tokens, 'on_accent'))]
    dst_assets = os.path.join(out, 'assets')
    if os.path.isdir(dst_assets):
        shutil.rmtree(dst_assets)
    os.makedirs(dst_assets)
    for name in sorted(os.listdir(src_assets)):
        src = os.path.join(src_assets, name)
        if not name.endswith('.png'):
            shutil.copy(src, dst_assets)
            continue
        pts = glyph_points if GLYPH_RE.search(name) else points
        recolor_png(src, os.path.join(dst_assets, name), accent, pts)


if __name__ == '__main__':
    main()
