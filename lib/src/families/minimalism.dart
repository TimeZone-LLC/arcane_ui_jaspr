part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

_FamilyLook _minimalismLook(a.ThemePalette p) {
  final String ink = _color(p.foreground);
  final String line = _color(p.input);
  final String paper = _color(p.background);
  String mark(String path) =>
      _drawing(p.foreground, path, stroke: 1.5, sharp: true);
  return _FamilyLook(
    selection: (fill: ink, ink: paper),
    autofill: (fill: _color(p.accent), ink: ink),
    caret: _color(p.primary),
    backdrop: _minimalismVeil(p),
    // The bar slides along a rule at the edge of the pane.
    scroll: _ScrollLook(
      size: 9,
      inset: 2,
      track: 'transparent',
      well: 'inset 1px 0 $line',
      floor: 'inset 0 1px $line',
      thumb: line,
      hover: ink,
      flat: '$line transparent',
    ),
    part: _PartLook(
      calendar: mark(_squareCalendarPath),
      clock: mark(_squareClockPath),
      clear: mark(_clearPath),
      spin: mark(_spinPath),
      button: (fill: 'transparent', ink: ink),
      hover: _color(p.accent),
      border: '1px solid $line',
      weight: 400,
    ),
    tooltip: {
      'padding': '4px 8px',
      'border': 'none',
      'border-radius': '0',
      'background': ink,
      'color': paper,
      'font-family': 'var(--font-control)',
      'font-size': '.75rem',
      'line-height': '1.125rem',
    },
  );
}

/// The page fades behind a dialog instead of going dark.
String _minimalismVeil(a.ThemePalette p) =>
    'color-mix(in srgb,${_color(p.background)} 82%,transparent)';

// An ink outline around rows that turn over, black on white, under the pointer.
_MenuSkin _minimalismMenuSkin(a.ArcaneTheme theme, {required bool bar}) {
  final a.ThemePalette p = theme.colors.roles!;
  final String ink = _color(p.foreground);
  return _MenuSkin(
    panel: {
      'width': 'max-content',
      'min-width': 'min(${bar ? '13rem' : '10rem'},100vw - 2rem)',
      'max-width': 'calc(100vw - 2rem)',
      'padding': '0',
      'background': _color(p.popover),
      'border': '1px solid $ink',
      'border-radius': '0',
      'box-shadow': 'none',
      'color': ink,
      'overflow-x': 'hidden',
      '--menu-danger-ink': _color(p.destructiveForeground),
    },
    separator: {'height': '1px', 'margin': '0', 'background': _color(p.input)},
    row: (item, checked, destructive) => {
      'min-height': '2.25rem',
      'padding': '.5rem .75rem',
      if (checked != null) 'padding-inline-start': '2.25rem',
      'font-family': 'var(--font-control)',
      'font-size': '.8125rem',
      'line-height': '1.25rem',
      'font-weight': checked == true ? '700' : '400',
      'color': destructive ? _color(p.destructive) : ink,
      'background': 'transparent',
      'border': 'none',
      'border-radius': '0',
      if (!item.enabled) 'opacity': '.5',
    },
    indicators: (checked, radio) => [
      if (checked)
        _el(
          'span',
          attrs: {'aria-hidden': 'true', 'data-minimal-indicator': ''},
        ),
    ],
    hover: ink,
    hoverInk: _color(p.background),
    heading: {
      'padding': '.5rem .75rem',
      'font-family': 'var(--font-control)',
      'font-size': '.8125rem',
      'line-height': '1.25rem',
    },
  );
}

