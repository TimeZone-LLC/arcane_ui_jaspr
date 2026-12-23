part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _sidebarButton(SidebarButton w) {
  final face = w.face;
  final String rest = w.rule > 0
      ? 'inset 0 ${_px(-w.rule)} ${_color(w.ruleInk)}'
      : w.shadow > 0
      ? _slab(face.outlineInk, w.shadow)
      : 'none';
  return {
    'box-sizing': 'border-box',
    'display': 'inline-flex',
    'align-self': 'flex-start',
    'align-items': 'center',
    'justify-content': w.compact ? 'center' : 'flex-start',
    'width': w.fullWidth ? '100%' : 'fit-content',
    'max-width': '100%',
    'min-width': '0',
    'min-height': w.touchBreakpoint == null
        ? 'max(${_px(w.height)},var(--touch,0px))'
        : 'max(var(--sidebar-touch-${w.touchBreakpoint},${_px(w.height)}),var(--touch,0px))',
    'gap': _px(w.gap),
    'padding-block': _px(w.padY),
    'padding-inline': '${_px(w.pad + w.indent)} ${_px(w.endPad)}',
    if (w.hangs) 'position': 'relative',
    'text-align': 'start',
    'text-decoration': 'var(--sidebar-line,none)',
    'text-transform': 'none',
    'white-space': 'normal',
    'overflow-wrap': 'anywhere',
    'font-family': _family(w.font),
    'font-size': _rem(w.fontSize),
    'font-weight': '${w.weight}',
    'line-height': '${w.line}',
    'letter-spacing': 'normal',
    if (w.disabled && face.classic) ...{
      'color': 'var(--choice-disabled)',
      'text-shadow': '1px 1px var(--choice-highlight)',
    } else
      'color': _color(w.ink),
    'opacity': w.disabled && !face.classic ? '.45' : '1',
    if (face.comic && w.selected)
      'background': 'var(--comic-chosen)'
    else
      'background-color': _color(w.fill),
    'border': '${_px(w.border)} solid ${_color(w.edge)}',
    'border-radius': _px(w.radius),
    if (w.tree) ...{
      '--tree-mark': '"${w.prefix}"',
      '--tree-active': '"${w.activePrefix}"',
      '--tree-color': _color(
        w.selected || w.mark != null ? face.colors.primary : face.colors.border,
      ),
    },
    if (w.joined) ...{
      'position': 'relative',
      'padding-inline-start': _px(w.lead),
      '--tree-stem': _px(w.stem),
      '--tree-lines': _treeLines(w),
    },
    '--sidebar-hover': _color(w.hoverFill),
    '--sidebar-hover-ink': _color(w.hoverInk),
    '--sidebar-edge': _color(w.hoverEdge),
    '--control-rest': rest,
    '--control-hover': rest,
    '--control-pressed': w.shadow > 0 || face.classic
        ? 'none'
        : face.book
        ? _deboss
        : face.shadcn
        ? _shadcnWash(5)
        : 'inset 0 0 0 1px ${face.arcane || face.neon ? 'var(--ring)' : 'currentColor'}',
    if (face.neon) ..._neonHeld(face.colors, w.ink, w.fill),
    if (face.studio) ...{
      '--sidebar-held': _color(w.heldFill),
      '--control-pressed': 'none',
    },
    if (w.shadow > 0)
      ..._slabTravel(face.theme, w.shadow, 0)
    else ...{
      '--control-lift': 'none',
      '--control-push': 'none',
    },
  };
}

/// The lines of every level that passes a row. They overlap the gap below, so
/// the branches of neighboring rows meet.
String _treeLines(SidebarButton w) {
  final String ink = _color(w.face.colors.border);
  String stroke(double x, String y, String width, String height) =>
      'linear-gradient($ink 0 0) ${_px(x)} $y/$width $height no-repeat';
  return [
    for (final (int level, bool on) in w.rails.indexed)
      if (on) stroke(12 + 16.0 * level, '0', '1.5px', '100%'),
    stroke(
      w.stem,
      '0',
      '1.5px',
      w.branch == SidebarBranch.end ? 'calc(50% - 3px)' : '100%',
    ),
    stroke(w.stem, 'calc(50% - 3.75px)', _px(w.arm), '1.5px'),
  ].join(',');
}

