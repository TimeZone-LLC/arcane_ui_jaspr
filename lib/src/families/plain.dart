part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Themes built from bare colors, without the stylesheet of a family.
_FamilyLook _plainLook(a.ArcaneTheme theme) {
  final a.Palette p = theme.colors;
  final String ink = _color(p.ink);
  final String quiet = _color(p.muted);
  final double corner = math.min(theme.radius, 6);
  return _FamilyLook(
    selection: (fill: _color(p.accent), ink: _color(p.onAccent)),
    autofill: (
      fill: 'color-mix(in srgb,${_color(p.accent)} 12%,${_color(p.surface)})',
      ink: ink,
    ),
    caret: _color(p.accent),
    backdrop: 'rgb(0 0 0 / .5)',
    scroll: _ScrollLook(
      size: 12,
      inset: 3,
      radius: '999px',
      track: 'transparent',
      thumb: 'color-mix(in srgb,$quiet 62%,transparent)',
      hover: quiet,
      flat: '$quiet transparent',
    ),
    part: _PartLook(
      calendar: _drawing(p.muted, _calendarPath),
      clock: _drawing(p.muted, _clockPath),
      clear: _drawing(p.muted, _clearPath),
      spin: _drawing(p.muted, _spinPath),
      button: (fill: 'transparent', ink: ink),
      hover: 'color-mix(in srgb,$quiet 16%,transparent)',
      border: '1px solid $quiet',
      radius: _px(corner),
    ),
    tooltip: {
      'padding': '6px 10px',
      'border': 'none',
      'border-radius': _px(corner),
      'background': ink,
      'color': _color(p.background),
      'font-size': '.875rem',
      'line-height': '1.4',
    },
  );
}

_ChoiceLook _plainChoice(
  a.ArcaneTheme theme,
  _ChoiceKind kind,
  a.ComponentSize size,
  a.ColorVariant color,
) {
  final a.Palette p = theme.colors;
  final double side = const [16.0, 20.0, 24.0][size.index];
  final int ink = color.ink(p);
  final String on = _color(ink);
  final String mark = a.contrastRatio(ink, 0xffffffff) >= 4.5 ? '#fff' : '#000';
  final String edge = _color(p.muted);
  final String paper = _color(p.surface);
  final double text = theme.bodySize;
  return switch (kind) {
    _ChoiceKind.check => _ChoiceLook(
      width: side,
      height: side,
      line: 2,
      edge: edge,
      edgeOn: on,
      radius: _px(math.min(theme.radius, 6)),
      off: paper,
      on: on,
      markWidth: side - 6,
      markHeight: side - 6,
      mark: mark,
      tick: _tickMask(3.5),
      size: text,
      weight: 400,
      leading: '1.45',
    ),
    _ChoiceKind.radio => _ChoiceLook(
      width: side,
      height: side,
      line: 2,
      edge: edge,
      edgeOn: on,
      radius: '50%',
      off: paper,
      on: paper,
      markWidth: side / 2,
      markHeight: side / 2,
      markRadius: '50%',
      mark: on,
      size: text,
      weight: 400,
      leading: '1.45',
    ),
    _ChoiceKind.toggle => _ChoiceLook(
      width: side * 2,
      height: side + 4,
      line: 2,
      pad: 2,
      edge: edge,
      edgeOn: on,
      radius: '999px',
      off: paper,
      on: on,
      markWidth: side - 4,
      markHeight: side - 4,
      markRadius: '50%',
      rest: edge,
      mark: mark,
      size: text,
      weight: 400,
      leading: '1.45',
    ),
  };
}

_OptionLook _plainOption(a.ArcaneTheme theme) => _OptionLook(
  line: '1px solid ${_color(theme.colors.muted)}',
  lineOn: '1px solid ${_color(theme.colors.accent)}',
  radius: _px(theme.radius),
  fill: _color(theme.colors.surface),
  fillOn:
      'color-mix(in srgb,${_color(theme.colors.accent)} 8%,${_color(theme.colors.surface)})',
  shadowOn: 'inset 0 0 0 1px ${_color(theme.colors.accent)}',
  alarm: _optionAlarm,
);

_TableLook _plainTable(a.ArcaneTheme theme) {
  final a.Palette p = theme.colors;
  final String paper = _color(p.surface);
  final String rule = 'color-mix(in srgb,${_color(p.muted)} 40%,$paper)';
  final String accent = _color(p.accent);
  return _TableLook(
    frame: '1px solid $rule',
    radius: _px(theme.radius),
    paper: paper,
    head: 'color-mix(in srgb,${_color(p.muted)} 10%,$paper)',
    headInk: _color(p.ink),
    headLine: '1px solid $rule',
    line: '1px solid $rule',
    hover: 'color-mix(in srgb,$accent 5%,$paper)',
    stripe: 'color-mix(in srgb,${_color(p.muted)} 6%,$paper)',
    picked: (fill: 'color-mix(in srgb,$accent 12%,$paper)', ink: _color(p.ink)),
  );
}

/// A sunken track with a raised tab, so tabs do not read as a row of buttons.
Map<String, String> _plainTabs(a.ArcaneTheme theme, bool fill) => {
  'display': 'flex',
  'flex-wrap': 'wrap',
  'gap': '4px',
  'width': fill ? '100%' : 'fit-content',
  'max-width': '100%',
  'padding': '4px',
  'border-radius': _px(theme.radius),
  'background': 'color-mix(in srgb,var(--muted) 14%,var(--surface))',
};

Map<String, String> _plainTab(a.ArcaneTheme theme, bool selected) => {
  'display': 'inline-flex',
  'align-items': 'center',
  'justify-content': 'center',
  'gap': '8px',
  'min-height': 'max(36px,var(--touch,0px))',
  'padding': '6px 16px',
  'border':
      '1px solid ${selected ? 'color-mix(in srgb,var(--accent) 60%,var(--surface))' : 'transparent'}',
  'border-radius': _px(math.max(theme.radius - 4, 0)),
  'background': selected ? 'var(--surface)' : 'transparent',
  'color': selected ? 'var(--accent)' : 'var(--ink)',
  'font-weight': selected ? '700' : '500',
};

/// Only a framed or filled row is inset. The others line up with their content.
Map<String, String> _plainDisclosure(a.DisclosureVariant variant) {
  final bool framed = variant == a.DisclosureVariant.bordered;
  final bool filled = variant == a.DisclosureVariant.filled;
  return {
    'min-height': 'max(44px,var(--touch,0px))',
    'padding': framed || filled ? '10px 16px' : '10px 0',
    'border': framed
        ? '1px solid color-mix(in srgb,var(--muted) 55%,var(--surface))'
        : 'none',
    'border-radius': framed || filled ? 'var(--radius)' : '0',
    'background': filled
        ? 'color-mix(in srgb,var(--muted) 14%,var(--surface))'
        : 'transparent',
    '--control-hover': framed || filled
        ? 'inset 0 0 0 1px var(--muted)'
        : 'inset 0 -1px var(--muted)',
  };
}

const _CommandLook _plainCommand = _CommandLook(
  edge: 'color-mix(in srgb,var(--muted) 40%,var(--surface))',
  field: 'var(--surface)',
  active: (
    fill: 'color-mix(in srgb,var(--accent) 14%,var(--surface))',
    ink: 'var(--ink)',
  ),
  mark: 'var(--accent)',
  key: 'transparent',
);
