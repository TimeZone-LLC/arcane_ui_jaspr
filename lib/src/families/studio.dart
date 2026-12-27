part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

bool _isStudio(a.ArcaneTheme theme) =>
    theme.colors.roles != null &&
    theme.controls.buttonStyle == a.ButtonStyleId.studio;

/// Fills answer at once and nothing moves. Controls that bring no fill of
/// their own take a tint of the ink.
Map<String, String> _studioInteraction(a.ArcaneTheme theme) {
  final a.ThemePalette p = theme.colors.roles!;
  final Skin skin = Skin(theme);
  final a.ButtonFace link = theme.buttonFace(
    a.ButtonVariant.link,
    a.ButtonSize.md,
  )!;
  return {
    '--face': _color(p.background),
    '--studio-rule': _color(p.border),
    '--studio-info': _color(p.info),
    '--studio-hover': _color(p.accent),
    '--studio-held': _color(skin.denseHeld),
    '--studio-link-hover': _color(link.hoverInk),
    '--studio-link-held': _color(link.heldInk),
    '--studio-row': _px(theme.controls.heightMd),
    '--studio-bar': _px(skin.denseBar),
    '--studio-search': _px(skin.denseSearch),
    '--studio-palette': _rem(skin.paletteWidth),
    '--studio-palette-search': _px(skin.paletteSearch),
    '--studio-palette-foot': _px(skin.paletteFoot),
    // Where the words of a row start that has an icon.
    '--studio-words': 'calc(1rem + ${_px(skin.densePad + skin.denseGap)})',
    '--choice-held': _color(p.accentContainer),
    '--link-radius': '2px',
    '--control-focus': '2px solid var(--ring)',
    '--control-focus-offset': '1px',
    '--control-rest': 'none',
    '--control-hover': _studioTint(8),
    '--control-pressed': _studioTint(14),
    '--control-pressed-opacity': '1',
    '--control-pressed-filter': 'none',
    '--control-lift': 'none',
    '--control-push': 'none',
    '--card-push': 'none',
  };
}

String _studioTint(int percent) =>
    'inset 0 0 0 99rem color-mix(in srgb,var(--ink) $percent%,transparent)';

_FamilyLook _studioLook(a.ArcaneTheme theme) {
  final a.ThemePalette p = theme.colors.roles!;
  final Skin skin = Skin(theme);
  final String ink = _color(p.foreground);
  final String thumb = _color(
    a.PaletteGenerator.blendColors(p.foreground, p.background, .42),
  );
  String mark(String path) => _drawing(p.mutedForeground, path);
  return _FamilyLook(
    selection: (fill: _color(p.primary), ink: _color(p.primaryForeground)),
    marked: (fill: _color(p.primaryContainer), ink: ink),
    autofill: (fill: _color(p.accentContainer), ink: ink),
    caret: ink,
    backdrop: _color(p.overlay),
    scroll: _ScrollLook(
      size: 8,
      radius: '5px',
      track: 'transparent',
      thumb: thumb,
      hover: _color(p.mutedForeground),
      flat: '$thumb transparent',
    ),
    part: _PartLook(
      calendar: mark(_calendarPath),
      clock: mark(_clockPath),
      clear: mark(_clearPath),
      spin: mark(_spinPath),
      button: (fill: _color(p.secondary), ink: _color(p.secondaryForeground)),
      hover: _color(p.accentHover),
      radius: _px(skin.halfCorner),
      weight: 400,
    ),
    tooltip: {
      'padding': '4px 8px',
      'border': '1px solid ${_color(p.input)}',
      'border-radius': _px(skin.cornerSm),
      'background': _color(p.popover),
      'color': ink,
      'font-size': _rem(skin.denseNote),
      'line-height': '1.4',
    },
  );
}

extension on Skin {
  /// Corner of a part that lies inside an edge of its own.
  double get halfCorner => math.max(0, cornerSm - 2);

  String get studioLine => '1px solid ${_color(palette.border)}';
}

/// The ground of a bar of tabs, with a rule under every row that wraps.
String _studioTabRules(TabFace f) =>
    'repeating-linear-gradient(0deg,${_color(f.outlineInk)} 0 1px,'
    '${_color(f.frameFill)} 1px max(${_px(f.height(false))},var(--touch,0px)))';

