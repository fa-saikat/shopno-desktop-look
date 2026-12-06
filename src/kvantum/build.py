#!/usr/bin/env python3
"""Build a Kvantum theme (Qt) in a palette's colors.

    build.py COLORS_CSS VARIANT NAME OUT_DIR
      COLORS_CSS  a palette's colors.css or colors-dark.css
      VARIANT     light | dark
      NAME        the Kvantum theme name (Padma, PadmaDark, ...)
      OUT_DIR     where NAME.kvconfig, NAME.svg and NAME.colors go

Both variants start from the same shapes: fluent.svg and fluent.kvconfig,
the dark "solid" Kvantum theme of vinceliuice's Fluent-kde (GPL-3.0). Its
colors mean nothing to us, so every painted shape is recolored by what it
is (the widget element it belongs to and the role of the paint in it), not
by its old color, following the GTK theme's rules:

- buttons, entries, combos, tabs, menus, tooltips: bg-field with a `line`
  border, `line-strong` on hover; an entry with focus gets an accent bottom
  edge; checked buttons are accent with on-accent text.
- selection (item views, sorted headers, toggled tool buttons) is
  accent-soft with ink text, never an accent fill.
- hover and press overlays are bg-hover and bg-pressed.
- windows, menus and tooltips are opaque (no translucency, no blur).
- corners are 4px.

NAME.colors is the matching KDE color scheme, as Kvantum's own themes
ship: KDE apps (Dolphin, Kate, ...) take most text and view colors from
a KDE color scheme rather than from the Qt palette (shopno-palette-switcher
selects it in ~/.config/kdeglobals).

Kvantum can't read GTK named colors, so the colors are baked in. Parsing
the colors comes from src/xfwm4/render.py.
"""

import os
import re
import sys
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'xfwm4'))
from render import load_tokens, over, to_hex  # noqa: E402

SVG_NS = 'http://www.w3.org/2000/svg'
ET.register_namespace('', SVG_NS)
ET.register_namespace('xlink', 'http://www.w3.org/1999/xlink')

PARTS = ('-topleft', '-topright', '-bottomleft', '-bottomright',
         '-top', '-bottom', '-left', '-right')
STATES = ('-normal', '-focused', '-pressed', '-toggled', '-disabled')

FLUENT_ACCENT = '#0078d4'
WHITE = ('#fff', '#ffffff')
# The few solid fills Fluent uses for surfaces and edges in its dark theme
DARK_FIELD = '#2b2b2b'
DARK_SURFACES = ('#202020', '#2c2c2c', '#333333')
DARK_EDGE = ('#3c3c3c', '#b6b6b6')
SHADOWS = ('#343031', '#26272a')
GREY_MARKS = ('#5a5a5a', '#646464')


# Element names that carry a state or a variant of another element
MODIFIERS = ('-checked', '-tristate', '-tickless', '-shadow')
ALIASES = {'bottom': 'menu', 'progress-pattern-disabled': 'progress-pattern'}


def split_id(full):
    """'checkbox-checked-normal-topleft' -> ('checkbox', 'checked-normal', 'topleft')."""
    part = ''
    for p in PARTS:
        if full.endswith(p):
            full, part = full[:-len(p)], p[1:]
            break
    elem, state = full, ''
    for s in STATES:
        i = full.find(s)
        if i > 0:
            elem, state = full[:i], s[1:] + full[i + len(s):]
            break
    if elem in ALIASES:
        if elem.endswith('-disabled'):
            state = 'disabled-' + state
        elem = ALIASES[elem]
    for m in MODIFIERS:
        if elem.endswith(m) and elem != 'tab-tear':
            elem, state = elem[:-len(m)], m[1:] + ('-' + state if state else '')
    return elem, state, part


