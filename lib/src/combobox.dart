part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Keep the shared filtering, disabled states and callbacks. Only the
/// presentation changes from a modal on native to an anchored list on web.
class _Combobox extends h.StatefulComponent {
  final ComboboxControl control;
  final _Host host;
  final a.ArcaneTheme theme;
  const _Combobox(this.control, this.host, this.theme);

  @override
  h.State<_Combobox> createState() => _ComboboxState();
}

class _ComboboxState extends h.State<_Combobox> {
  late final fallback = component.host.groupName();
  a.VoidCallback? detach;

  /// How many options a long list draws before somebody scrolls on.
  static const int step = 100;
  int drawn = step;
  String? sought;
  a.ArcaneDialog get panel => component.control.panel;
  String get id => panel.id ?? fallback;
  void close() => panel.onClose?.call();

  void attach() {
    context.binding.addPostFrameCallback(() {
      if (!mounted || !panel.isOpen || detach != null) return;
      detach = browser.anchorMenu(
        context,
        a.DropdownAlignment.left,
        close,
        onEscape: () {
          close();
          browser.focusMenu(context, null);
        },
      );
    });
  }

  @override
  void initState() {
    super.initState();
    if (panel.isOpen) attach();
  }

  @override
  void didUpdateComponent(_Combobox oldComponent) {
    super.didUpdateComponent(oldComponent);
    final String? query = switch (panel.children?.firstOrNull) {
      a.TextInput(:final String? value) => value,
      _ => null,
    };
    if (!panel.isOpen || query != sought) drawn = step;
    sought = query;
    if (!panel.isOpen) {
      detach?.call();
      detach = null;
    } else if (!oldComponent.control.panel.isOpen) {
      attach();
    }
  }

  @override
  void dispose() {
    detach?.call();
    super.dispose();
  }

  int get total => panel.children!.where(isOption).length;

  static bool isOption(a.Widget item) =>
      item is a.Button && item.pressed != null && item.label != null;

  /// Draws more options once the end of the drawn ones is near.
  void scrolled(web.Event event) {
    final web.Element popup = event.currentTarget! as web.Element;
    if (popup.scrollHeight - popup.scrollTop - popup.clientHeight > 600) return;
    if (drawn < total) setState(() => drawn += step);
  }

  void navigate(web.Event event) {
    final key = event as web.KeyboardEvent;
    if (key.isComposing || key.ctrlKey || key.altKey || key.metaKey) return;
    final target = key.target as web.Element;
    final input = target.matches('input[type=search]');
    if (!input && !target.matches('[role=option]')) return;
    final popup = key.currentTarget as web.Element;
    // Letters typed on an option go on in the search field.
    if (!input &&
        (key.key == 'Backspace' || key.key.length == 1 && key.key != ' ')) {
      (popup.querySelector('input') as web.HTMLElement?)?.focus();
      return;
    }
    if (key.shiftKey) return;
    final items = popup.querySelectorAll('[role=option]:enabled');
    if (input && key.key == 'Enter') {
      key.preventDefault();
      (items.item(0) as web.HTMLElement?)?.click();
      return;
    }
    if (items.length == 0) return;
    var index = -1;
    for (var i = 0; i < items.length; i++) {
      if (items.item(i) == target) index = i;
    }
    final next = switch (key.key) {
      'ArrowDown' => (index + 1) % items.length,
      'ArrowUp' => index <= 0 ? items.length - 1 : index - 1,
      'Home' when !input => 0,
      'End' when !input => items.length - 1,
      _ => null,
    };
    if (next == null) return;
    key.preventDefault();
    // From one end to the other, or past the last option that is drawn.
    final bool leaves =
        next == items.length - 1 && key.key != 'ArrowDown' ||
        next == 0 && index == items.length - 1;
    if (drawn < total && leaves) {
      final bool ends = next != 0;
      setState(() => drawn = ends ? total : drawn + step);
      context.binding.addPostFrameCallback(() {
        final more = popup.querySelectorAll('[role=option]:enabled');
        final int to = ends ? more.length - 1 : index + 1;
        browser.focusRow(more.item(to % more.length) as web.HTMLElement);
      });
      return;
    }
    browser.focusRow(items.item(next) as web.HTMLElement);
  }

