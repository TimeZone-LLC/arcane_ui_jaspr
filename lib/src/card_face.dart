part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

bool _pictured(List<a.Widget> content) => content.any(
  (a.Widget part) =>
      part is a.CardImage || part is a.Collection && _pictured(part.children),
);

Map<String, String> _cardStyle(CardFace face, a.Card card, bool interactive) {
  final shadow = face.raised
      ? _raised
      : face.etched
      ? _etched
      : _shadows(face.shadows);
  final String ink = _color(face.head);
  return {
    'box-sizing': 'border-box',
    'padding': face.ascii && card.padding == null
        ? 'var(--ascii-card-padding, ${_px(face.padding)})'
        : _insets(
            face.framed
                ? _clearFrame(card.padding!)
                : card.padding ?? a.EdgeInsets.all(face.padding),
          ),
    // The paint of a framed card stops at its rules.
    'background': face.framed && card.backgroundColor != null
        ? 'linear-gradient(${_color(face.background)} 0 0) '
              '5px 8px/calc(100% - 10px) calc(100% - 17px) no-repeat'
        : _color(face.background),
    if (face.ruled) ...{
      'border': 'none',
      'border-top': '${_px(face.border)} solid $ink',
      'border-bottom': '1px solid ${_color(face.foot)}',
      if (interactive) ...{
        '--control-hover': 'inset 0 2px $ink,inset 0 -2px $ink',
        '--control-pressed': 'inset 0 0 0 2px $ink',
      },
    } else if (face.comic && face.border > 0 && face.radius == 0)
      ..._comicFrame(face.edge, face.border)
    else
      'border': face.shadcn && interactive
          ? '${_px(face.border)} solid var(--card-line,${_color(face.edge)})'
          : '${_px(face.border)} solid ${_color(face.edge)}',
    'border-radius': _px(face.radius),
    (interactive ? '--card-shadow' : 'box-shadow'): shadow,
    if (face.arcane && interactive) ..._cardLip(face),
    // A panel jumps off the page under the pointer and lands when pressed.
    if (face.comic && face.border > 0 && interactive) ...{
      '--control-hover': '4px 4px var(--comic-line)',
      '--control-pressed': 'none',
      '--control-lift': '-1px -1px',
      '--card-push': '2px 2px',
    },
    if (interactive && (face.classic || face.studio))
      '--card-hover-fill': _color(face.hoverBackground),
    if (card.child is a.Text) 'display': 'grid',
    if (face.framed) ...{
      'position': 'relative',
      '--card-edge': _color(face.edge),
    },
  };
}

String _shadows(List<a.BoxShadow> shadows) => shadows.isEmpty
    ? 'none'
    : [
        for (final a.BoxShadow s in shadows)
          '${_px(s.offsetX)} ${_px(s.offsetY)} ${_px(s.blurRadius)} ${_px(s.spreadRadius)} ${_color(s.color.value)}',
      ].join(',');

/// Padding counts from the rules of a drawn frame, and never closes the gap.
a.EdgeInsets _clearFrame(a.EdgeInsets padding) => a.EdgeInsets.fromLTRB(
  _cellWidth / 2 + math.max(5, padding.left),
  _cellHeight / 2 + math.max(6, padding.top),
  _cellWidth / 2 + math.max(5, padding.right),
  _cellHeight / 2 + math.max(6, padding.bottom),
);

final _cardCss =
    '''
@media (max-width:500px){
  .arcane-ui [data-card-style=ascii]{--ascii-card-padding:1.15rem}
}
.arcane-ui [data-card-style=ascii]>[data-ascii-frame]{
  --frame:${_cellMask(_cellFrame(mark: _Mark.star, shaded: true))};color:var(--card-edge)
}
.arcane-ui [data-card-style=ascii][data-flat]>[data-ascii-frame]{--frame:var(--cells-square)}
.arcane-ui [data-card-style=shadcn][data-arcane-control=card]{
  --control-hover:var(--card-shadow);--control-pressed:var(--card-shadow);--control-pressed-opacity:1
}
.arcane-ui [data-card-style=shadcn][data-arcane-control=card]::after{box-shadow:none!important}
@media (hover:hover){
  .arcane-ui [data-card-style=shadcn][data-arcane-control=card]:hover{--card-line:var(--ring)}
  .arcane-ui [data-card-style=shadcn][data-arcane-control=card]:hover::after{background:color-mix(in srgb,var(--ink) 3%,transparent)}
}
.arcane-ui [data-card-style=shadcn][data-arcane-control=card]:is(:active,[data-arcane-held]){--card-line:var(--ring)}
.arcane-ui [data-card-style=shadcn][data-arcane-control=card]:is(:active,[data-arcane-held])::after{background:color-mix(in srgb,var(--ink) 7%,transparent)}
''';
