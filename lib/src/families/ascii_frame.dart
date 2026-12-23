part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// How the strokes of a character frame run.
enum _Rule { single, dashed, twin, heavy }

/// The cell where two strokes of a frame meet.
enum _Corner { round, square, plus }

/// A sign set into the top rule of a frame, three cells from its corner.
enum _Mark {
  star(
    '<path stroke="none" fill="#000" '
    'd="M33 3Q33.6 7.6 38.2 8.25 33.6 8.9 33 13.5 32.4 8.9 27.8 8.25 32.4 7.6 33 3Z"/>',
  ),
  spark(
    '<path stroke-width="1" '
    'd="M33 3.5Q33.8 7.4 37.7 8.25 33.8 9.1 33 13 32.2 9.1 28.3 8.25 32.2 7.4 33 3.5Z"/>',
  ),
  alert('<path stroke-width="2" d="M33 2.75V9.5M33 11.5V13.5"/>'),
  cross('<path d="M29.5 4.75l7 7M36.5 4.75l-7 7"/>'),
  equal('<path d="M28.5 6.25h9M28.5 10.25h9"/>'),
  caption(
    '<path d="M20 4.5V12M46 4.5V12"/>'
    '<path stroke="none" fill="#000" d="M33 3.25l5 5-5 5-5-5z"/>',
  ),

  /// Hangs from the unbroken rule over the first letter of a field.
  tick('<path d="M24.75 8.25v5"/>', cut: false);

  const _Mark(this.art, {this.cut = true});
  final String art;

  /// Whether the rule breaks off on either side of the sign.
  final bool cut;
}

/// Inset of a frame on each side: one cell of the character grid.
const double _cellWidth = 10, _cellHeight = 16;

/// A frame of box characters as an image of any size. Each stroke runs through
/// the middle of its cell, so corners, sides and marks always meet, which text
/// cannot promise once its size or its container changes. [brackets] leaves
/// only the two ends, as around a field that opens a list, and a short run of
/// the top rule where a mark needs one to sit in.
String _cellFrame({
  _Corner corner = _Corner.round,
  _Rule rule = _Rule.single,
  _Mark? mark,
  bool brackets = false,
  bool shaded = false,
  String color = '#000',
  String? markColor,
}) {
  String box(double x, double y, [String extra = '']) =>
      '<rect style="x:${x}px;y:${y}px;width:calc(100% - ${x * 2}px);'
      'height:calc(100% - ${y * 2}px);'
      'rx:${corner == _Corner.round ? 4 : 0}px" $extra/>';
  final String sides = switch (rule) {
    _Rule.single => box(4.75, 8.25),
    _Rule.dashed => box(4.75, 8.25, 'stroke-dasharray="2.2 1"'),
    _Rule.twin => '${box(3.25, 6.75)}${box(6.25, 9.75)}',
    _Rule.heavy => box(5, 8.5, 'stroke-width="3"'),
  };
  final String crosses = corner != _Corner.plus
      ? ''
      : [
          for (final (String at, double dx, double dy) in const [
            ('', 0, 0),
            ('x="100%"', -9.5, 0),
            ('y="100%"', 0, -16.5),
            ('x="100%" y="100%"', -9.5, -16.5),
          ])
            '<svg $at overflow="visible"><path transform="translate($dx $dy)" '
                'd="M0 8.25H9.5M4.75 3.5V13"/></svg>',
        ].join();
  // The far sides of a raised frame are ruled twice.
  final String shade = !shaded
      ? ''
      : '<g fill="$color" stroke="none" opacity=".55">'
            '<rect style="x:calc(100% - 2.5px);y:12px;height:calc(100% - 16.5px)" width="1.5"/>'
            '<rect style="x:9px;y:calc(100% - 6px);width:calc(100% - 10px)" height="1.5"/></g>';
  final String? opening = brackets
      ? '<rect width="12" height="100%"/>'
            '<rect style="x:calc(100% - 12px)" width="12" height="100%"/>'
            '${mark == null ? '' : '<path d="M0 0H20V12H0ZM46 0H60V12H46Z"/>'}'
      : mark?.cut != true
      ? null
      : '<path clip-rule="evenodd" d="M0 0H9999V99999H0ZM20 0V16H46V0Z"/>';
  return _image(
    '<svg xmlns="http://www.w3.org/2000/svg" width="100%" height="100%">'
    '<g fill="none" stroke="$color" stroke-width="1.5">'
    '${opening == null ? sides : '<clipPath id="g">$opening</clipPath><g clip-path="url(#g)">$sides</g>'}'
    '$crosses$shade${mark?.art.replaceAll('#000', markColor ?? color) ?? ''}</g></svg>',
  );
}

