part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// The cells of [art] as a one color image that stretches with its box.
String _pixelArt(
  PixelArt art, {
  bool mirrored = false,
  int color = 0xff000000,
}) => _image(
  '<svg xmlns="http://www.w3.org/2000/svg" preserveAspectRatio="none" '
  'viewBox="0 0 ${art.columns} ${art.rows}" shape-rendering="crispEdges">'
  '<path fill="${_color(color)}" d="${art.path}"'
  '${mirrored ? ' transform="matrix(-1 0 0 1 ${art.columns} 0)"' : ''}/></svg>',
);

/// A block without its corner pixels.
String _arcaneBlock(String color, double notch) =>
    'linear-gradient($color 0 0) center/calc(100% - ${_px(2 * notch)}) 100% no-repeat,'
    'linear-gradient($color 0 0) center/100% calc(100% - ${_px(2 * notch)}) no-repeat';

_FamilyLook _arcaneLook(a.ArcaneTheme theme) {
  final a.ThemePalette p = theme.colors.roles!;
  final Skin skin = Skin(theme);
  final String ink = _color(p.foreground);
  final String edge = _color(p.input);
  final String lit = _color(p.mark);
  final double notch = math.min(2, skin.cornerXs);
  String mark(String path) => _drawing(p.inkOn(p.card), path);
  return _FamilyLook(
    selection: (fill: _color(p.primary), ink: _color(p.primaryForeground)),
    autofill: (fill: _color(p.accent), ink: ink),
    caret: lit,
    backdrop: _color(p.overlay),
    scroll: _ScrollLook(
      size: 12,
      inset: 3,
      track: 'transparent',
      thumb: _arcaneBlock(edge, notch),
      hover: _arcaneBlock(lit, notch),
      flat: '$edge transparent',
    ),
    part: _PartLook(
      calendar: mark(_calendarPath),
      clock: mark(_clockPath),
      clear: mark(_clearPath),
      spin: mark(_spinPath),
      button: (fill: _color(p.accent), ink: _color(p.inkOn(p.accent))),
      hover: _color(p.accentHover),
      radius: _px(skin.cornerXs),
      weight: 600,
    ),
    tooltip: {
      'padding': '6px 10px',
      'border': 'none',
      'border-radius': _px(skin.cornerSm),
      'background': ink,
      'color': _color(p.background),
      'font-size': _rem(theme.controls.fontSize - 1),
      'line-height': '1.4',
    },
  );
}

/// The lip of a card under the pointer. A held card lands on it. One without
/// a lip takes a line inside its edge.
Map<String, String> _cardLip(CardFace face) {
  final List<a.BoxShadow> lip = face.shadows;
  final double drop = lip.isEmpty ? 0 : lip.first.offsetY;
  return {
    '--card-hover': drop == 0
        ? 'inset 0 0 0 1px var(--ring)'
        : '0 ${_px(drop)} var(--ring)',
    if (!face.theme.reducedMotion)
      '--card-press': '0 ${_px(math.max(1, drop))}',
  };
}

