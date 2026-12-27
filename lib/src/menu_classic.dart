part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

_MenuSkin _classicMenuSkin(
  a.ArcaneTheme theme, {
  required bool bar,
  required bool contextual,
}) {
  final ascii = theme.controls.buttonStyle == a.ButtonStyleId.ascii;
  final minimum = ascii
      ? 200
      : bar
      ? 180
      : 160;
  final p = theme.colors.roles!;
  final ink = _color(p.popoverForeground);

  return _MenuSkin(
    panel: {
      'width': 'max-content',
      'min-width': 'min(${minimum}px, calc(100vw - 16px))',
      'max-width': 'calc(100vw - 16px)',
      'padding': ascii ? '0' : '3px',
      'border': 'none',
      'border-radius': '0',
      'background': _color(p.popover),
      if (ascii)
        ..._cellPanel(
          paper: _color(p.background),
          line: _color(p.border),
          mark: _Mark.star,
          markColor: _color(p.warning),
        ),
      'color': ink,
      'font-family': ascii ? _artFont : 'var(--font-sans)',
      'font-size': ascii ? '1rem' : '.875rem',
      'font-weight': '400',
      'line-height': ascii ? '1.6' : '${16 / 14}',
      if (!ascii) 'box-shadow': _window,
    },
    separator: ascii
        ? {'margin': '8px 0', 'border-top': '1px dashed ${_color(p.border)}'}
        : {
            'height': '2px',
            'margin': '3px 1px',
            'box-shadow':
                'inset 0 1px var(--edge-shade),inset 0 2px var(--edge-high)',
          },
    // Reverse video marks the row under the cursor.
    hover: ascii ? ink : _color(p.primary),
    hoverInk: _color(ascii ? p.background : p.primaryForeground),
    heading: {if (ascii) 'color': _color(p.secondaryForeground)},
    row: (item, checked, destructive) => {
      'gap': ascii ? '10px' : '4px',
      'min-height': ascii ? 'max(34px,var(--touch,0px))' : '20px',
      // Every Win95 label starts behind the column of icons and check marks.
      'padding': ascii ? '4px 10px' : '2px 12px',
      if (!ascii)
        'padding-inline-start': item.icon == null ? '24px' : '4px'
      else if (checked != null)
        'padding-inline-start': '4ch',
      'font-family': 'inherit',
      'font-size': '.875rem',
      'font-weight': '400',
      'line-height': ascii ? '1.7' : '${16 / 14}',
      'text-decoration': 'none',
      'border': 'none',
      'border-radius': '0',
      'background': 'transparent',
      'color': ascii && destructive ? _color(p.destructive) : ink,
      'cursor': 'pointer',
      if (!item.enabled) ...{
        'color': ascii ? _color(p.mutedForeground) : 'var(--choice-disabled)',
        'pointer-events': 'none',
        'opacity': '1',
        if (!ascii) 'text-shadow': '1px 1px var(--choice-highlight)',
      },
    },
    indicators: (checked, radio) => [
      if (checked)
        _el(
          'span',
          attrs: {'aria-hidden': 'true'},
          css: {
            'position': 'absolute',
            'inset-inline-start': ascii ? '10px' : '8px',
            if (!ascii) ...{
              'inset-block': '0',
              'margin-block': 'auto',
              if (radio) ...{
                'width': '6px',
                'height': '6px',
                'background':
                    'linear-gradient(currentColor,currentColor) 2px 0/2px 6px no-repeat,'
                    'linear-gradient(currentColor,currentColor) 1px 1px/4px 4px no-repeat,'
                    'linear-gradient(currentColor,currentColor) 0 2px/6px 2px no-repeat',
              } else ...{
                'width': '7px',
                'height': '7px',
                'background': 'currentColor',
                'mask':
                    '${_pixelImage(7, 7, '<path d="$_win95Tick"/>')} 0 0/7px 7px no-repeat',
              },
            },
          },
          children: [if (ascii) h.Component.text(radio ? '●' : '×')],
        ),
    ],
  );
}

final _classicMenuCss =
    '''
.arcane-ui [data-menu-style=ascii]>[data-menu-destructive]:not(:disabled,[aria-disabled=true])$_lit{
  background:var(--menu-danger)!important
}
.arcane-ui [data-menu-style=ascii]>[data-menu-index]:not(:disabled,[aria-disabled=true]):is($_lit,[aria-expanded=true]) *{color:inherit!important}
.arcane-ui [data-menu-style=win95] [role^=menuitem] :is(kbd,small){color:inherit!important;font-size:1em!important}
.arcane-ui [data-menu-style=win95] [role^=menuitem] kbd{padding-inline-start:16px}
.arcane-ui [data-menu-style=win95] [role=presentation]{padding-block:2px!important;padding-inline:24px 12px!important;font-size:1em!important}
.arcane-ui [data-menu-style=win95]>[data-menu-index]:focus-visible{outline:none}
/* The row of an open submenu keeps its bar, so dots tell which of the two bars has focus. */
.arcane-ui [data-menu-style=win95]>[role=option]:focus-visible,
.arcane-ui [data-menu-style=win95]>[aria-expanded=true]:focus-visible,
.arcane-ui [data-menu-style=win95][data-menu-flyout]>[data-menu-index]:focus-visible{outline:1px dotted currentColor;outline-offset:-1px}
/* One row of a list carries the bar: under the pointer, else in focus, else the value. */
.arcane-ui :is([data-menu-style=win95],[data-menu-style=win95] *)[role=listbox]{
  &:has(>[role=option]:enabled:is(:hover,:focus-visible)){--row-value:transparent;--row-value-ink:currentColor}
  &>[role=option]:enabled:is(:hover,:focus-visible){--row-note:currentColor}
}
.arcane-ui [data-combobox-popup][data-menu-style=win95] [role=listbox]:has(>[role=option]:enabled:hover)>[role=option]:focus-visible:not(:hover){
  --row-note:var(--muted);background:transparent!important;color:inherit!important
}
.arcane-ui [data-win95-more]{flex:none;width:16px;height:16px;margin-inline-end:-8px;background:currentColor;mask:${_pixelMask(_arrowRight)}}
.arcane-ui [data-win95-more=back]{margin:0;scale:-1 1}
.arcane-ui span:has(>[data-win95-more=back]){position:absolute;inset-inline-start:4px}
.arcane-ui [data-win95-more]:dir(rtl){scale:-1 1}
.arcane-ui [data-win95-more=back]:dir(rtl){scale:1 1}
''';