h.Component _sidebarNote(SidebarButton w) => _el(
  'span',
  css: {
    'display': 'flex',
    'flex-direction': 'column',
    'min-width': '0',
    'padding-block': _px(w.noteRoom),
    'gap': '2px',
  },
  children: [
    _el(
      'span',
      css: {'font-weight': '${w.noteWeight}'},
      children: [h.Component.text(w.label!)],
    ),
    _el(
      'span',
      css: {
        'font-size': _rem(w.noteSize),
        'line-height': _rem(w.noteLine),
        'color': _color(w.detailInk),
      },
      children: [h.Component.text(w.note!)],
    ),
  ],
);

const _sidebarCss = '''
@media (max-width:720px){.arcane-ui{--sidebar-touch-720:44px}}
@media (max-width:900px){.arcane-ui{--sidebar-touch-900:44px}}
.arcane-ui [data-sidebar-item=minimalism]{box-shadow:var(--control-rest)}
.arcane-ui [data-sidebar-item=win95]:focus-visible{outline-offset:-1px}
.arcane-ui [data-tree-box]{
  flex:none;box-sizing:border-box;width:11px;height:11px;margin-inline-end:1px;border:1px solid var(--edge-branch)
}
.arcane-ui [data-sidebar-item=win95][data-sidebar-branch]::before{
  content:"";position:absolute;inset-inline-start:11px;top:0;width:10px;height:100%;
  background:
    linear-gradient(var(--edge-branch) 50%,transparent 50%) 0 0/1px 2px repeat-y,
    linear-gradient(90deg,var(--edge-branch) 50%,transparent 50%) 0 50%/2px 1px repeat-x
}
.arcane-ui [data-sidebar-item=win95][data-sidebar-branch=end]::before{height:calc(50% + 1px);background-position:0 0,0 100%}
.arcane-ui [data-sidebar-item=win95][data-sidebar-branch]:dir(rtl)::before{transform:scaleX(-1)}
.arcane-ui [data-sidebar-tree]::before{
  content:var(--tree-mark) / "";color:var(--tree-color);white-space:pre
}
.arcane-ui [data-sidebar-item=ascii][data-sidebar-branch]::before{
  content:"";position:absolute;inset:0;bottom:-6px;pointer-events:none;background:var(--tree-lines)
}
.arcane-ui [data-sidebar-item=ascii][data-sidebar-branch][data-sidebar-selected]::after,
.arcane-ui [data-sidebar-item=ascii][data-sidebar-branch]:not(:disabled):is(:hover,:focus-visible)::after{
  content:"▸" / "";position:absolute;inset-inline-start:calc(var(--tree-stem) + 6px);top:calc(50% - 1.75px);translate:0 -50%;
  font:14px/1 var(--font-art);color:var(--accent);pointer-events:none
}
.arcane-ui [data-sidebar-tree]:dir(rtl)::before,
.arcane-ui [data-sidebar-item=ascii][data-sidebar-branch]:dir(rtl)::before,
.arcane-ui [data-sidebar-item=ascii][data-sidebar-branch]:dir(rtl)::after{scale:-1 1}
@media(hover:hover){
  .arcane-ui [data-sidebar-item=ascii][data-sidebar-branch]:not(:disabled):hover{color:var(--accent)!important}
  .arcane-ui [data-sidebar-tree]:not(:disabled):hover{
    --tree-mark:var(--tree-active)!important;--tree-color:var(--accent)!important;color:var(--accent)!important
  }
  .arcane-ui [data-sidebar-item]:not([data-sidebar-item=ascii],:disabled):hover{
    background:var(--sidebar-hover)!important
  }
  .arcane-ui [data-sidebar-item=win95]:not(:disabled):hover{--sidebar-line:underline}
  .arcane-ui :is([data-sidebar-item=neucomic],[data-sidebar-item=neubrutalism]:not([data-sidebar-selected])):not(:disabled):hover{
    border-color:var(--sidebar-edge)!important
  }
}
''';
