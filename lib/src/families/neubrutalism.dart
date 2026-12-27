part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

_FamilyLook _neubrutalismLook(a.ThemePalette p) {
  final String ink = _color(p.foreground);
  final String line = _color(p.border);
  final String sun = _color(p.primary);
  String mark(String path) =>
      _drawing(p.foreground, path, stroke: 3, sharp: true);
  return _FamilyLook(
    selection: (fill: sun, ink: _color(p.primaryForeground)),
    autofill: (fill: 'color-mix(in srgb,$sun 28%,${_color(p.card)})', ink: ink),
    caret: ink,
    backdrop: 'rgb(0 0 0 / .55)',
    scroll: _ScrollLook(
      size: 18,
      inset: 3,
      edge: line,
      track: _color(p.card),
      well: 'inset 0 0 0 3px $line',
      thumb: sun,
      hover: _color(p.info),
      flat: '$line ${_color(p.card)}',
    ),
    part: _PartLook(
      calendar: mark(_squareCalendarPath),
      clock: mark(_squareClockPath),
      clear: mark(_clearPath),
      spin: mark(_spinPath),
      button: (fill: sun, ink: _color(p.primaryForeground)),
      hover: 'color-mix(in srgb,#fff 40%,$sun)',
      border: '2px solid ${_color(p.slabLine(p.primary))}',
      weight: 700,
    ),
    tooltip: {
      'padding': '6px 10px',
      'border': '3px solid ${_color(p.slabLine(p.primary))}',
      'border-radius': '0',
      'background': sun,
      'color': _color(p.primaryForeground),
      'box-shadow': '3px 3px $line',
      'font-family': 'var(--font-control)',
      'font-size': '.875rem',
      'font-weight': '700',
      'line-height': '1.4',
    },
  );
}

_ChoiceLook _neubrutalismChoice(
  a.ThemePalette p,
  _ChoiceKind kind,
  a.ComponentSize size,
  _Paint on,
) {
  final double side = const [22.0, 26.0, 32.0][size.index];
  final String line = _color(p.border);
  final String key = _color(p.slabLine(p.primary));
  final String shadow = '2px 2px $line';
  return switch (kind) {
    _ChoiceKind.check => _ChoiceLook(
      width: side,
      height: side,
      line: 3,
      edge: line,
      edgeOn: key,
      radius: '0',
      off: _color(p.card),
      on: on.fill,
      shadow: shadow,
      markWidth: side - 8,
      markHeight: side - 8,
      mark: on.ink,
      tick: _tickMask(5, sharp: true),
      gap: '10px',
      font: 'var(--font-control)',
      size: 14,
      weight: 700,
      leading: '1.4',
    ),
    _ChoiceKind.radio => _ChoiceLook(
      width: side,
      height: side,
      line: 3,
      edge: line,
      edgeOn: key,
      radius: '50%',
      off: _color(p.card),
      on: on.fill,
      shadow: shadow,
      markWidth: side / 2 - 3,
      markHeight: side / 2 - 3,
      markRadius: '50%',
      mark: on.ink,
      gap: '10px',
      font: 'var(--font-control)',
      size: 14,
      weight: 700,
      leading: '1.5',
    ),
    _ChoiceKind.toggle => _ChoiceLook(
      width: side * 2 + 8,
      height: side + 6,
      line: 3,
      pad: 3,
      edge: line,
      edgeOn: key,
      radius: '0',
      off: _color(p.card),
      on: on.fill,
      shadow: shadow,
      markWidth: side - 6,
      markHeight: side - 6,
      rest: line,
      mark: on.ink,
      gap: '10px',
      font: 'var(--font-control)',
      size: 14,
      weight: 700,
      leading: '1.5',
    ),
  };
}

const String _slabTrigger =
    ':is([data-field=neubrutalism] [data-select-trigger],'
    '[data-picker-trigger=neubrutalism])';
const String _slabBox =
    '[data-field=neubrutalism] :is(input:not([data-frame]>*),textarea,[data-frame])';

