part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

class _DatePopup extends h.StatefulComponent {
  final DatePickerControl control;
  final _Host host;
  final a.ArcaneTheme theme;
  const _DatePopup(this.control, this.host, this.theme);

  @override
  h.State<_DatePopup> createState() => _DatePopupState();
}

class _DatePopupState extends h.State<_DatePopup> {
  late final fallback = component.host.groupName();
  a.ArcaneDialog get panel => component.control.panel;
  a.VoidCallback? detach;
  bool outside = false;

  void attach() {
    context.binding.addPostFrameCallback(() {
      if (!mounted || !panel.isOpen || detach != null) return;
      detach = browser.anchorMenu(context, a.DropdownAlignment.left, () {
        outside = true;
        panel.onClose?.call();
      }, onEscape: () => panel.onClose?.call());
    });
  }

  @override
  void initState() {
    super.initState();
    if (panel.isOpen) attach();
  }

  @override
  void didUpdateComponent(_DatePopup oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!panel.isOpen) {
      detach?.call();
      detach = null;
      // Restore focus on selection or Escape, without stealing focus from
      // the target of an outside click. Range starts keep the panel open.
      if (oldComponent.control.panel.isOpen && !outside) {
        browser.focusMenu(context, null);
      }
    } else if (!oldComponent.control.panel.isOpen) {
      outside = false;
      attach();
    }
  }

  @override
  void dispose() {
    detach?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final control = component.control;
    final host = component.host;
    final trigger = control.trigger;
    final face = trigger.face!;
    final field = face.field;
    final id = panel.id ?? fallback;
    final scope = a.ArcaneFieldScope.forControl(
      _context(context, host),
      trigger,
    );
    return _el(
      'div',
      css: _pickerStack(face, control.gap),
      children: [
        _pickerTrigger(trigger, face, component.theme, {
          ..._pickerAttributes(scope, trigger, '$id-note'),
          if (panel.isOpen) 'aria-controls': id,
        }),
        for (final extra in control.children)
          if (extra != trigger && extra != panel)
            host.render(_pickerNote(extra, '$id-note')),
        if (panel.isOpen)
          _el(
            'div',
            attrs: {
              'id': id,
              'role': 'dialog',
              'aria-label': panel.title ?? panel.defaultLabel,
              'popover': 'manual',
              'tabindex': '-1',
              'data-date-popup': field.style.name,
              if (field.brutal || field.comic)
                'data-menu-style': field.style.name,
            },
            css: {
              ..._dateSurface(field, component.theme),
              ...browser.popupSize(id),
            },
            children: [host.render(panel.child!)],
          ),
      ],
    );
  }
}

