part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _disclosureTrigger(
  a.DisclosureTrigger w,
  a.ArcaneTheme theme,
  h.Component Function(a.Widget) render,
) {
  final face = w.face!;
  final icon = face.mark(w.expanded);
  final ink = w.chevronColor == null
      ? face.iconInk
      : w.chevronInk(theme.colors);
  h.Component marker() => _el(
    'span',
    attrs: {'aria-hidden': 'true', 'data-disclosure-icon': ''},
    css: {
      'display': 'inline-flex',
      'align-items': 'center',
      'justify-content': 'center',
      'flex': 'none',
      'box-sizing': 'border-box',
      // The terminal marker is a text cell. Use its actual font advance.
      'width': face.ascii ? 'auto' : _px(face.iconWidth),
      'height': _px(face.iconHeight),
      'color': _color(ink),
      if (face.minimal) 'font-family': 'var(--font-control)',
      'font-size': _px(face.iconSize),
      'line-height': '1',
      'font-weight': '400',
      if (face.boxed) ...{
        'border': '1px solid var(--edge-branch)',
        'background':
            '${_treeMark(face.colors, w.expanded)} ${_color(face.well)}',
      },
      'transform':
          'rotate(calc(${face.turns(w.expanded)}turn * var(--flow,1)))',
      if (!theme.reducedMotion)
        'transition':
            'transform ${face.studio ? 'var(--transition)' : '180ms ease'}',
    },
    children: [
      if (face.boxed)
        ...const <h.Component>[]
      else if (icon == null)
        render(a.ArcaneIcon.chevronDown(size: a.IconSize.sm))
      else
        h.Component.text(icon),
    ],
  );
  return _el(
    'button',
    attrs: {
      'type': 'button',
      'aria-expanded': '${w.expanded}',
      'data-disclosure': face.style.name,
      if (face.underline) 'data-underline': '',
      if (face.ascii) 'data-disclosure-accent': '',
    },
    events: {'click': (_) => w.onPressed()},
    css: {
      'box-sizing': 'border-box',
      'display': 'flex',
      'align-items': 'center',
      'justify-content': 'flex-start',
      'gap': _px(face.iconGap),
      'padding': '${_px(face.vertical)} ${_px(face.horizontal)}',
      'width': '100%',
      'min-height': 'var(--touch,0px)',
      'font-family': 'inherit',
      'text-transform': 'none',
      'text-align': 'start',
      'font-size': '16px',
      'line-height': '1',
      'background': _color(face.fill),
      'color': _color(face.colors.foreground),
      'border': 'none',
      'border-radius': face.roundTopOnly(w.expanded)
          ? '${_px(face.radius)} ${_px(face.radius)} 0 0'
          : _px(face.radius),
      'cursor': 'pointer',
      '--disclosure-hover': _color(face.hoverFill),
      if (face.neon)
        ..._neonHeld(face.colors, face.colors.foreground, face.fill),
      '--disclosure-primary': _color(face.colors.primary),
      '--control-lift': 'none',
      '--control-push': 'none',
      '--control-hover': face.bevel ? _raised : 'none',
      '--control-pressed': face.bevel
          ? _pressed
          : face.book && !face.underline
          ? _deboss
          : face.shadcn && face.horizontal > 0
          ? _shadcnWash(5)
          : 'none',
      if (face.shadcn && face.horizontal == 0)
        '--control-pressed-opacity': '.7',
      if (face.bevel) '--disclosure-raised': _raised,
      if (face.studio || face.ascii) '--disclosure-held': _color(face.heldFill),
    },
    children: [
      if (w.showChevron && face.leading) marker(),
      _el(
        'span',
        attrs: {'data-disclosure-summary': ''},
        css: {'min-width': '0', 'display': 'grid', 'flex': '1 1 auto'},
        children: [render(w.summary)],
      ),
      if (w.showChevron && !face.leading) marker(),
    ],
  );
}

/// Joins an open panel to the middle of the mark above it.
h.Component _asciiBranch(h.Component child, int line) => _el(
  'div',
  css: {
    'min-width': '0',
    'display': 'grid',
    'position': 'relative',
    'padding-inline-start': '38.5px',
  },
  children: [
    child,
    _el(
      'span',
      attrs: {'aria-hidden': 'true', 'data-disclosure-branch': ''},
      css: {
        'position': 'absolute',
        'inset-inline-start': '14px',
        'top': '0',
        'width': '16px',
        'height': '14px',
        'box-sizing': 'border-box',
        'border': '1.5px solid ${_color(line)}',
        'border-block-start': '0',
        'border-inline-end': '0',
        'pointer-events': 'none',
      },
    ),
  ],
);

/// The five pixel plus or minus of a tree node.
String _treeMark(a.ThemePalette palette, bool expanded) {
  final String ink = _color(palette.foreground);
  final String bar = 'M2 4h5v1H2z';
  return '${_pixelImage(9, 9, '<path fill="$ink" d="$bar${expanded ? '' : 'M4 2h1v5H4z'}"/>')} center/9px 9px no-repeat';
}

const _disclosureCss = '''
.arcane-ui [data-disclosure-icon]:dir(rtl){--flow:-1}
.arcane-ui button[data-disclosure]{box-shadow:var(--disclosure-raised,none)}
@media (hover:hover){
  .arcane-ui button[data-disclosure]:hover{background-color:var(--disclosure-hover)!important}
  .arcane-ui button[data-disclosure][data-underline]:hover [data-disclosure-summary]{
    text-decoration:underline;text-underline-offset:4px
  }
  .arcane-ui button[data-disclosure-accent]:hover [data-disclosure-summary] span,
  .arcane-ui button[data-disclosure-accent]:hover [data-disclosure-icon]{
    color:var(--disclosure-primary)!important
  }
}
''';
