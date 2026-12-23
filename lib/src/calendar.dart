part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Days of the next and previous month stay readable, so they take a quiet ink
/// where the originals fade them. A disabled one is faded as it is.
int _calendarInk(CalendarButton button) =>
    button.outside && !button.active && !button.disabled && !button.face.classic
    ? button.palette.mutedForeground
    : button.ink;

Map<String, String> _calendarButton(CalendarButton button) {
  final face = button.face;
  final ({int fill, int ink})? hover = button.touched(held: false);
  final ({int fill, int ink})? held = button.touched(held: true);
  final String fill = _color(button.fill);
  // Neubrutalism fills the gaps beside a day of a range, Shadcn draws the band
  // on a layer of its own.
  final DayBand? layer = face.shadcn ? button.band : null;
  final String? band = switch (button.band) {
    DayBand(reach: final double gap) when face.brutal =>
      '${_px(-gap)} 0 $fill,${_px(gap)} 0 $fill',
    _ => null,
  };
  return {
    ..._grownMarks,
    'display': 'inline-flex',
    'box-sizing': 'border-box',
    'align-items': 'center',
    'justify-content': 'center',
    'width': _px(button.width),
    'height': _px(button.height),
    // Touch navigation is square. Days still share the seven grid columns.
    if (!button.day && (face.classic || face.shadcn)) ...{
      'position': 'relative',
      'min-width': '0',
      'min-height': _px(button.minHeight),
      // With large text an arrow is as tall as a finger but still narrower. Its
      // press area may pass the title bar by 4px, up to the edge of the popup.
      if (face.classic)
        'margin':
            '${_tapRoom(button.height)} '
            'max(${_tapRoom(button.height)},${_tapRoom(button.width, 4)})',
    } else ...{
      'min-width': button.day ? '0' : 'var(--touch, 0px)',
      'min-height': 'max(${_px(button.minHeight)}, var(--touch, 0px))',
      if (face.shadcn) 'position': 'relative',
    },
    if (button.underline) ...{
      'text-decoration': 'underline',
      'text-underline-offset': '.3em',
    },
    'padding': button.raised ? _sink(1, 1) : '0',
    'font-family': button.font != null
        ? _family(button.font!)
        : face.comic && button.todayAction
        ? 'var(--font-control)'
        : 'inherit',
    'font-size': _rem(button.sizePx),
    'font-weight':
        button.bold && button.outside && !button.active && !face.brutal
        ? '400'
        : '${button.weight}',
    'line-height': '${button.lineHeight}',
    'letter-spacing': 'normal',
    'text-transform': 'none',
    'border-radius': _px(face.corner),
    'border': '${_px(button.lineWidth)} solid ${_color(button.lineColor)}',
    'background': button.dotted ? 'var(--comic-chosen)' : fill,
    'color': _color(_calendarInk(button)),
    if (layer != null) ...{
      '--day-fill': fill,
      '--day-ink': _color(_calendarInk(button)),
      '--band': _color(button.palette.accent),
      '--band-start': _bandInset(layer.start, layer.reach),
      '--band-end': _bandInset(layer.end, layer.reach),
      if (layer.start == DayBandEdge.closed) '--band-first': _px(face.corner),
      if (layer.end == DayBandEdge.closed) '--band-last': _px(face.corner),
    },
    if (button.disabled) ...{
      if (layer == null)
        'opacity': '${button.opacity}'
      else
        '--day-shown': '${button.opacity * 100}%',
      if (button.day) 'text-decoration': 'line-through',
    },
    '--control-rest': button.raised
        ? _raised
        : button.shadow > 0
        ? _slab(face.outlineInk, button.shadow)
        : band ?? 'none',
    if (hover != null && held != null) ...{
      '--day-hover': _color(hover.fill),
      '--day-hover-ink': _color(hover.ink),
      '--day-held': _color(held.fill),
      '--day-held-ink': _color(held.ink),
      '--control-hover': 'none',
      '--control-pressed': 'none',
    } else ...{
      '--control-hover': button.raised
          ? _raised
          : button.shadow > 0
          ? _slab(face.outlineInk, button.shadow + 2)
          : [
              'inset 0 0 0 ${face.brutal ? 3 : 1}px ${face.neon ? 'var(--ring)' : 'currentColor'}',
              ?band,
            ].join(','),
      '--control-pressed': button.raised
          ? _pressed
          : button.shadow > 0
          ? 'none'
          : face.book
          ? '$_deboss,inset 0 0 0 1px var(--ring)'
          : [
              'inset 0 0 0 ${face.brutal
                  ? '5px currentColor'
                  : face.neon
                  ? '1px var(--ring)'
                  : '2px currentColor'}',
              ?band,
            ].join(','),
    },
    if (face.neon) ...{
      '--key-hover': _color(button.palette.touched(button.fill)),
      ..._neonHeld(button.palette, button.ink, button.fill),
    },
    if (face.shadcn) '--control-pressed-opacity': '1',
    if (button.shadow > 0)
      ..._slabTravel(face.theme, button.shadow)
    else ...{
      '--control-lift': 'none',
      '--control-push': 'none',
    },
  };
}

