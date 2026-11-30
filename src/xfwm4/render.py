#!/usr/bin/env python3
"""Render the Shopno xfwm4 theme from a Shopno colors file.

    render.py COLORS_CSS OUT_DIR [--scale 1|2]

xfwm4 can't read GTK named colors, so the window frame is drawn from the
same @shopno_* tokens the GTK theme uses and written as PNG pieces plus a
themerc. Run it again with another colors file (another palette, or the
output of shopno-accent) to recolor the frame.

Design (Shopno Design System):
- titlebar `bg-sidebar`, 32px tall at 1x; title text `ink` (`ink-muted`
  when inactive)
- 4px rounded top corners; 1px `line` hairline around the window edge
- minimize / maximize / close on the right; hover `bg-hover`, pressed
  `bg-pressed`, close hover `danger` with `on-accent` glyph; the hover
  plate is a 4px-radius rect

Needs python3-cairo.
"""

import argparse
import math
import os
import re
import sys

import cairo

# ---------------------------------------------------------------- colors

COLOR_RE = re.compile(r'@define-color\s+shopno_(\w+)\s+([^;]+);')


def parse_color(value):
    value = value.strip()
    m = re.fullmatch(r'#([0-9a-fA-F]{6})', value)
    if m:
        h = m.group(1)
        return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (1.0,)
    m = re.fullmatch(r'rgba?\(([^)]*)\)', value)
    if m:
        parts = [p.strip() for p in m.group(1).split(',')]
        r, g, b = (float(p) / 255 for p in parts[:3])
        a = float(parts[3]) if len(parts) > 3 else 1.0
        return (r, g, b, a)
    raise ValueError('unsupported color: %r' % value)


def load_tokens(path):
    with open(path) as f:
        tokens = {name: parse_color(val) for name, val in COLOR_RE.findall(f.read())}
    needed = ['bg_sidebar', 'bg_hover', 'bg_pressed', 'ink', 'ink_muted',
              'line', 'danger', 'on_accent']
    missing = [n for n in needed if n not in tokens]
    if missing:
        sys.exit('%s: missing tokens: %s' % (path, ', '.join(missing)))
    return tokens


def over(top, bottom):
    """Composite `top` over an opaque `bottom` color, returning opaque."""
    a = top[3]
    return tuple(top[i] * a + bottom[i] * (1 - a) for i in range(3)) + (1.0,)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3)) + (1.0,)


def to_hex(c):
    return '#%02x%02x%02x' % tuple(round(v * 255) for v in c[:3])


# ---------------------------------------------------------------- geometry

class Geometry:
    def __init__(self, scale):
        s = scale
        self.s = s
        self.title_h = 32 * s     # titlebar height
        self.radius = 4 * s       # top corner radius
        self.border = 2 * s       # left / right / bottom frame width
        self.corner = 8 * s       # top corner piece width
        self.bottom_corner = 10 * s
        self.button_w = 40 * s
        self.plate_w = 32 * s     # hover plate inside a button
        self.plate_h = 24 * s
        self.glyph = 10 * s
        self.stroke = 1 * s
        self.hairline = 1 * s


# ---------------------------------------------------------------- drawing

def surface(w, h):
    return cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)


def set_color(cr, c):
    cr.set_source_rgba(*c)


def rounded_top_rect(cr, x, y, w, h, r):
    cr.new_path()
    cr.move_to(x, y + h)
    cr.line_to(x, y + r)
    cr.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
    cr.line_to(x + w - r, y)
    cr.arc(x + w - r, y + r, r, 1.5 * math.pi, 2 * math.pi)
    cr.line_to(x + w, y + h)
    cr.close_path()


def rounded_rect(cr, x, y, w, h, r):
    cr.new_path()
    cr.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
    cr.arc(x + w - r, y + r, r, 1.5 * math.pi, 2 * math.pi)
    cr.arc(x + w - r, y + h - r, r, 0, 0.5 * math.pi)
    cr.arc(x + r, y + h - r, r, 0.5 * math.pi, math.pi)
    cr.close_path()