String _cellMask(String image) => '$image 0 0/100% 100% no-repeat';

/// A surface that can scroll keeps its frame in the border, clear of the rows.
Map<String, String> _cellPanel({
  required String paper,
  required String line,
  _Corner corner = _Corner.round,
  _Rule rule = _Rule.single,
  _Mark? mark,
  String? markColor,
}) => {
  'border': '${_px(_cellHeight)} solid transparent',
  'border-inline-width': _px(_cellWidth),
  'border-radius': '0',
  'box-shadow': 'none',
  'background':
      '${_cellFrame(corner: corner, rule: rule, mark: mark, color: line, markColor: markColor)} '
      '0 0/100% 100% no-repeat border-box,$paper border-box',
};

/// A frame laid over its parent in the parent's own text color.
h.Component _cellOverlay([Map<String, String> css = const {}]) => _el(
  'span',
  attrs: {'aria-hidden': 'true', 'data-ascii-frame': ''},
  css: css,
);

/// The sides of a dotted frame outside this family, typed as characters.
h.Component _frameEdges() => _el(
  'span',
  attrs: {'aria-hidden': 'true', 'data-frame-edges': ''},
  children: [
    for (final String side in const ['top', 'bottom', 'left', 'right'])
      _el('span', attrs: {'data-edge': side}),
  ],
);

final String _asciiFrameCss =
    '''
.arcane-ui[data-page-bar^=ascii]{
  --cells:${_cellMask(_cellFrame())};
  --cells-square:${_cellMask(_cellFrame(corner: _Corner.square))};
  --cells-dashed:${_cellMask(_cellFrame(rule: _Rule.dashed))};
  --cells-plus:${_cellMask(_cellFrame(corner: _Corner.plus))};
  --cells-twin:${_cellMask(_cellFrame(corner: _Corner.square, rule: _Rule.twin))};
  --cells-ends:${_cellMask(_cellFrame(corner: _Corner.square, brackets: true))}
}
.arcane-ui [data-ascii-frame]{
  position:absolute;inset:0;pointer-events:none;
  background:currentColor;mask:var(--frame,var(--cells))
}
.arcane-ui [data-ascii-frame]:dir(rtl){scale:-1 1}
.arcane-ui [data-frame-edges]{
  --across:"${'┄' * 360}";--down:"${'┊' * 360}";
  position:absolute;inset:0;overflow:hidden;pointer-events:none;user-select:none;
  font:400 16px/1 var(--font-art);letter-spacing:0;direction:ltr;text-align:left;white-space:pre;
  color:color-mix(in srgb,var(--frame-primary) 56%,transparent)
}
.arcane-ui [data-edge]{position:absolute;display:block;overflow:hidden}
.arcane-ui :is([data-edge=top],[data-edge=bottom]){inset-inline:0;height:1em}
.arcane-ui [data-edge=top]{top:0}
.arcane-ui [data-edge=bottom]{bottom:0}
.arcane-ui :is([data-edge=top],[data-edge=bottom])::before{display:block;margin-right:1ch;overflow:hidden}
.arcane-ui [data-edge=top]::before{content:"╭── ✧ " var(--across)}
.arcane-ui [data-edge=bottom]::before{content:"╰── +" var(--across)}
.arcane-ui :is([data-edge=top],[data-edge=bottom])::after{position:absolute;right:0;top:0}
.arcane-ui [data-edge=top]::after{content:"╮"}
.arcane-ui [data-edge=bottom]::after{content:"╯"}
.arcane-ui :is([data-edge=left],[data-edge=right]){top:1em;bottom:1em;width:1ch;white-space:normal;word-break:break-all}
.arcane-ui [data-edge=left]{left:0}
.arcane-ui [data-edge=right]{right:0}
.arcane-ui :is([data-edge=left],[data-edge=right])::before{content:var(--down)}
@media (forced-colors:active){
  .arcane-ui [data-ascii-frame]{forced-color-adjust:none;background:CanvasText}
}
''';
