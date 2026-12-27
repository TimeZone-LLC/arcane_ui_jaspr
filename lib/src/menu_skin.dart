part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Presentation of an open menu. The host retains ownership of focus,
/// navigation, checked state and the popover's viewport placement.
class _MenuSkin {
  final Map<String, String> panel, separator;
  final Map<String, String> Function(
    a.ArcaneMenuItem item,
    bool? checked,
    bool destructive,
  )
  row;
  final List<h.Component> Function(bool checked, bool radio) indicators;
  final String? hover, hoverInk;

  /// Type of the heading of a group and of a shortcut.
  final Map<String, String> heading, shortcut;

  const _MenuSkin({
    required this.panel,
    required this.separator,
    required this.row,
    required this.indicators,
    this.hover,
    this.hoverInk,
    this.heading = const {},
    this.shortcut = const {},
  });

  static _MenuSkin? forTheme(
    a.ArcaneTheme theme,
    a.ArcaneDropdownMenu menu, {
    bool select = false,
  }) {
    final bar = menu.inMenubar;
    final contextual = menu is a.ArcaneContextMenu;
    if (theme.colors.roles == null) return null;
    return switch (theme.controls.buttonStyle) {
      a.ButtonStyleId.arcane => _arcaneMenuSkin(theme, select: select),
      a.ButtonStyleId.win95 when select => _win95ListSkin(theme),
      a.ButtonStyleId.ascii || a.ButtonStyleId.win95 => _classicMenuSkin(
        theme,
        bar: bar,
        contextual: contextual,
      ),
      a.ButtonStyleId.neucomic => _comicMenuSkin(
        theme,
        bar: bar,
        contextual: contextual,
      ),
      a.ButtonStyleId.neubrutalism => _printMenuSkin(
        theme,
        bar: bar,
        contextual: contextual,
      ),
      a.ButtonStyleId.minimalism => _minimalismMenuSkin(theme, bar: bar),
      a.ButtonStyleId.shadcn => _shadcnMenuSkin(
        theme,
        bar: bar,
        select: select,
      ),
      a.ButtonStyleId.neon => _neonMenuSkin(theme, bar: bar),
      a.ButtonStyleId.knowledgeBase => _bookMenuSkin(
        theme,
        bar: bar,
        contextual: contextual,
      ),
      a.ButtonStyleId.studio => _studioMenuSkin(theme, select: select),
    };
  }
}

/// The paper of a family, for surfaces that hold more than a list.
Map<String, String> _menuPaper(a.ArcaneTheme theme, a.ButtonStyleId style) {
  final _MenuSkin skin = switch (style) {
    a.ButtonStyleId.arcane => _arcaneMenuSkin(theme),
    a.ButtonStyleId.ascii || a.ButtonStyleId.win95 => _classicMenuSkin(
      theme,
      bar: false,
      contextual: false,
    ),
    a.ButtonStyleId.neucomic => _comicMenuSkin(
      theme,
      bar: false,
      contextual: false,
    ),
    a.ButtonStyleId.neubrutalism => _printMenuSkin(
      theme,
      bar: false,
      contextual: false,
    ),
    a.ButtonStyleId.minimalism => _minimalismMenuSkin(theme, bar: false),
    a.ButtonStyleId.shadcn => _shadcnMenuSkin(theme),
    a.ButtonStyleId.neon => _neonMenuSkin(theme, bar: false),
    a.ButtonStyleId.knowledgeBase => _bookMenuSkin(
      theme,
      bar: false,
      contextual: false,
    ),
    a.ButtonStyleId.studio => _studioMenuSkin(theme),
  };
  // Its owner decides how it scrolls.
  return {
    for (final MapEntry(:key, :value) in skin.panel.entries)
      if (!key.startsWith('overflow')) key: value,
  };
}