_ChoiceLook _arcaneChoice(
  a.ArcaneTheme theme,
  _ChoiceKind kind,
  a.ComponentSize size,
  _Paint on,
) {
  final a.ThemePalette p = theme.colors.roles!;
  final Skin skin = Skin(theme);
  final double side = const [16.0, 20.0, 24.0][size.index];
  // Whole and half pixels keep the marks sharp.
  final double cell = const [1.5, 2.0, 2.5][size.index];
  final String edge = _color(p.input);
  final String paper = _color(p.card);
  final double text = theme.controls.fontSize;
  final String tone = on.fill == _color(p.primary) ? _color(p.mark) : on.fill;
  return switch (kind) {
    _ChoiceKind.check => _ChoiceLook(
      width: side,
      height: side,
      line: 1.5,
      edge: edge,
      edgeOn: tone,
      // A box stays a square next to a round radio.
      radius: _px(math.min(skin.cornerXs, side / 4)),
      off: paper,
      on: on.fill,
      markWidth: PixelArt.tick.columns * cell,
      markHeight: PixelArt.tick.rows * cell,
      mark: on.ink,
      tick: '${_pixelArt(PixelArt.tick)} center/contain no-repeat',
      size: text,
      weight: 400,
      leading: '1.45',
    ),
    _ChoiceKind.radio => _ChoiceLook(
      width: side,
      height: side,
      line: 1.5,
      edge: edge,
      edgeOn: tone,
      radius: '50%',
      off: paper,
      on: paper,
      markWidth: PixelArt.dot.columns * cell,
      markHeight: PixelArt.dot.rows * cell,
      mark: tone,
      tick: '${_pixelArt(PixelArt.dot)} center/contain no-repeat',
      size: text,
      weight: 400,
      leading: '1.45',
    ),
    _ChoiceKind.toggle => _ChoiceLook(
      width: side * 2,
      height: side + 4,
      line: 1.5,
      pad: 1.5,
      edge: edge,
      edgeOn: tone,
      radius: _px(skin.cornerSm),
      off: _color(p.muted),
      on: on.fill,
      markWidth: side - 2,
      markHeight: side - 2,
      markRadius: _px(math.max(0, skin.cornerSm - 3)),
      rest: edge,
      mark: on.ink,
      size: text,
      weight: 400,
      leading: '1.45',
    ),
  };
}

_OptionLook _arcaneOption(a.ArcaneTheme theme) {
  final a.ThemePalette p = theme.colors.roles!;
  return _OptionLook(
    line: '1px solid ${_color(p.input)}',
    lineOn: '1px solid ${_color(p.mark)}',
    radius: _px(Skin(theme).cornerSm),
    fill: _color(p.card),
    fillOn: _color(p.accent),
    shadowOn: 'inset 0 0 0 1px ${_color(p.mark)}',
    alarm: _optionAlarm,
  );
}

_TableLook _arcaneTable(a.ArcaneTheme theme) {
  final a.ThemePalette p = theme.colors.roles!;
  final String paper = _color(p.card);
  final String rule = '1px solid ${_color(theme.borderColor)}';
  return _TableLook(
    frame: rule,
    radius: _px(Skin(theme).cornerMd),
    paper: paper,
    head: _color(p.muted),
    headInk: _color(p.foreground),
    headLine: rule,
    line: rule,
    hover: _color(p.muted),
    stripe: 'color-mix(in srgb,${_color(p.muted)} 55%,$paper)',
    picked: (fill: _color(p.accent), ink: _color(p.accentForeground)),
    headHover: 'none',
  );
}

_CommandLook _arcaneCommand(a.ThemePalette p) => _CommandLook(
  edge: _color(p.border),
  field: _color(p.popover),
  active: (fill: _color(p.primary), ink: _color(p.primaryForeground)),
  mark: _color(p.mark),
  key: 'transparent',
);

/// A list with a tint under the pointer. The row that has the keyboard is
/// solid, so it needs no second outline.
/// Rows take their height, padding and type from the controls of the theme.
/// The options of a [select] line up with its value, so the tick of the chosen
/// one goes to the end of the row.
_MenuSkin _arcaneMenuSkin(a.ArcaneTheme theme, {bool select = false}) {
  final a.ThemePalette p = theme.colors.roles!;
  final Skin skin = Skin(theme);
  final a.ControlConfig controls = theme.controls;
  final String edge = _color(theme.borderColor);
  final String ink = _color(p.popoverForeground);
  return _MenuSkin(
    panel: {
      'width': 'max-content',
      'min-width': 'min(208px, 100vw - 24px)',
      'max-width': 'min(480px, 100vw - 24px)',
      'padding': '5px',
      'border': '1px solid $edge',
      'border-radius': _px(skin.cornerMd),
      'background': _color(p.popover),
      'box-shadow': _shadows(skin.lift(floating: true)),
      '--menu-danger-ink': _color(p.destructiveForeground),
      '--menu-open': '50%',
      'color': ink,
      'overflow-x': 'hidden',
    },
    separator: {'height': '1px', 'margin': '5px 6px', 'background': edge},
    row: (item, checked, destructive) => {
      'min-height': _px(math.max(controls.heightSm, theme.targetSize)),
      'padding': '4px ${_px(controls.paddingX)}',
      'font-size': _rem(controls.fontSize),
      'font-weight': '400',
      'line-height': '1.35',
      'border': 'none',
      'border-radius': _px(skin.cornerSm),
      'background': select && checked == true
          ? _color(p.accent)
          : 'transparent',
      'color': destructive ? _color(p.destructive) : ink,
      if (!item.enabled) 'opacity': '.5',
    },
    indicators: (checked, radio) => [
      if (!select || checked)
        _el(
          'span',
          attrs: {'aria-hidden': 'true'},
          css: {
            'flex': 'none',
            'display': 'grid',
            'place-items': 'center',
            // As wide as the icon of a row without a mark.
            'width': '20px',
            'height': '16px',
            if (select) 'order': '1',
          },
          children: [
            if (checked)
              _pixelMark(radio && !select ? PixelArt.dot : PixelArt.tick),
          ],
        ),
    ],
    hover: _color(p.accent),
    hoverInk: _color(p.inkOn(p.accent)),
    heading: {'padding': '6px ${_px(controls.paddingX)}'},
  );
}

