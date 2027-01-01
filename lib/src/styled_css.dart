part of 'package:arcane_ui_jaspr/src/host.dart';

String _count(double value) =>
    value == value.roundToDouble() && value.abs() < 1e15
    ? '${value.toInt()}'
    : '$value';

/// A ratio in whole numbers where it has them. Safari rounds the height of an
/// image with a decimal one differently.
String _ratio(double value) {
  for (int part = 1; part <= 100; part++) {
    final int whole = (value * part).round();
    if (whole > 0 && whole / part == value) {
      return part == 1 ? '$whole' : '$whole/$part';
    }
  }
  return '$value';
}

/// Each of two values for its kind of page. The page empties the variable of
/// the other one, so just one of them is left. See [_duoRule].
String _duo(String light, String dark) =>
    light == dark ? light : 'var(--ab-day,$light)var(--ab-night,$dark)';

String _duoRule({required bool dark}) =>
    dark ? '--ab-day: ;--ab-night:initial;' : '--ab-day:initial;--ab-night: ;';

String _tone(a.Color color) {
  if (color is a.TextInk) return 'currentColor';
  if (color is a.DuoColor) {
    return _duo(_tone(color.lit(dark: false)), _tone(color.lit(dark: true)));
  }
  final int value = color.value;
  if (color is a.Tint) {
    return 'rgba(${value >> 16 & 0xff},${value >> 8 & 0xff},${value & 0xff},'
        '${_count(color.opacity)})';
  }
  final String rgb = (value & 0xffffff).toRadixString(16).padLeft(6, '0');
  final String alpha = (value >>> 24).toRadixString(16).padLeft(2, '0');
  final String hex = alpha == 'ff' ? rgb : '$rgb$alpha';
  final StringBuffer short = StringBuffer('#');
  for (int i = 0; i < hex.length; i += 2) {
    if (hex[i] != hex[i + 1]) return '#$hex';
    short.write(hex[i]);
  }
  return '$short';
}

/// A text in quotes that can end neither itself nor the style element.
String _quoted(String text) {
  final String safe = text.replaceAllMapped(
    RegExp(r'[\\"<\x00-\x1f]'),
    (match) => '\\${match[0]!.codeUnitAt(0).toRadixString(16)} ',
  );
  return '"$safe"';
}

/// The text of a piece, which a screen reader leaves out. A browser that does
/// not know how to do that keeps the first value.
String _sign(String text) {
  final String sign = _quoted(text);
  return text.isEmpty ? sign : '$sign;content:$sign / ""';
}

/// A name without quotes, such as that of a grid area.
String _word(String name) => name.replaceAllMapped(
  RegExp(r'^-?\d|[^\w-]'),
  (match) => [
    for (final int unit in match[0]!.codeUnits) '\\${unit.toRadixString(16)} ',
  ].join(),
);

const Set<String> _anyFont = {
  'serif',
  'sans-serif',
  'monospace',
  'cursive',
  'fantasy',
  'math',
  'emoji',
  'system-ui',
  'ui-serif',
  'ui-sans-serif',
  'ui-monospace',
  'ui-rounded',
  '-apple-system',
  'BlinkMacSystemFont',
};

String _time(Duration time) =>
    '${_count(time.inMicroseconds / Duration.microsecondsPerSecond)}s';

/// The four sides in the shortest form that a browser reads.
String _around(String top, String right, String bottom, String left) =>
    left != right
    ? '$top $right $bottom $left'
    : bottom != top
    ? '$top $right $bottom'
    : right != top
    ? '$top $right'
    : top;

Map<String, String> _sides(String name, a.Insets? insets) => switch (insets) {
  null => const {},
  a.Insets(
    :final a.Length top,
    :final a.Length right,
    :final a.Length bottom,
    :final a.Length left,
  ) =>
    {
      name: _around(top.css, right.css, bottom.css, left.css),
      ..._ends(name, insets),
    },
  _ => {
    '$name-top': ?insets.top?.css,
    '$name-right': ?insets.right?.css,
    '$name-bottom': ?insets.bottom?.css,
    '$name-left': ?insets.left?.css,
    ..._ends(name, insets),
  },
};

Map<String, String> _ends(String name, a.Insets insets) => {
  '$name-inline-start': ?insets.start?.css,
  '$name-inline-end': ?insets.end?.css,
};

String _rule(a.BoxLine line) => line.style == a.LineStyle.none
    ? 'none'
    : '${_dist(line.width)} ${line.style.name} ${_tone(line.color)}';

String _dist(double value) => value == 0 ? '0' : '${_count(value)}px';