String _bandInset(DayBandEdge edge, double reach) => switch (edge) {
  DayBandEdge.open => _px(-reach),
  DayBandEdge.closed => '0px',
  DayBandEdge.middle => '50%',
};

String _dayKey(DateTime date) => date.toIso8601String().substring(0, 10);

/// A month takes one tab stop. The arrows, Home, End and the Page keys move
/// between its days and turn to the next month at its edge.
final Map<String, h.EventCallback> _calendarEvents = <String, h.EventCallback>{
  'focusin': (web.Event event) {
    final ({web.Element day, web.Element month})? at = _dayOf(event);
    if (at == null) return;
    final web.NodeList days = at.month.querySelectorAll('[data-day]');
    for (int i = 0; i < days.length; i++) {
      final web.Element day = days.item(i)! as web.Element;
      day.setAttribute('tabindex', day == at.day ? '0' : '-1');
    }
  },
  'keydown': (web.Event event) {
    final web.KeyboardEvent key = event as web.KeyboardEvent;
    if (key.altKey || key.ctrlKey || key.metaKey) return;
    final ({web.Element day, web.Element month})? at = _dayOf(event);
    if (at == null) return;
    final DateTime from = DateTime.parse(
      '${at.day.getAttribute('data-day')}T00:00Z',
    );
    final int column = int.parse(at.day.getAttribute('data-column')!);
    final int right = at.day.matches(':dir(rtl)') ? -1 : 1;
    DateTime turned(int months) => DateTime.utc(
      from.year,
      from.month + months,
      math.min(
        from.day,
        DateTime.utc(from.year, from.month + months + 1, 0).day,
      ),
    );
    final (DateTime, int)? move = switch (key.key) {
      'ArrowLeft' => (from.add(Duration(days: -right)), -right),
      'ArrowRight' => (from.add(Duration(days: right)), right),
      'ArrowUp' => (from.subtract(const Duration(days: 7)), -7),
      'ArrowDown' => (from.add(const Duration(days: 7)), 7),
      'Home' => (from.subtract(Duration(days: column)), 1),
      'End' => (from.add(Duration(days: 6 - column)), -1),
      'PageUp' => (turned(-1), -1),
      'PageDown' => (turned(1), 1),
      _ => null,
    };
    if (move == null) return;
    key.preventDefault();
    _focusDay(at.month, move.$1, move.$2);
  },
};

({web.Element day, web.Element month})? _dayOf(web.Event event) {
  final web.Element target = event.target as web.Element;
  if (!target.hasAttribute('data-day') ||
      target.closest('.arcane-ui') != event.currentTarget) {
    return null;
  }
  final web.Element? month = target.closest('[role=group]');
  return month == null ? null : (day: target, month: month);
}

/// Focuses [day], or the next one in steps of [step] that can be chosen.
void _focusDay(web.Element month, DateTime day, int step, {int turns = 2}) {
  web.HTMLElement? cell(DateTime date) =>
      month.querySelector('[data-day="${_dayKey(date)}"]:not([data-outside])')
          as web.HTMLElement?;
  DateTime date = day;
  web.HTMLElement? found = cell(date);
  while (found != null && found.matches(':disabled')) {
    date = date.add(Duration(days: step));
    found = cell(date);
  }
  if (found != null) return found.focus();
  final web.HTMLElement? shown =
      month.querySelector('[data-day]:not([data-outside])') as web.HTMLElement?;
  if (shown == null) return;
  final bool back =
      _dayKey(date).compareTo(shown.getAttribute('data-day')!) < 0;
  final web.HTMLElement? turn = month.querySelector(
    '[data-turn="${back ? -1 : 1}"]:enabled',
  ) as web.HTMLElement?;
  if (turn == null) return;
  if (turns == 0) return turn.focus();
  turn.click();
  // The owner may answer the request for another month after a few frames.
  int waits = 20;
  Timer.periodic(const Duration(milliseconds: 16), (Timer timer) {
    if (cell(date) == null && --waits > 0) return;
    timer.cancel();
    if (month.isConnected) _focusDay(month, date, step, turns: turns - 1);
  });
}

