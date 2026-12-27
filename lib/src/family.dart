part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

typedef _Paint = ({String fill, String ink});

/// Scrollbars. Values are CSS backgrounds unless noted, `flat` is the thumb and
/// track pair for browsers that only take two colors.
final class _ScrollLook {
  final double size, inset;
  final String track, well, thumb, hover, edge, radius, shadow, flat;

  /// The well of a horizontal bar, or null when both bars share one.
  final String? floor;

  /// Arrow buttons, or null when the bar has none.
  final ({String up, String down, String left, String right})? arrows;

  /// Track of a horizontal bar, where a pattern has to turn with it.
  final String? row;
  const _ScrollLook({
    required this.size,
    required this.track,
    required this.thumb,
    required this.hover,
    required this.flat,
    this.well = 'none',
    this.floor,
    this.inset = 0,
    this.edge = 'transparent',
    this.radius = '0',
    this.shadow = 'none',
    this.arrows,
    this.row,
  });
}

/// The controls a browser places inside its own inputs.
final class _PartLook {
  final String calendar, clock, clear, spin;
  final _Paint button;
  final String hover, border, radius, shadow, line;
  final int weight;
  const _PartLook({
    required this.calendar,
    required this.clock,
    required this.clear,
    required this.spin,
    required this.button,
    required this.hover,
    this.border = 'none',
    this.radius = '0',
    this.shadow = 'none',
    this.line = 'none',
    this.weight = 500,
  });
}

/// What a family decides for the parts a browser would otherwise draw itself.
/// Those fields are required, so a family cannot leave one to the browser.
final class _FamilyLook {
  final _Paint selection, autofill;

  /// Selected text, if it keeps close to the ink around it. Letters that lie in
  /// a layer over their field are never dyed by a selection.
  final _Paint? marked;
  final String caret, backdrop;

  /// Shadow that stands for the sheet under a dialog.
  final String leaf;
  final _ScrollLook scroll;
  final _PartLook part;
  final Map<String, String> tooltip;

  /// Drawings and inks that only the family's own rules read.
  final Map<String, String> art;
  const _FamilyLook({
    required this.selection,
    this.marked,
    required this.autofill,
    required this.caret,
    required this.backdrop,
    this.leaf = 'none',
    required this.scroll,
    required this.part,
    required this.tooltip,
    this.art = const {},
  });

  static _FamilyLook of(a.ArcaneTheme theme) {
    final a.ThemePalette? p = theme.colors.roles;
    if (p == null) return _plainLook(theme);
    return switch (theme.controls.buttonStyle) {
      a.ButtonStyleId.arcane => _arcaneLook(theme),
      a.ButtonStyleId.shadcn => _shadcnLook(p),
      a.ButtonStyleId.ascii => _asciiLook(p),
      a.ButtonStyleId.minimalism => _minimalismLook(p),
      a.ButtonStyleId.neon => _neonLook(p),
      a.ButtonStyleId.neubrutalism => _neubrutalismLook(p),
      a.ButtonStyleId.neucomic => _neucomicLook(p),
      a.ButtonStyleId.win95 => _win95Look(p),
      a.ButtonStyleId.knowledgeBase => _knowledgeBaseLook(p),
      a.ButtonStyleId.studio => _studioLook(theme),
    };
  }

  /// Set together at each theme boundary, so a nested theme of another family
  /// never inherits a part from the one around it.
  Map<String, String> get tokens => {
    '--pick': selection.fill,
    '--pick-ink': selection.ink,
    '--selection': (marked ?? selection).fill,
    '--selection-ink': (marked ?? selection).ink,
    '--selection-under':
        marked?.fill ?? 'color-mix(in srgb,${selection.fill} 35%,transparent)',
    '--autofill': autofill.fill,
    '--autofill-ink': autofill.ink,
    '--backdrop': backdrop,
    '--leaf': leaf,
    'caret-color': caret,
    '--bar': _px(scroll.size),
    '--bar-track': scroll.track,
    '--bar-row': scroll.row ?? 'initial',
    '--bar-well': scroll.well,
    '--bar-floor': scroll.floor ?? scroll.well,
    '--bar-thumb': scroll.thumb,
    '--bar-hover': scroll.hover,
    '--bar-inset': '${_px(scroll.inset)} solid ${scroll.edge}',
    '--bar-radius': scroll.radius,
    '--bar-shadow': scroll.shadow,
    '--bar-flat': scroll.flat,
    '--bar-arrow': scroll.arrows == null ? '0px' : 'var(--bar)',
    '--bar-up': scroll.arrows?.up ?? 'none',
    '--bar-down': scroll.arrows?.down ?? 'none',
    '--bar-left': scroll.arrows?.left ?? 'none',
    '--bar-right': scroll.arrows?.right ?? 'none',
    '--mark-calendar': part.calendar,
    '--mark-clock': part.clock,
    '--mark-clear': part.clear,
    '--mark-spin': part.spin,
    '--part': part.button.fill,
    '--part-ink': part.button.ink,
    '--part-hover': part.hover,
    '--part-edge': part.border,
    '--part-radius': part.radius,
    '--part-shadow': part.shadow,
    '--part-line': part.line,
    '--part-weight': '${part.weight}',
    ...art,
  };
}