Map<String, String> _borders(a.BoxLines? lines) {
  if (lines == null) return const {};
  final a.BoxLine? top = lines.top;
  if (top != null &&
      top == lines.right &&
      top == lines.bottom &&
      top == lines.left) {
    return {'border': _rule(top)};
  }
  return {
    if (top != null) 'border-top': _rule(top),
    if (lines.right case final a.BoxLine line) 'border-right': _rule(line),
    if (lines.bottom case final a.BoxLine line) 'border-bottom': _rule(line),
    if (lines.left case final a.BoxLine line) 'border-left': _rule(line),
  };
}

Map<String, String> _corners(a.BoxCorners? corners) => switch (corners) {
  null => const {},
  a.BoxCorners(
    :final a.Length topLeft,
    :final a.Length topRight,
    :final a.Length bottomRight,
    :final a.Length bottomLeft,
  ) =>
    {
      'border-radius': _around(
        topLeft.css,
        topRight.css,
        bottomRight.css,
        bottomLeft.css,
      ),
    },
  _ => {
    'border-top-left-radius': ?corners.topLeft?.css,
    'border-top-right-radius': ?corners.topRight?.css,
    'border-bottom-right-radius': ?corners.bottomRight?.css,
    'border-bottom-left-radius': ?corners.bottomLeft?.css,
  },
};

String _stops(List<a.ColorStop> stops) => [
  for (final a.ColorStop stop
      in stops.length == 1 ? [...stops, ...stops] : stops)
    [_tone(stop.color), ?stop.at?.css].join(' '),
].join(',');

String _picture(a.BoxFill fill) {
  switch (fill) {
    case a.LinearFill():
      final String angle = fill.degrees == 180
          ? ''
          : '${_count(fill.degrees)}deg,';
      return 'linear-gradient($angle${_stops(fill.stops)})';
    case a.RadialFill():
      const a.Length middle = a.Length.percent(50);
      final String shape = [
        if (fill.circle) 'circle',
        ?fill.width?.css,
        if (!fill.circle) ?fill.height?.css,
        if (fill.x != middle || fill.y != middle)
          'at ${fill.x.css} ${fill.y.css}',
      ].join(' ');
      return 'radial-gradient(${shape.isEmpty ? '' : '$shape,'}'
          '${_stops(fill.stops)})';
    case a.PictureFill():
      return _duo(
        'url(${_quoted(fill.source)})',
        'url(${_quoted(fill.dark ?? fill.source)})',
      );
    case a.DrawingFill():
      return _duo(
        'url(${_quoted(_drawn(fill, fill.color.lit(dark: false)))})',
        'url(${_quoted(_drawn(fill, fill.color.lit(dark: true)))})',
      );
  }
}

/// The address of a drawing, which is the drawing itself.
String _drawn(a.DrawingFill fill, a.Color color) {
  final String side = _count(fill.grid);
  final String paths = [
    for (final String path in fill.paths) "<path d='$path'/>",
  ].join();
  final String drawing =
      "<svg xmlns='http://www.w3.org/2000/svg' width='$side' height='$side' "
      "viewBox='0 0 $side $side' fill='none' stroke='${_tone(color)}' "
      "stroke-width='${_count(fill.stroke)}' stroke-linecap='round' "
      "stroke-linejoin='round'>$paths</svg>";
  return 'data:image/svg+xml,'
      '${drawing.replaceAll('%', '%25').replaceAll('#', '%23')}';
}

String _fillSize(a.FillPlace place) => switch (place.fit) {
  a.FillFit.contain => 'contain',
  a.FillFit.cover => 'cover',
  a.FillFit.sized when place.height == null => place.width?.css ?? 'auto',
  a.FillFit.sized => '${place.width?.css ?? 'auto'} ${place.height!.css}',
};

/// One value for each fill, or a single one when they all agree.
String _each(List<a.BoxFill> fills, String Function(a.FillPlace place) value) {
  final List<String> values = [
    for (final a.BoxFill fill in fills) value(fill.place),
  ];
  return values.toSet().length == 1 ? values.first : values.join(',');
}

Map<String, String> _fills(String name, List<a.BoxFill>? fills) {
  if (fills == null) return const {};
  if (fills.isEmpty) return {'$name-image': 'none'};
  return {
    '$name-image': fills.map(_picture).join(','),
    '$name-position': _each(fills, (place) => '${place.x.css} ${place.y.css}'),
    '$name-size': _each(fills, _fillSize),
    '$name-repeat': _each(
      fills,
      (place) => place.repeat ? 'repeat' : 'no-repeat',
    ),
  };
}

