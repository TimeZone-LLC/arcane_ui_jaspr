part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

enum _ChoiceKind { check, radio, toggle }

/// One checkbox, radio or switch and the label beside it. The input paints
/// itself, so checked state, keyboard navigation and form submission stay with
/// the browser. Lengths are pixels, everything else is a CSS value.
final class _ChoiceLook {
  final double width, height, line, pad;
  final String edge, edgeOn, radius, off, on, shadow;

  /// The tick, dot or thumb. [rest] is the thumb of a switch that is off.
  final double markWidth, markHeight;
  final String mark, rest, markRadius, tick;

  /// Smallest height of a row that only needs one line.
  final double row;
  final String gap, leading;
  final double size;
  final int weight;
  final String? font;
  const _ChoiceLook({
    required this.width,
    required this.height,
    required this.line,
    required this.edge,
    required this.edgeOn,
    required this.radius,
    required this.off,
    required this.on,
    required this.markWidth,
    required this.markHeight,
    required this.mark,
    required this.size,
    required this.weight,
    required this.leading,
    this.pad = 0,
    this.shadow = 'none',
    this.rest = 'transparent',
    this.markRadius = '0',
    this.tick = 'none',
    this.row = 0,
    this.gap = '8px',
    this.font,
  });

  static _ChoiceLook of(
    a.ArcaneTheme theme,
    _ChoiceKind kind, [
    a.ComponentSize size = a.ComponentSize.md,
    a.ColorVariant color = a.ColorVariant.primary,
  ]) {
    final a.ThemePalette? p = theme.colors.roles;
    if (p == null) return _plainChoice(theme, kind, size, color);
    final _Paint on = _paint(p, color);
    return switch (theme.controls.buttonStyle) {
      a.ButtonStyleId.arcane => _arcaneChoice(theme, kind, size, on),
      a.ButtonStyleId.shadcn => _shadcnChoice(p, kind, size, on),
      a.ButtonStyleId.ascii => _asciiChoice(p, kind, size, on),
      a.ButtonStyleId.minimalism => _minimalismChoice(p, kind, size, on),
      a.ButtonStyleId.neon => _neonChoice(p, kind, size, on),
      a.ButtonStyleId.neubrutalism => _neubrutalismChoice(p, kind, size, on),
      a.ButtonStyleId.neucomic => _neucomicChoice(p, kind, size, on),
      a.ButtonStyleId.win95 => _win95Choice(p, kind, size, on),
      a.ButtonStyleId.knowledgeBase => _knowledgeBaseChoice(p, kind, size, on),
      a.ButtonStyleId.studio => _studioChoice(theme, kind, size, on),
    };
  }

  static _Paint _paint(a.ThemePalette p, a.ColorVariant color) {
    final (int fill, int ink) = switch (color) {
      a.ColorVariant.primary => (p.primary, p.primaryForeground),
      a.ColorVariant.secondary => (p.secondary, p.secondaryForeground),
      a.ColorVariant.destructive => (p.destructive, p.destructiveForeground),
      a.ColorVariant.success => (p.success, p.successForeground),
      a.ColorVariant.warning => (p.warning, p.warningForeground),
      a.ColorVariant.info => (p.info, p.infoForeground),
    };
    return (fill: _color(fill), ink: _color(ink));
  }

  Map<String, String> get tokens => {
    '--c-w': _px(width),
    '--c-h': _px(height),
    '--c-line': _px(line),
    '--c-pad': _px(pad),
    '--c-edge': edge,
    '--c-edge-on': edgeOn,
    '--c-radius': radius,
    '--c-off': off,
    '--c-on': on,
    '--c-shadow': shadow,
    '--c-mark-w': _px(markWidth),
    '--c-mark-h': _px(markHeight),
    '--c-mark': mark,
    '--c-rest': rest,
    '--c-mark-radius': markRadius,
    '--c-tick': tick,
    '--c-row': _px(row),
    '--c-gap': gap,
  };

  Map<String, String> get label => {
    ...tokens,
    'font-family': ?font,
    'font-size': _rem(size),
    'font-weight': '$weight',
    'line-height': leading,
  };
}

const String _optionAlarm = 'inset 0 0 0 1px var(--danger)';

/// The frame around a radio shown as a card or a button.
final class _OptionLook {
  final String line, lineOn, radius, fill, fillOn, shadow, shadowOn, noteOn;

  /// Thickens the edge of an option in a rejected group. The other looks
  /// have an edge of two pixels or more, or draw it elsewhere.
  final String? alarm;

  /// Text on [fillOn], when it is not the color around the option.
  final String? inkOn;