class Recolor:
    """Decides the token and alpha for one paint: (token, alpha) or None.

    `alpha` None keeps the paint's own alpha; 'token' uses the token's."""

    def __init__(self):
        self.unmatched = set()

    def __call__(self, elem, state, part, color, a):
        accent_soft_for = ('itemview', 'header', 'flatbutton')

        if a < 0.01:                        # invisible hit areas and hints
            return ('accent', None) if color == FLUENT_ACCENT else None
        if color == FLUENT_ACCENT:
            if elem in accent_soft_for and state in ('toggled', 'pressed'):
                return 'accent_soft', 1.0
            if elem == 'focus':
                return 'accent', 0.6
            return 'accent', None
        if color == '#f04a50':
            return 'danger', None
        if color == '#b74aff':              # Kvantum's shadow hints
            return None
        if color in SHADOWS:
            return 'shadow', None

        # Surfaces
        if elem == 'window':
            return 'bg_window', 1.0
        if elem in ('titlebar', 'menubar', 'dock'):
            if color in DARK_EDGE:
                return 'line', 'token'
            return 'bg_sidebar', 1.0
        if color == DARK_FIELD or (elem in ('menu', 'tooltip') and color in DARK_SURFACES):
            return 'bg_field', 1.0
        if elem in ('header', 'header-separator'):
            if color in DARK_EDGE:
                return 'line', 'token'
            if state == 'focused':
                return 'header_hover', 1.0
            if state == 'pressed':
                return 'header_pressed', 1.0
        if color in GREY_MARKS:
            return 'ink_muted', 1.0
        if elem == 'slidercursor' and 'disabled' in state:
            return ('ink_disabled', 1.0) if color == '#d3d3d3' else ('bg_field', 1.0)

        light = color in WHITE or color == '#dedede' or color == '#eaeaea'
        if color == '#000000' and elem == 'tab':
            return ('bg_hover', 'token') if state == 'focused' else None
        if not light:
            self.unmatched.add((elem, color))
            return None

        # Light paints: in Fluent dark these are borders, overlays and glyphs.
        if elem in ('button', 'combo', 'lineedit', 'common', 'tab', 'tabframe',
                    'tabBarFrame', 'expand-lineedit'):
            if elem == 'lineedit' and state == 'focused' and part.startswith('bottom'):
                return 'accent', 1.0
            if state in ('focused', 'pressed') and elem in ('button', 'combo'):
                return 'line_strong', 1.0
            return 'line', 'token'
        if elem in ('checkbox', 'radio', 'menu-checkbox', 'menu-radio'):
            if state.startswith(('checked', 'tristate')):
                return ('on_accent', 1.0) if a > 0.9 else ('on_accent', 0.15)
            return ('ink_muted', 1.0) if state == 'focused' else ('line_strong', 1.0)
        if elem in ('menu', 'tooltip'):        # the 1px edge of elevation 3
            return 'line', 'token'
        if elem == 'scrollbarslider':
            return ('line_strong', 1.0) if state == 'normal' else ('ink_disabled', 1.0)
        if elem in ('slider', 'toolbar-handle'):
            return 'line_strong', 1.0
        if elem == 'dial':
            return 'bg_pressed', 'token'
        if elem == 'progress':
            return 'bg_pressed', 'token'
        if elem == 'progress-pattern':
            return 'ink_disabled', 1.0
        if elem in ('flatbutton', 'tbutton', 'menuitem', 'menubaritem', 'itemview'):
            if a > 0.9:                     # tool button edges: not drawn
                return 'line', 'token'
            return ('bg_hover', 'token') if a <= 0.1 else ('bg_pressed', 'token')
        if elem == 'tarrow' and state in ('focused', 'pressed', 'toggled'):
            return 'ink', None
        # Arrows, spin and tree marks, close buttons, the rest: ink
        return 'ink', None


def style_dict(el):
    out = {}
    for kv in el.get('style', '').split(';'):
        if ':' in kv:
            k, v = kv.split(':', 1)
            out[k.strip()] = v.strip()
    return out


def own_opacity(el):
    return float(el.get('opacity', style_dict(el).get('opacity', 1)))


def set_own_opacity(el, value):
    st = style_dict(el)
    if 'opacity' in st:
        del st['opacity']
        el.set('style', ';'.join('%s:%s' % kv for kv in st.items()))
    if value >= 0.999:
        el.attrib.pop('opacity', None)
    else:
        el.set('opacity', ('%.4f' % value).rstrip('0').rstrip('.'))


def get_paint(el, attr):
    v = style_dict(el).get(attr) or el.get(attr)
    return v.lower() if v else None


def set_paint(el, attr, value):
    st = style_dict(el)
    if attr in st:
        st[attr] = value
        el.set('style', ';'.join('%s:%s' % kv for kv in st.items()))
    else:
        el.set(attr, value)


