part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// The row of tabs over a [panel]. A [sheet] joins it from below without a
/// gap.
Map<String, String> _tabStrip(
  TabFace f,
  bool fill, {
  required bool panel,
  required bool sheet,
}) => {
  'display': 'flex',
  if (f.comic) ...{
    'overflow-x': 'auto',
    'scrollbar-width': 'none',
  } else
    'flex-wrap': 'wrap',
  'align-items': f.modern
      ? 'center'
      : f.comic || f.ruled || f.ascii
      ? 'stretch'
      : 'end',
  if (f.classic) ..._win95TabStrip(sheet),
  if (f.book) ...{'position': 'relative', 'z-index': '2'},
  // The rule under a row of index tabs runs across the whole column.
  if (f.book && !sheet) 'box-shadow': 'inset 0 -1px ${_color(f.border(true))}',
  'width': fill || f.ascii || f.book || f.comic || f.studio || f.ruled && panel
      ? '100%'
      : 'fit-content',
  'max-width': '100%',
  'gap': _px(f.gap),
  if (!f.classic) 'padding': _px(f.inset),
  if (!f.classic)
    'background': f.studio ? _studioTabRules(f) : _color(f.frameFill),
  'border-radius': _px(f.frameRadius),
  if (f.frame > 0)
    'border': '${_px(f.frame)} solid ${_color(f.palette.controlLine)}',
  if (f.comic) 'border-bottom': '3px solid ${_color(f.palette.border)}',
  // The rule runs on past the last tab, under the full width of the panel.
  if (f.ruled) 'box-shadow': 'inset 0 -1px ${_color(f.rule)}',
  // The ground the marked tab stands on.
  if (f.arcane) 'box-shadow': 'inset 0 -1px ${_color(f.outlineInk)}',
  if (f.ascii) '--tab-rule': '${_px(f.edge)} solid ${_color(f.palette.border)}',
  if (f.brutal) ...{
    'width': '100%',
    'row-gap': '10px',
    'padding': '0 ${_px(f.shadowOffset)} 0 0',
    // Each tab draws the ledge across its whole row.
    'overflow-x': 'clip',
  },
};

Map<String, String> _tabStyle(TabFace f, bool selected, {required bool panel}) {
  return {
    'display': 'inline-flex',
    'align-items': 'center',
    'justify-content': 'center',
    'font-family': _family(f.font),
    'font-weight': '${f.weight(selected)}',
    'font-size': _rem(f.fontSize),
    'line-height': '${f.lineHeight / f.fontSize}',
    'color': _color(f.ink(selected)),
    'background': f.neon
        ? '${_neonLamp(f.palette, selected)} ${_color(f.fill(selected))}'
        : _color(f.fill(selected)),
    'border': '${_px(f.edge)} solid ${_color(f.border(selected))}',
    'border-radius': _px(f.radius),
    'padding': '${f.neon ? 7 : 0}px ${_px(f.horizontal(selected))}',
    'gap': f.modern ? '6px' : '8px',
    'min-height': f.classic
        ? 'calc(max(${_px(f.height(false))}, var(--touch, 0px)) + ${_px(f.rise(selected))})'
        : 'max(${_px(f.height(selected))}, var(--touch, 0px))',
    'min-width': '0',
    'max-width': '100%',
    if (f.neon) ...{
      '--key-hover': _color(f.fill(selected, hover: true)),
      '--key-ink': _color(selected ? f.ink(true) : f.palette.foreground),
      ..._neonHeld(
        f.palette,
        selected ? f.ink(true) : f.palette.foreground,
        f.fill(selected),
      ),
    },
    if (f.classic) ..._win95Tab(f, selected),
    if (f.shadcn) ...{
      for (final String state in const ['rest', 'hover'])
        '--control-$state': selected ? '0 1px 2px #0000000d' : 'none',
      '--control-pressed':
          '${selected ? '0 1px 2px #0000000d,' : ''}${_shadcnWash(5)}',
      '--tab-hover': _color(f.ink(true)),
    },
    if (f.ascii) ...{
      'position': 'relative',
      'border': selected ? 'var(--tab-rule)' : '0',
      'border-block-end': '0',
      'border-radius': selected ? '4px 4px 0 0' : '0',
      if (selected) ...{
        'z-index': '1',
        'background': _color(f.palette.background),
      },
      'padding-inline': _px(f.horizontal(selected) - (selected ? f.edge : 0)),
    },
    if (f.book) ...{
      'position': 'relative',
      'border-bottom-color': _color(selected ? f.fill(true) : f.border(true)),
      if (selected) '--ribbon': _color(f.palette.primary),
    },
    if (f.ruled) ...{
      '--tab-line': _color(f.rule),
      '--tab-ink': _color(f.ruleOn),
      '--tab-hover': _color(f.palette.accent),
      // Without a panel below, the choices stand on a ruler.
      if (!panel) ...{
        'background': _uprights('var(--tab-line)', 8),
        'margin-inline-start': '-1px',
      },
      '--control-rest': 'var(--tab-shadow)',
      '--control-hover': 'var(--tab-shadow)',
      '--control-pressed': 'inset 0 -3px var(--tab-ink)',
    },
    if (f.arcane) ...{
      'position': 'relative',
      'border-radius': '${_px(f.radius)} ${_px(f.radius)} 0 0',
      '--control-push': 'none',
      '--control-hover': 'none',
      '--tab-hover': _color(f.palette.muted),
    },
    if (f.studio) ..._studioTab(f, selected),
    if (f.comic) ...{
      'letter-spacing': '.02em',
      'flex': 'none',
      'white-space': 'nowrap',
      'scroll-margin-inline': '32px',
      if (selected) ..._comicTab(f),
      'border-width': '${_px(a.ComicPrint.tabHead)} 4px 0',
      'border-radius': '0',
      if (!selected) 'background-clip': 'padding-box',
    },
    if (f.brutal) ...{
      'position': 'relative',
      '--tab-ledge': '${_px(f.edge)} solid ${_color(f.outlineInk)}',
      '--tab-on': _color(f.fill(true)),
      '--tab-on-ink': _color(f.ink(true)),
      '--tab-on-edge': _color(f.border(true)),
    },
  };
}

