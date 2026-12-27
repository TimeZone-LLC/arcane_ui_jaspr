part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _themedAlert(
  a.AlertBody body,
  AlertFace f,
  h.Component Function(a.Widget) render,
) {
  final alert = body.alert;
  final symbol = f.symbol;
  final String side = _markSize(f.markSize, f.theme);
  return _el(
    'div',
    attrs: {
      'data-alert': alert.variant.name,
      if (f.margin > 0 && alert.mark != null) 'data-alert-margin': '',
    },
    css: {
      'position': 'relative',
      if (f.raisedLine) ...{
        'display': 'flex',
        'flex-wrap': 'wrap',
        'justify-content': 'flex-end',
        'align-items': 'center',
        if (f.shadcn) 'box-shadow': _shadcnShadow(f.dark),
      } else
        'display': 'grid',
      'gap': '10px',
      'box-sizing': 'border-box',
      'width': '100%',
      'min-width': '0',
      'padding': '${_px(f.y)} ${_px(f.x)}',
      'color': _color(f.bodyInk),
      'background': _color(f.fill),
      if (f.ascii) '--alert-tone': _color(f.border),
      if (f.margin > 0 && alert.mark != null) ...{
        'padding-inline-start': _px(f.margin + f.gap),
        '--alert-margin': _px(f.margin),
        '--alert-fill': _color(f.marginFill),
        '--alert-rule': '${_px(f.stroke)} solid ${_color(f.marginRule)}',
      },
      'font-family': _family(f.font),
      'font-size': _rem(f.bodySize),
      'font-weight': '${f.bodyWeight}',
      'line-height': '${f.bodyHeight}',
      'letter-spacing': 'normal',
      if (f.comic)
        ..._comicFrame(f.border, f.stroke)
      else if (f.stroke > 0)
        (f.ruled ? 'border-block' : 'border'):
            '${_px(f.stroke)} solid ${_color(f.border)}',
      'border-radius': _px(f.radius),
      if (f.shadow > 0) 'box-shadow': _slab(f.outlineInk, f.shadow),
      if (f.raised) 'box-shadow': _raised,
    },
    children: [
      if (f.ascii) _cellOverlay(),
      _el(
        'div',
        attrs: {
          'role': alert.urgent ? 'alert' : 'status',
          'aria-atomic': 'true',
        },
        css: {
          'display': 'flex',
          'gap': _px(f.gap),
          'align-items': 'flex-start',
          if (alert.child == null) 'flex-wrap': 'wrap',
          'min-width': '0',
          // The actions go under the words before those have too little room.
          if (f.raisedLine)
            'flex':
                '1 1 ${alert.mark == null ? '6em' : 'calc($side + ${_px(f.gap)} + 6em)'}',
        },
        children: [
          if (alert.mark != null)
            _el(
              'span',
              attrs: {'aria-hidden': 'true'},
              css: {
                'display': f.brutal ? 'flex' : 'grid',
                if (f.brutal) 'justify-content': 'center',
                'place-items': 'center',
                'flex': 'none',
                'box-sizing': 'border-box',
                'margin-top': _markSize(f.markTop, f.theme),
                'color': _color(f.markInk),
                if (f.margin > 0) ...{
                  'position': 'absolute',
                  'inset-inline-start': _px((f.margin - f.markSize) / 2),
                },
                'font-size': f.brutal
                    ? '14px'
                    : f.comic
                    ? '18px'
                    : '16px',
                if (f.comic) 'font-family': _family(f.titleFont),
                'font-weight': f.bold
                    ? '900'
                    : f.ascii
                    ? '700'
                    : '400',
                'line-height': '${f.markLineHeight}',
                if (!f.ascii) ...{'width': side, 'height': side},
                if (f.comic)
                  'background': _comicBurst(f.markFill, f.border)
                else if (f.brutal) ...{
                  'background': _color(f.markFill),
                  'border': '3px solid ${_color(f.keyInk(f.markFill))}',
                },
              },
              children: [
                symbol == null ? render(f.glyph) : h.Component.text(symbol),
              ],
            ),
          _el(
            'div',
            css: {
              'min-width': '0',
              if (alert.child == null) ..._besideMark('6em') else 'flex': '1',
              'overflow-wrap': 'anywhere',
              // One line sits beside the middle of the burst.
              if (f.comic) 'align-self': 'center',
            },
            children: [
              if (alert.title != null)
                _el(
                  'strong',
                  css: {
                    'display': 'block',
                    'margin-bottom': _px(f.titleGap),
                    'font-size': _rem(f.titleSize),
                    'font-weight': '${f.titleWeight}',
                    'line-height': '${f.titleHeight}',
                    'color': _color(f.titleInk),
                    'letter-spacing': _px(f.tracking),
                    'font-family': _family(f.titleFont),
                  },
                  children: [h.Component.text(alert.title!)],
                ),
              if (alert.message != null)
                _el('div', children: [h.Component.text(alert.message!)]),
              if (alert.child != null) render(alert.child!),
            ],
          ),
        ],
      ),
      if (f.raisedLine) ...[
        if (body.inlineActions.isNotEmpty)
          _el(
            'div',
            css: {
              'display': 'flex',
              'align-items': 'center',
              'gap': '10px',
              'max-width': '100%',
            },
            children: [
              for (final a.Widget action in body.inlineActions) render(action),
            ],
          ),
      ] else if (body.actions.isNotEmpty)
        _el(
          'div',
          css: {
            if (f.actionInset > 0)
              'padding-inline-start': 'calc($side + ${_px(f.gap)})',
          },
          children: [
            render(a.Wrap(spacing: 8, runSpacing: 8, children: body.actions)),
          ],
        ),
    ],
  );
}