def recolor_svg(src, dst, tokens, rule):
    tree = ET.parse(src)
    root = tree.getroot()

    def color_of(name):
        return tokens[name]

    def walk(el, ids, inherited):
        full = el.get('id') or ids
        op = own_opacity(el)
        fill = get_paint(el, 'fill')
        if fill and fill.startswith('#'):
            fop = float(style_dict(el).get('fill-opacity', el.get('fill-opacity', 1)))
            a = inherited * op * fop
            elem, state, part = split_id(full) if full else ('', '', '')
            decision = rule(elem, state, part, fill, a)
            if decision:
                name, alpha = decision
                c = color_of(name)
                target = a if alpha is None else (c[3] if alpha == 'token' else alpha)
                set_paint(el, 'fill', to_hex(c))
                el.attrib.pop('fill-opacity', None)
                new_op = target / inherited if inherited > 0 else 1.0
                set_own_opacity(el, min(1.0, new_op))
                op = min(1.0, new_op)
        for child in el:
            walk(child, full, inherited * op)

    for el in root:
        walk(el, el.get('id') or '', 1.0)
    tree.write(dst, encoding='utf-8', xml_declaration=False)


# ------------------------------------------------------------------ kvconfig

GENERAL = {
    'author': 'Shopno Design System; shapes from Fluent-kde by Vince Liuice, based on KvAdapta by Tsu Jan',
    'comment': 'ShopnoOS Qt theme (built by shopno-desktop-look)',
    'translucent_windows': 'false',
    'blurring': 'false',
    'popup_blurring': 'false',
    'reduce_window_opacity': '0',
    'reduce_menu_opacity': '0',
    'animate_states': 'true',
}

# Frame sizes set to 4 so the corners (drawn to fill the frame) are 4px
FRAMES = {
    'PanelButtonCommand': 4, 'PanelButtonTool': 4, 'ToolbarButton': 4,
    'LineEdit': 4, 'ItemView': 4, 'Tab': None, 'TabFrame': 4,
}


def general_colors(t, variant):
    field = t['bg_field']
    hover = t['bg_hover']
    return {
        'window.color': to_hex(t['bg_window']),
        'base.color': to_hex(field),
        'alt.base.color': to_hex(over(hover[:3] + (hover[3] * 0.6,), field)),
        'button.color': to_hex(field),
        'light.color': to_hex(over((1, 1, 1, 0.08 if variant == 'dark' else 1.0), field)),
        'mid.light.color': to_hex(t['bg_window']),
        'dark.color': to_hex(t['line_strong']),
        'mid.color': to_hex(over(t['line'], t['bg_window'])),
        'highlight.color': to_hex(t['accent_soft']),
        'inactive.highlight.color': to_hex(t['accent_soft']),
        'text.color': to_hex(t['ink']),
        'window.text.color': to_hex(t['ink']),
        'button.text.color': to_hex(t['ink']),
        'disabled.text.color': to_hex(t['ink_disabled']),
        'tooltip.text.color': to_hex(t['ink']),
        'highlight.text.color': to_hex(t['ink']),
        'link.color': to_hex(t['accent']),
        'link.visited.color': to_hex(t['accent_hover']),
        'progress.indicator.text.color': to_hex(t['ink']),
    }


