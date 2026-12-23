part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// A raised button with a 16 pixel [glyph] in the text color. Scrollbars, spin
/// boxes and combo boxes all take their arrows from here.
String _win95Button(
  a.ThemePalette p,
  String glyph, {
  int width = 16,
  int height = 16,
  bool pressed = false,
}) {
  final a.ClassicEdges e = a.ClassicEdges.of(p);
  final int w = width, h = height;
  String edge(int color, int inset, {required bool lit}) {
    final int x = w - 2 * inset, y = h - 2 * inset;
    return lit
        ? '<path fill="${_color(color)}" d="M$inset ${inset}h${x - 1}v1h-${x - 2}v${y - 2}h-1z"/>'
        : '<path fill="${_color(color)}" d="M${w - inset - 1} ${inset}h1v${y}h-${x}v-1h${x - 1}z"/>';
  }

  return _pixelImage(
    w,
    h,
    '<path fill="${_color(p.card)}" d="M0 0h${w}v${h}H0z"/>'
    '${pressed ? edge(e.shade, 0, lit: true) + edge(e.shade, 0, lit: false) : edge(e.light, 0, lit: true) + edge(e.dark, 0, lit: false) + edge(e.highlight, 1, lit: true) + edge(e.shade, 1, lit: false)}'
    '<path fill="${_color(p.foreground)}" ${pressed ? 'transform="translate(1 1)" ' : ''}d="$glyph"/>',
  );
}

const String _arrowUp = 'M7 6h1v1H7zM6 7h3v1H6zM5 8h5v1H5zM4 9h7v1H4z';
const String _arrowDown = 'M4 6h7v1H4zM5 7h5v1H5zM6 8h3v1H6zM7 9h1v1H7z';
const String _arrowLeft = 'M6 7h1v1H6zM7 6h1v3H7zM8 5h1v5H8zM9 4h1v7H9z';
const String _arrowRight = 'M6 4h1v7H6zM7 5h1v5H7zM8 6h1v3H8zM9 7h1v1H9z';
const String _crossGlyph =
    'M4 4h2v1H4zM9 4h2v1H9zM5 5h2v1H5zM8 5h2v1H8zM6 6h3v1H6zM7 7h1v1H7z'
    'M6 8h3v1H6zM5 9h2v1H5zM8 9h2v1H8zM4 10h2v1H4zM9 10h2v1H9z';

/// The caption cross, two pixels thick.
const String _captionClose =
    'M4 4h2v1H4zM10 4h2v1h-2zM5 5h2v1H5zM9 5h2v1H9zM6 6h4v1H6zM7 7h2v1H7z'
    'M6 8h4v1H6zM5 9h2v1H5zM9 9h2v1H9zM4 10h2v1H4zM10 10h2v1h-2z';
const String _clockGlyph =
    'M5 3h5v1H5zM4 4h1v1H4zM10 4h1v1h-1zM3 5h1v5H3zM11 5h1v5h-1zM4 10h1v1H4z'
    'M10 10h1v1h-1zM5 11h5v1H5zM7 5h1v3H7zM8 7h2v1H8z';

/// Raised buttons of [width] pixels that share the height of a field, one for
/// each of the [glyphs]. A spin box has two of them.
String _win95Stack(a.ThemePalette p, int width, List<String> glyphs) {
  final a.ClassicEdges e = a.ClassicEdges.of(p);
  final double share = 100 / glyphs.length;
  String line(int color, String at, {bool across = false}) =>
      '<rect fill="${_color(color)}" $at '
      '${across ? 'width="100%" height="1"' : 'width="1" height="100%"'}/>';
  String ring(int lit, int shaded, int inset) =>
      line(lit, 'x="$inset" y="$inset"', across: true) +
      line(lit, 'x="$inset" y="$inset"') +
      line(shaded, 'x="100%" y="$inset" transform="translate(${-1 - inset})"') +
      line(
        shaded,
        'x="$inset" y="100%" transform="translate(0 ${-1 - inset})"',
        across: true,
      );
  return _image(
    '<svg xmlns="http://www.w3.org/2000/svg" width="100%" height="100%" '
    'shape-rendering="crispEdges">'
    '${[for (final (int i, String glyph) in glyphs.indexed) //
    '<svg y="${share * i}%" width="100%" height="$share%">'
          '<rect fill="${_color(p.card)}" width="100%" height="100%"/>'
          '${ring(e.highlight, e.shade, 1)}${ring(e.light, e.dark, 0)}'
          '<svg y="50%" overflow="visible"><path fill="${_color(p.foreground)}" '
          'transform="translate(${(width - 15) ~/ 2} -8)" d="$glyph"/></svg></svg>'].join()}'
    '</svg>',
  );
}

