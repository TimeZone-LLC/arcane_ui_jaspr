part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

String _svgNumber(double value) {
  final String text = value.toStringAsFixed(2);
  return text.replaceFirst(RegExp(r'\.?0+$'), '');
}

String _outline(Iterable<(double, double)> points, {double scale = 1}) =>
    'M${[for (final (double x, double y) in points) '${_svgNumber(x * scale)} ${_svgNumber(y * scale)}'].join('L')}Z';

String _artwork(double width, double height, String body) => _image(
  '<svg xmlns="http://www.w3.org/2000/svg" width="${_svgNumber(width)}" '
  'height="${_svgNumber(height)}" viewBox="0 0 ${_svgNumber(width)} ${_svgNumber(height)}">$body</svg>',
);

String _inked(String path, int fill, int line, double weight) =>
    '<path fill="${_color(fill)}" stroke="${_color(line)}" '
    'stroke-width="${_svgNumber(weight)}" stroke-linejoin="round" d="$path"/>';

/// A hand-ruled frame, straight on the inside. The plain border keeps the
/// layout width, and shows where a browser drops images. A `background`
/// shorthand has to come first, or it undoes the clip at the inner edge.
Map<String, String> _comicFrame(int line, [double weight = 3]) {
  const double side = 50, scale = 2;
  final double over = (weight * a.ComicPrint.frameReach).ceilToDouble();
  final double reach = weight + over;
  final double box = side - 2 * over;
  final Iterable<(double, double)> outside = [
    for (final (double x, double y) in a.ComicPrint.frame(box, box, weight))
      (x + over, y + over),
  ];
  final List<(double, double)> inside = [
    (reach, reach),
    (side - reach, reach),
    (side - reach, side - reach),
    (reach, side - reach),
  ];
  final String art = _artwork(
    side * scale,
    side * scale,
    '<path fill="${_color(line)}" fill-rule="evenodd" '
    'd="${_outline(outside, scale: scale)}${_outline(inside, scale: scale)}"/>',
  );
  return {
    'border': '${_px(weight)} solid ${_color(line)}',
    'border-image':
        '$art ${_svgNumber(scale * reach)} / ${_px(reach)} / ${_px(over)}',
    'background-clip': 'padding-box',
  };
}

/// The pen presses harder on the right and below.
Map<String, String> _comicLine(String line, [double weight = 2]) => {
  'border': '${_px(weight)} solid $line',
  'border-width': _comicWidths(weight),
};

String _comicWidths([double weight = 2]) {
  final String heavy = _px(weight + a.ComicPrint.lean);
  return '${_px(weight)} $heavy $heavy ${_px(weight)}';
}

/// Rows of dots as one background layer.
String _halftone(int color, {double radius = a.ComicPrint.dotRadius}) {
  const double pitch = a.ComicPrint.pitch;
  final String dot = _svgNumber(radius);
  return '${_artwork(pitch, pitch, '<g fill="${_color(color)}">'
      '<circle cx="1.5" cy="1.5" r="$dot"/><circle cx="4.5" cy="4.5" r="$dot"/></g>')} '
      '0 0/${_px(pitch)} ${_px(pitch)}';
}

/// Dots that grow towards the lower edge, as one background layer.
String _halftoneRamp(int color) {
  const double pitch = a.ComicPrint.pitch, height = a.ComicPrint.rampHeight;
  final StringBuffer dots = StringBuffer('<g fill="${_color(color)}">');
  for (int row = 0; 1 + row * pitch / 2 < height; row++) {
    final double up = 1 + row * pitch / 2;
    final String y = _svgNumber(height - up);
    final String r = _svgNumber(a.ComicPrint.rampRadius(up));
    for (final double x in row.isEven ? [pitch / 2] : [0, pitch]) {
      dots.write('<circle cx="${_svgNumber(x)}" cy="$y" r="$r"/>');
    }
  }
  return '${_artwork(pitch, height, '$dots</g>')} left bottom repeat-x';
}