  @override
  h.Component build(h.BuildContext context) {
    final control = component.control;
    final trigger = control.trigger;
    final face = trigger.face!;
    final host = component.host;
    final scope = a.ArcaneFieldScope.forControl(
      host.contextAt(context),
      trigger,
    );
    return _el(
      'div',
      css: _pickerStack(face, control.gap),
      children: [
        _pickerTrigger(
          trigger,
          face,
          component.theme,
          _pickerAttributes(scope, trigger, '$id-note'),
          popupId: id,
          toggle: panel.isOpen ? close : trigger.onPressed,
        ),
        for (final extra in control.children)
          if (extra != trigger && extra != panel)
            host.render(_pickerNote(extra, '$id-note')),
        if (panel.isOpen) popup(face.field),
      ],
    );
  }

  /// The shared list puts a subtitle or description after its option. Drawing
  /// them inside keeps the pair together and makes the whole row a target.
  List<h.Component> results(
    List<a.Widget> content,
    a.Widget? search,
    a.Widget? footer,
    h.Component Function(a.Button, List<a.Text>, (int, int)? place) option,
  ) {
    final List<h.Component> rows = [];
    final int all = total;
    int options = 0;
    for (int i = 0; i < content.length; i++) {
      final a.Widget item = content[i];
      if (item == footer || item == search && item is a.TextInput) continue;
      if (options == drawn) break;
      if (item is! a.Button || !isOption(item)) {
        rows.add(
          item is a.Text && component.control.trigger.face?.field.book == true
              ? _el(
                  'div',
                  css: {
                    'padding': '5px 14px',
                    'font-size': '.875rem',
                    'color': 'var(--muted)',
                  },
                  children: [h.Component.text(item.data)],
                )
              : component.host.render(item),
        );
        continue;
      }
      final List<a.Text> notes = [];
      while (i + 1 < content.length) {
        final a.Widget next = content[i + 1];
        if (next is! a.Text || !next.muted || next == footer) break;
        notes.add(next);
        i++;
      }
      options++;
      rows.add(option(item, notes, all > drawn ? (options, all) : null));
    }
    return rows;
  }

