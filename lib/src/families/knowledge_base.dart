part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

_FamilyLook _knowledgeBaseLook(a.ThemePalette p) {
  final String ink = _color(p.foreground);
  final String rule = _color(p.input);
  final String navy = _color(p.primary);
  String mark(String path) => _drawing(p.primary, path, stroke: 1.6);
  // A highlighter, so the marked passage keeps its own ink.
  final _Paint marker = (fill: p.isDark ? '#5b4a1d' : '#f3dc8c', ink: ink);
  return _FamilyLook(
    selection: marker,
    marked: marker,
    autofill: (fill: _color(p.accent), ink: ink),
    caret: navy,
    backdrop: p.isDark ? 'rgb(8 11 18 / .66)' : 'rgb(20 26 38 / .42)',
    leaf: '4px 4px ${_color(p.muted)},4px 4px 0 1px $rule',
    // A ruled gutter with a slug of type in it.
    scroll: _ScrollLook(
      size: 13,
      inset: 3,
      track: _color(p.muted),
      well: 'inset 0 0 0 1px ${_color(p.border)}',
      thumb: rule,
      hover: navy,
      flat: '$rule ${_color(p.muted)}',
    ),
    part: _PartLook(
      calendar: mark(_calendarPath),
      clock: mark(_clockPath),
      clear: mark(_clearPath),
      spin: mark(_spinPath),
      button: (fill: _color(p.secondary), ink: ink),
      hover: _color(p.accent),
      border: '1px solid $rule',
      weight: 600,
    ),
    tooltip: {
      'padding': '5px 11px 6px',
      ..._runningEdge(p),
      'background': _color(p.popover),
      'color': _color(p.popoverForeground),
      'box-shadow': '0 2px 6px rgb(0 0 0 / .14)',
      'font-size': '.875rem',
      'font-style': 'italic',
      'line-height': '1.4',
    },
  );
}

const String _doubleRule = '3px double var(--ink)';

/// The frame of a sheet that floats, with the rules of a running head on top.
Map<String, String> _runningEdge(a.ThemePalette p) => {
  'border': '1px solid ${_color(p.input)}',
  'border-top': '3px double ${_color(p.foreground)}',
  'border-radius': '0',
};

h.Component _penMark(Map<String, String> css) =>
    _el('span', attrs: {'aria-hidden': 'true', 'data-pen-mark': ''}, css: css);

/// Whether [mark] is a tick, which this family draws with a pen.
bool _penned(a.ArcaneTheme theme, a.ArcaneGlyph mark) =>
    mark.name == 'check' &&
    theme.controls.buttonStyle == a.ButtonStyleId.knowledgeBase;

/// A pen stroke that starts low in the box and leaves it at the top.
String _penTick(String ink) => _image(
  '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill="$ink" d="$_penStroke"/></svg>',
);

const String _penStroke =
    'M1.8 12.4C4 11 6 12.6 8.2 16.8 11.6 9.6 16 4.4 22.6.6 17.2 7 13 13.4 9.8 21.2 8.8 23 7.4 23 6.6 21.4 5 17.4 3.8 15 1.8 12.4z';

_ChoiceLook _knowledgeBaseChoice(
  a.ThemePalette p,
  _ChoiceKind kind,
  a.ComponentSize size,
  _Paint on,
) {
  final double side = const [14.0, 16.0, 20.0][size.index];
  final double text = const [14.0, 15.0, 17.0][size.index];
  final String edge = _color(p.input);
  final String paper = _color(p.popover);
  // The secondary paper color would not show as ink.
  final String ink = on.fill == _color(p.secondary)
      ? _color(p.foreground)
      : on.fill;
  final double cell = side + 4;
  final String slot =
      'linear-gradient($edge,$edge) center/1px 100% no-repeat $paper';
  return switch (kind) {
    _ChoiceKind.check => _ChoiceLook(
      width: side,
      height: side,
      line: 1,
      edge: edge,
      edgeOn: ink,
      radius: '0',
      off: paper,
      on: paper,
      markWidth: side * 1.3,
      markHeight: side * 1.3,
      mark: ink,
      tick: '${_penTick('#000')} center/contain no-repeat',
      size: text,
      weight: 400,
      leading: '1.45',
    ),
    _ChoiceKind.radio => _ChoiceLook(
      width: side,
      height: side,
      line: 1,
      edge: edge,
      edgeOn: ink,
      radius: '50%',
      off: paper,
      on: paper,
      markWidth: side / 2,
      markHeight: side / 2,
      markRadius: '50%',
      mark: ink,
      size: text,
      weight: 400,
      leading: '1.45',
    ),
    _ChoiceKind.toggle => _ChoiceLook(
      width: cell * 2 + 2,
      height: side + 6,
      line: 1,
      edge: edge,
      edgeOn: ink,
      radius: '0',
      off: slot,
      on: slot,
      markWidth: cell,
      markHeight: side + 4,
      rest:
          'linear-gradient($edge,$edge) center/1px 45% no-repeat ${_color(p.accent)}',
      mark: '${_penTick(on.ink)} center/62% no-repeat $ink',
      size: text,
      weight: 400,
      leading: '1.45',
    ),
  };
}