/// The line under a tab is a strip of its ground. An inset shadow leaves hairs
/// at the sides of a tab whose width is a fraction of a pixel.
Map<String, String> _studioTab(TabFace f, bool selected) {
  final String line = _color(selected ? f.markerInk : f.outlineInk);
  return {
    'gap': _px(f.denseGap),
    'background':
        'linear-gradient($line,$line) bottom/100% ${_px(selected ? f.marker : 1)} no-repeat '
        '${_color(f.fill(selected))}',
    '--tab-hover': _color(f.fill(selected, hover: true)),
    '--tab-held': _color(f.fill(selected, held: true)),
  };
}

_ChoiceLook _studioChoice(
  a.ArcaneTheme theme,
  _ChoiceKind kind,
  a.ComponentSize size,
  _Paint on,
) {
  final a.ThemePalette p = theme.colors.roles!;
  final Skin skin = Skin(theme);
  final double side = const [14.0, 16.0, 18.0][size.index];
  final String edge = _color(p.input);
  final String paper = _color(p.background);
  return switch (kind) {
    _ChoiceKind.check => _ChoiceLook(
      width: side,
      height: side,
      line: 1,
      edge: edge,
      edgeOn: on.fill,
      radius: _px(skin.cornerSm),
      off: paper,
      on: on.fill,
      markWidth: side - 2,
      markHeight: side - 2,
      mark: on.ink,
      tick: _tickMask(3.2, sharp: true),
      size: skin.denseText,
      weight: 400,
      leading: '${skin.denseLeading}',
    ),
    _ChoiceKind.radio => _ChoiceLook(
      width: side,
      height: side,
      line: 1,
      edge: edge,
      edgeOn: on.fill,
      radius: '50%',
      off: paper,
      on: on.fill,
      markWidth: side / 2 - 2,
      markHeight: side / 2 - 2,
      markRadius: '50%',
      mark: on.ink,
      size: skin.denseText,
      weight: 400,
      leading: '${skin.denseLeading}',
    ),
    // The switch draws itself. Its label and the tables read these.
    _ChoiceKind.toggle => _ChoiceLook(
      width: 104,
      height:
          size.buttonSize.pick(
            theme.controls.heightSm,
            theme.controls.heightMd,
            theme.controls.heightLg,
          ) -
          2,
      line: 1,
      edge: edge,
      edgeOn: edge,
      radius: _px(skin.cornerSm),
      off: paper,
      on: paper,
      markWidth: 0,
      markHeight: 0,
      mark: on.ink,
      size: skin.denseText,
      weight: 400,
      leading: '${skin.denseLeading}',
    ),
  };
}

_OptionLook _studioOption(a.ArcaneTheme theme) {
  final a.ThemePalette p = theme.colors.roles!;
  return _OptionLook(
    line: '1px solid ${_color(p.input)}',
    lineOn: '1px solid ${_color(p.ring)}',
    radius: _px(Skin(theme).cornerSm),
    fill: _color(p.background),
    fillOn: _color(p.accentContainer),
    alarm: _optionAlarm,
    noteOn: 'inherit',
    gutter: 4,
    cardGutter: 8,
  );
}

_TableLook _studioTable(a.ArcaneTheme theme) {
  final a.ThemePalette p = theme.colors.roles!;
  final Skin skin = Skin(theme);
  return _TableLook(
    frame: skin.studioLine,
    radius: _px(skin.cornerSm),
    paper: _color(p.background),
    head: _color(p.card),
    headInk: _color(p.mutedForeground),
    headLine: skin.studioLine,
    line: 'none',
    size: _rem(skin.denseText),
    hover: _color(p.accent),
    stripe: _color(p.backgroundTertiary),
    picked: (fill: _color(p.accentContainer), ink: _color(p.foreground)),
    headHover: 'none',
    figures: 'tabular-nums',
    keys: const {'font-family': 'var(--font-mono)', 'font-weight': '600'},
    grid: true,
  );
}

_CommandLook _studioCommand(a.ThemePalette p) => _CommandLook(
  edge: _color(p.border),
  field: _color(p.popover),
  active: (fill: _color(p.primary), ink: _color(p.primaryForeground)),
  mark: _color(p.mutedForeground),
  key: 'transparent',
);