// Let the browser distribute fractional pixels across the week. Repeating
// one rounded cell width shifts later dates and shortens each row.
const _calendarCss =
    '''
/* Seven days of 44px take the gutter and the padding of a dialog on a phone,
   and a little more where the text is twice as large.
   The bar of a touch screen lies over 4px at their side. */
.arcane-ui dialog[data-panel-month]{--panel-gutter:clamp(2px,100% - ${CalendarPopup.phoneWidth + 22}px,32px)}
.arcane-ui dialog[data-panel-month] [data-month]{
  --aside:min(var(--month-aside,0px),var(--touch,0px));
  --month:max(100% - 2*var(--aside),var(--month-text,0px),min(var(--month-room,clamp(308px,100vw - 16px,max(${CalendarPopup.phoneWidth}px,10.25rem))),var(--touch,0px)*8));
  width:var(--month);
  margin-inline:calc((100% - var(--month))/2 - var(--aside)) calc((100% - var(--month))/2 + var(--aside))
}
.arcane-ui dialog[data-panel-style=win95] [data-month]{--month-room:${CalendarPopup.phoneWidth}px}
.arcane-ui dialog:is([data-panel-style=neubrutalism],[data-panel-style=neucomic]){
  --month-aside:clamp(0px,(324px - 100vw)/2,2px)
}
/* With a mouse, a month of large text takes the padding at its sides, and of
   the gutter what the frame and an 18px bar need. */
@media not (pointer:coarse){
  .arcane-ui dialog[data-panel-month]:not([data-panel-style=ascii],[data-panel-style=studio],[data-panel-style=win95]){
    --month-text:min(10.25rem,100% + 32px);
    --panel-gutter:clamp(2px,100% - max(${CalendarPopup.phoneWidth + 22}px,10.25rem + 24px),32px)
  }
  .arcane-ui dialog[data-panel-month][data-panel-style=neucomic]{--month-text:min(10.25rem,100% + 40px)}
}
/* The days of a small phone reach the inner rule of the frame. */
.arcane-ui dialog[data-panel-month][data-panel-style=ascii]{
  --month-room:clamp(304px,20vw + 240px,308px);--month-aside:clamp(0px,374px - 100vw,2px);
  --panel-side:clamp(6px,50vw - 154px,${_cellWidth}px);
  --panel-gutter:clamp(0px,100% - ${CalendarPopup.phoneWidth + 2 * _cellWidth}px,32px)
}
.arcane-ui div:has(> button[data-calendar][aria-pressed]:nth-child(7)){
  display:grid!important;width:100%!important;grid-template-columns:repeat(7,minmax(0,1fr))
}
.arcane-ui div:has(> button[data-calendar][aria-pressed]:nth-child(8)){
  grid-template-columns:auto repeat(7,minmax(0,1fr))
}
.arcane-ui button[data-calendar][aria-pressed]{
  width:100%!important;height:auto!important;aspect-ratio:1;align-self:start
}
.arcane-ui button:is([data-calendar=win95],[data-calendar=studio])[aria-pressed]{aspect-ratio:auto}
.arcane-ui button[data-calendar=win95][aria-pressed]:focus-visible{outline-offset:-1px}
.arcane-ui div:has(> button[data-day-band]){isolation:isolate}
.arcane-ui button[data-day-band]::before{
  content:"";position:absolute;z-index:-1;inset-block:0;inset-inline:var(--band-start) var(--band-end);
  background:var(--band);border-start-start-radius:var(--band-first,0);border-end-start-radius:var(--band-first,0);
  border-start-end-radius:var(--band-last,0);border-end-end-radius:var(--band-last,0)
}
/* An opacity would lift the band onto the face of its day. */
.arcane-ui button[data-day-band]:disabled{
  opacity:1;
  color:color-mix(in srgb,var(--day-ink) var(--day-shown,60%),var(--band))!important;
  background:color-mix(in srgb,var(--day-fill) var(--day-shown,60%),var(--band))!important
}
@media (hover:hover){
  .arcane-ui button[data-calendar=shadcn]:enabled:hover{background:var(--day-hover)!important}
}
.arcane-ui button[data-calendar=shadcn]:enabled:is(:active,[data-arcane-held]){background:var(--day-held)!important}
.arcane-ui button[data-calendar=shadcn]:not([aria-pressed])::before{
  content:"";position:absolute;inset:min(0px,50% - var(--touch,0px)/2)
}
/* The arrows of 32px stand apart by what a finger adds to each of them. */
.arcane-ui [data-calendar=shadcn]:not([aria-pressed])+[data-calendar=shadcn]:last-child{
  margin-inline-start:max(0px,var(--touch,0px) - 36px)
}
.arcane-ui :is(dialog[data-panel-month],[data-date-popup]) [data-calendar=shadcn]:not([aria-pressed]):last-child{
  margin-inline-end:max(0px,var(--touch,0px)/2 - 16px)
}
.arcane-ui button[data-calendar=ascii]:enabled:not([aria-pressed=true]):hover{color:var(--accent)!important}
''';