def kde_colors(t, variant, name):
    """A KDE color scheme (kdeglobals groups) from the same tokens."""
    def rgb(c):
        return ','.join(str(round(v * 255)) for v in c[:3])
    window, field, side = t['bg_window'], t['bg_field'], t['bg_sidebar']
    alt = over(t['bg_hover'][:3] + (t['bg_hover'][3] * 0.6,), field)
    common = {
        'ForegroundInactive': rgb(t['ink_muted']),
        'ForegroundActive': rgb(t['accent']),
        'ForegroundLink': rgb(t['accent']),
        'ForegroundVisited': rgb(t['accent_hover']),
        'ForegroundNegative': rgb(t['danger']),
        'ForegroundNeutral': rgb(t['warning']),
        'ForegroundPositive': rgb(t['success']),
        'DecorationFocus': rgb(t['accent']),
        'DecorationHover': rgb(t['line_strong']),
    }

    def group(bg, alt_bg, fg=None, **extra):
        g = {'BackgroundNormal': rgb(bg), 'BackgroundAlternate': rgb(alt_bg),
             'ForegroundNormal': rgb(fg or t['ink'])}
        g.update(common)
        g.update(extra)
        return g
    groups = {
        'Colors:Window': group(window, side),
        'Colors:View': group(field, alt),
        'Colors:Button': group(field, window),
        'Colors:Header': group(side, window),
        'Colors:Header][Inactive': group(side, window),
        'Colors:Tooltip': group(field, window),
        'Colors:Complementary': group(side, window),
        # selection is accent-soft with ink text, never an accent fill
        'Colors:Selection': group(t['accent_soft'], t['accent_soft'],
                                  ForegroundInactive=rgb(t['ink']),
                                  ForegroundActive=rgb(t['ink'])),
    }
    out = ['[ColorEffects:Disabled]', 'Color=%s' % rgb(t['ink_disabled']),
           'ColorAmount=0', 'ColorEffect=0', 'ContrastAmount=0.65', 'ContrastEffect=1',
           'IntensityAmount=0.1', 'IntensityEffect=2', '',
           '[ColorEffects:Inactive]', 'ChangeSelectionColor=false', 'Enable=false', '']
    for g in sorted(groups):
        out.append('[%s]' % g)
        out += ['%s=%s' % kv for kv in sorted(groups[g].items())]
        out.append('')
    out += ['[General]', 'ColorScheme=%s' % name, 'Name=%s' % name, 'shadeSortColumn=false', '',
            '[KDE]', 'contrast=4', '',
            '[WM]', 'activeBackground=%s' % rgb(side), 'activeForeground=%s' % rgb(t['ink']),
            'inactiveBackground=%s' % rgb(side), 'inactiveForeground=%s' % rgb(t['ink_muted']),
            '']
    return '\n'.join(out)


# Text on an accent fill: checked push buttons only
ON_ACCENT_KEYS = {('PanelButtonCommand', 'text.toggle.color'),
                  ('PanelButtonCommand', 'highlight.text.color')}
COLOR_VALUE = re.compile(r'^(#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?|white|black)$')


def build_kvconfig(src, dst, t, variant):
    out, section = [], None
    general_left = dict(GENERAL)
    colors = general_colors(t, variant)
    for raw in open(src):
        line = raw.rstrip('\n')
        m = re.match(r'^\[(.*)\]$', line)
        if m:
            if section == '%General':
                out[-1:-1] = ['%s=%s' % kv for kv in general_left.items()]
            section = m.group(1)
            out.append(line)
            continue
        if '=' not in line:
            out.append(line)
            continue
        key, val = line.split('=', 1)
        if section == '%General' and key in general_left:
            val = general_left.pop(key)
        elif section == 'GeneralColors' and key in colors:
            val = colors[key]
        elif section in FRAMES and FRAMES[section] and key.startswith('frame.') \
                and key[6:] in ('top', 'bottom', 'left', 'right'):
            val = str(FRAMES[section])
        elif COLOR_VALUE.match(val) and key.endswith('.color'):
            if val.lower().startswith(FLUENT_ACCENT):
                val = to_hex(t['accent'])
            elif (section, key) in ON_ACCENT_KEYS:
                val = to_hex(t['on_accent'])
            elif len(val) == 9 or 'disabled' in key or 'inactive' in key:
                val = to_hex(t['ink_disabled'])
            else:
                val = to_hex(t['ink'])
        out.append('%s=%s' % (key, val))
    with open(dst, 'w') as f:
        f.write('\n'.join(out) + '\n')


def main(argv):
    if len(argv) != 5 or argv[2] not in ('light', 'dark'):
        sys.exit(__doc__.split('\n\n')[1])
    colors_css, variant, name, out_dir = argv[1:]
    t = load_tokens(colors_css)
    # Opaque helpers: a sort header's hover and press on the field color
    t['header_hover'] = over(t['bg_hover'], t['bg_field'])
    t['header_pressed'] = over(t['bg_pressed'], t['bg_field'])
    os.makedirs(out_dir, exist_ok=True)
    rule = Recolor()
    recolor_svg(os.path.join(HERE, 'fluent.svg'), os.path.join(out_dir, name + '.svg'), t, rule)
    build_kvconfig(os.path.join(HERE, 'fluent.kvconfig'), os.path.join(out_dir, name + '.kvconfig'),
                   t, variant)
    with open(os.path.join(out_dir, name + '.colors'), 'w') as f:
        f.write(kde_colors(t, variant, name))
    for elem, color in sorted(rule.unmatched):
        print('kvantum/build.py: kept %s in %s' % (color, elem), file=sys.stderr)


if __name__ == '__main__':
    main(sys.argv)