/// A flat list between exact rules. The pointer leaves a grey fill, and the
/// row that has the keyboard takes the blue one of the primary action.
_MenuSkin _studioMenuSkin(a.ArcaneTheme theme, {bool select = false}) {
  final a.ThemePalette p = theme.colors.roles!;
  final Skin skin = Skin(theme);
  final String ink = _color(p.popoverForeground);
  return _MenuSkin(
    panel: {
      'width': 'max-content',
      'min-width': 'min(${skin.menuWidth}px, 100vw - 16px)',
      'max-width': 'min(440px, 100vw - 16px)',
      'padding': '4px',
      // Without a shadow the edge alone lifts a panel off the page.
      'border': '1px solid ${_color(p.input)}',
      'border-radius': _px(skin.cornerMd),
      'background': _color(p.popover),
      'box-shadow': 'none',
      '--menu-danger-ink': _color(p.destructiveForeground),
      '--menu-open': '100%',
      'color': ink,
      'overflow-x': 'hidden',
    },
    separator: {
      'height': '1px',
      'margin': '4px -4px',
      'background': _color(p.border),
    },
    row: (item, checked, destructive) => {
      'min-height': 'max(${_px(theme.controls.heightMd)},var(--touch,0px))',
      'padding': '5px ${_px(skin.densePad)}',
      'gap': _px(skin.denseGap),
      'font-size': _rem(skin.denseText),
      'font-weight': '400',
      'line-height': '${skin.denseLeading}',
      'border': 'none',
      'border-radius': _px(skin.halfCorner),
      'background': select && checked == true
          ? _color(p.accentContainer)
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
            'width': '1rem',
            'text-align': 'center',
            'font': '.875rem/1 ArcaneLucide',
            if (select) 'order': '1',
          },
          children: [
            if (checked)
              if (radio && !select)
                _el(
                  'span',
                  css: {
                    'display': 'block',
                    'width': '0',
                    'margin': 'auto',
                    // A border keeps its ink under forced colors.
                    'border': '.1875rem solid',
                    'border-radius': '50%',
                  },
                )
              else
                h.Component.text(a.ArcaneIcon.check().character),
          ],
        ),
    ],
    hover: _color(p.accent),
    hoverInk: _color(p.accentForeground),
    heading: {
      'padding': '6px ${_px(skin.densePad)} 2px',
      'font-size': _rem(skin.denseNote),
      'font-weight': '600',
      'line-height': '${16 / 12}',
      'color': 'var(--muted)',
    },
    shortcut: {
      'font-family': 'var(--font-mono)',
      'font-size': _rem(skin.denseTag),
    },
  );
}

/// A switch that names both of its states. A click on a half asks for that
/// state. The input under them keeps the role, the keyboard and the form.
h.Component _studioSwitch(SegmentFace f, h.Component input) {
  h.Component half(String name, {required bool state}) {
    final bool chosen = f.toggle.value == state;
    return _el(
      'span',
      attrs: {'aria-hidden': 'true', 'data-half': '$state', 'data-name': name},
      css: {
        'min-width': _px(f.halfWidth),
        'border-radius': _px(f.halfRadius),
        'font-weight': '${f.weight(chosen)}',
        'background': _color(f.fill(chosen)),
        'color': _color(f.ink(chosen)),
        '--half-hover': _color(f.fill(chosen, hover: true)),
        '--half-held': _color(f.fill(chosen, held: true)),
      },
      children: [h.Component.text(name)],
    );
  }

  final String chosen = '${f.toggle.value}';
  return _el(
    'span',
    attrs: {'data-switch': chosen},
    css: {
      '--half-edge': _color(f.hoverEdge),
      'padding': _px(f.inset),
      'border': '${_px(f.stroke)} solid ${_color(f.edge)}',
      'border-radius': _px(f.radius),
      'background': _color(f.ground),
      'font-family': _family(f.font),
      'font-size': _rem(f.fontSize),
    },
    events: {
      'click': (event) {
        // The label around the halves passes a click on to the input, which
        // turns the switch over. The state it already has stays.
        final web.Element? target = (event.target as web.Element).closest(
          '[data-half]',
        );
        if (target?.getAttribute('data-half') == chosen) event.preventDefault();
      },
    },
    children: [
      input,
      half(f.toggle.states.$1, state: true),
      half(f.toggle.states.$2, state: false),
    ],
  );
}