/// The chosen tab of a strip. Its upper edge climbs inside the top border.
Map<String, String> _comicTab(TabFace f) {
  const double width = 64, height = 32, scale = 2, side = 4;
  const double head = a.ComicPrint.tabHead;
  final (:List<(double, double)> outside, :List<(double, double)> inside) =
      a.ComicPrint.tab(width, height);
  final String art = _artwork(
    width * scale,
    height * scale,
    '<path fill="${_color(f.border(true))}" '
    'd="${_outline([...outside, ...inside.reversed], scale: scale)}"/>',
  );
  return {
    'background': 'var(--comic-chosen)',
    'clip-path':
        'polygon(${[for (final (double x, double y) in outside) '${x < width / 2 ? _px(x) : '100%'} ${y < height ? _px(y) : '100%'}'].join(',')})',
    'border-image':
        '$art ${_svgNumber(head * scale)} ${_svgNumber(side * scale)} 0'
        ' / ${_px(head)} ${_px(side)} 0',
  };
}

/// The slanted cut at the end of a meter fill, as one background layer.
const String _comicLeadingEdge =
    'linear-gradient(calc(105deg * var(--flow,1)),transparent calc(100% - 9px),'
    'var(--gauge-line) calc(100% - 8.5px) calc(100% - 6px),var(--gauge-rest) 0)';

/// A ring of dotted color between two ink circles.
String _comicRing(double angle, String stroke) {
  const String line = 'var(--gauge-line)';
  final String hole = 'calc(100% - $stroke';
  return [
    'radial-gradient(farthest-side,transparent $hole - .5px),$line $hole) $hole + 2px),'
        'transparent $hole + 2.5px) calc(100% - 2.5px),$line calc(100% - 2px))',
    if (angle > 0 && angle < 360)
      'conic-gradient($line 2.5deg,transparent 0 ${angle}deg,$line 0 ${angle + 2.5}deg,transparent 0)',
    'conic-gradient(transparent ${angle}deg,var(--gauge-rest) 0)',
    _halftone(a.ComicPrint.overprint),
    'var(--gauge)',
  ].join(',');
}

String _comicBurst(
  int fill,
  int line, {
  double size = 36,
  double weight = 1.5,
  int points = 12,
  double inner = .68,
}) {
  final double reach = size / 2 - weight;
  return '${_artwork(size, size, _inked(_outline([for (final (double x, double y) in a.ComicPrint.burst(points: points, inner: inner)) (size / 2 + x * reach, size / 2 + y * reach)]), fill, line, weight))} center/100% 100% no-repeat';
}

/// A cut paper edge. The teeth repeat along the sides.
Map<String, String> _comicStamp(int fill, int line, [double weight = 2]) {
  const double side = 5 * a.ComicPrint.tooth;
  final String path = _outline(
    a.ComicPrint.stamp(side, side, inset: weight / 2),
  );
  return {
    'border': '${_px(weight)} solid ${_color(line)}',
    'border-image':
        '${_artwork(side, side, _inked(path, fill, line, weight))} '
        '8 fill / 8px round',
    'background': 'none',
  };
}

/// The tail of a quote balloon, which points down at its speaker.
String _comicQuoteTail(int fill, int line, double weight) {
  const double scale = a.ComicPrint.quoteTail;
  const double width = a.ComicPrint.tailWidth * scale;
  final double height = a.ComicPrint.tailHeight * scale + weight;
  return _artwork(
    width,
    height,
    '<path transform="translate(0 ${_svgNumber(height - weight)}) scale($scale -$scale)" '
    'fill="${_color(fill)}" stroke="${_color(line)}" '
    'stroke-width="${_svgNumber(weight / scale)}" stroke-linejoin="round" '
    'd="${_tailPath(a.ComicPrint.tailHeight + weight + 2)}"/>',
  );
}

/// The outline from foot to foot. Its straight ends reach down to [deep].
String _tailPath(double deep) {
  final [
    (double x0, double y0),
    (double x1, double y1),
    (double x2, double y2),
    (double x3, double y3),
    (double x4, double y4),
  ] = a.ComicPrint.tail;
  final String end = _svgNumber(deep);
  return 'M$x0 ${end}V${y0}Q$x1 $y1 $x2 ${y2}Q$x3 $y3 $x4 ${y4}V$end';
}