_MenuSkin _shadcnMenuSkin(
  a.ArcaneTheme theme, {
  bool bar = false,
  bool select = false,
}) {
  final a.ThemePalette p = theme.colors.roles!;
  final String edge = _color(p.border);
  final String ink = _color(p.popoverForeground);
  return _MenuSkin(
    panel: {
      'width': 'max-content',
      'min-width': 'min(${bar ? '12rem' : '10rem'},100vw - 2rem)',
      'padding': '.25rem',
      'background': _color(p.popover),
      'box-shadow': _shadcnShadow(p.isDark),
      'max-width': 'calc(100vw - 2rem)',
      'border': '1px solid $edge',
      if (p.isDark) '--menu-danger-mix': '20%',
      'border-radius': '10px',
      'color': ink,
      'overflow-x': 'hidden',
    },
    separator: {
      'height': '1px',
      'background': edge,
      'margin': '.25rem -.25rem',
    },
    row: (item, checked, destructive) => {
      'min-height': '0',
      'padding': '.375rem .5rem',
      if (checked != null) 'padding-inline-${select ? 'end' : 'start'}': '2rem',
      'font-size': '.875rem',
      'line-height': '1.25rem',
      'font-weight': '400',
      'color': destructive ? _color(p.destructive) : ink,
      'background': 'transparent',
      'border': 'none',
      'border-radius': '6px',
      if (!item.enabled) 'opacity': '.5',
    },
    indicators: (checked, radio) => [
      if (checked) _shadcnMenuMark(radio: radio && !select, end: select),
    ],
    heading: const {'padding': '6px 8px', 'font-weight': '600'},
    hover: _color(p.accent),
    hoverInk: _color(p.accentForeground),
  );
}

// A list set in the text face on card stock, ruled off like an index.
_MenuSkin _bookMenuSkin(
  a.ArcaneTheme theme, {
  required bool bar,
  required bool contextual,
}) {
  final p = theme.colors.roles!;
  final ink = _color(p.popoverForeground);
  return _MenuSkin(
    panel: {
      'width': 'max-content',
      'min-width':
          'min(${bar
              ? '13rem'
              : contextual
              ? '11rem'
              : '10rem'},100vw - 2rem)',
      'max-width': 'calc(100vw - 2rem)',
      'padding': '5px 0 6px',
      'background': _color(p.popover),
      ..._runningEdge(p),
      'box-shadow': '0 2px 6px ${_color(theme.shadowColor)}',
      'color': ink,
      'overflow-x': 'hidden',
    },
    separator: {
      'height': '1px',
      'background': _color(p.border),
      'margin': '6px 14px',
    },
    heading: {
      'padding': '6px 14px 2px',
      'font-size': '1rem',
      'font-weight': '600',
      'font-variant-caps': 'small-caps',
      'letter-spacing': '.03em',
      'color': 'var(--muted)',
    },
    row: (item, checked, destructive) => {
      'min-height': '34px',
      'padding': '5px 14px',
      'padding-inline-start': 'var(--menu-inset,14px)',
      'font-family': _family(theme.typefaces.sans),
      'font-size': '1rem',
      'line-height': '1.4',
      'font-weight': '400',
      'color': destructive ? _color(p.destructive) : ink,
      'background': 'transparent',
      'border': 'none',
      'border-radius': '0',
      if (!item.enabled) 'opacity': '.5',
    },
    indicators: (checked, radio) => [
      if (checked && !radio)
        _penMark({
          'position': 'absolute',
          'inset-inline-start': '12px',
          'color': _color(p.primary),
        })
      else if (checked)
        _menuMark(radio: true, start: '14px', color: _color(p.primary)),
    ],
    hover: _color(p.accent),
    hoverInk: _color(p.accentForeground),
  );
}

/// The mark beside a checked row. The icon face has no dot that is large
/// enough to read, so the stylesheet draws it.
h.Component _menuMark({
  required bool radio,
  required String start,
  String? color,
}) => _el(
  'span',
  attrs: {'aria-hidden': 'true', if (radio) 'data-menu-dot': ''},
  css: {
    'position': 'absolute',
    'inset-inline-start': start,
    'color': ?color,
    if (!radio) 'font': '12px/1 ArcaneLucide',
  },
  children: [if (!radio) h.Component.text(a.ArcaneIcon.check().character)],
);

