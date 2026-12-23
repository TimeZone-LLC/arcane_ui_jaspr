part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

_FamilyLook _shadcnLook(a.ThemePalette p) {
  final String ink = _color(p.foreground);
  final int quiet = p.mutedForeground;
  return _FamilyLook(
    selection: (fill: _color(p.primary), ink: _color(p.primaryForeground)),
    autofill: (fill: _color(p.accent), ink: ink),
    caret: ink,
    backdrop: 'rgb(0 0 0 / .5)',
    scroll: _ScrollLook(
      size: 10,
      inset: 2,
      radius: '999px',
      track: 'transparent',
      thumb: 'color-mix(in srgb,$ink 46%,transparent)',
      hover: 'color-mix(in srgb,$ink 64%,transparent)',
      flat: 'color-mix(in srgb,$ink 46%,transparent) transparent',
    ),
    part: _PartLook(
      calendar: _drawing(quiet, _calendarPath),
      clock: _drawing(quiet, _clockPath),
      clear: _drawing(quiet, _clearPath),
      spin: _drawing(quiet, _spinPath),
      button: (fill: _color(p.secondary), ink: _color(p.secondaryForeground)),
      hover: 'color-mix(in srgb,$ink 12%,${_color(p.secondary)})',
      radius: '4px',
    ),
    tooltip: {
      'padding': '6px 12px',
      'border': 'none',
      'border-radius': '6px',
      'background': _color(p.primary),
      'color': _color(p.primaryForeground),
      'font-size': '.75rem',
      'line-height': '1rem',
    },
  );
}

/// Only floating surfaces are raised. Dark pages need a stronger shadow
/// before it separates two near black surfaces.
String _shadcnShadow(bool dark, {bool modal = false}) => modal
    ? '0 2px 6px rgb(0 0 0 / ${dark ? .3 : .05}),0 24px 48px -12px rgb(0 0 0 / ${dark ? .6 : .22})'
    : '0 1px 3px rgb(0 0 0 / ${dark ? .3 : .06}),0 10px 24px -6px rgb(0 0 0 / ${dark ? .5 : .14})';

/// Tints a control that sets no hover fill of its own.
String _shadcnWash(int percent) =>
    'inset 0 0 0 999px color-mix(in srgb,var(--ink) $percent%,transparent)';

/// A menu marks its rows in front of the label, a list of options behind it.
h.Component _shadcnMenuMark({required bool radio, required bool end}) => _el(
  'span',
  attrs: {'aria-hidden': 'true'},
  css: {
    'position': 'absolute',
    'inset-inline-${end ? 'end' : 'start'}': radio ? '11px' : '8px',
    if (radio) ...{
      'width': '8px',
      'height': '8px',
      'border-radius': '50%',
      'background': 'currentColor',
    } else
      'font': '14px/1 ArcaneLucide',
  },
  children: [if (!radio) h.Component.text(a.ArcaneIcon.check().character)],
);

/// The control outline, mixed towards the ink until it reads on the page.
String _shadcnLine(a.ThemePalette p) => _color(
  a.PaletteGenerator.blendColors(p.input, p.foreground, p.isDark ? .72 : .60),
);

_ChoiceLook _shadcnChoice(
  a.ThemePalette p,
  _ChoiceKind kind,
  a.ComponentSize size,
  _Paint on,
) {
  final double side = const [14.0, 16.0, 20.0][size.index];
  final String line = _shadcnLine(p);
  final String base = p.isDark
      ? 'color-mix(in srgb,${_color(p.input)} 30%,${_color(p.background)})'
      : _color(p.background);
  return switch (kind) {
    _ChoiceKind.check => _ChoiceLook(
      width: side,
      height: side,
      line: 1,
      edge: line,
      edgeOn: on.fill,
      radius: '4px',
      off: base,
      on: on.fill,
      shadow: '0 1px 2px #0000000d',
      markWidth: math.min(16, side - 2),
      markHeight: math.min(16, side - 2),
      mark: on.ink,
      tick: _tickMask(2.5),
      size: 14,
      weight: 500,
      leading: '1.428571',
    ),
    _ChoiceKind.radio => _ChoiceLook(
      width: side,
      height: side,
      line: 1,
      edge: line,
      edgeOn: line,
      radius: '50%',
      off: base,
      on: base,
      shadow: '0 1px 2px #0000000d',
      markWidth: side / 2,
      markHeight: side / 2,
      markRadius: '50%',
      mark: on.fill,
      size: 14,
      weight: 500,
      leading: '1.428571',
    ),
    _ChoiceKind.toggle => _ChoiceLook(
      width: side * 2,
      height: side + 2,
      line: 1,
      edge: line,
      edgeOn: on.fill,
      radius: '999px',
      off: p.isDark
          ? 'color-mix(in srgb,${_color(p.input)} 80%,transparent)'
          : line,
      on: on.fill,
      shadow: '0 1px 2px #0000000d',
      markWidth: side,
      markHeight: side,
      markRadius: '50%',
      rest: _color(p.isDark ? p.foreground : p.background),
      mark: p.isDark ? on.ink : _color(p.background),
      size: 14,
      weight: 500,
      leading: '1.428571',
    ),
  };
}

_OptionLook _shadcnOption(a.ThemePalette p) => _OptionLook(
  line: '1px solid ${_color(p.input)}',
  lineOn: '1px solid ${_color(p.primary)}',
  radius: '8px',
  fill: _color(p.card),
  fillOn: _color(p.muted),
  shadow: '0 1px 2px #0000000d',
  shadowOn: '0 1px 2px #0000000d',
  alarm: '0 1px 2px #0000000d,$_optionAlarm',
  gutter: 8,
);

_TableLook _shadcnTable(a.ThemePalette p) => _TableLook(
  frame: '1px solid ${_color(p.border)}',
  radius: '10px',
  size: '.875rem',
  paper: _color(p.card),
  head: _color(p.card),
  headInk: _color(p.mutedForeground),
  headLine: '1px solid ${_color(p.border)}',
  line: '1px solid ${_color(p.border)}',
  hover: 'color-mix(in srgb,${_color(p.muted)} 50%,${_color(p.card)})',
  stripe: 'color-mix(in srgb,${_color(p.muted)} 40%,${_color(p.card)})',
  picked: (fill: _color(p.accent), ink: _color(p.accentForeground)),
  keys: {'font-weight': '500', 'color': _color(p.mutedForeground)},
);

_CommandLook _shadcnCommand(a.ThemePalette p) => _CommandLook(
  edge: _color(p.border),
  field: _color(p.background),
  active: (fill: _color(p.accent), ink: _color(p.accentForeground)),
  mark: _color(p.mutedForeground),
  key: _color(p.muted),
);
