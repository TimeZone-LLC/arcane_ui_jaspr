part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

_FamilyLook _neucomicLook(a.ThemePalette p) {
  final a.ComicPrint print = a.ComicPrint(p);
  final String ink = _color(p.foreground);
  final String line = _color(print.line);
  final String track =
      '${_halftone(print.grain, radius: .9)},${_color(p.card)}';
  String mark(String path) => _drawing(p.foreground, path, stroke: 2.5);
  return _FamilyLook(
    selection: (fill: _color(print.caption), ink: _color(print.captionInk)),
    autofill: (fill: _color(print.hover), ink: ink),
    caret: ink,
    backdrop: 'rgb(0 0 0 / .55)',
    scroll: _ScrollLook(
      size: 16,
      inset: 2,
      edge: line,
      radius: '2px',
      track: track,
      well: 'inset 0 0 0 1px ${_color(print.rule)}',
      thumb: _color(p.primary),
      hover: _color(print.caption),
      flat: '${_color(p.primary)} ${_color(p.card)}',
    ),
    part: _PartLook(
      calendar: mark(_calendarPath),
      clock: mark(_clockPath),
      clear: mark(_clearPath),
      spin: mark(_spinPath),
      button: (fill: _color(p.muted), ink: ink),
      hover: _color(print.hover),
      border: '2px solid $line',
      radius: '2px',
      weight: 700,
    ),
    tooltip: {
      'padding': '7px 14px',
      ..._comicLine(line),
      'border-radius': '16px',
      'background': _color(p.popover),
      'color': _color(p.popoverForeground),
      'font-family': 'var(--font-control)',
      'font-size': '.9375rem',
      'font-weight': '700',
      'line-height': '1.35',
      'letter-spacing': '.02em',
    },
    art: _comicTokens(p),
  );
}

_ChoiceLook _neucomicChoice(
  a.ThemePalette p,
  _ChoiceKind kind,
  a.ComponentSize size,
  _Paint on,
) {
  final a.ComicPrint print = a.ComicPrint(p);
  final double side = const [20.0, 24.0, 28.0][size.index];
  final String line = _color(print.line);
  final String paper = _color(p.card);
  return switch (kind) {
    _ChoiceKind.check => _ChoiceLook(
      width: side,
      height: side,
      line: 2,
      edge: line,
      edgeOn: line,
      radius: '2px',
      off: paper,
      on: on.fill,
      markWidth: side + 6,
      markHeight: side + 6,
      mark: on.ink,
      tick: '$_comicTick center/contain no-repeat',
      gap: '10px',
      size: 15,
      weight: 500,
      leading: '1.5',
    ),
    _ChoiceKind.radio => _ChoiceLook(
      width: side,
      height: side,
      line: 2,
      edge: line,
      edgeOn: line,
      radius: '50%',
      off: paper,
      on: paper,
      markWidth: side - 9,
      markHeight: side - 9,
      markRadius: '50%',
      mark: on.fill,
      gap: '10px',
      size: 15,
      weight: 500,
      leading: '1.5',
    ),
    // The thumb is wider than its capsule and hangs over both ends.
    _ChoiceKind.toggle => _ChoiceLook(
      width: 2 * side,
      height: side,
      line: 2,
      edge: line,
      edgeOn: line,
      radius: '999px',
      off: paper,
      on: '${_halftone(a.ComicPrint.overprint)},${on.fill}',
      markWidth: side + 3,
      markHeight: side + 3,
      markRadius: '50%',
      rest: paper,
      mark: _color(print.caption),
      gap: '14px',
      size: 15,
      weight: 500,
      leading: '1.5',
    ),
  };
}

const String _neucomicChoiceCss = """
.arcane-ui input[data-choice=neucomic],
.arcane-ui label.check[data-option]:has(>input[data-choice=neucomic]){border-width:2px 3px 3px 2px}
.arcane-ui input[data-choice=neucomic][type=checkbox]:not([role=switch])::before{
  translate:calc(3px * var(--flow,1)) -3px;overflow:visible
}
.arcane-ui input[data-choice=neucomic][type=checkbox]:not([role=switch]):indeterminate::before{
  translate:none;width:12px;height:3px
}
.arcane-ui input[data-choice=neucomic][type=radio]:checked::before{outline:1.5px solid var(--c-edge-on)}
.arcane-ui [role=radiogroup][aria-invalid=true] label:not([data-option])>input[data-choice=neucomic]{border-color:var(--danger)}
.arcane-ui input[data-choice=neucomic][role=switch]::before{border:solid var(--comic-line);border-width:2px 3px 3px 2px;margin-inline-start:-4px}
.arcane-ui input[data-choice=neucomic][role=switch]:checked::before{translate:calc(var(--c-w) - var(--c-mark-w) + 4px)}
.arcane-ui input[data-choice=neucomic][role=switch]:checked:dir(rtl)::before{translate:calc(var(--c-mark-w) - var(--c-w) - 4px)}
@media (hover:hover){
  .arcane-ui input[data-choice=neucomic]:enabled:hover:not(:checked,[type=checkbox]:indeterminate){background-color:var(--comic-hover)}
}
""";

