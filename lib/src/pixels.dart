part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Edges of the Windows family, which [_edgeTokens] mixes at the theme root.
const String _raised = 'var(--bevel-raised)';
const String _pressed = 'var(--bevel-pressed)';
const String _well = 'var(--bevel-well)';
const String _window = 'var(--bevel-window)';
const String _band = 'var(--bevel-band)';
const String _pane = 'var(--bevel-pane)';

/// The groove around a group box.
const String _etched = 'var(--bevel-etched)';

/// The same edges as a real border. A scroll bar covers an inset shadow, and
/// only a border makes way for a legend.
const Map<String, String> _wellFrame = <String, String>{
  'border': '2px solid var(--edge-shade)',
  'border-image': 'var(--frame-well) 2',
};
const Map<String, String> _groupFrame = <String, String>{
  'border': '2px solid var(--edge-shade)',
  'border-image': 'var(--frame-group) 2',
};

Map<String, String> _edgeTokens(a.ArcaneTheme theme) {
  if (theme.surfaceStyle != a.SurfaceStyle.classic) return const {};
  final a.ThemePalette? p = theme.colors.roles;
  final a.ClassicEdges? edges = p == null ? null : a.ClassicEdges.of(p);
  String ring(String lit, String shaded, int inset) =>
      'inset -${inset}px -${inset}px var(--edge-$shaded),'
      'inset ${inset}px ${inset}px var(--edge-$lit)';
  String rings(String lit, String shaded, String inner, String inmost) =>
      '${ring(lit, shaded, 1)},${ring(inner, inmost, 2)}';
  return {
    '--edge-high': edges == null ? 'var(--surface)' : _color(edges.highlight),
    '--edge-light': edges == null ? 'var(--face)' : _color(edges.light),
    '--edge-shade': edges == null ? 'var(--muted)' : _color(edges.shade),
    '--edge-dark': edges == null ? 'var(--ink)' : _color(edges.dark),
    '--edge-branch': edges == null ? 'var(--muted)' : _color(edges.branch(p!)),
    '--bevel-raised': rings('high', 'dark', 'light', 'shade'),
    '--bevel-pressed': rings('dark', 'high', 'shade', 'light'),
    '--bevel-well': rings('shade', 'high', 'dark', 'light'),
    '--bevel-window': rings('light', 'dark', 'high', 'shade'),
    '--bevel-etched': rings('shade', 'high', 'high', 'shade'),
    '--bevel-band': ring('high', 'shade', 1),
    '--bevel-pane': ring('shade', 'high', 1),
    if (p != null && edges != null) ...{
      '--frame-well': _frameImage(
        (edges.shade, edges.highlight),
        (edges.dark, edges.light),
      ),
      '--frame-group': _frameImage(
        (edges.shade, edges.highlight),
        (edges.highlight, edges.shade),
      ),
      '--dither': _checkerTile(edges.dither(p), p.card),
      '--choice-disabled': _color(
        p.isDark
            ? a.PaletteGenerator.blendColors(p.foreground, p.card, .5)
            : edges.shade,
      ),
      '--choice-highlight': _color(p.isDark ? edges.dark : edges.highlight),
    },
  };
}

/// Two rings of (top left, bottom right) colors to slice at two pixels.
String _frameImage((int, int) outer, (int, int) inner) {
  String ring((int, int) colors, int inset) {
    final int side = 5 - 2 * inset;
    return '<path fill="${_color(colors.$1)}" d="M$inset ${inset}h${side}v${side}h-${side}z"/>'
        '<path fill="${_color(colors.$2)}" d="M${4 - inset} ${inset}h1v${side}h-${side}v-1h${side - 1}z"/>';
  }

  return _pixelImage(5, 5, '${ring(outer, 0)}${ring(inner, 1)}');
}

String _pixelImage(int width, int height, String shapes) => _image(
  '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $width $height" '
  'width="$width" height="$height" shape-rendering="crispEdges">$shapes</svg>',
);

/// A mask that paints [glyph] on its 16 pixel grid.
String _pixelMask(String glyph) =>
    '${_pixelImage(16, 16, '<path d="$glyph"/>')} center/16px 16px no-repeat';

/// Side of a drawing that grows with the text by whole pixels of its grid.
const String _wholeMark = 'max(16px,round(down,1rem,16px))';

/// Alternating pixels, which stand for a color the display could not mix.
String _checkerTile(int first, int second) => _pixelImage(
  2,
  2,
  '<path fill="${_color(second)}" d="M0 0h2v2H0z"/>'
  '<path fill="${_color(first)}" d="M0 0h1v1H0zM1 1h1v1H1z"/>',
);

