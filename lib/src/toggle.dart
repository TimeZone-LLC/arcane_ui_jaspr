part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _toggleFace(ToggleFace face) {
  final shadow = face.classic
      ? (face.active ? _pressed : _raised)
      : face.shadow != 0
      ? _slab(face.skin.outlineInk, face.sunk ? 0 : face.shadow)
      : face.lifted
      ? '0 1px 2px #0000000d'
      : face.rule > 0
      ? 'inset 0 ${_px(-face.rule)} ${_color(face.ruleInk)}'
      : 'none';
  return {
    'position': 'relative',
    'display': 'inline-flex',
    'align-items': 'center',
    'justify-content': 'center',
    'gap': face.ascii
        ? '.6ch'
        : face.classic
        ? '6px'
        : face.brutal && !face.grouped
        ? '9.6px'
        : '8px',
    'min-width': 'max(${_px(face.minimum)}, var(--touch, 0px))',
    'min-height': face.minimal || face.skin.studio || face.shadcn && face.bedded
        ? 'max(${_px(face.faceHeight)}, var(--touch, 0px))'
        : _px(face.faceHeight),
    if (face.classic && !face.grouped)
      'margin-block': _tapRoom(face.faceHeight, 4),
    'padding': face.classic
        ? _sink(1, face.paddingX)
        // Enlarged labels stay clear of the lamp.
        : '${face.skin.neon ? 7 : 0}px ${_px(face.paddingX)}',
    'font-family': _family(face.font),
    'font-size': _rem(face.fontSize),
    'font-weight': '${face.weight}',
    'line-height': face.brutal || face.grouped && (face.shadcn || face.minimal)
        ? 'normal'
        : '${face.line}',
    'letter-spacing': _px(face.tracking),
    'text-transform': 'none',
    'border-radius': _px(face.corner),
    'border': face.borderSize == 0
        ? 'none'
        : '${_px(face.borderSize)} solid ${_color(face.borderInk)}',
    if (face.comic) 'border-width': _comicWidths(face.borderSize),
    'background': face.comic && face.active
        ? 'var(--comic-chosen)'
        : face.skin.neon
        ? '${_neonLamp(face.palette, face.active)} ${_color(face.fill)}'
        : _color(face.fill),
    'background-color': _color(face.fill),
    '--toggle-hover': _color(face.hoverFill),
    '--toggle-held': _color(face.heldFill),
    if (face.skin.neon) ..._neonHeld(face.palette, face.ink, face.fill),
    'color': _color(face.ink),
    '--control-rest': shadow,
    if (face.classic) ...{
      '--control-hover': shadow,
      '--control-pressed': _pressed,
      // The system dithered a button that stays down.
      if (face.active) ..._dithered,
    },
    if (face.minimal) ...{
      // A cell without a frame shares its edges, so the ring runs along them.
      if (face.borderSize == 0) '--control-focus-offset': '-2px',
      '--control-hover': shadow,
      '--control-pressed': 'inset 0 -3px ${_color(face.ink)}',
    },
    if (face.shadcn) ...{
      '--control-hover': shadow,
      '--control-pressed': shadow == 'none'
          ? _shadcnWash(5)
          : '$shadow,${_shadcnWash(5)}',
      '--toggle-hover-ink': _color(face.palette.foreground),
      if (face.icon != null) 'gap': '6px',
    },
    if (face.sunk) ...{
      'translate': '${_px(face.shadow)} ${_px(face.shadow)}',
      '--control-hover': 'none',
      '--control-lift': '${_px(face.shadow)} ${_px(face.shadow)}',
      '--control-push': '${_px(face.shadow)} ${_px(face.shadow)}',
    } else if (face.brutal) ...{
      '--control-hover': face.grouped
          ? 'none'
          : _slab(face.skin.outlineInk, face.shadow + 2),
      if (face.grouped) ...{
        '--control-lift': 'none',
        '--control-push': 'none',
      } else
        ..._slabTravel(face.skin.theme, face.shadow),
    } else if (face.skin.book) ...{
      '--control-hover': 'none',
      '--control-pressed': _deboss,
    },
  };
}

h.Component _toggleEnd(String bracket) => _el(
  'span',
  attrs: {'aria-hidden': 'true', 'data-toggle-end': ''},
  css: const {'flex': 'none'},
  children: [h.Component.text(bracket)],
);

const _toggleCss = '''
.arcane-ui [role=group]:has(button[data-toggle][data-grouped]){
 width:fit-content;max-width:100%
}
.arcane-ui button[data-toggle]::before{
 content:"";position:absolute;left:0;right:0;top:50%;height:max(100%,var(--target));transform:translateY(-50%)
}
.arcane-ui button:is([data-toggle=win95],[data-toggle=minimalism]){box-shadow:var(--control-rest)}
.arcane-ui button[data-toggle=minimalism]:not([data-grouped]):disabled{border-style:dashed!important}
.arcane-ui button[data-toggle=minimalism]:focus-visible{z-index:1}
.arcane-ui button[data-toggle=ascii]:not([aria-pressed=true])>[data-toggle-end]{color:var(--muted)}
.arcane-ui button[data-toggle=ascii]:disabled{opacity:1}
@media(hover:hover){
 .arcane-ui button[data-toggle]:enabled:hover{background-color:var(--toggle-hover)!important}
 .arcane-ui button[data-toggle=shadcn]:enabled:hover{color:var(--toggle-hover-ink)!important}
}
''';