  /// Weight of the label of the chosen option. Null leaves it as it was.
  final String? weightOn;

  /// Room above and below the label of a radio drawn as a button or a card.
  final double gutter, cardGutter;

  /// Room for a frame drawn inside the edge, next to the usual padding.
  final double side;
  const _OptionLook({
    this.side = 0,
    required this.line,
    required this.lineOn,
    required this.radius,
    required this.fill,
    required this.fillOn,
    this.shadow = 'none',
    this.shadowOn = 'none',
    this.alarm,
    this.inkOn,
    this.weightOn,
    this.noteOn = 'color-mix(in srgb,currentColor 80%,transparent)',
    this.gutter = 6,
    this.cardGutter = 12,
  });

  static _OptionLook of(a.ArcaneTheme theme) {
    final a.ThemePalette? p = theme.colors.roles;
    if (p == null) return _plainOption(theme);
    return switch (theme.controls.buttonStyle) {
      a.ButtonStyleId.arcane => _arcaneOption(theme),
      a.ButtonStyleId.shadcn => _shadcnOption(p),
      a.ButtonStyleId.ascii => _asciiOption(p),
      a.ButtonStyleId.minimalism => _minimalismOption(p),
      a.ButtonStyleId.neon => _neonOption(p),
      a.ButtonStyleId.neubrutalism => _neubrutalismOption(p),
      a.ButtonStyleId.neucomic => _neucomicOption(p),
      a.ButtonStyleId.win95 => _win95Option(p),
      a.ButtonStyleId.knowledgeBase => _knowledgeBaseOption(p),
      a.ButtonStyleId.studio => _studioOption(theme),
    };
  }

  Map<String, String> css(
    bool selected, {
    required bool card,
    required bool invalid,
  }) => {
    'border': selected ? lineOn : line,
    'border-radius': radius,
    'background': selected ? fillOn : fill,
    if (selected) 'color': ?inkOn,
    'box-shadow': invalid && alarm != null
        ? alarm!
        : selected
        ? shadowOn
        : shadow,
    if (invalid) '--option-edge': 'var(--danger)',
    'padding-inline': _px((card ? 14 : 10) + side),
    '--c-gutter': _px(card ? cardGutter : gutter),
    if (selected) ...{'font-weight': ?weightOn, '--note-ink': noteOn},
  };
}

/// High contrast drops the colors of a family but keeps its shapes. Without
/// colors the house family is the plain look.
bool _hasFamily(a.ArcaneTheme theme) =>
    theme.colors.roles != null ||
    theme.controls.buttonStyle != a.ButtonStyleId.arcane;

/// The family that draws the names of a menu bar. Without its colors NeuComic
/// frames them like its other buttons.
a.ButtonStyleId? _menuFamily(a.ArcaneTheme theme) =>
    _hasFamily(theme) &&
        (theme.colors.roles != null ||
            theme.controls.buttonStyle != a.ButtonStyleId.neucomic)
    ? theme.controls.buttonStyle
    : null;

String _familyName(a.ArcaneTheme theme) =>
    theme.colors.roles == null ? 'plain' : theme.controls.buttonStyle.name;

/// A tick on a 24 unit grid, used as a mask.
String _tickMask(double stroke, {bool sharp = false}) =>
    '${_drawing(0xff000000, 'M20 6 9 17l-5-5', stroke: stroke, sharp: sharp)} '
    'center/contain no-repeat';