/// A pixel mark in [ink], or in the color of the text around it.
h.Component _pixelMark(PixelArt art, {double cell = 2, int? ink}) => _el(
  'span',
  attrs: {'aria-hidden': 'true'},
  css: {
    'flex': 'none',
    'width': _px(art.columns * cell),
    'height': _px(art.rows * cell),
    'background': ink == null ? 'currentColor' : _color(ink),
    'mask': '${_pixelArt(art)} center/100% 100% no-repeat',
  },
);

/// The frames of the spinner side by side.
String get _pixelOrbit {
  final int frames = PixelArt.orbit.length;
  return _image(
    '<svg xmlns="http://www.w3.org/2000/svg" preserveAspectRatio="none" '
    'viewBox="0 0 ${frames * PixelArt.orbitSide} ${PixelArt.orbitSide}" '
    'shape-rendering="crispEdges">${[for (int lit = 0; lit < frames; lit++)
      for (final (int i, (int column, int row)) in PixelArt.orbit.indexed) '<path fill-opacity="${PixelArt.orbitOpacity(i, lit)}" '
            'd="M${lit * PixelArt.orbitSide + column} ${row}h2v2h-2z"/>'].join()}</svg>',
  );
}

/// Fills end in pixels. The mask keeps the drawing out of the color, and it
/// leaves both the width and its transition to the element.
final String _arcaneCss =
    '''
.arcane-ui [data-pixels]{
  --right:${_pixelArt(PixelArt.edge)} right/var(--grain) 100% no-repeat;
  --left:${_pixelArt(PixelArt.edge, mirrored: true)} left/var(--grain) 100% no-repeat;
  --solid:linear-gradient(#000 0 0)
}
.arcane-ui [data-pixels=end]{mask:var(--right),var(--solid) left/calc(100% - var(--grain) + .5px) 100% no-repeat}
.arcane-ui [data-pixels=end]:dir(rtl){mask:var(--left),var(--solid) right/calc(100% - var(--grain) + .5px) 100% no-repeat}
.arcane-ui [data-pixels=both]{
  mask:var(--left),var(--right),var(--solid) center/calc(100% - 2*var(--grain) + 1px) 100% no-repeat
}
/* iOS zooms into an editor with smaller type. */
@media(pointer:coarse){.arcane-ui [data-field=arcane] :is(input,textarea){--editor-size:1rem}}
.arcane-ui [data-field=arcane] :is(input,textarea,[data-select-trigger]):enabled:hover:not([readonly],[aria-invalid=true]),
.arcane-ui [data-frame=arcane]:hover:not(:has(>:is(:disabled,[readonly],[aria-invalid=true]))){--field-state-edge:var(--field-active)}
/* A choice answers in its box. Its label keeps still. */
.arcane-ui .check:hover>input[data-choice=arcane]:enabled,.arcane-ui input[data-choice=arcane]:enabled:hover{
  border-color:var(--c-edge-on);box-shadow:0 0 0 3px color-mix(in srgb,var(--c-edge-on) 20%,transparent)
}
.arcane-ui .check:active>input[data-choice=arcane]:enabled,.arcane-ui input[data-choice=arcane]:enabled:active{
  border-color:var(--c-edge-on);box-shadow:0 0 0 3px color-mix(in srgb,var(--c-edge-on) 45%,transparent)
}
.arcane-ui [role=radiogroup][aria-invalid=true] input[data-choice=arcane]{border-color:var(--danger)}
.arcane-ui label.check[data-option]:has(>input[data-choice=arcane]:enabled):hover{border-color:var(--option-edge,var(--ring))!important}
.arcane-ui [data-arcane-control=card][data-card-style=arcane]{
  --control-hover:var(--card-hover);--control-pressed:none;--card-push:var(--card-press,none)
}
@media(hover:hover){
  .arcane-ui [data-arcane-control=card][data-card-style=arcane]:not(:disabled):hover{border-color:var(--ring)!important}
  .arcane-ui [data-toggle][data-toggle=arcane]:enabled:hover{border-color:var(--ring)!important}
}
.arcane-ui [data-toggle=arcane]{--control-hover:none;--control-pressed:inset 0 0 0 1px var(--ring)}
.arcane-ui [data-toggle][data-toggle=arcane]:enabled:is(:active,[data-arcane-held]){
  background-color:var(--toggle-held)!important;border-color:var(--ring)!important
}
@media(hover:hover){.arcane-ui [data-item-link=arcane]:hover>span{color:var(--ink)!important}}
.arcane-ui [data-item-link=arcane]:active>span{color:var(--muted)!important}
/* A trigger keeps its tint while its menu is open. */
.arcane-ui [data-button-style=arcane][aria-expanded=true]:enabled{
  background-color:var(--button-hover-fill)!important;color:var(--button-hover-ink)!important;border-color:var(--button-hover-edge)!important
}
@media(hover:hover){
  .arcane-ui [data-calendar=arcane]:enabled:hover{background:var(--day-hover)!important;color:var(--day-hover-ink)!important}
}
.arcane-ui [data-calendar=arcane]:enabled:is(:active,[data-arcane-held]){
  background:var(--day-held)!important;color:var(--day-held-ink)!important
}
.arcane-ui [data-picker-trigger=arcane]:enabled:not([aria-invalid=true]):is(:hover,[aria-expanded=true]){
  --field-state-edge:var(--field-active)
}
/* A name in a cell stays whole. The region around the table scrolls. */
.arcane-ui [data-table-style=arcane]{--table-layout:auto;overflow-wrap:break-word}
.arcane-ui [data-table-style=arcane] th>button{--control-pressed:none;--control-push:none;border-radius:2px}
.arcane-ui .au-table[data-table-style=arcane] th :focus-visible{outline-color:var(--ring);outline-offset:4px}
.arcane-ui [data-toast] [data-alert]{box-shadow:var(--house-lift)}
.arcane-ui [data-spinner=arcane]{background:currentColor;mask:$_pixelOrbit 0 0/800% 100% no-repeat}
@keyframes meter-orbit{to{mask-position:100% 0}}
@media(prefers-reduced-motion:no-preference){.arcane-ui .meter-orbit{animation:meter-orbit .9s steps(8,jump-none) infinite}}
@media(hover:hover){.arcane-ui [data-tab=arcane]:enabled:hover{background:var(--tab-hover)!important}}
.arcane-ui [data-menu-style=arcane]>[data-menu-index]:not(:disabled,[aria-disabled=true])$_lit small{color:inherit!important}
.arcane-ui [data-menu-style=arcane]>[data-menu-destructive]{
  --menu-hover:color-mix(in srgb,var(--menu-danger) 14%,transparent);--menu-hover-ink:var(--menu-danger)
}
.arcane-ui [data-menu-style=arcane] :is([data-menu-index],[role=option]):focus-visible{
  --menu-hover:var(--pick);--menu-hover-ink:var(--pick-ink);--option-fill:var(--pick);--option-ink:var(--pick-ink)
}
.arcane-ui [data-menu-style=arcane]>[data-menu-destructive]:focus-visible{
  --menu-hover:var(--menu-danger);--menu-hover-ink:var(--menu-danger-ink)
}
''';