/// The checker of the theme, as a background and as the parts of one.
const String _dither = 'var(--dither) 0 0/2px 2px';
const Map<String, String> _dithered = <String, String>{
  'background-image': 'var(--dither)',
  'background-size': '2px 2px',
};

/// A toolbar drawing in place of a line glyph of [size].
h.Component _pixelGlyph(
  PixelIcon icon,
  double size, {
  String? label,
  bool directional = false,
}) {
  final int side = PixelIcon.side * PixelIcon.zoom(size);
  final Map<int, StringBuffer> paths = <int, StringBuffer>{};
  for (final PixelRun run in icon.runs) {
    (paths[run.color] ??= StringBuffer()).write(
      'M${run.x} ${run.y}h${run.width}v1h-${run.width}z',
    );
  }
  final Set<int> lines = <int>{
    for (final PixelRun run in icon.strokes) run.color,
  };
  return _el(
    'svg',
    attrs: {
      'viewBox': '0 0 ${PixelIcon.side} ${PixelIcon.side}',
      'width': '$side',
      'height': '$side',
      'shape-rendering': 'crispEdges',
      'data-pixels': '',
      if (directional) 'data-directional': '',
      if (label == null)
        'aria-hidden': 'true'
      else ...{
        'role': 'img',
        'aria-label': label,
      },
    },
    css: {
      'display': 'inline-block',
      'flex': 'none',
      'vertical-align': 'middle',
      'margin': _px((PixelIcon.box(size) - side) / 2),
    },
    children: [
      for (final MapEntry<int, StringBuffer>(key: color, value: path)
          in paths.entries)
        _el(
          'path',
          attrs: {
            'fill': icon.inked ? 'currentColor' : _color(color),
            'd': '$path',
            if (lines.contains(color)) 'data-line': '',
          },
        ),
    ],
  );
}

/// A disabled drawing keeps its outline, cut into the face.
const String _pixelCss = '''
.arcane-ui :is(:disabled,[aria-disabled=true]) [data-pixels]{filter:drop-shadow(1px 1px 0 var(--choice-highlight))}
.arcane-ui :is(:disabled,[aria-disabled=true]) [data-pixels] path{display:none}
.arcane-ui :is(:disabled,[aria-disabled=true]) [data-pixels] path[data-line]{display:inline;fill:var(--choice-disabled)}
.arcane-ui :is([data-toggle=win95],[data-page-style=win95]:not([aria-current]),[data-tab=win95]):disabled{
  opacity:1!important;color:var(--choice-disabled)!important;text-shadow:1px 1px var(--choice-highlight)
}
/* A field that takes no input sinks into the page with grey words. */
.arcane-ui [data-field=win95]{--field-off:1}
.arcane-ui [data-field=win95] :is(input,textarea,[data-select-trigger]):disabled,
.arcane-ui [data-picker-trigger=win95]:disabled{
  opacity:1;filter:none;--field-state-fill:var(--surface);--field-state-ink:var(--choice-disabled)
}
.arcane-ui [data-field=win95] textarea[aria-invalid=true]{--field-state-frame:none}
.arcane-ui [data-caption]{display:inline-block;width:calc-size(auto,round(up,size,2px))}
.arcane-ui [data-caption]>span{display:block;width:fit-content;max-width:100%;overflow:inherit;text-overflow:inherit}
''';

/// The words of a control. An odd width centers between two pixels and smears
/// bitmap type, so the box around them takes an even one.
h.Component _pixelCaption(String words, {bool cut = false}) => _el(
  'span',
  attrs: {'data-caption': ''},
  css: cut ? const {'overflow': 'hidden', 'text-overflow': 'ellipsis'} : null,
  children: [
    _el('span', children: [h.Component.text(words)]),
  ],
);

/// [words] of a text, whose centered lines of bitmap type stay on the grid.
h.Component _words(String words, String font, a.TextAlign? align) =>
    align == a.TextAlign.center && a.isBitmapFace(font)
    ? _pixelCaption(words)
    : h.Component.text(words);

/// Padding of a button whose label drops a pixel while it is held.
String _sink(double y, double x) {
  const String step = 'var(--sink,0px)';
  return 'calc(${_px(y)} + $step) calc(${_px(x)} - $step) '
      'calc(${_px(y)} - $step) calc(${_px(x)} + $step)';
}

/// Shapes for an image out of [runs] of pixels.
String _pixelPaths(Iterable<PixelRun> runs) => <String>[
  for (final PixelRun run in runs)
    '<path fill="${_color(run.color)}" d="M${run.x} ${run.y}h${run.width}v1h-${run.width}z"/>',
].join();