/// The count after the name of a tab.
h.Component _tabTally(TabFace f, String count) => _el(
  'span',
  css: {
    'margin-inline-start': _px(f.tallyGap - f.denseGap),
    'font-size': _rem(f.tallySize),
    'font-variant-numeric': 'tabular-nums',
    'color': _color(f.tallyInk),
  },
  children: [h.Component.text(count)],
);

/// The bar under the selected tab.
h.Component _tabMarker(TabFace f) => _el(
  'span',
  attrs: {'aria-hidden': 'true', 'data-pixels': 'both'},
  css: {
    'position': 'absolute',
    'bottom': '0',
    'inset-inline': _px(f.horizontal(true) / 2),
    'height': _px(f.marker),
    '--grain': _px(f.marker),
    'background': _color(f.palette.mark),
  },
);

Map<String, String> _tabPanel(TabFace f) => {
  'min-width': '0',
  if (f.classic) ...{
    'margin-top': '-2px',
    'padding': '12px',
    'background': _color(f.palette.card),
    'box-shadow': _raised,
  },
  if (f.book) ...{
    'margin-top': '-1px',
    'padding': '16px',
    'background': _color(f.fill(true)),
    'border': '${_px(f.edge)} solid ${_color(f.border(true))}',
  },
};

/// Every row of an Ascii strip stands on a rule that the selected tab
/// interrupts.
const _tabCss = '''
.arcane-ui [data-tab=minimalism]{--tab-shadow:inset 0 -1px var(--tab-line);box-shadow:var(--tab-shadow)}
.arcane-ui [data-tab=minimalism][aria-selected=true]{--tab-shadow:inset 0 -3px var(--tab-ink)}
@media (hover:hover){
  .arcane-ui [data-tab=minimalism]:enabled:hover{background-color:var(--tab-hover)!important;color:var(--tab-ink)!important}
  .arcane-ui [data-tab=minimalism][aria-selected=false]:enabled:hover{--tab-shadow:inset 0 -2px var(--tab-ink)}
}
.arcane-ui [data-tabs=ascii]{position:relative;isolation:isolate;overflow-x:clip;padding-inline:12px!important}
.arcane-ui [data-tabs=ascii]>[role=tab]::before,
.arcane-ui [data-tabs=ascii]>[role=tab]::after{
  content:"";position:absolute;inset:auto -100vw 0;border-block-end:var(--tab-rule);pointer-events:none
}
.arcane-ui [data-tabs=ascii]>[aria-selected=true]::before{inset-inline-start:100%}
.arcane-ui [data-tabs=ascii]>[aria-selected=true]::after{inset-inline-end:100%}
.arcane-ui [data-tabs=ascii]>[role=tab]{--control-hover:none;--control-pressed:none}
.arcane-ui [data-tabs=ascii]>[role=tab]:disabled{opacity:1;color:var(--muted)!important}
.arcane-ui [data-tab=shadcn]{box-shadow:var(--control-rest)}
@media (hover:hover){
  .arcane-ui [data-tabs=ascii]>[role=tab]:enabled:hover{color:var(--accent)!important}
  .arcane-ui [data-tab=shadcn]:enabled:hover{color:var(--tab-hover)!important}
}
.arcane-ui [data-tabs=ascii]>[role=tab]:enabled:is(:active,[data-arcane-held]){color:var(--held)!important}
''';