String _shade(a.Shade shade) => [
  if (shade.inset) 'inset',
  _dist(shade.x),
  _dist(shade.y),
  if (shade.blur != 0 || shade.spread != 0) _dist(shade.blur),
  if (shade.spread != 0) _dist(shade.spread),
  _tone(shade.color),
].join(' ');

String _textShade(a.Shade shade) =>
    '${_dist(shade.x)} ${_dist(shade.y)} ${_dist(shade.blur)} ${_tone(shade.color)}';

String _filter(a.BoxFilter filter) {
  final String parts = [
    if (filter.blur != 0) 'blur(${_dist(filter.blur)})',
    if (filter.brightness != 1) 'brightness(${_count(filter.brightness)})',
    if (filter.contrast != 1) 'contrast(${_count(filter.contrast)})',
    if (filter.grayscale != 0) 'grayscale(${_count(filter.grayscale)})',
    if (filter.saturation != 1) 'saturate(${_count(filter.saturation)})',
  ].join(' ');
  return parts.isEmpty ? 'none' : parts;
}

String _transform(a.BoxTransform transform) => switch (transform) {
  a.Shift(:final a.Length x, :final a.Length y) =>
    'translate(${x.css},${y.css})',
  a.Turn(:final double degrees) => 'rotate(${_count(degrees)}deg)',
  a.Zoom(:final double x, :final double y) =>
    x == y ? 'scale(${_count(x)})' : 'scale(${_count(x)},${_count(y)})',
};

String _clip(a.BoxClip clip) => switch (clip) {
  a.NoClip() => 'none',
  a.InsetClip(:final a.Insets edges) =>
    'inset(${_around(edges.top!.css, edges.right!.css, edges.bottom!.css, edges.left!.css)})',
  a.PolygonClip(:final List<a.Shift> points) =>
    'polygon(${[for (final a.Shift point in points) '${point.x.css} ${point.y.css}'].join(',')})',
};

/// [parts] in one line, or the word that a browser takes for none of them.
String _series(Iterable<String> parts, [String between = ',']) =>
    parts.isEmpty ? 'none' : parts.join(between);

String _change(a.BoxChange change, a.BoxTransition transition) => [
  change.css,
  _time(transition.duration),
  if (transition.curve != a.BoxCurve.ease) transition.curve.css,
  if (transition.delay != Duration.zero) _time(transition.delay),
].join(' ');

String _animation(a.BoxAnimation animation, String name) => [
  name,
  // An animation along the scroll position takes its length from the range.
  if (animation.entry == null) _time(animation.duration),
  if (animation.curve != a.BoxCurve.ease) animation.curve.css,
  if (animation.delay != Duration.zero) _time(animation.delay),
  if (animation.count != 1) '${animation.count ?? 'infinite'}',
  if (animation.alternates) 'alternate',
  if (animation.holdsStart || animation.holdsEnd)
    animation.holdsStart && animation.holdsEnd
        ? 'both'
        : animation.holdsStart
        ? 'backwards'
        : 'forwards',
].join(' ');