const String _neubrutalismCss =
    """
/* Cards and framed actions stand on a slab. Everything else stays flat. */
.arcane-ui :where([data-slab]){
  --control-hover:7px 7px var(--ink);
  --control-lift:calc(var(--slab-step)*-2) calc(var(--slab-step)*-2);
  --card-push:calc(var(--slab-step)*5) calc(var(--slab-step)*5)
}
.arcane-ui [data-tap=neubrutalism]{--control-hover:0 3px var(--ink);--control-pressed:0 5px var(--ink)}
.arcane-ui [data-table-style=neubrutalism] th>button:is(:hover,:active){
  text-decoration-thickness:3px;text-underline-offset:4px
}
.arcane-ui [data-table-style=neubrutalism] th>button:active{text-decoration-thickness:5px}

.arcane-ui :is($_slabTrigger,$_slabBox){
  --field-slab:var(--field-shift) var(--field-shift) var(--field-shadow);box-shadow:var(--field-slab)
}
.arcane-ui $_slabTrigger{--control-lift:none;--control-push:none;box-shadow:var(--field-slab)!important}
.arcane-ui :is($_slabTrigger,$_slabBox):is(:focus,:has(>input:focus)){
  outline:3px solid var(--field-focus);outline-offset:2px;transform:translate(-1px,-1px);
  --field-slab:var(--field-raised) var(--field-raised) var(--field-shadow)
}
.arcane-ui [data-frame=neubrutalism]>button:focus-visible{outline-width:2px;outline-offset:-5px}
.arcane-ui [data-calendar=neubrutalism]:focus-visible{position:relative;z-index:1}

.arcane-ui [data-tab=neubrutalism]::before{
  content:"";position:absolute;left:calc(100% + 3px);top:1px;bottom:-3px;width:4px;background:var(--ink)
}
/* The bottom edge of a tab is the ledge it stands on. */
.arcane-ui [data-tab=neubrutalism]::after{
  content:"";position:absolute;left:-100vw;right:-100vw;bottom:-3px;border-bottom:var(--tab-ledge);pointer-events:none
}
/* Fade a tab without its ledge, which can be the only one in a row. */
.arcane-ui [data-tab=neubrutalism]:disabled{
  opacity:1;color:color-mix(in srgb,currentColor 55%,var(--face))!important;border-color:currentColor!important
}
.arcane-ui [data-tab=neubrutalism]:disabled::before{background:currentColor}
.arcane-ui [data-tab=neubrutalism]:active::before{content:none}
.arcane-ui [data-tab=neubrutalism]:is(:active,[data-arcane-held]){
  background:var(--tab-on)!important;color:var(--tab-on-ink)!important;border-color:var(--tab-on-edge)!important
}
.arcane-ui [data-tab=neubrutalism]:focus-visible{outline-color:currentColor;outline-offset:-7px}

.arcane-ui [data-menu-style=neubrutalism]>[role^=menuitem]:not(:disabled,[aria-disabled=true])$_lit small{color:inherit!important}
.arcane-ui :is(
  [data-menu-style=neubrutalism]>[role^=menuitem],
  [data-print-picker=neubrutalism] [role=option],
  [data-menubar-trigger=neubrutalism],
  [data-sidebar-item=neubrutalism]
):focus-visible{outline:2px solid currentColor;outline-offset:-6px}
.arcane-ui [data-floating-style=neubrutalism] [data-sidebar-item=neubrutalism]:focus-visible{
  background:var(--sidebar-hover)!important;color:var(--sidebar-hover-ink)!important;border-color:var(--sidebar-edge)!important
}
.arcane-ui [data-button-style=neubrutalism][aria-haspopup][aria-expanded=true]{
  background:var(--button-hover-fill)!important;color:var(--button-hover-ink)!important;
  border-color:var(--button-hover-edge)!important
}
@media(hover:hover){
  .arcane-ui [data-tab=neubrutalism]:enabled:hover{
    background:var(--tab-on)!important;color:var(--tab-on-ink)!important;border-color:var(--tab-on-edge)!important
  }
  .arcane-ui [data-sidebar-item=neubrutalism]:not(:disabled):hover{color:var(--sidebar-hover-ink)!important}
}
""";

const String _neubrutalismChoiceCss = """
@media (hover:hover){
  .arcane-ui input[data-choice=neubrutalism]:enabled:hover{translate:-1px -1px;box-shadow:3px 3px var(--ink)}
}
.arcane-ui input[data-choice=neubrutalism]:enabled:active{translate:2px 2px;box-shadow:none}
.arcane-ui input[data-choice=neubrutalism][aria-invalid=true]:not(:focus-visible){border-color:var(--danger);outline:none}
.arcane-ui [role=radiogroup][aria-invalid=true] input[data-choice=neubrutalism]:not(:focus-visible){border-color:var(--danger)}
/* The ring lies on the bright fill of a chosen card. */
.arcane-ui [data-option]>input[data-choice=neubrutalism]{color:inherit;--control-focus:3px solid currentColor}
.arcane-ui input[data-choice=neubrutalism]~span small{font-family:var(--font-sans)}
""";