_OptionLook _knowledgeBaseOption(a.ThemePalette p) => _OptionLook(
  line: '1px solid ${_color(p.input)}',
  lineOn: '1px solid ${_color(p.primary)}',
  radius: '0',
  fill: _color(p.popover),
  fillOn: _color(p.accent),
  shadowOn: 'inset 0 0 0 1px ${_color(p.primary)}',
  alarm: _optionAlarm,
);

_TableLook _knowledgeBaseTable(a.ThemePalette p) => _TableLook(
  frame: 'none',
  radius: '0',
  shadow:
      'inset 0 2px ${_color(p.foreground)},inset 0 -2px ${_color(p.foreground)}',
  well: '2px 0',
  paper: 'transparent',
  head: 'transparent',
  headInk: _color(p.foreground),
  headLine: '1px solid ${_color(p.foreground)}',
  headCaps: 'small-caps',
  headTracking: '.4px',
  figures: 'lining-nums tabular-nums',
  line: '1px solid ${_color(p.border)}',
  hover: _color(p.muted),
  stripe: 'color-mix(in srgb,${_color(p.muted)} 60%,transparent)',
  picked: (fill: _color(p.accent), ink: _color(p.accentForeground)),
);

_CommandLook _knowledgeBaseCommand(a.ThemePalette p) => _CommandLook(
  edge: _color(p.border),
  field: _color(p.background),
  active: (fill: _color(p.secondary), ink: _color(p.primary)),
  mark: _color(p.primary),
  key: _color(p.background),
);

/// The shade a letterpress leaves inside the edge of a pressed block.
const String _deboss =
    'inset 0 2px 3px rgb(0 0 0/.34),'
    'inset 0 0 0 1px color-mix(in srgb,var(--ring) 55%,transparent)';

const String _ribbonCut =
    'polygon(0 0,100% 0,calc(100% - var(--notch)) 50%,100% 100%,0 100%)';