def draw_frame(g, t, active):
    """Draw a whole (small) window frame; the pieces are cropped from it."""
    W = g.corner * 2 + 64 * g.s
    H = g.title_h + 64 * g.s
    surf = surface(W, H)
    cr = cairo.Context(surf)

    fill = t['bg_sidebar']
    edge = over(t['line'], fill)

    # Frame body with rounded top corners.
    rounded_top_rect(cr, 0, 0, W, H, g.radius)
    set_color(cr, fill)
    cr.fill()

    # 1px hairline along the outer edge (window edge = `line`).
    cr.set_line_width(g.hairline)
    hl = g.hairline / 2
    rounded_top_rect(cr, hl, hl, W - 2 * hl, H - 2 * hl, g.radius - hl)
    cr.close_path()
    set_color(cr, edge)
    cr.stroke()

    # Client area: cleared, xfwm4 never draws over it.
    cr.set_operator(cairo.OPERATOR_CLEAR)
    cr.rectangle(g.border, g.title_h, W - 2 * g.border, H - g.title_h - g.border)
    cr.fill()
    return surf, W, H


def crop(src, x, y, w, h):
    out = surface(w, h)
    cr = cairo.Context(out)
    cr.set_source_surface(src, -x, -y)
    cr.paint()
    return out


def draw_glyph(cr, kind, cx, cy, g, color):
    """Line glyphs, pixel-aligned for a crisp 1px (1x) / 2px (2x) stroke."""
    set_color(cr, color)
    cr.set_line_width(g.stroke)
    cr.set_line_cap(cairo.LINE_CAP_SQUARE)
    cr.set_line_join(cairo.LINE_JOIN_MITER)
    half = g.glyph / 2
    off = g.stroke / 2 if g.stroke % 2 else 0  # odd strokes sit on half pixels
    x0, y0 = cx - half, cy - half
    x1, y1 = cx + half, cy + half

    if kind == 'hide':
        cr.move_to(x0 + off, cy + off)
        cr.line_to(x1 - off, cy + off)
        cr.stroke()
    elif kind == 'maximize':
        cr.rectangle(x0 + off, y0 + off, g.glyph - 2 * off, g.glyph - 2 * off)
        cr.stroke()
    elif kind == 'maximize-toggled':
        d = 2 * g.s
        # back square (top-right), only the visible L
        cr.move_to(x0 + d + off, y0 + d + off - d)
        cr.line_to(x1 - off, y0 + off)
        cr.line_to(x1 - off, y1 - d - off)
        cr.line_to(x1 - d - off, y1 - d - off)
        cr.stroke()
        cr.rectangle(x0 + off, y0 + d + off, g.glyph - d - 2 * off, g.glyph - d - 2 * off)
        cr.stroke()
    elif kind == 'close':
        cr.set_line_cap(cairo.LINE_CAP_BUTT)
        cr.move_to(x0, y0)
        cr.line_to(x1, y1)
        cr.move_to(x1, y0)
        cr.line_to(x0, y1)
        cr.stroke()
    elif kind == 'menu':
        for dy in (-3 * g.s, 0, 3 * g.s):
            cr.move_to(x0 + off, cy + dy + off)
            cr.line_to(x1 - off, cy + dy + off)
        cr.stroke()
    elif kind in ('shade', 'shade-toggled'):
        up = kind == 'shade'
        k = 1 if up else -1
        cr.move_to(x0 + off, cy + k * 2.5 * g.s)
        cr.line_to(cx, cy - k * 2.5 * g.s)
        cr.line_to(x1 - off, cy + k * 2.5 * g.s)
        cr.stroke()
    elif kind in ('stick', 'stick-toggled'):
        cr.arc(cx, cy, 3 * g.s, 0, 2 * math.pi)
        if kind == 'stick-toggled':
            cr.fill()
        else:
            cr.stroke()


