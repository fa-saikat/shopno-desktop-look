"""Per-user copies of the Shopno themes, shared by shopno-ui-mode and
shopno-accent-watcher.

Running GTK apps (the panel, notifications) only re-read theme files, so a
change that has to show at once can't live in ~/.config/gtk-3.0. Instead
each theme in /usr/share/themes gets a copy in ~/.local/share/themes, which
GTK and xfwm4 use first: symlinks to the installed theme, except for the
files the tools replace. Each tool writes only its own part:

- shopno-ui-mode: ~/.config/shopno/shell.css (the shell colors), for the
  eight GTK themes.
- shopno-accent-watcher: ~/.local/share/shopno/wallpaper-theme/ (colors,
  window frames, GTK 2 files and libadwaita.css from the wallpaper), for
  the Bohurupi themes and their HiDPI frame themes.

rebuild() makes every copy match what the parts say: a copy is built when a
theme has a part, replaced when the parts change, and removed when it has
none. The copies point at the part files, so new colors only need a theme
reload, not a rebuild. A theme the user installed in ~/.local/share/themes
themselves is not replaced; its shell.css is rewritten in place.
"""

import json
import os
import shutil

HOME = os.path.expanduser('~')
CONFIG_HOME = os.environ.get('XDG_CONFIG_HOME') or os.path.join(HOME, '.config')
DATA_HOME = os.environ.get('XDG_DATA_HOME') or os.path.join(HOME, '.local/share')
DATA_DIRS = [d for d in (os.environ.get('XDG_DATA_DIRS') or '/usr/local/share:/usr/share').split(':') if d]

USER_THEMES = os.path.join(DATA_HOME, 'themes')
STATE_DIR = os.path.join(CONFIG_HOME, 'shopno')
SHELL_CSS = os.path.join(STATE_DIR, 'shell.css')
WALLPAPER_DIR = os.path.join(DATA_HOME, 'shopno', 'wallpaper-theme')
MARK = '.shopno-overlay'
OLD_MARKS = ('.shopno-ui-mode',)

PALETTE_THEMES = ['Padma', 'Padma Dark', 'Krishnachura', 'Krishnachura Dark',
                  'Borsha', 'Borsha Dark']
BOHURUPI_THEMES = ['Bohurupi', 'Bohurupi Dark']
BOHURUPI_HIDPI = ['Bohurupi HiDPI', 'Bohurupi Dark HiDPI']
GTK_THEMES = PALETTE_THEMES + BOHURUPI_THEMES
ALL = GTK_THEMES + BOHURUPI_HIDPI
# Called "Wallpaper" in 0.3.0; their copies are removed by rebuild()
OLD_NAMES = {'Wallpaper': 'Bohurupi', 'Wallpaper Dark': 'Bohurupi Dark',
             'Wallpaper HiDPI': 'Bohurupi HiDPI', 'Wallpaper Dark HiDPI': 'Bohurupi Dark HiDPI'}

DEFAULT_SHELL = ('/* Shopno shell colors: solid, plain taskbar (the default). */\n'
                 '@define-color shopno_shell @shopno_bg_shell;\n'
                 '@define-color shopno_taskbar @shopno_bg_shell;\n'
                 '@define-color shopno_on_taskbar @shopno_ink;\n'
                 '@define-color shopno_taskbar_indicator @shopno_accent;\n')


def variant(name):
    return 'dark' if name.replace(' HiDPI', '').endswith(' Dark') else 'light'


def system_theme(name):
    """The installed theme directory (never one in ~/.local/share/themes)."""
    for d in DATA_DIRS:
        p = os.path.join(d, 'themes', name)
        if os.path.isfile(os.path.join(p, 'index.theme')) or os.path.isdir(os.path.join(p, 'xfwm4')):
            return p
    return None


def wallpaper_part(rel):
    p = os.path.join(WALLPAPER_DIR, rel)
    return p if os.path.exists(p) else None