_OptionLook _neucomicOption(a.ThemePalette p) {
  final a.ComicPrint print = a.ComicPrint(p);
  return _OptionLook(
    line: '2px solid ${_color(print.line)}',
    lineOn: '2px solid ${_color(print.line)}',
    radius: '2px',
    fill: _color(p.card),
    fillOn: '${_halftoneRamp(print.dot)},${_color(print.tone)}',
  );
}

_TableLook _neucomicTable(a.ThemePalette p) {
  final a.ComicPrint print = a.ComicPrint(p);
  return _TableLook(
    frame: '3px solid ${_color(print.line)}',
    frameImage: 'var(--comic-frame)',
    headFont: 'var(--font-control)',
    radius: '0',
    paper: _color(p.card),
    head: _color(print.line),
    headInk: _color(p.card),
    headLine: 'none',
    line: '1px solid ${_color(print.rule)}',
    hover: _color(print.hover),
    stripe: 'color-mix(in srgb,${_color(p.muted)} 30%,${_color(p.card)})',
    picked: (
      fill: '${_halftoneRamp(print.dot)},${_color(print.tone)}',
      ink: _color(p.foreground),
    ),
  );
}

_CommandLook _neucomicCommand(a.ThemePalette p) {
  final a.ComicPrint print = a.ComicPrint(p);
  return _CommandLook(
    edge: _color(print.line),
    field: _color(p.card),
    active: (fill: _color(print.caption), ink: _color(print.captionInk)),
    mark: _color(p.primary),
    key: _color(p.card),
  );
}

/// A row of a menu or picker. The chosen one is dotted and boxed.
Map<String, String> _comicRow(
  a.ThemePalette p, {
  required bool on,
  required bool enabled,
}) => {
  'width': '100%',
  'min-height': '0',
  'margin': '0',
  'padding': '7px 10px',
  'gap': '10px',
  'font-family': 'var(--font-sans)',
  'font-size': '.9375rem',
  'font-weight': on ? '700' : '600',
  'line-height': '1.4',
  'letter-spacing': 'normal',
  'text-decoration': 'none',
  'color': _color(p.foreground),
  'background': on ? 'var(--comic-chosen)' : 'transparent',
  'border': '2px solid ${on ? _color(p.border) : 'transparent'}',
  'border-radius': '2px',
  if (!enabled) ...{'opacity': '.5', 'cursor': 'not-allowed'},
};

_MenuSkin _comicMenuSkin(
  a.ArcaneTheme theme, {
  required bool bar,
  required bool contextual,
}) {
  final a.ThemePalette p = theme.colors.roles!;
  final a.ComicPrint print = a.ComicPrint(p);
  final String line = _color(print.line);
  return _MenuSkin(
    panel: {
      if (bar || contextual) ...{
        'width': 'max-content',
        'min-width': 'min(200px, 100vw - 16px)',
      } else
        'width': '420px',
      'max-width': 'calc(100vw - 16px)',
      'padding': '6px',
      'overflow-x': 'hidden',
      'font-family': 'var(--font-sans)',
      'line-height': '1.5',
      'background': _color(p.popover),
      'color': _color(p.popoverForeground),
      ..._comicFrame(print.line),
      'border-radius': '0',
      'box-shadow': 'none',
    },
    separator: {
      'height': '3px',
      'background': line,
      'clip-path': 'polygon(0 0,100% 40%,100% 65%,0 100%)',
      'margin': '6px 4px',
    },
    heading: {
      ..._comicLine(line, 1.5),
      'width': 'fit-content',
      'max-width': '100%',
      'margin': '6px 4px 8px',
      'padding': '2px 9px',
      'background': _color(print.caption),
      'color': _color(print.captionInk),
      'font-family': 'var(--font-control)',
      'font-size': '.8125rem',
      'font-weight': '700',
      'line-height': '1.4',
      'rotate': '-1deg',
    },
    row: (item, checked, destructive) => {
      ..._comicRow(p, on: checked == true, enabled: item.enabled),
      if (checked != null) 'padding-inline-start': '36px',
      if (destructive) 'color': 'var(--danger)',
    },
    indicators: (checked, radio) => [
      if (checked) _menuMark(radio: radio, start: '11px'),
    ],
    hover: _color(print.caption),
    hoverInk: _color(print.captionInk),
  );
}