  h.Component popup(a.FieldFace field) {
    final theme = component.theme;
    final style = theme.controls.buttonStyle;
    final p = theme.colors.roles!;
    final host = component.host;
    final ascii = field.ascii;
    final classic = field.classic;
    final print = field.comic || field.brutal;
    final modern = field.minimal || field.shadcn;
    final arcane = field.arcane;
    final bool studio = field.studio;
    final String size = modern || classic
        ? '.875rem'
        : field.neon
        ? '.9375rem'
        : arcane || studio
        ? 'var(--control-font-size)'
        : '1rem';
    final _MenuSkin? skin = switch (style) {
      a.ButtonStyleId.win95 => _win95ListSkin(theme),
      a.ButtonStyleId.ascii => _classicMenuSkin(
        theme,
        bar: false,
        contextual: false,
      ),
      a.ButtonStyleId.minimalism => _minimalismMenuSkin(theme, bar: false),
      a.ButtonStyleId.arcane => _arcaneMenuSkin(theme),
      a.ButtonStyleId.neon => _neonMenuSkin(theme, bar: false),
      a.ButtonStyleId.knowledgeBase => _bookMenuSkin(
        theme,
        bar: false,
        contextual: false,
      ),
      a.ButtonStyleId.shadcn => _shadcnMenuSkin(theme),
      a.ButtonStyleId.studio => _studioMenuSkin(theme),
      a.ButtonStyleId.neucomic || a.ButtonStyleId.neubrutalism => null,
    };
    final content = panel.children!;
    final footer = component.control.footer;
    final search = content.firstOrNull;
    final label = panel.title ?? panel.defaultLabel;
    final list = '$id-options';
    final (padding, radius) = switch (style) {
      a.ButtonStyleId.ascii => ('4px 10px', '0'),
      a.ButtonStyleId.win95 => ('2px 6px', '0'),
      a.ButtonStyleId.neon => ('6px 10px', '2px'),
      a.ButtonStyleId.minimalism => ('.5rem .75rem', '0'),
      a.ButtonStyleId.arcane => (
        '4px ${_px(theme.controls.paddingX)}',
        _px(theme.corners.sm),
      ),
      a.ButtonStyleId.knowledgeBase => ('5px 14px', '0'),
      a.ButtonStyleId.studio => (
        '5px ${_px(Skin(theme).densePad)}',
        _px(Skin(theme).halfCorner),
      ),
      _ => ('.375rem .5rem', field.shadcn ? '6px' : '0'),
    };
    h.Component line(String text, {bool note = false, bool quiet = false}) =>
        _oneLine(
          text,
          css: {
            if (note) ...{
              'font-weight': '400',
              if (field.shadcn) ...{
                'font-size': '.75rem',
                'line-height': '1rem',
                'color': 'var(--muted)',
              } else if (classic) ...{
                if (quiet) 'color': 'var(--row-note,var(--muted))',
              } else ...{
                'font-size': studio ? _rem(Skin(theme).denseNote) : '.875em',
                if (studio) 'line-height': '1rem',
                if (field.neon || studio)
                  'color': 'var(--muted)'
                else if (quiet)
                  'opacity': '.8',
              },
            },
          },
        );
    h.Component option(
      a.Button item,
      List<a.Text> notes,
      (int at, int all)? place,
    ) {
      final selected = item.pressed == true;
      return _el(
        'button',
        attrs: {
          'type': 'button',
          'role': 'option',
          'aria-selected': '$selected',
          if (place case (final int at, final int all)) ...{
            'aria-posinset': '$at',
            'aria-setsize': '$all',
          },
          'tabindex': '-1',
          if (!item.enabled) 'disabled': '',
        },
        css: print
            ? _printSelectOption(
                theme,
                selected: selected,
                disabled: !item.enabled,
              )
            : {
                'display': 'flex',
                'align-items': 'center',
                'text-align': 'start',
                'width': '100%',
                'max-width': '100%',
                'font-family': field.minimal
                    ? 'var(--font-control)'
                    : 'inherit',
                'font-weight': field.minimal && selected
                    ? '700'
                    : field.neon
                    ? '500'
                    : '400',
                'font-size': size,
                'line-height': modern
                    ? '1.25rem'
                    : field.neon
                    ? '1.45'
                    : classic
                    ? '${16 / 14}'
                    : arcane
                    ? '1.35'
                    : field.book
                    ? '1.4'
                    : studio
                    ? '${Skin(theme).denseLeading}'
                    : '1.6',
                'gap': ascii ? '1ch' : '8px',
                'min-height': ascii
                    ? 'max(34px,var(--touch,0px))'
                    : classic
                    ? 'max(20px,var(--touch,0px))'
                    : arcane
                    ? 'max(var(--control-height-sm),var(--touch,0px))'
                    : studio
                    ? 'max(${_px(theme.controls.heightMd)},var(--touch,0px))'
                    : 'var(--touch,0px)',
                'border': 'none',
                'border-radius': radius,
                'padding': padding,
                'background': !selected || field.minimal || ascii
                    ? 'transparent'
                    : arcane
                    ? _color(p.accent)
                    : studio
                    ? _color(p.accentContainer)
                    : classic
                    ? 'var(--row-value,${skin!.hover!})'
                    : skin!.hover!,
                'color': !selected || field.minimal || ascii
                    ? 'inherit'
                    : arcane
                    ? _color(p.accentForeground)
                    : classic
                    ? 'var(--row-value-ink,${skin!.hoverInk!})'
                    : skin!.hoverInk!,
              },
        events: {
          if (item.enabled)
            'click': (_) {
              browser.focusMenu(context, null);
              item.onPressed?.call();
            },
        },
        children: [
          if (field.comic && selected) _menuMark(radio: true, start: '12px'),
          if (ascii)
            _el(
              'span',
              attrs: {'aria-hidden': 'true'},
              css: {'width': '1ch', 'flex': 'none'},
              children: [h.Component.text(selected ? '●' : ' ')],
            ),
          if (item.icon case final icon?)
            studio ? _glyph(icon, theme, fit: 16) : host.render(icon),
          _el(
            'span',
            css: {'display': 'grid', 'flex': '1'},
            children: [
              line(item.label!),
              for (final a.Text note in notes)
                line(note.data, note: true, quiet: !selected),
            ],
          ),
          if (field.book && selected)
            _penMark({'color': _color(field.palette.primary)})
          else if ((modern || field.neon || studio) && selected)
            _el(
              'span',
              attrs: {'aria-hidden': 'true'},
              css: {
                'font':
                    '${_markSize(field.minimal ? 12 : 14, theme)}/1 ArcaneLucide',
                'flex-shrink': '0',
              },
              children: [h.Component.text(a.ArcaneIcon.check().character)],
            )
          else if (arcane && selected)
            _pixelMark(PixelArt.tick)
          else if (field.brutal && selected)
            _brutalPicked(),
        ],
      );
    }

    return _el(
      'div',
      attrs: {
        'id': id,
        'role': 'dialog',
        'aria-label': label,
        'popover': 'manual',
        'tabindex': '-1',
        'data-combobox-popup': '',
        'data-menu-style': style.name,
      },
      events: {'keydown': navigate, 'scroll': scrolled},
      css: {
        ...skin?.panel ?? _printSelectPanel(theme),
        // The rows stay aligned when a filter shortens the list.
        if (field.comic) 'scrollbar-gutter': 'stable',
        ..._grownMarks,
        'position': 'fixed',
        'inset': 'auto',
        'margin': '0',
        'overflow': 'auto',
        'box-sizing': 'border-box',
        'max-width': 'calc(100vw - 16px)',
        'min-width': '0',
        if (modern || arcane || field.book || studio) 'padding': '0',
        if (!ascii && !classic) 'font-family': 'var(--font-sans)',
        '--option-fill': ?skin?.hover,
        '--option-ink': ?skin?.hoverInk,
        '--option-border': _color(field.minimal ? p.input : p.border),
        '--option-mark': _color(p.primary),
        '--option-focus': _color(ascii ? p.secondaryForeground : field.ring),
        ...browser.popupSize(id, fitted: true),
      },
      children: [
        if (search is a.TextInput && search != footer)
          _el(
            'div',
            attrs: {'data-combo-search': ''},
            children: [
              if (field.shadcn || studio)
                _glyph(a.ArcaneIcon.search(), theme, fit: 16),
              _el(
                'input',
                attrs: {
                  'type': 'search',
                  'aria-label': search.label!,
                  'placeholder': search.label!,
                  'aria-controls': list,
                  'autocomplete': 'off',
                  'value': ?search.value,
                },
                css: {
                  'font-family': field.minimal
                      ? 'var(--font-control)'
                      : 'inherit',
                  'font-size': size,
                  'font-weight': field.comic ? '500' : '400',
                  'line-height': field.comic || ascii
                      ? '1.5'
                      : field.neon
                      ? '1.6'
                      : 'normal',
                  'color': _color(p.foreground),
                  'background': modern || field.book || studio
                      ? 'transparent'
                      : classic
                      ? _color(p.input)
                      : ascii
                      ? _color(p.background)
                      : _color(field.neon ? field.fill : p.card),
                  'border':
                      ascii ||
                          classic ||
                          modern ||
                          field.brutal ||
                          field.book ||
                          studio
                      ? 'none'
                      : print
                      ? '2px solid ${_color(field.border)}'
                      : '1px solid ${_color(field.border)}',
                  'border-radius': field.shadcn || studio ? '0' : radius,
                  'padding': field.minimal
                      ? '9px 12px'
                      : field.shadcn
                      ? '8px 0'
                      : field.brutal
                      ? '12px 16px'
                      : print
                      ? '8px 12px'
                      : ascii
                      ? '6px 10px'
                      : classic
                      ? '6px'
                      : field.neon
                      ? '6px 11px'
                      : field.book
                      ? '9px 14px'
                      : studio
                      ? '0'
                      : '0 12px',
                  if (classic) 'box-shadow': _fieldStyle(field)['box-shadow']!,
                },
                events: {
                  'input': (event) => search.onChanged?.call(
                    (event.target as web.HTMLInputElement).value,
                  ),
                },
              ),
            ],
          ),
        _el(
          'div',
          attrs: {
            'id': list,
            'role': 'listbox',
            'aria-label': label,
            if (print) 'data-print-picker': style.name,
          },
          css: {
            'padding': ascii || classic || field.minimal || field.neon
                ? '0'
                : modern || studio
                ? '4px'
                : arcane
                ? '5px'
                : field.book
                ? '6px 0'
                : '8px',
          },
          children: results(content, search, footer, option),
        ),
        if (footer != null) host.render(footer),
      ],
    );
  }
}