def replacements(name):
    """{path in the theme: file or directory that replaces it}."""
    repl = {}
    hidpi = name.endswith(' HiDPI')
    if not hidpi and name in GTK_THEMES and os.path.isfile(SHELL_CSS):
        repl['gtk-3.0/shell.css'] = SHELL_CSS
    base = name.replace(' HiDPI', '')
    if base in BOHURUPI_THEMES and wallpaper_part('colors.css'):
        v = variant(name)
        wanted = {'xfwm4': 'xfwm4-%s-2x' % v} if hidpi else {
            'gtk-3.0/colors.css': 'colors.css',
            'gtk-3.0/colors-dark.css': 'colors-dark.css',
            'gtk-4.0/colors.css': 'colors.css',
            'gtk-4.0/colors-dark.css': 'colors-dark.css',
            'gtk-4.0/libadwaita.css': 'libadwaita-%s.css' % v,
            'gtk-2.0/gtkrc': 'gtk2-%s/gtkrc' % v,
            'gtk-2.0/assets': 'gtk2-%s/assets' % v,
            'xfwm4': 'xfwm4-%s' % v,
        }
        for rel, part in wanted.items():
            src = wallpaper_part(part)
            if src:
                repl[rel] = src
    return repl


def _mirror(src, dst, repl, prefix=''):
    os.makedirs(dst)
    for entry in sorted(os.listdir(src)):
        rel = prefix + entry
        s, d = os.path.join(src, entry), os.path.join(dst, entry)
        if rel in repl:
            os.symlink(repl[rel], d)
        elif os.path.isdir(s) and any(k.startswith(rel + '/') for k in repl):
            _mirror(s, d, repl, rel + '/')
        else:
            os.symlink(s, d)
    for rel, target in repl.items():      # replaced files the theme lacks
        if rel.startswith(prefix) and '/' not in rel[len(prefix):]:
            d = os.path.join(dst, rel[len(prefix):])
            if not os.path.lexists(d):
                os.symlink(target, d)


def _is_ours(path):
    return any(os.path.exists(os.path.join(path, m)) for m in (MARK,) + OLD_MARKS)


def _in_place(user, name):
    """A theme the user installed in ~/.local/share/themes: shell.css only."""
    shell = os.path.join(user, 'gtk-3.0', 'shell.css')
    if name not in GTK_THEMES or not os.path.isfile(shell) or os.path.islink(shell):
        return False
    text = DEFAULT_SHELL
    if os.path.isfile(SHELL_CSS):
        with open(SHELL_CSS) as f:
            text = f.read()
    with open(shell) as f:
        if f.read() == text:
            return False
    with open(shell, 'w') as f:
        f.write(text)
    return True


def rebuild(names=ALL):
    """Make each theme's copy match its parts. Returns the names whose copy
    was built, replaced, removed or rewritten."""
    changed = []
    for old in OLD_NAMES:
        user = os.path.join(USER_THEMES, old)
        if os.path.isdir(user) and _is_ours(user):
            shutil.rmtree(user)
            changed.append(old)
    for name in names:
        user = os.path.join(USER_THEMES, name)
        if os.path.isdir(user) and not _is_ours(user):
            if _in_place(user, name):
                changed.append(name)
            continue
        repl = replacements(name)
        system = system_theme(name)
        if not repl or not system:
            if os.path.isdir(user):
                shutil.rmtree(user)
                changed.append(name)
            continue
        stamp = json.dumps({'from': system, 'replace': repl}, sort_keys=True)
        try:
            with open(os.path.join(user, MARK)) as f:
                if f.read().strip() == stamp:
                    continue
        except OSError:
            pass
        # Build next to it and swap, so GTK never sees a half-built theme
        new, old = user + '.shopno-new', user + '.shopno-old'
        for p in (new, old):
            if os.path.lexists(p):
                shutil.rmtree(p)
        _mirror(system, new, repl)
        with open(os.path.join(new, MARK), 'w') as f:
            f.write(stamp + '\n')
        if os.path.isdir(user):
            os.rename(user, old)
        os.rename(new, user)
        if os.path.isdir(old):
            shutil.rmtree(old)
        changed.append(name)
    return changed


def remove_all():
    """Remove every copy (for uninstalling or debugging)."""
    removed = []
    for name in ALL + list(OLD_NAMES):
        user = os.path.join(USER_THEMES, name)
        if os.path.isdir(user) and _is_ours(user):
            shutil.rmtree(user)
            removed.append(name)
    return removed
