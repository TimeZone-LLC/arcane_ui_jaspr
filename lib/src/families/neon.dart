part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Light around a control that is focused or open.
String _neonHalo(String tone) =>
    '0 0 14px color-mix(in srgb,$tone 45%,transparent)';

/// The lamp near the lower edge of a key.
String _neonLamp(a.ThemePalette p, bool on) {
  final String lamp = _color(p.lamp(on));
  return 'linear-gradient($lamp,$lamp) center calc(100% - 4px)/14px 2px no-repeat';
}

/// A light wash of the accent, for rows under the pointer.
String _neonWash(a.ThemePalette p) =>
    'color-mix(in srgb,${_color(p.ring)} 12%,transparent)';

/// Fill and label of a key while it is held, read by [_neonCss].
Map<String, String> _neonHeld(a.ThemePalette p, int ink, int fill) => {
  '--key-held': _color(p.touched(fill, held: true)),
  '--key-held-ink': _color(p.heldInk(ink, fill)),
};

_FamilyLook _neonLook(a.ThemePalette p) {
  final String ink = _color(p.foreground);
  final String lit = _color(p.ring);
  final String bed = _color(p.bed);
  final String slug = _color(
    a.PaletteGenerator.blendColors(p.ring, p.bed, .75),
  );
  return _FamilyLook(
    selection: (fill: lit, ink: _color(p.background)),
    autofill: (
      fill: _color(a.PaletteGenerator.blendColors(p.ring, p.well, .12)),
      ink: ink,
    ),
    caret: lit,
    backdrop: p.isDark ? 'rgb(2 6 5 / .72)' : 'rgb(8 28 20 / .5)',
    scroll: _ScrollLook(
      size: 12,
      inset: 4,
      radius: '6px',
      track: bed,
      thumb: slug,
      hover: lit,
      flat: '$slug $bed',
    ),
    part: _PartLook(
      calendar: _drawing(p.ring, _calendarPath),
      clock: _drawing(p.ring, _clockPath),
      clear: _drawing(p.ring, _clearPath),
      spin: _drawing(p.ring, _spinPath),
      button: (fill: _color(p.secondary), ink: ink),
      hover: _color(p.accent),
      border: '1px solid ${_color(p.controlLine)}',
      radius: '3px',
      weight: 600,
    ),
    tooltip: {
      'padding': '5px 9px',
      'border': '1px solid ${_color(p.controlLine)}',
      'border-radius': '3px',
      'background': _color(p.popover),
      'color': ink,
      'font-size': '.8125rem',
      'line-height': '1.4',
    },
  );
}

_ChoiceLook _neonChoice(
  a.ThemePalette p,
  _ChoiceKind kind,
  a.ComponentSize size,
  _Paint on,
) {
  final double side = const [16.0, 20.0, 24.0][size.index];
  final String well = _color(p.well);
  final String line = _color(p.controlLine);
  return switch (kind) {
    _ChoiceKind.check => _ChoiceLook(
      width: side,
      height: side,
      line: 1,
      edge: line,
      edgeOn: on.fill,
      radius: '3px',
      off: well,
      on: on.fill,
      markWidth: side - 4,
      markHeight: side - 4,
      mark: on.ink,
      tick: _tickMask(3, sharp: true),
      gap: '10px',
      size: 15,
      weight: 500,
      leading: '1.4',
    ),
    _ChoiceKind.radio => _ChoiceLook(
      width: side,
      height: side,
      line: 1,
      edge: line,
      edgeOn: on.fill,
      radius: '50%',
      off: well,
      on: well,
      markWidth: side / 2,
      markHeight: side / 2,
      markRadius: '50%',
      mark: on.fill,
      gap: '10px',
      size: 15,
      weight: 500,
      leading: '1.4',
    ),
    // A lever in a slot. By day the slot of a live one is dark glass.
    _ChoiceKind.toggle => _ChoiceLook(
      width: side * 2 + 4,
      height: side + 4,
      line: 1,
      pad: 2,
      edge: line,
      edgeOn: on.fill,
      radius: '4px',
      off: well,
      on: p.isDark ? 'color-mix(in srgb,${on.fill} 18%,$well)' : on.fill,
      markWidth: side - 2,
      markHeight: side - 2,
      markRadius: '2px',
      rest: line,
      mark: p.isDark ? on.fill : on.ink,
      gap: '10px',
      size: 15,
      weight: 500,
      leading: '1.4',
    ),
  };
}