/// Drawn stars of a rating.
h.Component _inkStars(InkStars stars, a.ComicPrint print) {
  final double side = stars.cell, reach = side / 2 - 1.5;
  final String star = _outline([
    for (final (double x, double y) in InkStars.outline)
      (side / 2 + x * reach, side / 2 + y * reach),
  ]);
  return _el(
    'span',
    attrs: {
      if (stars.label.isEmpty)
        'aria-hidden': 'true'
      else ...{
        'role': 'img',
        'aria-label': stars.label,
      },
    },
    css: {
      'display': 'block',
      'width': _px(side * stars.count),
      'height': _px(side),
      'background': _artwork(
        side * stars.count,
        side,
        [
          for (int i = 0; i < stars.count; i++)
            '<g transform="translate(${_svgNumber(i * side)})">'
                '${_inked(star, i < stars.filled ? print.palette.warning : print.palette.card, print.line, 1.5)}</g>',
        ].join(),
      ),
    },
  );
}

/// The tail of a balloon that hangs below its speaker. It covers the line of
/// the balloon between its feet.
String _comicTail(int fill, int line, {double weight = 2}) {
  const double width = a.ComicPrint.tailWidth;
  const double height = a.ComicPrint.tailHeight;
  return _artwork(
    width,
    height + weight,
    _inked(_tailPath(height + weight + 2), fill, line, weight),
  );
}

final String _comicTick = _image(
  '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">'
  '<path d="${_outline(a.ComicPrint.tick)}"/></svg>',
);

/// Shock lines that shrink around the circle.
String _comicRays(int line, int first, {double size = 28}) => _artwork(
  size,
  size,
  [
    for (final (int i, List<(double, double)> ray)
        in a.ComicPrint.rays().indexed)
      '<path fill="${_color(i == 0 ? first : line)}" d="${_outline([for (final (double x, double y) in ray) (size / 2 * (1 + x), size / 2 * (1 + y))])}"/>',
  ].join(),
);

/// A [ComicDecoration] in CSS.
Map<String, String> _comicBox(ComicDecoration box) {
  final int fill = box.color!.value, line = box.border!.color.value;
  final double weight = box.border!.width;
  final String paper = [
    ...switch (box.dots) {
      ComicDots.none => const <String>[],
      ComicDots.even => [_halftone(box.dot)],
      ComicDots.rising => [_halftoneRamp(box.dot)],
    },
    _color(fill),
  ].join(',');
  return switch (box.edge) {
    ComicEdge.none => {'background': paper},
    ComicEdge.panel => {'background': paper, ..._comicFrame(line, weight)},
    ComicEdge.control => {
      'background': paper,
      ..._comicLine(_color(line), weight),
      'border-radius': '2px',
    },
    ComicEdge.stamp => _comicStamp(fill, line, weight),
    ComicEdge.burst => {
      'background': _comicBurst(fill, line, size: 72, weight: weight),
      'border': '${_px(weight)} solid transparent',
      'background-origin': 'border-box',
    },
    ComicEdge.balloon => {
      'background': paper,
      ..._comicLine(_color(line), weight),
      'border-radius': a.ComicPrint.balloon.map(_px).join(' '),
    },
    ComicEdge.tail => {'background': _comicQuoteTail(fill, line, weight)},
  };
}

/// Values the static sheet reads, set at each theme boundary.
Map<String, String> _comicTokens(a.ThemePalette p) {
  final a.ComicPrint print = a.ComicPrint(p);
  final Map<String, String> frame = _comicFrame(print.line);
  return {
    '--comic-line': _color(print.line),
    '--comic-caption': _color(print.caption),
    '--comic-caption-ink': _color(print.captionInk),
    '--comic-hover': _color(print.hover),
    '--comic-held': _color(p.accentHover),
    '--comic-chosen': '${_halftoneRamp(print.dot)},${_color(print.tone)}',
    '--comic-chosen-hover':
        '${_halftoneRamp(print.dot)},${_color(print.hover)}',
    '--comic-paper': _color(p.card),
    '--comic-frame': frame['border-image']!,
    '--comic-box': _comicWidths(),
    '--comic-tail': _comicTail(p.card, print.line),
    '--comic-burst': _comicBurst(print.caption, print.line, size: 52),
  };
}