/// Drawings that no property of an element can hold. Every rule names its
/// family, so a nested theme keeps its own.
final String _knowledgeBaseCss =
    '''
.arcane-ui [data-inlay]::after{
  content:"";position:absolute;inset:2px;border:1px solid var(--inlay);pointer-events:none
}
.arcane-ui [data-button-style=knowledgeBase]:not([data-arcane-control=link]),.arcane-ui [data-toggle=knowledgeBase]{--control-push:0 1px}
.arcane-ui :is([data-tab=knowledgeBase],[data-menubar-trigger=knowledgeBase],[data-nav-trigger=knowledgeBase]){--control-hover:none;--control-pressed:$_deboss}
.arcane-ui [data-toggle=knowledgeBase][data-joined]{margin:0 0 -1px;margin-inline-end:-1px}
.arcane-ui [data-toggle=knowledgeBase][aria-pressed=true]{z-index:1}
/* A neighbor must not cover the ring. */
.arcane-ui :is([data-toggle=knowledgeBase],[data-tab=knowledgeBase],[data-sidebar-item=knowledgeBase]):focus-visible{z-index:3}
.arcane-ui [data-toggle=knowledgeBase][data-joined]:focus-visible{box-shadow:0 0 0 3px var(--face)}
@media(hover:hover){
  .arcane-ui [data-toggle=knowledgeBase]:enabled:hover{z-index:1;border-color:var(--accent)!important}
}
.arcane-ui [data-tab=knowledgeBase][aria-selected=true]{padding-block-end:3px!important}
.arcane-ui [data-tab=knowledgeBase][aria-selected=true]::after,
.arcane-ui [data-sidebar-item=knowledgeBase][data-sidebar-selected]::after{
  content:"";position:absolute;background:var(--ribbon,var(--accent));pointer-events:none;
  clip-path:polygon(0 0,100% 0,100% 100%,50% calc(100% - 4px),0 100%)
}
.arcane-ui [data-tab=knowledgeBase][aria-selected=true]::after{top:-3px;inset-inline-end:6px;width:8px;height:19px}
.arcane-ui [data-sidebar-item=knowledgeBase]{position:relative}
.arcane-ui [data-sidebar-item=knowledgeBase][data-sidebar-selected]::after{top:-2px;inset-inline-start:2px;width:6px;height:17px}
@media(hover:hover){
  .arcane-ui [data-tab=knowledgeBase]:enabled:not([aria-selected=true]):hover{
    color:var(--ink)!important;background:var(--surface)!important
  }
}
.arcane-ui [data-meter-run=marker]{--notch:7px;clip-path:$_ribbonCut}
.arcane-ui [data-meter-run=marker]:dir(rtl){clip-path:polygon(0 0,100% 0,100% 100%,0 100%,var(--notch) 50%)}
.arcane-ui [data-meter-run][data-meter-full]{clip-path:none}
.arcane-ui [data-meter-run=ribbon]{
  --notch:7px;clip-path:polygon(0 0,100% 0,calc(100% - var(--notch)) 50%,100% 100%,0 100%,var(--notch) 50%)
}
.arcane-ui [data-spinner=knowledgeBase]>span{
  width:var(--lozenge);height:var(--lozenge);rotate:45deg;box-shadow:inset 0 0 0 1px currentColor
}
.arcane-ui [data-spinner=knowledgeBase]>span:first-child{background:currentColor}
@keyframes meter-ink{0%,60%,to{background:transparent}20%,40%{background:currentColor}}
@media(prefers-reduced-motion:no-preference){
  .arcane-ui .meter-ink>span{animation:meter-ink 1.2s ease-in-out infinite paused}
  .arcane-ui .meter-ink>span:nth-child(2){animation-delay:.2s}
  .arcane-ui .meter-ink>span:nth-child(3){animation-delay:.4s}
  .arcane-ui .meter-ink[data-motion-visible]>span{animation-play-state:running}
}
/* Zeros and ones must not read as letters in a control or a record. */
.arcane-ui :is([data-button-style=knowledgeBase],[data-toggle=knowledgeBase],[data-tab=knowledgeBase],
  [data-page-style=knowledgeBase],[data-picker-trigger=knowledgeBase]),
.arcane-ui [data-field=knowledgeBase] :is(input,textarea,[data-select-trigger]){font-variant-numeric:lining-nums}
.arcane-ui [data-calendar=knowledgeBase]{font-variant-numeric:lining-nums tabular-nums}
.arcane-ui [data-lozenge]::after{
  content:"";position:absolute;left:50%;top:50%;width:var(--lozenge);height:var(--lozenge);
  translate:-50% -50%;rotate:45deg;background:currentColor
}
$_bookFrame:not([aria-invalid=true],:has(>[aria-invalid=true])){
  box-shadow:inset 0 -1px var(--field-state-edge,var(--field-edge))
}
@media(hover:hover){
  $_bookFrame:not(:disabled,:has(>:disabled),[readonly],:has(>[readonly]),[aria-invalid=true],:has(>[aria-invalid=true])):hover{
    --field-state-edge:var(--field-focus)
  }
}
$_bookTrigger:not([aria-invalid=true]){--control-hover:none;--control-pressed:none}
$_bookTrigger:enabled:not([aria-invalid=true]):active{box-shadow:$_deboss}
$_bookTrigger:disabled{opacity:.55}
.arcane-ui [data-frame=knowledgeBase]>span{color:var(--muted)}
.arcane-ui [data-field=knowledgeBase] textarea{
  /* The first layer keeps the margin above the first line free of rules. */
  background:
    linear-gradient(var(--ledger-paper) 0 0) top/100% var(--ledger-top) no-repeat local padding-box padding-box,
    linear-gradient(to top,var(--ledger-rule) 1px,transparent 1px) top/100% 1lh local content-box padding-box,
    var(--ledger-paper)!important
}
.arcane-ui [data-alert-margin]::before{
  content:"";position:absolute;inset-block:0;inset-inline-start:0;width:var(--alert-margin);
  background:var(--alert-fill);border-inline-end:var(--alert-rule)
}
.arcane-ui [data-pen-mark]{
  width:18px;height:18px;flex:none;background:currentColor;mask:${_penTick('#000')} center/contain no-repeat
}
.arcane-ui dialog:has(>div>[data-command-style=knowledgeBase]>[data-command-choices]){
  border-color:var(--c-edge)!important;box-shadow:var(--leaf)
}
.arcane-ui dialog>div:has(>[data-command-style=knowledgeBase]>[data-command-choices])>h2{
  position:static;clip-path:none;width:auto;height:auto;padding:14px 16px 10px;border-bottom:$_doubleRule;
  font:400 1.5rem/1.25 var(--font-heading)!important
}
.arcane-ui [data-command-style=knowledgeBase] [data-command-hints]{
  display:flex;align-items:center;min-height:calc(max(28px,var(--touch,0px)) + 12px);padding-block:6px;padding-inline:16px 80px;font-size:.875rem
}
.arcane-ui dialog>div>[data-command-style=knowledgeBase]:has([data-command-hints])+div{
  bottom:0;padding:6px 12px;--command-foot:12px
}
.arcane-ui [data-command-style=knowledgeBase] [data-command-group]{
  font-size:1rem!important;font-variant-caps:small-caps;letter-spacing:.03em
}
.arcane-ui [data-command-style=knowledgeBase] kbd{font-size:.875rem!important;color:var(--muted)}
/* Rows with an icon or a tick set the edge for every label of their menu. */
.arcane-ui [data-menu-style=knowledgeBase]{--menu-inset:14px}
.arcane-ui [data-menu-style=knowledgeBase]:has(>:is([role=menuitemcheckbox],[role=menuitemradio],[role=option])){--menu-inset:36px}
.arcane-ui [data-menu-style=knowledgeBase]:has(>[data-menu-index]>[aria-hidden]:first-child:not([data-pen-mark],[data-menu-dot])){--menu-inset:42px}
.arcane-ui [data-menu-style=knowledgeBase]>[data-menu-index]:has(>[aria-hidden]:first-child:not([data-pen-mark],[data-menu-dot])){--menu-inset:14px}
.arcane-ui [data-menu-style=knowledgeBase]>[data-menu-index]>[aria-hidden]:first-child:not([data-pen-mark],[data-menu-dot]){min-width:20px;text-align:center}
.arcane-ui [data-menu-style=knowledgeBase] [data-combo-search]{padding:0}
.arcane-ui [data-menu-style=knowledgeBase] [data-combo-search]:focus-within{border-color:var(--option-mark);box-shadow:inset 0 -1px var(--option-mark)}
.arcane-ui [data-menu-style=knowledgeBase] [data-combo-search] input:focus{outline:none}
$_knowledgeBaseStates
@media(forced-colors:active){
  .arcane-ui :is([data-pen-mark],[data-meter-run],[data-spinner=knowledgeBase]>span:first-child,[data-lozenge]::after){forced-color-adjust:none;background:CanvasText!important}
  .arcane-ui [data-tab=knowledgeBase][aria-selected=true]::after{forced-color-adjust:none;background:Highlight}
}
''';

