part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

_FamilyLook _asciiLook(a.ThemePalette p) {
  final String ink = _color(p.foreground);
  final String cyan = _color(p.primary);
  final String violet = _color(p.secondaryForeground);
  final String dot =
      'radial-gradient(circle at center,${_color(p.input)} 1px,transparent 1.5px)';
  String mark(String path) => _drawing(p.primary, path, sharp: true);
  return _FamilyLook(
    selection: (fill: cyan, ink: _color(p.background)),
    autofill: (fill: _color(p.primaryContainer), ink: ink),
    caret: cyan,
    backdrop: 'color-mix(in srgb,${_color(p.background)} 86%,transparent)',
    scroll: _ScrollLook(
      size: 12,
      track: '$dot 0 0/100% 6px',
      row: '$dot 0 0/6px 100%',
      thumb: cyan,
      hover: violet,
      flat: '$cyan transparent',
    ),
    part: _PartLook(
      calendar: mark(_squareCalendarPath),
      clock: mark(_squareClockPath),
      clear: mark(_clearPath),
      spin: mark(_spinPath),
      button: (fill: 'transparent', ink: cyan),
      hover: _color(p.primaryContainer),
      line: 'underline',
      weight: 400,
    ),
    // Reverse video, as a terminal marks a status line.
    tooltip: {
      'padding': '4px 1ch',
      'border': 'none',
      'border-radius': '0',
      'background': ink,
      'color': _color(p.background),
      'font-size': '.875rem',
      'line-height': '1.45',
      'text-align': 'center',
    },
  );
}

/// Drawn with characters, so only the colors and the row come from here.
_ChoiceLook _asciiChoice(
  a.ThemePalette p,
  _ChoiceKind kind,
  a.ComponentSize size,
  _Paint on,
) => _ChoiceLook(
  // The advance of the art face is 0.602 em.
  width:
      (kind == _ChoiceKind.toggle ? 7 : 3) *
      .602 *
      const [14.0, 16.0, 18.0][size.index],
  height: 24,
  line: 0,
  edge: 'transparent',
  edgeOn: 'transparent',
  radius: '0',
  off: 'transparent',
  on: 'transparent',
  markWidth: 24,
  markHeight: 24,
  mark: on.fill == _color(p.primary) ? _color(p.success) : on.fill,
  rest: _color(p.primary),
  row: 44,
  gap: '1ch',
  size: const [14.0, 16.0, 18.0][size.index],
  weight: 400,
  leading: '1.6',
);

const String _asciiChoiceCss = """
.arcane-ui input[data-choice=ascii]{
  width:max-content;font:1em/1.5 var(--font-art);white-space:pre;color:var(--c-rest)
}
.arcane-ui input[data-choice=ascii]:checked{color:var(--c-mark)}
.arcane-ui input[data-choice=ascii]:is(*,:checked)::before{
  width:auto;height:auto;background:none;translate:none;direction:ltr
}
.arcane-ui input[data-choice=ascii][type=checkbox]::before{content:"[ ]" / ""}
.arcane-ui input[data-choice=ascii][type=checkbox]:checked::before{content:"[×]" / ""}
.arcane-ui input[data-choice=ascii][type=checkbox]:indeterminate::before{content:"[-]" / ""}
.arcane-ui input[data-choice=ascii][type=radio]::before{content:"( )" / ""}
.arcane-ui input[data-choice=ascii][type=radio]:checked::before{content:"(●)" / ""}
.arcane-ui input[data-choice=ascii][role=switch]::before{content:"(●)────" / ""}
.arcane-ui input[data-choice=ascii][role=switch]:checked::before{content:"────(●)" / ""}
.arcane-ui input[data-choice=ascii][role=switch]:dir(rtl)::before{scale:-1 1}
.arcane-ui .check:has(>input[data-choice=ascii]:disabled){opacity:1;color:var(--muted)}
.arcane-ui input[data-choice=ascii]:disabled{color:inherit}
.arcane-ui input[data-choice=ascii]:is([aria-invalid=true],[role=radiogroup][aria-invalid=true] *){color:var(--danger)}
.arcane-ui input[data-choice=ascii][aria-invalid=true]:not(:focus-visible){outline:none}
.arcane-ui input[data-choice=ascii][type=checkbox][aria-invalid=true]::before{content:"[!]" / ""}
.arcane-ui input[data-choice=ascii][type=radio]:is([aria-invalid=true],[role=radiogroup][aria-invalid=true] *):not(:checked)::before{content:"(!)" / ""}
.arcane-ui input[data-choice=ascii][role=switch][aria-invalid=true]::before{content:"(!)────" / ""}
.arcane-ui input[data-choice=ascii][role=switch][aria-invalid=true]:checked::before{content:"────(!)" / ""}
.arcane-ui [data-option]:has(>input[data-choice=ascii]){position:relative}
.arcane-ui [data-option]:has(>input[data-choice=ascii])::after{
  content:"";position:absolute;inset:0;pointer-events:none;background:var(--muted);mask:var(--cells)
}
.arcane-ui [data-option]:has(>input[data-choice=ascii]:checked)::after{background:var(--accent)}
.arcane-ui [data-option]:has(>input[data-choice=ascii]:disabled)::after{background:var(--muted);mask:var(--cells-dashed)}
.arcane-ui [role=radiogroup][aria-invalid=true] [data-option]:has(>input[data-choice=ascii])::after{background:var(--danger)}
.arcane-ui [data-option]:has(>input[data-choice=ascii]:focus-visible)::after{mask:var(--cells-twin)}
@media (hover:hover){
  .arcane-ui .check:has(>input[data-choice=ascii]:enabled):hover{color:var(--accent)}
  .arcane-ui [data-option]:has(>input[data-choice=ascii]:enabled):hover::after{background:var(--ink)}
}
.arcane-ui .check:has(>input[data-choice=ascii]:enabled):active,
.arcane-ui .check:active>input[data-choice=ascii]:enabled{color:var(--held)}
.arcane-ui [data-option]:has(>input[data-choice=ascii]:enabled):active::after{background:var(--held);mask:var(--cells-twin)}
""";