Map<String, String> _dateSurface(a.FieldFace field, a.ArcaneTheme theme) {
  final palette = field.palette;
  // A larger text size widens the month.
  final width = switch (field.style) {
    // A finger gets the month as wide as the field it opens from.
    a.ButtonStyleId.minimalism =>
      'clamp(13.6875rem, var(--date-width), 18.875rem), '
          'min(var(--date-width), var(--touch, 0px) * 8.75, $_dateWindow)',
    a.ButtonStyleId.ascii => 'min(18rem, 88vw)',
    a.ButtonStyleId.win95 => '15rem',
    a.ButtonStyleId.neon => 'clamp(13.6875rem, var(--date-width), 19.5rem)',
    a.ButtonStyleId.arcane => 'clamp(16.75rem, var(--date-width), 20rem)',
    a.ButtonStyleId.studio => '16rem',
    a.ButtonStyleId.neucomic =>
      'clamp(13.1875rem, var(--date-width), 19.125rem)',
    a.ButtonStyleId.neubrutalism =>
      'clamp(12.6875rem, var(--date-width), 19.5rem)',
    _ => 'clamp(13.6875rem, var(--date-width), 18.875rem)',
  };
  // Eight touch targets hold the seven days and the padding around them.
  final String fingers = field.brutal
      ? 'min(var(--touch,0px) * 9.5,max(var(--touch,0px) * 8,var(--date-width)))'
      : 'var(--touch, 0px) * ${field.ascii ? 8.75 : 8}';
  final String padding = field.ascii
      ? '4px'
      : field.classic
      ? '3px'
      : field.book || field.shadcn
      ? '12px'
      : field.studio
      ? 'max(8px - var(--touch, 0px), 4px)'
      : 'max(12px - var(--touch, 0px), 4px)';
  // What seven touch targets leave over at the two sides of a window.
  final String margin = field.ascii
      ? 'clamp(0px,($_dateWindow - ${CalendarPopup.phoneWidth + 2 * _cellWidth}px)/2,6px)'
      : field.book
      ? 'clamp(1px,($_dateWindow - 310px)/2,$padding)'
      : 'min($padding,max(${field.classic ? 2 : 1}px,50vw - ${field.shadcn ? 166 : 159}px))';
  return {
    if (field.comic)
      ..._comicMenuSkin(theme, bar: false, contextual: false).panel
    else if (field.brutal)
      ..._printMenuSkin(theme, bar: false, contextual: false).panel
    else if (field.arcane)
      ..._arcaneMenuSkin(theme).panel
    else if (field.studio)
      ..._studioMenuSkin(theme).panel
    else if (field.classic || field.ascii) ...{
      ..._classicMenuSkin(theme, bar: false, contextual: false).panel,
      if (field.classic)
        'background': _color(palette.card)
      else
        // The days of a small phone reach the rule in the middle of its cell.
        'border-inline-width':
            'clamp(${_px(_cellWidth / 2)},($_dateWindow - ${CalendarPopup.phoneWidth}px)/2,${_px(_cellWidth)})',
    } else if (field.neon)
      ..._neonMenuSkin(theme, bar: false).panel
    else ...{
      if (field.book)
        ..._runningEdge(palette)
      else
        'border':
            '1px solid ${_color(field.minimal ? palette.foreground : palette.border)}',
      'color': _color(palette.foreground),
      'background': _color(palette.card),
      if (field.book)
        'box-shadow': _bookMenuSkin(
          theme,
          bar: false,
          contextual: false,
        ).panel['box-shadow']!
      else if (field.shadcn)
        'box-shadow': _shadcnMenuSkin(theme).panel['box-shadow']!,
      'border-radius': field.shadcn ? '8px' : '0',
    },
    'width': 'max($width, min($fingers, $_dateWindow))',
    'max-width': 'calc($_dateWindow)',
    // On a phone the days take the width of the padding. The side of the bar
    // keeps 4px, which leaves it clear of Saturday.
    'padding': padding,
    if (field.classic)
      'padding-inline': margin
    else ...{
      '--popup-side': margin,
      '--popup-bar': 'max(var(--popup-side),4px)',
      'padding-inline':
          'max(0px,2*var(--popup-side) - var(--popup-bar)) var(--popup-bar)',
    },
  };
}

/// Widest popup in a window. A small phone keeps 1px beside a month.
const String _dateWindow =
    '100vw - clamp(2px,100vw - ${CalendarPopup.phoneWidth + 14}px,16px)';

const _datePopupCss = '''
/* A date field and its clear target share one face. Preserve the field
   under a held pointer. */
.arcane-ui [data-date-trigger] + button{
  --control-hover:none;--control-pressed:none;--control-lift:none;--control-push:none;
  --control-pressed-filter:none;--control-pressed-opacity:1
}
.arcane-ui [data-date-trigger=shadcn] + button:enabled{border-radius:6px}
.arcane-ui [data-date-trigger=shadcn]:has(+ button:hover)>span:last-child{color:var(--ink)!important}
.arcane-ui [data-date-popup] {
  position:fixed;inset:auto;margin:0;overflow:auto;overscroll-behavior:contain;
  box-sizing:border-box
}
/* A finger needs the whole width for seven days. These colors bring back the
   bar of a touch screen, which lies over the page. */
@media (pointer:coarse){
  .arcane-ui :is([data-date-popup],[data-panel-month]){scrollbar-color:var(--bar-flat)}
}
''';
