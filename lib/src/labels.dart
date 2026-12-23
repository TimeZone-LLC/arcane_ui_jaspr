part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _labelCss(LabelFace f) => {
  'display': 'inline-flex',
  'align-items': 'center',
  'justify-content': 'center',
  'box-sizing': 'border-box',
  'width': 'fit-content',
  'max-width': '100%',
  'min-width': _px(f.minWidth),
  'min-height': _px(f.minHeight),
  'font-family': _family(f.font),
  'font-size': _rem(f.size),
  'font-weight': '${f.weight}',
  'line-height': '${f.lineHeight}',
  'letter-spacing': _px(f.tracking),
  'gap': _px(f.gap),
  'padding': '${_px(f.y)} ${_px(f.x)}',
  'background': _color(f.fill),
  'color': _color(f.ink),
  'border': f.stroke == 0
      ? 'none'
      : '${_px(f.stroke)} solid ${_color(f.border)}',
  'border-radius': _px(f.radius),
  if (f.uppercase) 'text-transform': 'uppercase',
  // A keycap has a deep lower edge. A hairline stays inside its frame.
  if (f.base > 1)
    'border-bottom-width': _px(f.stroke + f.base)
  else if (f.base > 0)
    'box-shadow': 'inset 0 -${_px(f.base)} ${_color(f.border)}',
  if (f.stamp) ..._comicStamp(f.fill, f.border, f.stroke),
  if (f.shadow > 0) 'box-shadow': _slab(f.shadowInk, f.shadow),
  if (f.bevel case final Bevel bevel?)
    'box-shadow': switch (bevel) {
      Bevel.raised => _raised,
      Bevel.well => _well,
      Bevel.band => _band,
      Bevel.pane => _pane,
    },
};

h.Component _labelMark(LabelFace face, String mark) => _el(
  'span',
  attrs: {'aria-hidden': 'true'},
  css: {'color': _color(face.mark)},
  children: [h.Component.text(mark)],
);

h.Component _themedBadge(
  a.ArcaneStatusBadge badge,
  LabelFace face,
  a.ArcaneTheme theme,
  h.Component Function(a.Widget) render,
) {
  return _el(
    'span',
    attrs: {'data-badge': badge.variant.name},
    css: {
      ..._labelCss(face),
      if (_isStudio(theme)) 'font-variant-numeric': 'tabular-nums',
    },
    children: [
      if (badge.icon case final a.ArcaneGlyph glyph?)
        // A ShadCN badge sets the size of its icon, whatever the caller picked.
        _glyph(
          theme.controls.buttonStyle == a.ButtonStyleId.shadcn
              ? glyph.sized(a.IconSize.md)
              : glyph,
          theme,
          fit: face.glyph,
        )
      else if (badge.icon != null)
        render(badge.icon!)
      else if (badge.hasDot)
        if (face.symbol != null)
          _labelMark(face, face.symbol!)
        else if (face.shape == LabelMark.pixels)
          _pixelMark(
            PixelArt.dot,
            cell: face.diameter / PixelArt.dot.columns,
            ink: face.mark,
          )
        else
          _el(
            'span',
            attrs: {'aria-hidden': 'true'},
            css: {
              'width': _px(face.diameter),
              'height': _px(face.diameter),
              'box-sizing': 'border-box',
              'flex': 'none',
              if (face.shape == LabelMark.diamond)
                'rotate': '45deg'
              else if (face.shape != LabelMark.square)
                'border-radius': '50%',
              'background': _color(face.mark),
              if (face.dotStroke > 0)
                'border': '${_px(face.dotStroke)} solid ${_color(face.border)}',
            },
          ),
      if (face.bracketed) _labelMark(face, '['),
      _el('span', children: [h.Component.text(badge.label)]),
      if (face.bracketed) _labelMark(face, ']'),
    ],
  );
}

h.Component _themedShortcut(a.ArcaneKbd shortcut, LabelFace face) {
  return _el(
    'span',
    attrs: {'role': 'group', 'aria-label': shortcut.label},
    css: {
      // Keep the parent's inline baseline from adding space below the keys.
      'display': 'flex',
      'width': 'fit-content',
      'max-width': '100%',
      'flex-wrap': 'wrap',
      'align-items': 'center',
      'gap': '6px ${_px(face.gap)}',
      'overflow-wrap': 'anywhere',
    },
    children: [
      for (final (i, key) in shortcut.parts.indexed) ...[
        if (i > 0 && shortcut.separator.isNotEmpty)
          _el(
            'span',
            attrs: {'aria-hidden': 'true'},
            css: {
              'color': _color(face.palette.mutedForeground),
              'font-size': _rem(face.separatorSize),
              'line-height': '${face.separatorHeight}',
              'font-weight': '400',
            },
            children: [h.Component.text(shortcut.separator)],
          ),
        _el(
          'kbd',
          attrs: {'aria-hidden': 'true'},
          css: {..._labelCss(face), if (face.bracketed) 'gap': '.5ch'},
          children: [
            if (face.bracketed) _labelMark(face, '['),
            h.Component.text(key),
            if (face.bracketed) _labelMark(face, ']'),
          ],
        ),
      ],
    ],
  );
}