const String _spinUp = 'M7 7h1v1H7zM6 8h3v1H6zM5 9h5v1H5z';
const String _spinDown = 'M5 7h5v1H5zM6 8h3v1H6zM7 9h1v1H7z';

_FamilyLook _win95Look(a.ThemePalette p) {
  final String ink = _color(p.foreground);
  final String face = _color(p.card);
  final a.ClassicEdges edges = a.ClassicEdges.of(p);
  return _FamilyLook(
    selection: (fill: _color(p.primary), ink: _color(p.primaryForeground)),
    autofill: (fill: p.isDark ? '#3a3a20' : '#ffffe1', ink: ink),
    caret: ink,
    backdrop: 'transparent',
    scroll: _ScrollLook(
      size: 16,
      track: '${_checkerTile(edges.dither(p), p.card)} 0 0/2px 2px',
      thumb: face,
      hover: face,
      shadow: _window,
      flat: '${_color(p.isDark ? edges.highlight : edges.shade)} $face',
      arrows: (
        up: _win95Button(p, _arrowUp),
        down: _win95Button(p, _arrowDown),
        left: _win95Button(p, _arrowLeft),
        right: _win95Button(p, _arrowRight),
      ),
    ),
    part: _PartLook(
      calendar: _win95Stack(p, 17, const <String>[_arrowDown]),
      clock: _win95Stack(p, 17, const <String>[_clockGlyph]),
      clear: _win95Button(p, _crossGlyph),
      spin: _win95Stack(p, 16, const <String>[_spinUp, _spinDown]),
      button: (fill: face, ink: ink),
      hover: face,
      shadow: _raised,
      weight: 400,
    ),
    tooltip: {
      'padding': '2px 5px',
      'border': '1px solid #000',
      'border-radius': '0',
      'background': '#ffffe1',
      'color': '#000',
      'font-size': '.875rem',
      'line-height': '${16 / 14}',
    },
  );
}

const String _win95Tick =
    'M0 2h1v3H0zM1 3h1v3H1zM2 4h1v3H2zM3 3h1v3H3zM4 2h1v3H4zM5 1h1v3H5zM6 0h1v3H6z';

// The 12 pixel radio has stepped edges and two inset bands. A mask keeps the
// rim sharp at fractional positions.
const String _win95Dish =
    'M4 0h4v1h2v1h1v2h1v4h-1v2h-1v1H8v1H4v-1H2v-1H1V8H0V4h1V2h1V1h2z';

String _win95Rim(a.ThemePalette p) {
  final a.ClassicEdges e = a.ClassicEdges.of(p);
  return _pixelImage(
    12,
    12,
    '<path fill="${_color(e.shade)}" d="M4 0h4v1H4zM2 1h2v1H2zM8 1h2v1H8zM1 2h1v2H1zM0 4h1v4H0zM1 8h1v2H1z"/>'
    '<path fill="${_color(e.dark)}" d="M4 1h4v1H4zM2 2h2v1H2zM8 2h2v1H8zM2 3h1v1H2zM1 4h1v4H1zM2 8h1v2H2z"/>'
    '<path fill="${_color(e.light)}" d="M9 3h1v1H9zM10 4h1v4H10zM9 8h1v1H9zM3 9h1v1H3zM8 9h2v1H8zM4 10h4v1H4z"/>'
    '<path fill="${_color(e.highlight)}" d="M10 2h1v2H10zM11 4h1v4H11zM10 8h1v2H10zM2 10h2v1H2zM8 10h2v1H8zM4 11h4v1H4z"/>',
  );
}