/// Tells native pickers and menus which side of the theme they open on.
bool _isDark(a.Palette p) {
  final int c = p.background;
  final int light =
      299 * (c >> 16 & 255) + 587 * (c >> 8 & 255) + 114 * (c & 255);
  return p.roles?.isDark ?? light < 128000;
}

/// The error hue, moved toward the text color until it reads as text.
int _danger(a.Palette p) {
  final int hue = p.fill(a.ButtonVariant.destructive);
  for (int step = 0; step < 10; step++) {
    final int ink = a.PaletteGenerator.blendColors(p.ink, hue, step / 10);
    if (a.contrastRatio(ink, p.surface) >= 4.5 &&
        a.contrastRatio(ink, p.background) >= 4.5) {
      return ink;
    }
  }
  return p.ink;
}

String _image(String svg) =>
    'url("data:image/svg+xml,${Uri.encodeComponent(svg)}")';

/// A line drawing on a 24 unit grid. [sharp] squares its caps and corners.
String _drawing(
  int color,
  String path, {
  double stroke = 2,
  bool sharp = false,
}) => _image(
  '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
  'stroke="${_color(color)}" stroke-width="$stroke" '
  'stroke-linecap="${sharp ? 'square' : 'round'}" '
  'stroke-linejoin="${sharp ? 'miter' : 'round'}"><path d="$path"/></svg>',
);

const String _calendarPath =
    'M8 2v4M16 2v4M3 10h18M5 4h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2z';
const String _squareCalendarPath = 'M8 2v4M16 2v4M3 10h18M3 4h18v18H3z';
const String _clockPath = 'M12 6v6l4 2M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20z';
const String _squareClockPath = 'M12 7v5h5M3 3h18v18H3z';
const String _clearPath = 'M18 6 6 18M6 6l12 12';
const String _spinPath = 'm7 15 5 5 5-5M7 9l5-5 5 5';

const String _bar = '::-webkit-scrollbar';

/// A theme that fills the page sits in the body or in its main element.
const String _filled = 'html:has(:is(body,body>main)>.arcane-ui';

String _barCss(String scroller) =>
    '''
$scroller$_bar{width:var(--bar);height:var(--bar)}
$scroller$_bar-track{background:var(--bar-track);box-shadow:var(--bar-well)}
$scroller$_bar-track:horizontal{background:var(--bar-row,var(--bar-track));box-shadow:var(--bar-floor)}
$scroller$_bar-corner{background:transparent}
$scroller$_bar-thumb{
  min-width:24px;min-height:24px;background:var(--bar-thumb) padding-box;
  border:var(--bar-inset);border-radius:var(--bar-radius);box-shadow:var(--bar-shadow)
}
$scroller$_bar-thumb:hover{background:var(--bar-hover) padding-box}
$scroller$_bar-button{display:block;width:var(--bar-arrow);height:var(--bar-arrow)}
$scroller$_bar-button:vertical:decrement{background:var(--bar-up) center/100% 100%}
$scroller$_bar-button:vertical:increment{background:var(--bar-down) center/100% 100%}
$scroller$_bar-button:horizontal:decrement{background:var(--bar-left) center/100% 100%}
$scroller$_bar-button:horizontal:increment{background:var(--bar-right) center/100% 100%}
$scroller$_bar-button:start:increment,$scroller$_bar-button:end:decrement{display:none}
''';

/// The page scrolls outside the theme that fills it, where no token reaches.
/// The theme names its bar on the root, and only that root sets the page.
({String name, String css}) _pageBar(a.ArcaneTheme theme) {
  final _FamilyLook look = _FamilyLook.of(theme);
  final String name = '${_familyName(theme)} ${look.scroll.flat}';
  final String tokens = [
    for (final MapEntry<String, String>(:key, :value) in look.tokens.entries)
      if (key.startsWith('--bar')) '$key:$value',
    // The shadow of a beveled thumb is made of these.
    for (final MapEntry<String, String>(:key, :value) in _edgeTokens(
      theme,
    ).entries)
      if (key.startsWith('--edge') || key == '--bevel-window') '$key:$value',
  ].join(';');
  return (
    name: name,
    css:
        '$_filled[data-page-bar="$name"]){'
        'color-scheme:${_isDark(theme.colors) ? 'dark' : 'light'};$tokens}\n',
  );
}

