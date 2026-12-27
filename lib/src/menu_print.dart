part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

_MenuSkin _printMenuSkin(
  a.ArcaneTheme theme, {
  required bool bar,
  required bool contextual,
}) {
  final palette = theme.colors.roles!;
  final ink = _color(palette.foreground);
  final line = _color(palette.border);

  return _MenuSkin(
    panel: {
      if (bar || contextual) ...{
        'width': 'max-content',
        'min-width': bar
            ? 'min(200px, 100vw - 16px)'
            : 'min(180px, 100vw - 16px)',
      } else
        'width': '420px',
      'max-width': 'calc(100vw - 16px)',
      'padding': '6px',
      'overflow-x': 'hidden',
      'font-family': 'var(--font-sans)',
      'line-height': '1.7',
      'background': _color(palette.card),
      'color': ink,
      'border': '3px solid $line',
      'border-radius': '0',
      'box-shadow': '5px 5px $line',
      if (!theme.reducedMotion) ...{
        '--print-menu-enter': '180ms cubic-bezier(.2,.8,.3,1)',
        '--print-menu-distance': '6px',
        '--print-menu-pop': '1.01',
        '--print-menu-state': '160ms',
      },
    },
    separator: {'height': '3px', 'background': line, 'margin': '6px -6px'},
    row: (item, checked, destructive) {
      final on = checked == true && !contextual;
      return {
        // Both margins stay inside the panel.
        'width': 'calc(100% - 8px)',
        'min-height': '0',
        'margin': '2px 4px',
        'padding': bar && checked == null ? '8px 10px' : '8px 12px',
        if (checked != null) 'padding-inline-start': '36px',
        'gap': '10px',
        'font-family': 'var(--font-control)',
        'font-size': '.9375rem',
        'font-weight': '700',
        'line-height': '1.5',
        'letter-spacing': 'normal',
        'text-decoration': 'none',
        'color': destructive ? _color(_danger(theme.colors)) : ink,
        'background': on ? _color(palette.muted) : 'transparent',
        '--print-menu-fill': _color(
          destructive ? palette.destructive : palette.primary,
        ),
        '--print-menu-ink': _color(palette.primaryForeground),
        '--print-menu-edge': _color(palette.slabLine(palette.primary)),
        'border': '2px solid ${on ? line : 'transparent'}',
        'border-radius': '0',
        if (!item.enabled) ...{'opacity': '.5', 'cursor': 'not-allowed'},
      };
    },
    indicators: (checked, radio) => [
      if (checked) _menuMark(radio: radio, start: '12px'),
    ],
  );
}

const _printMenuCss =
    '''
@keyframes arcane-print-menu-enter {
  from {opacity:0;translate:0 var(--print-menu-distance);scale:.96}
  70% {opacity:1;translate:0 0;scale:var(--print-menu-pop)}
  to {opacity:1;translate:0 0;scale:1}
}
@media (prefers-reduced-motion:no-preference) {
  .arcane-ui [data-menu-style=neubrutalism]{
    transform-origin:center top;
    animation:arcane-print-menu-enter var(--print-menu-enter,0s)
  }
  .arcane-ui [data-menu-style=neubrutalism] > [role^=menuitem]{
    transition-property:color,background-color;
    transition-duration:var(--print-menu-state,0s);
    transition-timing-function:cubic-bezier(.2,.75,.25,1)
  }
}
.arcane-ui [data-menu-style=neubrutalism]
  > [role^=menuitem]:not(:disabled,[aria-disabled=true]):is($_lit,[aria-expanded=true]){
  border-color:var(--print-menu-edge)!important;
  background:var(--print-menu-fill)!important;
  color:var(--print-menu-ink)!important
}
''';