const String _box = '.arcane-ui input:is([type=checkbox],[type=radio])';
final String _choiceCss =
    '''
.arcane-ui .check{
  flex-direction:row;align-items:flex-start;gap:var(--c-gap);cursor:pointer;min-width:var(--touch);
  padding-block:max(var(--c-gutter,0px),(max(var(--c-h),var(--c-row),var(--touch)) - 1lh)/2)
}
/* An empty line of text gives a mark the baseline of the words beside it. */
.arcane-ui .check::before{content:"\\200b";width:0;margin-inline-end:calc(-1*var(--c-gap));align-self:baseline}
/* A row with a note is nearly as tall as a finger. Its press area starts half a finger above the mark, in the gap. */
.arcane-ui .check:not([data-leads]):has(>span>small){
  padding-block:max(var(--c-gutter,0px),(var(--c-h) - 1lh)/2);
  &:not([data-option]){position:relative}
  &:not([data-option])::after{content:"";position:absolute;inset:min(0px,(1lh - var(--touch))/2) 0 0}
}
/* A box beside its title and note takes its touch room over them. */
.arcane-ui .check[data-leads]{
  --rise:max(var(--c-gutter,0px),(max(var(--c-h),var(--c-row)) - 1lh)/2);
  margin-block:min(0px,var(--rise) - (var(--touch) - 1lh)/2);margin-inline-end:min(0px,var(--c-w) - var(--touch));
  position:relative;z-index:1
}
.arcane-ui .check:has(>input:disabled){cursor:not-allowed}
.arcane-ui .check small{display:block;margin-top:2px;font-size:min(var(--note-size),1em)}
.arcane-ui .check:has(>input[data-choice=shadcn]) small{margin-top:0}
.arcane-ui label.check[data-option]:has(>input:enabled:not(:checked)):hover{border-color:var(--option-edge,var(--ink))!important}
.arcane-ui label.check[data-option]:has(>input[data-choice=shadcn]:enabled:not(:checked)):hover{border-color:var(--option-edge,var(--c-edge))!important}
.arcane-ui .check:hover>input[data-choice=shadcn]:enabled:not(:checked,[aria-invalid=true]){border-color:var(--ink)}
.arcane-ui .check:hover>input[data-choice=shadcn]:is(:checked,:indeterminate):enabled:not([type=radio]){
  background:color-mix(in srgb,var(--c-on) 88%,var(--surface));border-color:transparent
}
.arcane-ui .check:active>input[data-choice=shadcn]:enabled{background:color-mix(in srgb,var(--ink) 12%,var(--c-off))}
.arcane-ui .check:active>input[data-choice=shadcn]:is(:checked,:indeterminate):enabled:not([type=radio]){
  background:color-mix(in srgb,var(--c-on) 76%,var(--surface));border-color:transparent
}
.arcane-ui [role=radiogroup][aria-invalid=true] .check[data-option]{border-color:var(--option-edge)!important}
$_box{flex:none;margin:0;padding:0;min-height:0;cursor:inherit}
.arcane-ui .check>input{margin-block:calc((1lh - var(--c-h))/2)}
$_box:not(.check *){cursor:pointer}
$_box:disabled{cursor:not-allowed}
@media (forced-colors:active){$_box{width:20px;height:20px}}
@media (forced-colors:none){
.arcane-ui .check:has(>input:disabled){opacity:.5}
$_box{
  appearance:none;box-sizing:border-box;position:relative;display:flex;align-items:center;justify-content:center;
  width:var(--c-w);height:var(--c-h);padding:var(--c-pad);
  border:var(--c-line) solid var(--c-edge);border-radius:var(--c-radius);
  background:var(--c-off);box-shadow:var(--c-shadow);-webkit-tap-highlight-color:transparent
}
$_box::before{
  content:"";box-sizing:border-box;flex:none;width:var(--c-mark-w);height:var(--c-mark-h);
  background:var(--c-rest);border-radius:var(--c-mark-radius);mask:var(--c-tick)
}
$_box:checked{background:var(--c-on);border-color:var(--c-edge-on)}
$_box:checked::before{background:var(--c-mark)}
.arcane-ui input[type=checkbox]:indeterminate{background:var(--c-on);border-color:var(--c-edge-on)}
.arcane-ui input[type=checkbox]:indeterminate::before{background:var(--c-mark);mask:none;height:2px}
.arcane-ui input[type=radio]:not([data-choice]){border-radius:50%}
.arcane-ui input[type=radio]:not([data-choice])::before{mask:none;border-radius:50%;scale:.6}
.arcane-ui input[role=switch]{justify-content:flex-start}
.arcane-ui input[role=switch]:checked::before{
  translate:calc(var(--c-w) - 2*var(--c-line) - 2*var(--c-pad) - var(--c-mark-w))
}
.arcane-ui input[role=switch]:checked:dir(rtl)::before{
  translate:calc(var(--c-mark-w) + 2*var(--c-line) + 2*var(--c-pad) - var(--c-w))
}
$_box[aria-invalid=true]:not(:focus-visible){outline:2px solid var(--danger);outline-offset:1px}
.arcane-ui [role=radiogroup][aria-invalid=true] .check:not([data-option])>input:where(:not([data-choice=knowledgeBase],[data-choice=neubrutalism])){border-color:var(--danger)}
$_box[data-choice=shadcn][aria-invalid=true]:not(:focus-visible){
  outline:none;border-color:var(--danger);box-shadow:0 0 0 3px color-mix(in srgb,var(--danger) 24%,transparent)
}
@media (prefers-reduced-motion:no-preference){
  .arcane-ui input[role=switch]::before{transition:translate var(--transition-fast)}
}
$_asciiChoiceCss$_minimalismChoiceCss$_neubrutalismChoiceCss$_neucomicChoiceCss$_win95ChoiceCss}
''';