const String _neubrutalismPanelCss = """
.arcane-ui [data-panel-style=neubrutalism] [data-panel-title]{
  font:700 1.375rem/1.25 var(--font-heading);letter-spacing:0;padding-inline-end:44px
}
.arcane-ui [data-panel-style=neubrutalism]>[data-panel-header]{border:0;padding:24px 24px 0}
.arcane-ui [data-panel-style=neubrutalism]>[data-panel-header]>[data-panel-title]{padding:0;margin:0}
.arcane-ui [data-panel-style=neubrutalism]:not([data-panel-kind=dialog])>[data-panel-body]{padding:16px 24px 24px}
.arcane-ui [data-panel-style=neubrutalism]>[data-panel-close]{top:20px;right:20px}
@media(max-width:600px){.arcane-ui [data-panel-style=neubrutalism]>[data-panel-close]{top:12px;right:12px}}
.arcane-ui [data-panel-style=neubrutalism]>[data-sheet-handle]{height:6px;width:56px;margin:12px auto 4px}
.arcane-ui [data-panel-style=neubrutalism][data-panel-prompt]>[data-panel-body]{
  align-items:flex-start;text-align:start;gap:14px
}
.arcane-ui [data-panel-style=neubrutalism] button[data-panel-close]{
  width:36px;height:36px;border:3px solid var(--panel-line);background:var(--surface);
  box-shadow:3px 3px var(--panel-line);font:16px/1 ArcaneLucide
}
.arcane-ui [data-panel-style=neubrutalism] button[data-panel-close]:hover{
  background:var(--panel-primary);color:#000;transform:none
}
.arcane-ui [data-panel-style=neubrutalism] button[data-panel-close]:active{translate:3px 3px;box-shadow:none}
""";

const String _neubrutalismCommandCss = """
.arcane-ui dialog:has(>div>[data-command-style=neubrutalism]>[data-command-choices]){
  border:3px solid var(--ink)!important;border-radius:0!important;
  max-width:min(calc(100% - 24px),40rem)!important;box-shadow:8px 8px var(--ink)
}
.arcane-ui [data-command-style=neubrutalism] [data-command-search]{
  padding:14px 18px;border-width:3px;min-height:50px
}
.arcane-ui [data-command-style=neubrutalism] [data-command-search] input{height:17px!important}
.arcane-ui [data-command-style=neubrutalism] [data-command-search]:focus-within{
  border-color:var(--cmd-edge);box-shadow:inset 0 -3px var(--cmd-edge)
}
.arcane-ui [data-command-style=neubrutalism] [data-command-item]:enabled:is(:hover,:focus-visible){
  border-color:var(--cmd-active-ink)!important;box-shadow:3px 3px var(--cmd-edge)
}
.arcane-ui [data-command-style=neubrutalism] [data-command-item]:enabled:is(:hover,:focus-visible) kbd{
  background:transparent!important;border-color:currentColor!important
}
.arcane-ui [data-command-style=neubrutalism] [data-command-hints]{
  display:flex;align-items:center;border-top-width:3px;padding-block:8px;padding-inline:18px 96px;
  min-height:calc(max(34px,var(--touch,0px)) + 27px);font-weight:500
}
.arcane-ui dialog>div>[data-command-style=neubrutalism]:has(>[data-command-choices]) + div{padding:0}
.arcane-ui dialog>div>[data-command-style=neubrutalism]:has([data-command-hints]) + div{bottom:13px;inset-inline-end:16px}
.arcane-ui dialog>div>[data-command-style=neubrutalism]:has(>[data-command-choices]) + div button{
  min-height:max(34px,var(--touch,0px))!important;padding:0 12px!important;font-size:.875rem!important;
  --control-rest:2px 2px var(--ink)!important;--control-hover:4px 4px var(--ink)!important;
  --control-push:calc(var(--slab-step)*2) calc(var(--slab-step)*2)!important
}
""";

_OptionLook _neubrutalismOption(a.ThemePalette p) => _OptionLook(
  line: '3px solid ${_color(p.border)}',
  lineOn: '3px solid ${_color(p.slabLine(p.primary))}',
  radius: '0',
  fill: _color(p.card),
  fillOn: _color(p.primary),
  inkOn: _color(p.primaryForeground),
  shadow: 'none',
  shadowOn: '5px 5px ${_color(p.border)}',
);

_TableLook _neubrutalismTable(a.ThemePalette p) {
  final String line = _color(p.border);
  final String card = _color(p.card);
  return _TableLook(
    frame: '3px solid $line',
    radius: '0',
    shadow: '5px 5px $line',
    paper: card,
    head: _color(p.primary),
    headInk: _color(p.primaryForeground),
    headFont: 'var(--font-control)',
    headLine: '3px solid $line',
    line: '2px solid $line',
    hover: _color(p.muted),
    stripe: _color(p.muted),
    picked: (
      fill: 'color-mix(in srgb,${_color(p.primary)} 30%,$card)',
      ink: _color(p.foreground),
    ),
    keys: const {
      'font-family': 'var(--font-control)',
      'font-weight': '700',
      'font-size': '.875rem',
    },
  );
}

_CommandLook _neubrutalismCommand(a.ThemePalette p) => _CommandLook(
  edge: _color(p.border),
  field: _color(p.input),
  active: (fill: _color(p.primary), ink: _color(p.primaryForeground)),
  mark: _color(p.primary),
  key: _color(p.card),
);