const String _bookTrigger =
    '.arcane-ui :is([data-field=knowledgeBase] [data-select-trigger],'
    '[data-picker-trigger=knowledgeBase])';
const String _bookFrame =
    '.arcane-ui :is([data-field=knowledgeBase] :is(input:not([data-frame]>*),textarea,[data-select-trigger],[data-frame]),'
    '[data-picker-trigger=knowledgeBase])';

/// How the parts answer to a pointer and to the keyboard.
const String _knowledgeBaseStates =
    '''
@media(hover:hover){
  .arcane-ui :is(.check:hover>input[data-choice=knowledgeBase],input[data-choice=knowledgeBase]:hover):enabled{
    border-color:var(--ring);box-shadow:0 0 0 1px var(--ring)
  }
  .arcane-ui label.check[data-option]:has(>input[data-choice=knowledgeBase]:enabled):hover{border-color:var(--option-edge,var(--ring))!important}
  .arcane-ui [data-trail=knowledgeBase] :is(a,button):hover{--crumb-line:underline 1px}
  .arcane-ui [data-item-link=knowledgeBase]:hover>span{text-decoration-thickness:2px!important}
  .arcane-ui [data-table-style=knowledgeBase] th>button:hover{color:var(--accent);text-decoration-thickness:1px}
  .arcane-ui [data-tab=knowledgeBase][aria-selected=true]:enabled:hover::after{height:25px}
  .arcane-ui [data-sidebar-item=knowledgeBase][data-sidebar-selected]:hover::after{height:23px}
  .arcane-ui [data-splitter=knowledgeBase]:hover{--split-fill:var(--surface);--split-edge:var(--ring)}
}
.arcane-ui :is(.check:active>input[data-choice=knowledgeBase],input[data-choice=knowledgeBase]:active):enabled{
  border-color:var(--ring);background-color:color-mix(in srgb,var(--ring) 22%,var(--surface));
  box-shadow:0 0 0 1px var(--ring),$_deboss
}
.arcane-ui label.check[data-option]:has(>input[data-choice=knowledgeBase]:enabled):active{box-shadow:$_deboss!important}
/* The mark itself turns red, on its own edge. */
.arcane-ui input[data-choice=knowledgeBase]:is([aria-invalid=true],[role=radiogroup][aria-invalid=true] *):not(:focus-visible){
  outline:2px solid var(--danger);outline-offset:-2px
}
.arcane-ui [data-trail=knowledgeBase] :is(a,button){--control-hover:none;--control-pressed:none}
.arcane-ui [data-trail=knowledgeBase] :is(a,button):active{--crumb-line:underline 2px}
.arcane-ui [data-item-link=knowledgeBase]:active>span{color:var(--ink)!important}
.arcane-ui [data-disclosure=knowledgeBase][data-underline]:active [data-disclosure-summary]{text-decoration:underline 2px;text-underline-offset:4px}
.arcane-ui [data-table-style=knowledgeBase]{--cell-pad:8.5px;--cell-align:baseline}
.arcane-ui [data-table-style=knowledgeBase] th>button{--control-hover:none;--control-pressed:none}
.arcane-ui [data-table-style=knowledgeBase] th>button:active{color:var(--accent);text-decoration-thickness:2px}
.arcane-ui [data-table-style=knowledgeBase] th>button:focus-visible{outline-color:var(--ring)}
.arcane-ui [data-splitter=knowledgeBase]:active{--split-fill:var(--ring);--split-edge:var(--ring);--split-dot:var(--surface)}
.arcane-ui [data-card-style=knowledgeBase][data-arcane-control=card]{
  --control-hover:inset 0 0 0 1px var(--ring),var(--card-shadow);--control-pressed:$_deboss,var(--card-shadow)
}
.arcane-ui [data-card-style=knowledgeBase][data-arcane-control=card]::after{box-shadow:inset 0 0 0 1px var(--ring)}
.arcane-ui [data-card-style=knowledgeBase][data-arcane-control=card]:is(:active,[data-arcane-held])::after{box-shadow:$_deboss}
.arcane-ui :is([data-menu-style=knowledgeBase],[data-command-style=knowledgeBase]) :is([role^=menuitem],[role=option],[data-command-item]):focus-visible{outline-offset:-3px}
.arcane-ui [data-scroll=knowledgeBase]:focus-visible{outline-width:2px;outline-offset:3px}
@media(prefers-reduced-motion:no-preference){
  .arcane-ui :is([data-tab=knowledgeBase],[data-sidebar-item=knowledgeBase])::after{transition:height var(--transition-fast)}
}
''';