/// The declarations of [s], without those that need a rule of their own.
Map<String, String> _declare(a.BoxStyle s) => {
  'display': ?s.display?.css,
  if (s.maxLines case final int lines)
    if (lines > 0) ...{
      'display': '-webkit-box',
      '-webkit-box-orient': 'vertical',
      '-webkit-line-clamp': '$lines',
      'overflow': 'hidden',
    } else
      '-webkit-line-clamp': 'none',
  'flex-direction': ?s.direction?.css,
  if (s.wrap case final bool wraps) 'flex-wrap': wraps ? 'wrap' : 'nowrap',
  'align-items': ?s.align?.css,
  'justify-content': ?s.justify?.css,
  'align-content': ?s.alignContent?.css,
  'justify-items': ?s.justifyItems?.css,
  'align-self': ?s.alignSelf?.css,
  'justify-self': ?s.justifySelf?.css,
  if (s.rowGap != null && s.rowGap == s.columnGap)
    'gap': s.rowGap!.css
  else ...{
    'row-gap': ?s.rowGap?.css,
    'column-gap': ?s.columnGap?.css,
  },
  if (s.grow case final double share) 'flex-grow': _count(share),
  if (s.shrink case final double share) 'flex-shrink': _count(share),
  'flex-basis': ?s.basis?.css,
  if (s.order case final int order) 'order': '$order',
  if (s.columns case final List<a.Track> tracks)
    'grid-template-columns': _series(tracks.map((track) => track.css), ' '),
  if (s.rows case final List<a.Track> tracks)
    'grid-template-rows': _series(tracks.map((track) => track.css), ' '),
  if (s.areas case final List<String> rows)
    'grid-template-areas': _series(rows.map(_quoted), ' '),
  if (s.area case final String name) 'grid-area': _word(name),
  'grid-column': ?s.column?.css,
  'grid-row': ?s.row?.css,
  if (s.fillByColumn case final bool columns)
    'grid-auto-flow': columns ? 'column' : 'row',
  'grid-auto-columns': ?s.autoColumns?.css,
  'grid-auto-rows': ?s.autoRows?.css,
  if (s.newspaperColumns case final int count) 'column-count': '$count',
  if (s.keepWhole case final bool whole)
    'break-inside': whole ? 'avoid' : 'auto',
  if (s.position case final a.BoxPosition position)
    'position': position == a.BoxPosition.flow ? 'static' : position.name,
  'top': ?s.top?.css,
  'right': ?s.right?.css,
  'bottom': ?s.bottom?.css,
  'left': ?s.left?.css,
  'inset-inline-start': ?s.start?.css,
  'inset-inline-end': ?s.end?.css,
  if (s.layer case final int layer) 'z-index': '$layer',
  'width': ?s.width?.css,
  'height': ?s.height?.css,
  'min-width': ?s.minWidth?.css,
  'min-height': ?s.minHeight?.css,
  'max-width': ?s.maxWidth?.css,
  'max-height': ?s.maxHeight?.css,
  if (s.aspectRatio case final double ratio) 'aspect-ratio': _ratio(ratio),
  ..._sides('margin', s.margin),
  ..._sides('padding', s.padding),
  if (s.overflowX != null && s.overflowX == s.overflowY)
    'overflow': s.overflowX!.name
  else ...{
    'overflow-x': ?s.overflowX?.name,
    'overflow-y': ?s.overflowY?.name,
  },
  if (s.scrollbars case final bool shown)
    'scrollbar-width': shown ? 'auto' : 'none',
  if (s.holdsScrollX case final bool holds)
    'overscroll-behavior-x': holds ? 'contain' : 'auto',
  if (s.holdsScrollY case final bool holds)
    'overscroll-behavior-y': holds ? 'contain' : 'auto',
  if (s.anchorsScroll case final bool anchors)
    'overflow-anchor': anchors ? 'auto' : 'none',
  ..._sides('scroll-margin', s.scrollMargin),
  ..._sides('scroll-padding', s.scrollPadding),
  if (s.background case final a.Color color) 'background-color': _tone(color),
  ..._fills('background', s.fills),
  if (s.fills case final List<a.BoxFill> fills when fills.isNotEmpty)
    'background-attachment': _each(
      fills,
      (place) => place.pinned ? 'fixed' : 'scroll',
    ),
  'background-clip': ?s.groundReach?.css,
  ..._borders(s.border),
  ..._corners(s.corners),
  if (s.shadows case final List<a.Shade> shades)
    'box-shadow': _series(shades.map(_shade)),
  if (s.outline case final a.BoxLine line) 'outline': _rule(line),
  if (s.outlineGap case final double gap) 'outline-offset': _dist(gap),
  if (s.opacity case final double opacity) 'opacity': _count(opacity),
  if (s.visible case final bool visible)
    'visibility': visible ? 'visible' : 'hidden',
  if (s.filter case final a.BoxFilter filter) 'filter': _filter(filter),
  if (s.backdrop case final a.BoxFilter filter) ...{
    '-webkit-backdrop-filter': _filter(filter),
    'backdrop-filter': _filter(filter),
  },
  'mix-blend-mode': ?s.blend?.css,
  ..._fills('mask', s.mask),
  if (s.mask case final List<a.BoxFill> fills when fills.isNotEmpty)
    'mask-composite': fills.length > 1 ? 'intersect' : 'add',
  if (s.transform case final List<a.BoxTransform> steps)
    'transform': _series(steps.map(_transform), ' '),
  if (s.shift case final a.Shift shift)
    'translate': shift == const a.Shift()
        ? 'none'
        : '${shift.x.css} ${shift.y.css}',
  if (s.pivot case final a.Alignment pivot)
    'transform-origin': '${pivot.index % 3 * 50}% ${pivot.index ~/ 3 * 50}%',
  if (s.clipped case final bool clipped)
    'clip-path': clipped ? 'inset(50%)' : 'none',
  if (s.clip case final a.BoxClip clip) 'clip-path': _clip(clip),
  'object-fit': ?s.fit?.css,
  if (s.fitPoint case final a.Shift point)
    'object-position': '${point.x.css} ${point.y.css}',
  if (s.color case final a.Color color) 'color': _tone(color),
  if (s.fonts case final List<String> fonts)
    // Only the browser knows the family of its controls, and `revert` goes
    // back to it.
    'font-family': fonts.contains(a.BoxStyle.controlFont)
        ? 'revert'
        : [
            for (final String font in fonts)
              _anyFont.contains(font) ? font : _quoted(font),
          ].join(','),
  'font-size': ?s.fontSize?.css,
  if (s.weight case final int weight) 'font-weight': '$weight',
  'font-style': ?s.slant?.name,
  if (s.leading case final double lines) 'line-height': _count(lines),
  'line-height': ?s.lineHeight?.css,
  'letter-spacing': ?s.tracking?.css,
  if (s.tabularFigures case final bool tabular)
    'font-variant-numeric': tabular ? 'tabular-nums' : 'normal',
  if (s.textShadows case final List<a.Shade> shades)
    'text-shadow': _series(shades.map(_textShade)),
  'text-align': ?s.textAlign?.name,
  'text-transform': ?s.textTransform?.name,
  // It also sets whether lines wrap at all, so white-space follows it.
  if (s.lineFilling case final a.LineFilling filling)
    'text-wrap': filling == a.LineFilling.greedy ? 'wrap' : filling.name,
  if (s.whiteSpace case final a.WhiteSpace space)
    'white-space': switch (space) {
      a.WhiteSpace.preWrap => 'pre-wrap',
      a.WhiteSpace.preLine => 'pre-line',
      a.WhiteSpace.breakSpaces => 'break-spaces',
      _ => space.name,
    },
  if (s.wordBreaking case final a.WordBreaking breaking)
    'overflow-wrap': breaking == a.WordBreaking.breakWord
        ? 'break-word'
        : breaking.name,
  if (s.ellipsis case final bool dots)
    'text-overflow': dots ? 'ellipsis' : 'clip',
  if (s.decoration case final a.TextDecoration line)
    'text-decoration-line': line == a.TextDecoration.lineThrough
        ? 'line-through'
        : line.name,
  if (s.decorationColor case final a.Color color)
    'text-decoration-color': _tone(color),
  'text-underline-offset': ?s.decorationGap?.css,
  if (s.decorationWidth case final double width)
    'text-decoration-thickness': _dist(width),
  'vertical-align': ?s.lineSeat?.css,
  if (s.cursor case final a.BoxCursor cursor)
    'cursor': switch (cursor) {
      a.BoxCursor.normal => 'default',
      a.BoxCursor.notAllowed => 'not-allowed',
      a.BoxCursor.zoomIn => 'zoom-in',
      a.BoxCursor.zoomOut => 'zoom-out',
      a.BoxCursor.resizeColumn => 'col-resize',
      a.BoxCursor.resizeRow => 'row-resize',
      a.BoxCursor.resizeFalling => 'nwse-resize',
      a.BoxCursor.resizeRising => 'nesw-resize',
      _ => cursor.name,
    },
  if (s.textPicking case final a.TextPicking picking) ...{
    '-webkit-user-select': picking.name,
    'user-select': picking.name,
  },
  if (s.catchesPointer case final bool catches)
    'pointer-events': catches ? 'auto' : 'none',
  if (s.keepsColors case final bool keeps)
    'forced-color-adjust': keeps ? 'none' : 'auto',
  if (s.touchPanning case final a.TouchPanning panning)
    'touch-action': switch (panning) {
      a.TouchPanning.vertical => 'pan-y pinch-zoom',
      a.TouchPanning.horizontal => 'pan-x pinch-zoom',
      _ => panning.name,
    },
  if (s.transitions case final List<a.BoxTransition> transitions)
    'transition': _series([
      for (final a.BoxTransition transition in transitions)
        for (final a.BoxChange change in transition.of)
          _change(change, transition),
    ]),
  if (s.container case final String name)
    'container':
        '${name.isEmpty ? 'none' : _word(name)} / '
        '${s.containsHeight ?? false ? 'size' : 'inline-size'}'
  else if (s.containsHeight case final bool tall)
    'container-type': tall ? 'size' : 'inline-size',
  if (s.marker case final a.BoxMarker marker)
    '--ab-mark': marker == a.BoxMarker.number ? 'decimal' : marker.name,
  if (s.markerColor case final a.Color color) '--ab-mark-ink': _tone(color),
  'border-collapse': ?s.tableLines?.name,
  if (s.fixedColumns case final bool fixed)
    'table-layout': fixed ? 'fixed' : 'auto',
};
