part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _pageButton(a.PageButton button) {
  final face = button.face!;
  final current = button.current;
  final edge = _color(face.edge(current));
  final shadow = face.classic
      ? (!face.raised(current)
            ? 'none'
            : current
            ? _pressed
            : _raised)
      : face.shadow > 0
      ? _slab(face.outlineInk, face.sunk(current) ? 0 : face.shadow)
      : face.rule(current) > 0
      ? 'inset 0 -${_px(face.rule(current))} ${_color(face.ruleInk(current))}'
      : 'none';
  final icon = face.glyph(button.label!);
  return {
    'display': 'inline-flex',
    'align-items': 'center',
    'justify-content': 'center',
    'box-sizing': 'border-box',
    'height': _px(face.height),
    'min-height': 'var(--touch, 0px)',
    'min-width': 'max(${_px(face.width(button.label!))}, var(--touch, 0px))',
    'white-space': 'nowrap',
    'padding': face.classic
        ? _sink(1, icon == null ? 8 : 1)
        : icon == null
        ? '0 ${face.studio ? '9px' : '12px'}'
        : '0',
    if (face.shadcn) 'gap': '4px',
    'font-family': _family(face.font),
    'font-size': _rem(face.fontSize),
    'font-weight': '${face.weight(current)}',
    'font-variant-numeric': 'tabular-nums',
    'letter-spacing': 'normal',
    'text-transform': 'none',
    if (face.ascii || face.classic || face.shadcn || face.studio)
      'text-decoration': 'none',
    'line-height': face.modern
        ? '20px'
        : face.ascii
        ? '1.6'
        : face.studio
        ? '18px'
        : 'normal',
    'border-radius': _px(face.radius),
    'border': '${_px(face.borderWidth(current))} solid $edge',
    if (face.comic && face.borderWidth(current) > 0)
      'border-width': _comicWidths(face.borderWidth(current)),
    'background-color': _color(face.fill(current)),
    if (face.classic && current) ..._dithered,
    'color': _color(face.ink(current)),
    '--page-hover-ink': _color(face.ink(current, hover: true)),
    '--page-hover-fill': _color(face.fill(current, hover: true)),
    '--page-held-ink': _color(face.ink(current, hover: true, held: true)),
    '--page-held-fill': _color(face.fill(current, hover: true, held: true)),
    '--control-rest': shadow,
    '--control-hover': shadow,
    '--control-pressed': face.classic
        ? _pressed
        : face.book
        ? _deboss
        : shadow,
    '--control-pressed-filter': 'none',
    '--control-pressed-opacity': '1',
    '--control-lift': 'none',
    '--control-push': 'none',
    if (face.sunk(current))
      'translate': '${_px(face.shadow)} ${_px(face.shadow)}'
    else if (face.shadow > 0) ...{
      '--control-hover': _slab(face.outlineInk, face.shadow + 2),
      '--control-pressed': 'none',
      ..._slabTravel(face.theme, face.shadow),
    },
  };
}

List<h.Component> _pageLabel(
  PaginationFace face,
  a.PageButton button,
  h.Component Function(a.Widget) render,
) {
  if (face.glyph(button.label!) case final a.ArcaneGlyph glyph) {
    return [render(glyph)];
  }
  final (:lead, :text, :tail) = face.words(face.caption(button));
  return [
    if (lead != null) render(lead),
    ..._arrowed(text),
    if (tail != null) render(tail),
  ];
}

/// [label] with the arrows around it in elements of their own, so a
/// right-to-left page can turn them.
List<h.Component> _arrowed(String label) {
  final (:String lead, :String text, :String tail) = printedArrows(label);
  h.Component arrow(String sign) => _el(
    'span',
    attrs: {'data-arrow': ''},
    children: [h.Component.text(sign)],
  );
  return lead.isEmpty && tail.isEmpty
      ? [h.Component.text(label)]
      : [
          _el(
            'span',
            attrs: {'data-arrows': ''},
            children: [
              if (lead.isNotEmpty) arrow(lead),
              if (text.isNotEmpty) h.Component.text(text),
              if (tail.isNotEmpty) arrow(tail),
            ],
          ),
        ];
}

/// Only a box turns, and a box draws the underline of its label itself.
const _paginationCss = '''
.arcane-ui [data-arrows]:dir(rtl),.arcane-ui [data-arrow]:dir(rtl){text-decoration:inherit}
.arcane-ui [data-arrow]:dir(rtl){display:inline-block;scale:-1 1}
.arcane-ui button[data-page-style][aria-current=page]:disabled{opacity:1;filter:none;cursor:default}
.arcane-ui button[data-page-style]:enabled:hover{
  color:var(--page-hover-ink)!important;background-color:var(--page-hover-fill)!important
}
.arcane-ui button[data-page-style]:enabled:is(:active,[data-arcane-held]){
  color:var(--page-held-ink)!important;background-color:var(--page-held-fill)!important
}
''';
