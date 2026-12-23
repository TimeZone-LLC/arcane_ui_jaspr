part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _flexiCards(a.FlexiCardRun run, a.ArcaneTheme theme, _Host host) {
  final group = run.group;
  final bool ascii = theme.controls.buttonStyle == a.ButtonStyleId.ascii;
  // CSS leaves free space unused when the flex weights of a wrapped line
  // sum to less than one. Normalize all weights by the same factor.
  final unit = math.min(
    1.0,
    math.min(group.expandedFlex, group.collapsedFlex * .8),
  );
  final CardFace? sheet =
      theme.controls.buttonStyle == a.ButtonStyleId.minimalism &&
          theme.colors.roles != null
      ? CardFace(theme)
      : null;
  final int pace = group.pace(theme);
  final motion = !_grouped(theme) && pace > 0;
  final timing = '${pace}ms cubic-bezier(.4,0,.2,1)';
  final a.ComicPrint? print = a.ComicPrint.of(theme);
  h.Component tile(int i) {
    final selected = run.active == i;
    final item = group.items[i];
    final width = group.widthLock(selected);
    final height = group.heightLock(selected);
    final frame = run.frame(theme, i);
    final bool classic = _grouped(theme);
    return _el(
      'div',
      key: item.key == null ? null : h.ValueKey(item.key),
      attrs: {'data-flexi-card': '$i', if (selected) 'data-active': ''},
      css: {
        'box-sizing': 'border-box',
        'display': 'flex',
        'flex-direction': 'column',
        'min-width': 'min(100%, ${_px(group.minCardWidth)})',
        'max-width': '100%',
        'flex':
            '${group.weight(i, run.active) / unit} 0 ${_px(width ?? group.minCardWidth)}',
        if (height != null) ...{'height': _px(height), 'overflow-y': 'auto'},
        'overflow-wrap': 'anywhere',
        if (ascii)
          ..._cellPanel(
            paper: _color(theme.colors.surface),
            line: _color(frame.edge),
            rule: selected ? _Rule.twin : _Rule.single,
            corner: selected ? _Corner.square : _Corner.round,
          )
        else if (classic) ...{
          'background': _color(
            selected ? CardFace(theme).hoverBackground : theme.colors.surface,
          ),
          'box-shadow': run.pinned == i ? _pressed : _raised,
        } else if (print != null) ...{
          'background': selected
              ? 'var(--comic-chosen)'
              : _color(theme.colors.surface),
          ..._comicFrame(print.line),
        } else ...{
          'background': _color(theme.colors.surface),
          if (sheet != null) ...{
            ..._edges(sheet.panelBorder(sheet.edge)),
            'box-shadow':
                'inset 0 ${selected ? '-3px' : '0'} ${_color(sheet.palette.foreground)}',
          } else
            'border': '${_px(frame.border)} solid ${_color(frame.edge)}',
          'border-radius': _px(theme.radius),
          if (frame.depth > 0) 'box-shadow': _slab(frame.edge, frame.depth),
        },
        if (group.scaleHeight && selected && !theme.reducedMotion)
          'transform': 'scaleY(${group.heightScaleFactor})',
        if (motion)
          'transition':
              'flex-grow $timing, flex-basis $timing, height $timing, transform $timing, border-color $timing, box-shadow $timing',
      },
      events: {
        'pointerenter': (event) {
          if ((event as web.PointerEvent).pointerType == 'mouse') {
            run.hover(i, true);
          }
        },
        'pointerleave': (_) => run.hover(i, false),
        'focusin': (_) => run.focus(i, true),
        'focusout': (event) {
          final next = browser.relatedFocus(event as web.FocusEvent);
          if (next == null ||
              !(event.currentTarget as web.Element).contains(next)) {
            run.focus(i, false);
          }
        },
        'keydown': (event) {
          if ((event as web.KeyboardEvent).key == 'Escape' &&
              run.active != null &&
              !event.defaultPrevented) {
            event.stopPropagation();
            run.dismiss();
          }
        },
      },
      children: [
        host.render(
          run.content(
            i,
            padding: ascii
                ? 10
                : _isStudio(theme)
                ? Skin(theme).denseInset
                : 20,
          ),
        ),
      ],
    );
  }

  return _el(
    'div',
    css: {
      'display': 'flex',
      'flex-wrap': 'wrap',
      'align-items': 'stretch',
      'min-width': '0',
      'gap': _px(group.gap),
    },
    children: [for (var i = 0; i < group.items.length; i++) tile(i)],
  );
}