_OptionLook _neonOption(a.ThemePalette p) => _OptionLook(
  line: '1px solid ${_color(p.controlLine)}',
  lineOn: '1px solid ${_color(p.ring)}',
  radius: '4px',
  fill: _color(p.card),
  fillOn: _color(p.latched(p.card)),
  alarm: _optionAlarm,
);

/// Small engraved labels over groups, columns and values.
const Map<String, String> _neonCaption = {
  'font-family': 'var(--font-mono)',
  'font-size': '.6875rem',
  'font-weight': '700',
  'line-height': '1.5',
  'letter-spacing': '.05em',
  'text-transform': 'uppercase',
};

_TableLook _neonTable(a.ThemePalette p) {
  final String card = _color(p.card);
  final String lit = _color(p.ring);
  final String line = '1px solid ${_color(p.border)}';
  return _TableLook(
    frame: line,
    radius: '4px',
    paper: card,
    head: _color(p.secondary),
    headInk: _color(p.mutedForeground),
    headCase: 'uppercase',
    headFont: 'var(--font-mono)',
    headLine: line,
    line: line,
    hover: 'color-mix(in srgb,$lit 7%,$card)',
    stripe: 'color-mix(in srgb,${_color(p.secondary)} 55%,$card)',
    picked: (fill: _color(p.latched(p.card)), ink: _color(p.foreground)),
    keys: {
      ..._neonCaption,
      'line-height': '1.625rem',
      'color': _color(p.mutedForeground),
    },
  );
}

_CommandLook _neonCommand(a.ThemePalette p) => _CommandLook(
  edge: _color(p.border),
  field: _color(p.well),
  active: (fill: _neonWash(p), ink: _color(p.glow)),
  mark: _color(p.ring),
  key: _color(p.secondary),
);

/// One opaque panel for every kind of menu.
_MenuSkin _neonMenuSkin(a.ArcaneTheme theme, {required bool bar}) {
  final a.ThemePalette p = theme.colors.roles!;
  final String ink = _color(p.popoverForeground);
  return _MenuSkin(
    panel: {
      'width': 'max-content',
      'min-width': 'min(${bar ? '13rem' : '10rem'},100vw - 2rem)',
      'max-width': 'calc(100vw - 2rem)',
      'padding': '4px',
      'background': _color(p.popover),
      'border': '1px solid ${_color(p.controlLine)}',
      'border-radius': '4px',
      'box-shadow':
          '0 14px 32px ${p.isDark ? 'rgb(0 0 0/.6)' : 'rgb(7 19 15/.18)'}',
      'color': ink,
      'overflow-x': 'hidden',
      if (p.isDark) '--menu-danger-mix': '18%',
    },
    separator: {
      'height': '1px',
      'background': _color(p.border),
      'margin': '4px -4px',
    },
    row: (item, checked, destructive) => {
      'min-height': '34px',
      'padding': '6px 10px',
      if (checked != null) 'padding-inline-start': '32px',
      'font-size': '.875rem',
      'line-height': '1.25rem',
      'font-weight': '500',
      'color': destructive ? 'var(--danger)' : ink,
      'background': 'transparent',
      'border': 'none',
      'border-radius': '2px',
      if (!item.enabled) 'opacity': '.5',
    },
    indicators: (checked, radio) => [
      if (checked)
        _menuMark(radio: radio, start: '11px', color: _color(p.glow)),
    ],
    hover: _neonWash(p),
    hoverInk: _color(p.glow),
    heading: {
      ..._neonCaption,
      'padding': '8px 10px 4px',
      'color': _color(p.mutedForeground),
    },
    shortcut: {'font-family': 'var(--font-mono)', 'font-size': '.75rem'},
  );
}