final String _nativeCss =
    '''
.arcane-ui{--touch:0px;--font-art:${_families(['ArcaneMono', 'Hack', 'monospace'])}}
@media (pointer:coarse){.arcane-ui{--touch:44px}}
.arcane-ui::selection,.arcane-ui ::selection{background:var(--selection);color:var(--selection-ink)}
.arcane-ui dialog::backdrop{background:var(--backdrop)}
${_barCss('.arcane-ui *')}
/* A touch screen lays its own bar over the page and takes no room for it. */
@media (pointer:fine){
${_barCss('$_filled)')}}
/* Firefox draws its own bar and takes two colors. */
@supports not selector($_bar){
  .arcane-ui,$_filled){scrollbar-color:var(--bar-flat)}
  .arcane-ui *{scrollbar-width:thin}
}
.arcane-ui :is(input,textarea,select):autofill{
  -webkit-text-fill-color:var(--autofill-ink);filter:none;
  box-shadow:inset 0 0 0 100vmax var(--autofill)!important
}
.arcane-ui input[type=search]{appearance:none}
.arcane-ui input::-webkit-search-decoration{appearance:none}
.arcane-ui input::-webkit-search-cancel-button{
  appearance:none;width:1rem;height:1rem;margin-inline-start:.5rem;cursor:pointer;
  background:var(--mark-clear) center/contain no-repeat
}
.arcane-ui input::-webkit-inner-spin-button{
  appearance:none;width:1rem;height:1.25rem;margin-inline-start:.5rem;opacity:1;cursor:pointer;
  background:var(--mark-spin) center/contain no-repeat
}
.arcane-ui input::-webkit-calendar-picker-indicator{
  width:1.125rem;height:1.125rem;padding:0;margin-inline-start:.5rem;opacity:1;cursor:pointer;
  background:var(--mark-calendar) center/contain no-repeat
}
.arcane-ui input[type=time]::-webkit-calendar-picker-indicator{background-image:var(--mark-clock)}
.arcane-ui input::-webkit-date-and-time-value{text-align:start}
.arcane-ui input::-webkit-datetime-edit-year-field:focus,
.arcane-ui input::-webkit-datetime-edit-month-field:focus,
.arcane-ui input::-webkit-datetime-edit-day-field:focus,
.arcane-ui input::-webkit-datetime-edit-hour-field:focus,
.arcane-ui input::-webkit-datetime-edit-minute-field:focus,
.arcane-ui input::-webkit-datetime-edit-ampm-field:focus{background:var(--pick);color:var(--pick-ink)}
.arcane-ui input:is(:disabled,:read-only)::-webkit-calendar-picker-indicator,
.arcane-ui input:is(:disabled,:read-only)::-webkit-inner-spin-button{cursor:not-allowed}
@supports not selector(::-webkit-inner-spin-button){.arcane-ui input[type=number]{appearance:textfield}}
.arcane-ui input[type=file]{cursor:pointer}
.arcane-ui input::file-selector-button{
  font:inherit;font-weight:var(--part-weight);color:var(--part-ink);background:var(--part);
  border:var(--part-edge);border-radius:var(--part-radius);box-shadow:var(--part-shadow);
  padding:.2rem .7rem;margin-inline-end:.75rem;cursor:pointer;
  text-decoration:var(--part-line);text-underline-offset:.3em
}
.arcane-ui input:enabled::file-selector-button:hover{background:var(--part-hover)}
.arcane-ui input[type=color]{padding:4px;cursor:pointer}
.arcane-ui input::-webkit-color-swatch-wrapper{padding:0}
.arcane-ui input::-webkit-color-swatch{border:1px solid var(--muted);border-radius:var(--c-radius)}
.arcane-ui input::-moz-color-swatch{border:1px solid var(--muted);border-radius:var(--c-radius)}
.arcane-ui :where(code,kbd,samp,pre){font-family:var(--font-mono);font-size:1em}
.arcane-ui :is(input:not([type=checkbox],[type=radio],[type=range]),textarea,select):disabled:not([data-field] *){opacity:.55;cursor:not-allowed}
''';