const _comboboxCss = '''
.arcane-ui [data-picker-trigger]{
  --control-hover:none;--control-pressed:none;--control-lift:none;--control-push:none;
  --control-pressed-filter:none;--control-pressed-opacity:1
}
.arcane-ui [data-combobox-popup] [role=option]{
  --control-lift:none;--control-push:none;--control-hover:none;--control-pressed:none;
  --control-pressed-opacity:1;--control-pressed-filter:none;transition:none
}
.arcane-ui [data-combobox-popup] [role=listbox]:not([data-print-picker]) [role=option]:enabled:is(:hover,:focus-visible){
  background:var(--option-fill)!important;color:var(--option-ink)!important
}
.arcane-ui [data-combo-search]{display:flex;align-items:center;padding:8px;border-bottom:1px solid var(--option-border)}
.arcane-ui [data-combo-search] input{min-width:0;width:100%;box-sizing:border-box;min-height:var(--touch,0px);height:auto;appearance:none}
.arcane-ui [data-combo-search] input:focus{outline:2px solid var(--option-focus);outline-offset:2px}

.arcane-ui [data-menu-style=shadcn] [role=option]:focus-visible{outline:1px solid var(--ring);outline-offset:-1px}
.arcane-ui [data-menu-style=shadcn] [data-combo-search]{gap:8px;padding:0 12px;color:var(--muted)}
.arcane-ui [data-menu-style=shadcn] [data-combo-search]:focus-within{border-color:var(--muted)}
.arcane-ui [data-menu-style=shadcn] [data-combo-search] input{line-height:1.25rem!important}
.arcane-ui [data-menu-style=shadcn] [data-combo-search] input:focus{outline:none}
.arcane-ui [data-menu-style=win95] [data-combo-search] input:focus{outline:1px dotted currentColor;outline-offset:-4px}
.arcane-ui [data-menu-style=win95] [data-combo-search]{padding:2px;background:var(--surface);border-bottom:1px solid var(--edge-dark)}
.arcane-ui [data-menu-style=neubrutalism] [data-combo-search]{margin:-6px -6px 4px;padding:0;border-bottom:3px solid var(--option-border)}
.arcane-ui [data-menu-style=neubrutalism] [data-combo-search] input:focus{outline:none;box-shadow:inset 0 -3px var(--option-border)}
/* A prompt line, ruled off from the results. */
.arcane-ui [data-menu-style=ascii] [data-combo-search]{padding:0 0 0 10px;border-bottom:1px dashed var(--option-border);margin-bottom:6px}
.arcane-ui [data-menu-style=ascii] [data-combo-search]::before{content:">" / "";color:var(--option-mark)}
.arcane-ui [data-menu-style=ascii] [data-combo-search] input{min-height:max(40px,var(--touch,0px))}
.arcane-ui [data-menu-style=ascii] [data-combo-search] input:focus{outline:none}
.arcane-ui [data-menu-style=ascii] [data-combo-search]:focus-within{border-bottom-style:solid;border-color:var(--option-focus)}
.arcane-ui [data-menu-style=ascii] [data-combo-search]:focus-within::before{color:var(--option-focus)}
.arcane-ui [data-menu-style=minimalism] [data-combo-search]{padding:0}
.arcane-ui [data-menu-style=minimalism] [data-combo-search]:focus-within{border-color:var(--ink);box-shadow:inset 0 -1px var(--ink)}
.arcane-ui [data-menu-style=minimalism] [data-combo-search] input:focus,
.arcane-ui [data-menu-style=minimalism] [role=option]:focus-visible{outline:none}
.arcane-ui [data-menu-style=arcane] [data-combo-search] input{min-height:max(var(--control-height-sm),var(--touch,0px))}
.arcane-ui [data-menu-style=arcane] [data-combo-search] input:focus{outline-offset:0}
.arcane-ui [data-menu-style=neucomic] [data-combo-search]{padding:4px 4px 8px;border:0}
''';