const _lit =
    ':is(:focus-visible,:hover:not(:focus-visible ~ *,:has(~ :focus-visible)))';

const _filledRows =
    ':is([data-menu-style=arcane],[data-menu-style=minimalism],[data-menu-style=studio])';

const _menuSkinCss =
    '''
.arcane-ui [data-menu-dot]{border:3px solid;border-radius:50%;margin-inline-start:3px}
@supports (width:calc-size(max-content,round(up,size,1px))) {
  .arcane-ui [data-menu-intrinsic]{width:calc-size(max-content,round(up,size,1px))!important}
}
/* The keys of a row are quiet until it lights. */
.arcane-ui [data-menu-style] kbd{color:var(--muted)}
.arcane-ui [data-menu-style] > [data-menu-index]:not(:disabled,[aria-disabled=true]):is($_lit,[aria-expanded=true]) kbd{color:inherit!important}
.arcane-ui [data-menu-style=shadcn] :is(small,kbd){font-size:.75rem!important;line-height:1rem}
.arcane-ui [data-menu-style=shadcn] > [data-menu-index]:not([data-menu-destructive],[aria-checked],[aria-selected],[aria-expanded=true],:disabled,[aria-disabled=true],:hover,:focus-visible)>span[aria-hidden]{color:var(--muted)}
.arcane-ui [data-menu-style=shadcn] > [data-menu-index]:focus-visible{outline:1px solid var(--ring);outline-offset:-1px}
.arcane-ui [data-menu-style=shadcn] kbd{margin-inline-start:12px}
.arcane-ui [data-menu-style] > [data-menu-index]{
  --control-lift:none;--control-push:none;--control-hover:none;--control-pressed:none;
  --control-pressed-opacity:1;--control-pressed-filter:none;
}
/* The pointer takes focus along, so a row it rests on goes dark once the arrow
   keys move on. */
.arcane-ui [data-menu-hover] > [data-menu-index]:not(:disabled,[disabled],[aria-disabled=true])$_lit {
  background:var(--menu-hover)!important;color:var(--menu-hover-ink)!important
}
/* The row of an open submenu. */
.arcane-ui [data-menu-hover]:not($_filledRows) > [aria-expanded=true]:not(:disabled){
  background:var(--menu-hover)!important;color:var(--menu-hover-ink)!important
}
/* Where a fill alone marks the keyboard position, an open row gets a tint. */
.arcane-ui $_filledRows > [aria-expanded=true]:not($_lit){
  background:color-mix(in srgb,var(--menu-hover) var(--menu-open,14%),transparent)!important
}
@media (forced-colors:none) {
  .arcane-ui $_filledRows > [data-menu-index]:focus-visible{outline:none}
  .arcane-ui $_filledRows > [aria-expanded=true]:focus-visible{outline:2px solid;outline-offset:-4px}
}
.arcane-ui [data-menu-style=minimalism] kbd{margin-inline-start:.75rem}
.arcane-ui [data-menu-style=minimalism] :is(kbd,small){font-size:.75rem!important}
.arcane-ui [data-menu-style=minimalism] > [data-menu-index]$_lit small{color:inherit!important}
.arcane-ui [data-menu-style=minimalism] > [data-menu-destructive]:not(:disabled,[aria-disabled=true])$_lit{
  background:var(--menu-danger)!important;color:var(--menu-danger-ink)!important
}
.arcane-ui :is([data-menu-style=shadcn],[data-menu-style=neon]) > [data-menu-destructive]:not(:disabled,[aria-disabled=true])$_lit{
  background:color-mix(in srgb,var(--menu-danger) var(--menu-danger-mix,10%),transparent)!important;
  color:var(--menu-danger)!important
}
/* An item that is off only shows the ring of the keyboard. */
.arcane-ui [data-menu-style] > [data-menu-index][aria-disabled=true]:focus-visible{outline:2px solid var(--ring);outline-offset:-2px}
''';