def draw_button(g, t, kind, state, active):
    """state: active | inactive | prelight | pressed (xfwm4 suffixes)."""
    W, H = g.button_w, g.title_h
    surf = surface(W, H)
    cr = cairo.Context(surf)

    fill = t['bg_sidebar']
    edge = over(t['line'], fill)
    set_color(cr, fill)
    cr.paint()
    # continue the top hairline across the button
    set_color(cr, edge)
    cr.rectangle(0, 0, W, g.hairline)
    cr.fill()

    is_close = kind == 'close'
    glyph = t['ink'] if active else t['ink_muted']
    plate = None
    if state == 'prelight':
        plate = t['danger'] if is_close else over(t['bg_hover'], fill)
    elif state == 'pressed':
        plate = mix(t['danger'], (0, 0, 0, 1), 0.15) if is_close else over(t['bg_pressed'], fill)
    if plate is not None:
        rounded_rect(cr, (W - g.plate_w) / 2, (H - g.plate_h) / 2,
                     g.plate_w, g.plate_h, 4 * g.s)
        set_color(cr, plate)
        cr.fill()
        glyph = t['on_accent'] if is_close else t['ink']

    draw_glyph(cr, kind, W / 2, H / 2, g, glyph)
    return surf


# ---------------------------------------------------------------- output

BUTTONS = ['close', 'hide', 'maximize', 'maximize-toggled', 'menu',
           'shade', 'shade-toggled', 'stick', 'stick-toggled']


def render(colors_path, out_dir, scale):
    t = load_tokens(colors_path)
    g = Geometry(scale)
    os.makedirs(out_dir, exist_ok=True)

    def save(surf, name):
        surf.write_to_png(os.path.join(out_dir, name + '.png'))

    for active in (True, False):
        suffix = 'active' if active else 'inactive'
        frame, W, H = draw_frame(g, t, active)
        c, b, bc, th = g.corner, g.border, g.bottom_corner, g.title_h

        save(crop(frame, 0, 0, c, th), 'top-left-' + suffix)
        save(crop(frame, W - c, 0, c, th), 'top-right-' + suffix)
        for i in range(1, 6):
            save(crop(frame, c, 0, 4 * g.s, th), 'title-%d-%s' % (i, suffix))
        save(crop(frame, 0, th, b, 16 * g.s), 'left-' + suffix)
        save(crop(frame, W - b, th, b, 16 * g.s), 'right-' + suffix)
        save(crop(frame, c, H - b, 16 * g.s, b), 'bottom-' + suffix)
        save(crop(frame, 0, H - bc, bc, bc), 'bottom-left-' + suffix)
        save(crop(frame, W - bc, H - bc, bc, bc), 'bottom-right-' + suffix)

        for kind in BUTTONS:
            save(draw_button(g, t, kind, suffix, active), '%s-%s' % (kind, suffix))
            if active:
                # xfwm4 uses these for both active and inactive windows
                save(draw_button(g, t, kind, 'prelight', True), kind + '-prelight')
                save(draw_button(g, t, kind, 'pressed', True), kind + '-pressed')

    s = scale
    themerc = {
        'active_text_color': to_hex(t['ink']),
        'inactive_text_color': to_hex(t['ink_muted']),
        'active_text_shadow_color': to_hex(t['bg_sidebar']),
        'inactive_text_shadow_color': to_hex(t['bg_sidebar']),
        'title_shadow_active': 'false',
        'title_shadow_inactive': 'false',
        'full_width_title': 'true',
        'show_app_icon': 'false',
        'button_offset': 2 * s,
        'button_spacing': 0,
        'title_horizontal_offset': 12 * s,
        'title_vertical_offset_active': 0,
        'title_vertical_offset_inactive': 0,
        'maximized_offset': 0,
        # Elevation 2 approximated with the compositor's single shadow:
        # pushed down and slightly narrower so it reads as cast below.
        'shadow_delta_x': 0,
        'shadow_delta_y': 6 * s,
        'shadow_delta_width': 0,
        'shadow_delta_height': 0,
        'shadow_opacity': 35 if t['ink'][0] < 0.5 else 55,
    }
    with open(os.path.join(out_dir, 'themerc'), 'w') as f:
        f.write('# Generated by src/xfwm4/render.py from %s\n'
                % os.path.basename(colors_path))
        for k, v in themerc.items():
            f.write('%s=%s\n' % (k, v))


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('colors', help='Shopno colors css (colors.css or colors-dark.css)')
    ap.add_argument('out_dir', help='xfwm4 directory to write')
    ap.add_argument('--scale', type=int, choices=(1, 2), default=1)
    a = ap.parse_args()
    render(a.colors, a.out_dir, a.scale)


if __name__ == '__main__':
    main()