_ChoiceLook _minimalismChoice(
  a.ThemePalette p,
  _ChoiceKind kind,
  a.ComponentSize size,
  _Paint on,
) {
  final double side = const [14.0, 16.0, 20.0][size.index];
  final String edge = _color(p.input);
  return switch (kind) {
    _ChoiceKind.check => _ChoiceLook(
      width: side,
      height: side,
      line: 1,
      edge: edge,
      edgeOn: on.fill,
      radius: '0',
      off: _color(p.card),
      on: on.fill,
      markWidth: math.min(16, side - 2),
      markHeight: math.min(16, side - 2),
      mark: on.ink,
      tick: _tickMask(3, sharp: true),
      size: 14,
      weight: 400,
      leading: '1.5',
    ),
    _ChoiceKind.radio => _ChoiceLook(
      width: side,
      height: side,
      line: 1,
      edge: edge,
      edgeOn: edge,
      radius: '50%',
      off: _color(p.card),
      on: _color(p.card),
      markWidth: side / 2,
      markHeight: side / 2,
      markRadius: '50%',
      mark: on.fill,
      size: 14,
      weight: 400,
      leading: '1.5',
    ),
    _ChoiceKind.toggle => _ChoiceLook(
      width: side * 2,
      height: side + 2,
      line: 1,
      edge: edge,
      edgeOn: on.fill,
      radius: '0',
      off: _color(p.card),
      on: on.fill,
      pad: 2,
      markWidth: side - 4,
      markHeight: side - 4,
      rest: edge,
      mark: on.ink,
      size: 14,
      weight: 400,
      leading: '1.5',
    ),
  };
}

/// Edges turn to full ink under the pointer. A group with an error marks all
/// of its options.
const String _minimalismChoiceCss = '''
.arcane-ui input[data-choice=minimalism][aria-invalid=true]{
  border-color:var(--danger);box-shadow:inset 0 0 0 1px var(--danger)
}
.arcane-ui input[data-choice=minimalism][aria-invalid=true]:not(:focus-visible){outline:none}
.arcane-ui fieldset[aria-invalid=true] .check>input[data-choice=minimalism]:enabled{border:2px solid var(--danger);box-shadow:none}
@media (hover:hover){
  .arcane-ui .check:hover>input[data-choice=minimalism]:enabled:not([aria-invalid=true]){border-color:var(--ink);box-shadow:inset 0 0 0 1px var(--ink)}
  .arcane-ui label.check[data-option]:has(>input[data-choice=minimalism]:enabled):hover{background:var(--part-hover)!important}
}
''';

_OptionLook _minimalismOption(a.ThemePalette p) => _OptionLook(
  line: 'none',
  lineOn: 'none',
  radius: '0',
  fill: 'transparent',
  fillOn: _color(p.accent),
  shadow: 'inset 0 -1px ${_color(p.input)}',
  shadowOn: 'inset 0 -2px ${_color(p.foreground)}',
  alarm: 'inset 0 -2px var(--danger)',
  weightOn: '700',
);

_TableLook _minimalismTable(a.ThemePalette p) => _TableLook(
  frame: '1px solid ${_color(p.foreground)}',
  foot: '1px solid ${_color(p.border)}',
  radius: '0',
  paper: _color(p.card),
  head: _color(p.muted),
  headFont: 'var(--font-control)',
  headCase: 'uppercase',
  headTracking: '.06em',
  headHover: 'none',
  headInk: _color(p.mutedForeground),
  headLine: '1px solid ${_color(p.input)}',
  line: '1px solid ${_color(p.border)}',
  hover: 'color-mix(in srgb,${_color(p.muted)} 50%,${_color(p.card)})',
  stripe: 'color-mix(in srgb,${_color(p.muted)} 40%,${_color(p.card)})',
  picked: (fill: _color(p.accent), ink: _color(p.accentForeground)),
  keys: {
    'font-family': 'var(--font-control)',
    'font-size': '.75rem',
    'font-weight': '400',
    'line-height': '1.5rem',
    'text-transform': 'none',
    'color': _color(p.mutedForeground),
  },
);

_CommandLook _minimalismCommand(a.ThemePalette p) => _CommandLook(
  edge: _color(p.input),
  field: _color(p.background),
  active: (fill: _color(p.foreground), ink: _color(p.background)),
  mark: _color(p.mutedForeground),
  key: _color(p.muted),
);