/// Violet under the pointer and green while held, for text without a frame.
const String _asciiStateCss = """
@media (hover:hover){.arcane-ui [data-item-link=ascii]:hover>span{color:var(--lit)!important}}
.arcane-ui [data-item-link=ascii]:active>span{color:var(--held)!important}
.arcane-ui button[data-disclosure=ascii]:enabled:is(:active,[data-arcane-held]){
  background:var(--disclosure-held)!important
}
.arcane-ui button[data-disclosure=ascii]:enabled:is(:active,[data-arcane-held]) :is([data-disclosure-summary] span,[data-disclosure-icon]){
  color:var(--held)!important
}
.arcane-ui [data-sidebar-item=ascii]:enabled:is(:active,[data-arcane-held]){
  --tree-color:var(--held)!important;--accent:var(--held);color:var(--held)!important
}
/* The edge of a scroll area would cut a ring around the row. */
.arcane-ui .scroll-area [data-sidebar-item=ascii]:focus-visible{outline-offset:-2px}
.arcane-ui [data-table-style=ascii] th>button{--control-hover:none;--control-pressed:none}
@media (hover:hover){.arcane-ui [data-table-style=ascii] th>button:hover{color:var(--lit)}}
.arcane-ui [data-table-style=ascii] th>button:is(:active,[data-arcane-held]){color:var(--held)}
/* Rows of a list that are not a choice start where the choices do. */
.arcane-ui [data-menu-style=ascii] [role=listbox]>:not([role=option]){display:block;padding:4px 10px}
.arcane-ui [data-command-style=ascii] [data-command-results]>:not([data-command-item],[data-command-group]){padding:6px 8px}
""";

_OptionLook _asciiOption(a.ThemePalette p) => const _OptionLook(
  line: 'none',
  lineOn: 'none',
  radius: '0',
  fill: 'transparent',
  fillOn: 'transparent',
  side: 6,
  gutter: 12,
  cardGutter: 18,
);

_TableLook _asciiTable(a.ThemePalette p) {
  final String page = _color(p.background);
  final String rule =
      '1.5px solid color-mix(in srgb,${_color(p.primary)} 56%,$page)';
  return _TableLook(
    frame: 'none',
    column: rule,
    radius: '0',
    paper: page,
    head: page,
    headInk: _color(p.primary),
    headLine: rule,
    line:
        '1px dashed color-mix(in srgb,${_color(p.mutedForeground)} 45%,$page)',
    hover: 'color-mix(in srgb,${_color(p.primary)} 8%,$page)',
    stripe: 'color-mix(in srgb,${_color(p.primary)} 5%,$page)',
    picked: (
      fill: 'color-mix(in srgb,${_color(p.primary)} 16%,$page)',
      ink: _color(p.foreground),
    ),
    keys: {'font-weight': '400', 'color': _color(p.primary)},
  );
}

_CommandLook _asciiCommand(a.ThemePalette p) => _CommandLook(
  edge: _color(p.border),
  field: _color(p.background),
  active: (fill: _color(p.foreground), ink: _color(p.background)),
  mark: _color(p.warning),
  key: _color(p.secondaryForeground),
);