_ChoiceLook _win95Choice(
  a.ThemePalette p,
  _ChoiceKind kind,
  a.ComponentSize size,
  _Paint on,
) {
  final String well = _color(p.input);
  // Every box is the same on or off. Only a status colors its mark.
  final bool status =
      on.fill != _color(p.primary) && on.fill != _color(p.secondary);
  final String ink = 'var(--c-tone,${status ? on.fill : _color(p.foreground)})';
  return switch (kind) {
    // The system never had a switch, so this one is a check box.
    _ChoiceKind.check || _ChoiceKind.toggle => _ChoiceLook(
      width: 13,
      height: 13,
      line: 0,
      edge: 'transparent',
      edgeOn: 'transparent',
      radius: '0',
      off: well,
      on: well,
      shadow: _well,
      markWidth: 7,
      markHeight: 7,
      mark: ink,
      tick:
          '${_pixelImage(7, 7, '<path d="$_win95Tick"/>')} center/contain no-repeat',
      size: 14,
      weight: 400,
      leading: '${16 / 14}',
      gap: '6px',
    ),
    _ChoiceKind.radio => _ChoiceLook(
      width: 12,
      height: 12,
      line: 0,
      edge: 'transparent',
      edgeOn: 'transparent',
      radius: '0',
      off: '${_win95Rim(p)} $well',
      on: '${_win95Rim(p)} $well',
      markWidth: 4,
      markHeight: 4,
      mark:
          'linear-gradient($ink,$ink) center/2px 4px no-repeat,'
          'linear-gradient($ink,$ink) center/4px 2px no-repeat',
      size: 14,
      weight: 400,
      leading: '${16 / 14}',
      gap: '6px',
    ),
  };
}

final String _win95ChoiceCss =
    """
.arcane-ui input[data-choice=win95][type=radio]{
  color:inherit;mask:${_pixelImage(12, 12, '<path d="$_win95Dish"/>')} 0 0/12px 12px no-repeat
}
/* The check of a mixed group is grey on a dithered field. */
.arcane-ui input[type=checkbox][data-choice=win95]:indeterminate{background:$_dither}
.arcane-ui input[type=checkbox][data-choice=win95]:indeterminate::before{
  height:var(--c-mark-h);background:var(--edge-shade);mask:var(--c-tick)
}
.arcane-ui input[data-choice=win95]:enabled:active{background-color:var(--surface)}
.arcane-ui .check:has(>input[data-choice=win95]:focus-visible)>span:is(:first-child,:last-child){outline:1px dotted currentColor;outline-offset:1px}
.arcane-ui input[data-choice=win95]:focus-visible{outline:none}
.arcane-ui .check>input[data-choice=win95]:only-child:focus-visible{outline:1px dotted currentColor;outline-offset:2px}
.arcane-ui .check:has(>input[data-choice=win95]:disabled){
  opacity:1;color:var(--choice-disabled);text-shadow:1px 1px var(--choice-highlight);
  --c-tone:var(--choice-disabled)
}
/* A switch is a check box here, so its mark stays put. */
.arcane-ui input[data-choice=win95][role=switch]{justify-content:center}
.arcane-ui input[data-choice=win95][role=switch]:checked:is(:dir(ltr),:dir(rtl))::before{translate:none}
.arcane-ui input[data-choice=win95]:disabled{background-color:var(--surface)}
.arcane-ui input[type=checkbox][data-choice=win95]:disabled{--c-mark:var(--choice-disabled)}
.arcane-ui .check:has(>input[data-choice=win95]:disabled) small{color:inherit}
""";

_OptionLook _win95Option(a.ThemePalette p) => _OptionLook(
  line: 'none',
  lineOn: 'none',
  radius: '0',
  fill: _color(p.card),
  fillOn: _dither,
  shadow: _raised,
  shadowOn: _pressed,
  noteOn: 'currentColor',
  cardGutter: 10,
);

_TableLook _win95Table(a.ThemePalette p) => _TableLook(
  frame: _wellFrame['border']!,
  frameImage: _wellFrame['border-image']!,
  radius: '0',
  paper: _color(p.input),
  head: _color(p.card),
  headInk: _color(p.foreground),
  headShadow: 'var(--head-press,$_raised)',
  headLine: 'none',
  line: '1px solid ${_color(p.card)}',
  hover: null,
  stripe: 'color-mix(in srgb,${_color(p.card)} 30%,${_color(p.input)})',
  picked: (fill: _color(p.primary), ink: _color(p.primaryForeground)),
  keys: const {'font-weight': '400'},
);

