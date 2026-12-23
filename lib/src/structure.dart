part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _skeleton(a.ArcaneSkeleton item, a.ArcaneTheme theme) {
  final width = item.fixedWidth;
  final style = theme.controls.buttonStyle;
  final ascii = style == a.ButtonStyleId.ascii;
  final classic = style == a.ButtonStyleId.win95 && theme.colors.roles != null;
  final a.ComicPrint? print = a.ComicPrint.of(theme);
  final color = _color(item.surface(theme));
  final book =
      style == a.ButtonStyleId.knowledgeBase && theme.colors.roles != null;
  final pulse = item.pulse(theme);
  final animation = pulse == null ? null : 'arcane-pulse';
  final motion = <String, String>{
    if (pulse != null) ...{
      '--skeleton-from': '${pulse.start}',
      '--skeleton-to': '${pulse.end}',
      'animation-duration': '${pulse.milliseconds}ms',
      'animation-direction': 'alternate',
      if (pulse.steps > 0)
        'animation-timing-function': 'steps(${pulse.steps})'
      else if (style == a.ButtonStyleId.shadcn)
        'animation-timing-function': 'cubic-bezier(.4,0,.6,1)',
    },
  };
  final attrs = {'aria-hidden': 'true', 'data-skeleton': item.shape.name};
  final size = {
    'flex': 'none',
    'align-self': 'start',
    'max-width': '100%',
    'width': width == null ? '${100 * (item.widthFactor ?? 1)}%' : _px(width),
    if (item.circle) 'aspect-ratio': '1' else 'height': _px(item.extent),
    'border-radius': _px(item.radius(theme)),
  };
  if (ascii) {
    // Animate the inline glyphs before the surrounding box clips the text.
    return _el(
      'div',
      attrs: attrs,
      css: {
        ...size,
        'position': 'relative',
        'color': color,
        'font': '16px/1 $_artFont',
        'word-break': 'break-all',
        'overflow': 'hidden',
      },
      children: [
        _motionElement(
          'span',
          animation: animation,
          css: motion,
          children: [h.Component.text('░░▒▒▓▓▒▒' * 9)],
        ),
      ],
    );
  }
  return _motionElement(
    'div',
    animation: animation,
    attrs: attrs,
    css: {
      ...size,
      ...motion,
      if (classic) ...{
        'background': _dither,
        'box-shadow': _pane,
      } else ...{
        'background': print == null
            ? color
            : '${_halftone(print.grain, radius: 1)},$color',
        if (book)
          'box-shadow':
              'inset 0 ${item.circle ? '0 0 1px' : '-1px'} ${_color(theme.colors.roles!.input)}',
        // The gaps keep a tint so that a circle stays round at its sides.
        if (style == a.ButtonStyleId.minimalism)
          'background-image':
              'repeating-linear-gradient(90deg,transparent 0 6px,'
              'color-mix(in srgb,$color 45%,${_color(theme.colors.background)}) 6px 8px)',
        if (style == a.ButtonStyleId.neubrutalism) ...{
          'box-sizing': 'border-box',
          'border': '3px solid ${_color(theme.borderColor)}',
          'opacity': '${item.restingOpacity(theme)}',
        },
      },
    },
  );
}

h.Component _separator(
  a.ArcaneSeparator item,
  a.ArcaneTheme theme,
  _Host host,
) {
  final vertical = item.vertical;
  final style = item.labelStyle(theme);
  final id = theme.controls.buttonStyle;
  final terminal = id == a.ButtonStyleId.ascii;
  final cardRule = terminal && item is a.CardRule;
  final classic = id == a.ButtonStyleId.win95;
  final palette = theme.colors.roles;
  final inset =
      classic && palette != null && !item.dashed && item.color == null;
  const shade = 'var(--edge-shade)', highlight = 'var(--edge-high)';
  final ink = _color(item.ruleColor(theme));
  final size = _px(item.ruleWidth(theme));
  final gap = _px(item.margin ?? 0);
  final caption = item.caption;
  final icon = item.icon;
  final ornament = item.ornament(theme);
  final name = item.semantics;
  final line = ornament > 0
      ? 'linear-gradient(to right,$ink calc(50% - ${_px(ornament + 4)}),transparent 0 calc(50% + ${_px(ornament + 4)}),$ink 0)'
      : item.dashed
      ? 'repeating-linear-gradient(to ${vertical ? "bottom" : "right"},$ink 0 4px,transparent 4px 8px)'
      : ink;
  final middle = !vertical && (icon != null || (caption?.isNotEmpty ?? false));
  // A border rounds to the same whole pixels wherever the rule lands.
  final ruled = terminal && !item.dashed;
  final groove = vertical
      ? 'inset 1px 0 $shade, inset 2px 0 $highlight'
      : 'inset 0 1px $shade, inset 0 2px $highlight';
  h.Component side() => _el(
    'span',
    attrs: {'aria-hidden': 'true'},
    css: {
      'display': 'block',
      'flex': '1',
      if (ruled)
        'border-block-start': '$size solid $ink'
      else if (inset) ...{
        'height': '2px',
        'box-shadow': groove,
      } else ...{
        'height': size,
        'background': line,
      },
    },
  );
  return _el(
    'div',
    attrs: {
      'data-separator': item.variant.name,
      if (ornament > 0) 'data-lozenge': '',
      if (item.decorative)
        'role': 'none'
      else ...{
        'role': 'separator',
        'aria-orientation': item.orientation.name,
        'aria-label': ?name,
      },
    },
    css: {
      'flex': 'none',
      'margin': vertical
          ? '0 $gap'
          : cardRule
          ? '0 ${_px(.5 - _cellWidth / 2)}'
          : '$gap 0',
      if (ornament > 0) ...{
        'position': 'relative',
        'color': ink,
        '--lozenge': _px(ornament),
      },
      if (!middle)
        if (ruled)
          (vertical ? 'border-inline-start' : 'border-block-start'):
              '$size solid $ink'
        else if (inset)
          'box-shadow': groove
        else
          'background': line,
      if (vertical) ...{
        if (!ruled) 'width': inset ? '2px' : size,
        if (item.height != null)
          'height': _px(item.height!)
        else ...{
          'align-self': 'stretch',
          'min-height': '20px',
        },
      } else ...{
        if (!cardRule) 'width': '100%',
        if (!middle) ...{
          if (!ruled) 'height': inset ? '2px' : size,
        } else ...{
          'display': 'flex',
          'align-items': 'center',
          'gap': _px(item.labelGap(theme)),
          'text-align': 'center',
          'color': _color(theme.colors.muted),
        },
      },
    },
    children: [
      if (middle) ...[
        side(),
        if (icon != null) host.render(icon),
        if (caption != null && caption.isNotEmpty)
          _el(
            'span',
            css: {
              'max-width': '60%',
              if (style != null) ..._textStyle(style),
              if (classic) 'line-height': '1.25rem',
            },
            children: [h.Component.text(caption)],
          ),
        side(),
      ],
    ],
  );
}