/// Windows for the digits of a code, behind the one editor that takes them.
h.Component _neonCode(a.FieldFace f, a.OtpField code, h.Component editor) {
  final int next = math.min(code.value?.length ?? 0, code.length - 1);
  final double step = f.size.pick(-4, 0, 8);
  final double gaps = f.digitGap * (code.length - 1);
  return _el(
    'div',
    attrs: {'data-code': 'neon'},
    css: {
      '--field-edge': _color(f.border),
      '--field-focus': _color(f.ring),
      'container-type': 'inline-size',
      'position': 'relative',
      'direction': 'ltr',
      'display': 'grid',
      'grid-template-columns': 'repeat(${code.length},minmax(0,1fr))',
      'gap': _px(f.digitGap),
      'width': 'min(100%,${_px((f.digitWidth + step) * code.length + gaps)})',
      'height': 'max(${_px(f.digitHeight + step)},var(--touch,0px))',
    },
    children: [
      for (int i = 0; i < code.length; i++)
        _el(
          'span',
          attrs: {'aria-hidden': 'true', if (i == next) 'data-next': ''},
          css: {
            'border':
                '${_px(f.borderWidth)} solid var(--field-state-edge,var(--field-edge))',
            'border-radius': _px(f.radius),
            'background': 'var(--field-state-fill,${_color(f.fill)})',
          },
        ),
      _el(
        'span',
        css: {
          'position': 'absolute',
          'inset': '0',
          'overflow': 'hidden',
          'display': 'flex',
        },
        children: [editor],
      ),
    ],
  );
}

/// The tracking puts each digit in the middle of its window. The editor is
/// wider than the row, so the caret after the last digit never scrolls it.
Map<String, String> _neonDigits(a.FieldFace f, int length) {
  final String gap = _px(f.digitGap);
  final String pitch = '(100cqi + $gap)/$length';
  return {
    ..._frameless,
    'outline': 'none',
    'opacity': '1',
    'height': 'auto',
    'align-self': 'stretch',
    'flex': 'none',
    'width': 'calc(100cqi + 6ch)',
    'max-width': 'none',
    'padding-inline-start': 'calc(($pitch - $gap - 1ch)/2)',
    'font-family': _family(f.digitFont),
    'font-size': _rem(f.digitSize),
    'font-weight': '${f.digitWeight}',
    'letter-spacing': 'calc($pitch - 1ch)',
  };
}