_CommandLook _win95Command(a.ThemePalette p) => _CommandLook(
  edge: 'var(--edge-shade)',
  field: _color(p.input),
  active: (fill: _color(p.primary), ink: _color(p.primaryForeground)),
  mark: _color(p.primary),
  key: 'transparent',
);

/// Without a page of its own, the strip draws the top edge of one.
Map<String, String> _win95TabStrip(bool sheet) => {
  'position': 'relative',
  'z-index': '1',
  'padding-inline': '2px',
  if (!sheet) 'background': 'linear-gradient(var(--edge-high) 50%,var(--edge-light) 50%) bottom/100% 2px no-repeat',
};

/// A property sheet tab with two cut corners. The selected one stands two
/// pixels out on every side and covers the edge of its page.
Map<String, String> _win95Tab(TabFace f, bool selected) {
  String strip(String edge, String place, String size) =>
      'linear-gradient(var(--edge-$edge),var(--edge-$edge)) $place/$size no-repeat';
  const String wide = 'calc(100% - 4px)', tall = 'calc(100% - 2px)';
  return {
    'position': 'relative',
    'z-index': selected ? '1' : '0',
    'margin': selected ? '0 -2px' : '0 0 2px',
    'white-space': 'nowrap',
    'clip-path':
        'polygon(0 2px,1px 2px,1px 1px,2px 1px,2px 0,calc(100% - 2px) 0,'
        'calc(100% - 2px) 1px,calc(100% - 1px) 1px,calc(100% - 1px) 2px,100% 2px,'
        '100% 100%,0 100%)',
    'background': [
      strip('high', '1px 1px', '1px 1px'),
      strip('dark', 'right 1px top 1px', '1px 1px'),
      strip('high', '2px 0', '$wide 1px'),
      strip('high', '0 2px', '1px $tall'),
      strip('dark', 'right 0 top 2px', '1px $tall'),
      strip('shade', 'right 1px top 2px', '1px $tall'),
      strip('light', '2px 1px', '$wide 1px'),
      strip('light', '1px 2px', '1px $tall'),
      // Only the selected tab runs into its page without a line between them.
      if (!selected) strip('shade', '2px 100%', '$wide 1px'),
      'var(--tab-fill)',
    ].join(','),
    '--tab-fill': _color(f.fill(selected)),
    '--control-rest': 'none',
    '--control-hover': 'none',
    '--control-pressed': 'none',
  };
}

bool _grouped(a.ArcaneTheme theme) =>
    theme.surfaceStyle == a.SurfaceStyle.classic && theme.colors.roles != null;

/// A group box, whose groove makes way for its title.
const Map<String, String> _groupBox = <String, String>{
  ..._groupFrame,
  'padding': '2px 10px 10px',
};
const Map<String, String> _groupLegend = <String, String>{
  'padding': '0 4px',
  'margin-inline-start': '-2px',
  'margin-bottom': '6px',
};

/// The drop list of a combo box: plain rows in a white well with a black rim.
_MenuSkin _win95ListSkin(a.ArcaneTheme theme) {
  final a.ThemePalette p = theme.colors.roles!;
  final String pick = _color(p.primary), pickInk = _color(p.primaryForeground);
  return _MenuSkin(
    panel: {
      'width': '192px',
      'max-width': 'calc(100vw - 16px)',
      'padding': '0',
      'border': '1px solid var(--edge-dark)',
      'border-radius': '0',
      'background': _color(p.input),
      'color': _color(p.foreground),
      'font-family': 'var(--font-sans)',
      'font-size': '.875rem',
      'font-weight': '400',
      'line-height': '${16 / 14}',
    },
    separator: {'height': '1px', 'background': 'var(--edge-shade)'},
    hover: pick,
    hoverInk: pickInk,
    row: (item, checked, _) => {
      'gap': '6px',
      'min-height': '20px',
      'padding': '2px 6px',
      'font': 'inherit',
      'border': 'none',
      'border-radius': '0',
      'background': checked == true ? 'var(--row-value,$pick)' : 'transparent',
      'color': !item.enabled
          ? 'var(--choice-disabled)'
          : checked == true
          ? 'var(--row-value-ink,$pickInk)'
          : 'inherit',
      if (!item.enabled) ...{'opacity': '1', 'cursor': 'not-allowed'},
    },
    indicators: (_, _) => const [],
  );
}