/// The pointer moves the edge and the fill. Light belongs to focus alone.
final String _neonCss =
    '''
.arcane-ui :is([data-button-style=neon],[data-toggle=neon],[data-tab=neon],[data-page-style=neon],[data-calendar=neon],[data-disclosure=neon],[data-sidebar-item=neon],[data-choice=neon]):focus-visible{
  box-shadow:${_neonHalo('var(--ring)')}
}
.arcane-ui [data-button-style=neon][aria-haspopup][aria-expanded=true]:enabled{
  background-color:var(--button-hover-fill)!important;border-color:var(--button-hover-edge)!important;
  color:var(--button-hover-ink)!important
}
.arcane-ui :is([data-toggle=neon],[data-tab=neon]){--control-hover:none;--control-pressed:none}
@media (hover:hover){
  .arcane-ui :is([data-toggle=neon],[data-tab=neon]):enabled:hover{border-color:var(--ring)!important}
  .arcane-ui :is([data-tab=neon],[data-calendar=neon]):enabled:hover{background-color:var(--key-hover)!important}
  .arcane-ui [data-tab=neon]:enabled:hover{color:var(--key-ink)!important}
}
.arcane-ui button:is([data-toggle=neon],[data-tab=neon],[data-calendar=neon],[data-disclosure=neon],[data-sidebar-item=neon]):enabled:is(:active,[data-arcane-held]){
  background-color:var(--key-held)!important;border-color:var(--ring);color:var(--key-held-ink)!important
}
.arcane-ui a[data-sidebar-item=neon]:is(:active,[data-arcane-held]){
  background-color:var(--key-held)!important;color:var(--key-held-ink)!important
}
.arcane-ui [data-sidebar-item=neon]:not(:disabled):is(:active,[data-arcane-held]){--row-detail:currentColor}
.arcane-ui :is([data-menubar-trigger=neon],[data-nav-trigger=neon]):enabled:is(:active,[data-arcane-held]){
  --trigger-ink:var(--ink)!important
}
.arcane-ui input[data-choice=neon]{--c-tone:var(--c-edge-on);--c-lit-edge:var(--c-edge-on)}
.arcane-ui input[data-choice=neon]:is(:checked,:indeterminate){--c-tone:var(--c-mark)}
.arcane-ui input[data-choice=neon][aria-invalid=true],
.arcane-ui [role=radiogroup][aria-invalid=true] input[data-choice=neon]{--c-tone:var(--danger);--c-lit-edge:var(--danger)}
@media (hover:hover){
  .arcane-ui :is(.check:hover>input[data-choice=neon],input[data-choice=neon]:hover):enabled{
    border-color:var(--c-lit-edge);box-shadow:inset 0 0 0 99rem color-mix(in srgb,var(--c-tone) 16%,transparent)
  }
  .arcane-ui label.check[data-option]:has(>input[data-choice=neon]:enabled):hover{
    border-color:var(--option-edge,var(--ring))!important;box-shadow:inset 0 0 0 99rem color-mix(in srgb,var(--ring) 8%,transparent)
  }
}
.arcane-ui :is(.check:active>input[data-choice=neon],input[data-choice=neon]:active):enabled{
  border-color:var(--c-lit-edge);box-shadow:inset 0 0 0 99rem color-mix(in srgb,var(--c-tone) 32%,transparent)
}
.arcane-ui label.check[data-option]:has(>input[data-choice=neon]:enabled):active{
  border-color:var(--option-edge,var(--ring))!important;box-shadow:inset 0 0 0 99rem color-mix(in srgb,var(--ring) 20%,transparent)
}
.arcane-ui input[data-choice=neon][aria-invalid=true]:not(:focus-visible),
.arcane-ui [role=radiogroup][aria-invalid=true] input[data-choice=neon]:not(:focus-visible){
  border-color:var(--danger);outline:1px solid var(--danger);outline-offset:0
}
/* Days as large as a finger touch each other and the edge of their panel. */
@media (pointer:coarse){
  .arcane-ui button[data-calendar=neon][aria-pressed]:focus-visible{outline-offset:-2px}
  .arcane-ui button[data-calendar=neon][aria-pressed=true]:focus-visible{outline-color:currentColor;outline-offset:-4px}
}
.arcane-ui [data-field=neon] :is(input,textarea,[data-select-trigger]):enabled:not([aria-invalid=true]):hover,
.arcane-ui [data-picker-trigger=neon]:enabled:not([aria-invalid=true]):hover{--field-state-edge:var(--ring)}
.arcane-ui [data-field=neon] :is(input,textarea,[data-select-trigger]):enabled:is(:focus,[aria-expanded=true]),
.arcane-ui [data-picker-trigger=neon]:enabled:is(:focus-visible,[aria-expanded=true]){
  outline:2px solid var(--field-focus);outline-offset:0;--field-state-edge:var(--field-focus);
  box-shadow:${_neonHalo('var(--ring)')}
}
.arcane-ui [data-field=neon] :is(input,textarea,[data-select-trigger])[aria-invalid=true]:is(:focus,[aria-expanded=true]),
.arcane-ui [data-picker-trigger=neon][aria-invalid=true]:is(:focus-visible,[aria-expanded=true]){
  --field-state-edge:var(--danger);outline-color:var(--danger);box-shadow:${_neonHalo('var(--danger)')}
}
.arcane-ui [data-field=neon] :is(input,textarea,[data-select-trigger])[aria-invalid=true]:enabled:hover:not(:focus,:active),
.arcane-ui [data-picker-trigger=neon][aria-invalid=true]:enabled:hover:not(:active),
.arcane-ui [data-frame=neon]:has([aria-invalid=true]:enabled):hover:not(:has(input:focus)),
.arcane-ui [data-code=neon]:has([aria-invalid=true]:enabled):hover:not(:focus-within)>[aria-hidden]{
  --field-state-edge:color-mix(in srgb,var(--danger) 65%,var(--ink));box-shadow:0 0 0 1px var(--field-state-edge)
}
.arcane-ui [data-field=neon] [data-select-trigger]:enabled:active,
.arcane-ui [data-picker-trigger=neon]:enabled:active{
  box-shadow:inset 0 0 0 99rem color-mix(in srgb,var(--ring) 14%,transparent)
}
@media (hover:hover){
  .arcane-ui [data-date-trigger=neon]+button:enabled:hover{background:color-mix(in srgb,var(--ring) 12%,transparent)!important}
}
.arcane-ui [data-date-trigger=neon]+button:enabled:active{background:color-mix(in srgb,var(--ring) 28%,transparent)!important}
.arcane-ui [data-frame=neon]:has(input:enabled):hover,
.arcane-ui [data-code=neon]:has(input:enabled):hover{--field-state-edge:var(--ring)}
.arcane-ui [data-frame=neon]:has(input:focus),
.arcane-ui [data-code=neon]:focus-within>[data-next]{
  outline:2px solid var(--field-focus);outline-offset:0;--field-state-edge:var(--field-focus);
  box-shadow:${_neonHalo('var(--ring)')}
}
.arcane-ui [data-frame=neon]:has([aria-invalid=true]),
.arcane-ui [data-code=neon]:has([aria-invalid=true])>[aria-hidden]{--field-state-edge:var(--danger);box-shadow:0 0 0 1px var(--danger)}
.arcane-ui [data-frame=neon]:has([aria-invalid=true]:focus),
.arcane-ui [data-code=neon]:has([aria-invalid=true]:focus)>[data-next]{
  outline-color:var(--danger);box-shadow:${_neonHalo('var(--danger)')}
}
.arcane-ui [data-code=neon] input::selection{background:none;color:var(--field-focus)}
.arcane-ui [data-code=neon]:has(input:disabled){opacity:.55}
.arcane-ui [data-item-link=neon]>span{text-underline-offset:.25em}
@media (hover:hover){.arcane-ui [data-item-link=neon]:hover>span{text-decoration-thickness:2px!important}}
.arcane-ui [data-item-link=neon]:active>span{background:color-mix(in srgb,var(--ring) 12%,transparent)}
.arcane-ui [data-menu-style=neon] [data-combo-search]{margin:-4px -4px 4px}
.arcane-ui [data-menu-style=neon] [data-combo-search] input:focus{outline-offset:-1px}
.arcane-ui [data-splitter=neon]:is(:hover,:active,:focus-visible){--split-edge:var(--ring)}
.arcane-ui [data-table-style=neon].au-table th :focus-visible{outline-color:var(--ring)}
.arcane-ui [data-table-style=neon].au-table th>button{
  --control-hover:none;--control-pressed:none;border-radius:2px;padding-inline:4px;margin-inline:-4px
}
.arcane-ui [data-table-style=neon].au-table th>button:is(:hover,:active){color:var(--ring)}
.arcane-ui [data-table-style=neon].au-table th>button:active{
  background:color-mix(in srgb,var(--ring) 20%,transparent);color:var(--ink)
}
/* The chevron of a picker has a cell of its own. */
.arcane-ui [data-field=neon] .au-picker::after{
  inset-block:1px;inset-inline:auto 0;width:2.5rem;height:auto;transform:none;
  display:grid;place-items:center;border-inline-start:1px solid var(--field-cell)
}
/* The mark, the words and the close mark of a panel keep one edge each. */
.arcane-ui [data-panel-style=neon]>[data-panel-close]{top:24px}
.arcane-ui [data-panel-style=neon] [data-panel-symbol]{color:var(--panel-tone)}
.arcane-ui [data-panel-style=neon]>[data-panel-header]{padding:20px 16px 8px 24px}
.arcane-ui [data-panel-style=neon]>[data-panel-header]>[data-panel-title]{
  flex:1;margin:0;padding:0;font-family:var(--font-heading);overflow-wrap:anywhere
}
.arcane-ui [data-panel-style=neon]>[data-sheet-handle]+[data-panel-header]{padding-block-start:8px}
.arcane-ui [data-panel-style=neon]>[data-panel-header]~[data-panel-body]{padding-block-start:12px}
.arcane-ui [data-command-style=neon] [data-command-hints]{
  box-sizing:border-box;min-height:calc(max(28px,var(--touch,0px)) + 9px);align-content:center
}
''';
