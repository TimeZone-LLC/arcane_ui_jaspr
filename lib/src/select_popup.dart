part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _printSelectPanel(a.ArcaneTheme theme) => {
  ...(theme.controls.buttonStyle == a.ButtonStyleId.neucomic
          ? _comicMenuSkin(theme, bar: false, contextual: false)
          : _printMenuSkin(theme, bar: false, contextual: false))
      .panel,
  'width': '192px',
  'max-height': '320px',
  'overflow-y': 'auto',
  'overscroll-behavior': 'contain',
  'font-size': '1rem',
  'font-weight': '400',
  if (theme.controls.buttonStyle == a.ButtonStyleId.neubrutalism)
    ..._brutalPick(theme.colors.roles!)
  else ...{
    '--picker-fill': 'var(--comic-caption)',
    '--picker-ink': 'var(--comic-caption-ink)',
    '--print-menu-edge': 'var(--comic-line)',
  },
};

Map<String, String> _brutalPick(a.ThemePalette p) => {
  '--picker-fill': _color(p.primary),
  '--picker-ink': _color(p.primaryForeground),
  '--print-menu-edge': _color(p.slabLine(p.primary)),
  '--print-menu-lift': '2px 2px ${_color(p.border)}',
};

h.Component _brutalPicked() => _el(
  'span',
  attrs: {'aria-hidden': 'true'},
  css: {'font': '16px/1 ArcaneLucide', 'order': '1', 'flex': 'none'},
  children: [h.Component.text(a.ArcaneIcon.check().character)],
);

Map<String, String> _printSelectOption(
  a.ArcaneTheme theme, {
  required bool selected,
  required bool disabled,
}) {
  final p = theme.colors.roles!;
  if (theme.controls.buttonStyle == a.ButtonStyleId.neucomic) {
    return {
      ..._comicRow(p, on: selected, enabled: !disabled),
      'display': 'flex',
      'align-items': 'center',
      'position': 'relative',
      'min-height': 'var(--touch,0px)',
      'padding': '8px 10px',
      'padding-inline-start': '34px',
      'text-align': 'start',
    };
  }
  return {
    'display': 'flex',
    'align-items': 'center',
    'gap': '.75rem',
    'width': 'calc(100% - 8px)',
    'min-height': 'var(--touch,0px)',
    'margin': '2px 4px',
    'padding': '.625rem .875rem',
    'font-family': 'var(--font-control)',
    'font-size': '.9375rem',
    'line-height': 'normal',
    'font-weight': '700',
    'text-align': 'start',
    'color': _color(p.foreground),
    'background': selected ? _color(p.muted) : 'transparent',
    'border': '2px solid ${selected ? _color(p.border) : 'transparent'}',
    'border-radius': '0',
    if (disabled) ...{'opacity': '.5', 'cursor': 'not-allowed'},
  };
}

const _selectPopupCss = '''
.arcane-ui [data-select-trigger]{
  display:block;white-space:normal;overflow-wrap:anywhere;overflow:hidden;cursor:pointer
}
.arcane-ui [data-select-trigger]:disabled{cursor:not-allowed}
.arcane-ui [data-select-trigger][data-default-arrow]::after{
  content:"⌄" / "";position:absolute;inset-inline-end:.75rem;top:50%;transform:translateY(-50%)
}
.arcane-ui [data-print-picker] [role=option]:not(:disabled,[aria-disabled=true]):is(:hover,:focus-visible){
  background:var(--picker-fill)!important;border-color:var(--print-menu-edge)!important;
  color:var(--picker-ink)!important
}
.arcane-ui [data-print-picker=neubrutalism] [role=option]:not(:disabled,[aria-disabled=true]):is(:hover,:focus-visible){
  box-shadow:var(--print-menu-lift);transform:translate(-1px,-1px)
}
@media(prefers-reduced-motion:no-preference){
  .arcane-ui [data-print-picker]{transform-origin:center top;animation:arcane-print-menu-enter var(--print-menu-enter,0s)}
  .arcane-ui [data-print-picker] [role=option]{transition:background-color var(--print-menu-state,0s) cubic-bezier(.2,.75,.25,1)}
}
''';

/// One line that ends in an ellipsis where the room does. A tip shows the
/// whole [text] while it is cut. A clamp lets it shrink like wrapping text.
h.Component _oneLine(
  String text, {
  h.Component? words,
  Map<String, String> css = const {},
}) => _el(
  'span',
  css: {
    'display': '-webkit-box',
    '-webkit-box-orient': 'vertical',
    '-webkit-line-clamp': '1',
    'min-width': '0',
    'overflow': 'hidden',
    'word-break': 'break-all',
    ...css,
  },
  events: {
    'pointerenter': (event) {
      final line = event.currentTarget! as web.HTMLElement;
      // Tall letters alone reach a little below a tight line.
      final bool cut = line.scrollHeight > line.clientHeight * 1.5;
      line.title = cut ? text : '';
    },
  },
  children: [words ?? h.Component.text(text)],
);

/// Share the dropdown's placement, focus, keyboard and theme handling. A
/// select keeps the field label and value, with listbox/option semantics.
class _SelectField {
  final a.ArcaneSelect model;
  final _Control control;
  final a.FieldFace? face;

  const _SelectField(this.model, this.control, this.face);

  bool get required => model.required || control.scope?.label?.required == true;
  bool get printStyle => face != null && (face!.comic || face!.brutal);
  bool get disabled => !model.enabled || control.disabled;

  // The illustrated themes give select options different typography and
  // checked backgrounds from command items, shared with their comboboxes.
  _MenuSkin printSkin(a.ArcaneTheme theme) => _MenuSkin(
    panel: _printSelectPanel(theme),
    separator: const {},
    indicators: (checked, _) => [
      if (checked)
        if (face!.brutal)
          _brutalPicked()
        else
          _menuMark(radio: true, start: '12px'),
    ],
    row: (item, checked, _) => _printSelectOption(
      theme,
      selected: checked == true,
      disabled: !item.enabled,
    ),
  );

  _Menu menu(_Host host, a.ArcaneTheme theme) {
    final selected = model.selection;
    final name =
        model.ariaLabel ??
        model.label ??
        control.scope?.label?.text ??
        'Options';
    return _Menu(
      a.ArcaneDropdownMenu(
        id: '${control.id}-listbox',
        trigger: model,
        triggerLabel: name,
        menuLabel: name,
        fullWidth: true,
        items: [
          for (final item in model.options)
            a.MenuItemRadio(
              label: item.label,
              value: item.value,
              group: control.id,
              selected: item.value == selected,
              disabled: disabled || item.disabled,
              onChanged: model.select,
            ),
        ],
      ),
      host,
      theme,
      field: this,
    );
  }

  h.Component trigger(
    a.ArcaneTheme theme,
    Map<String, String> attributes,
    Map<String, h.EventCallback> events,
    bool enabled,
    bool open,
    bool invalid,
  ) {
    final selected = model.options
        .where((item) => item.value == model.value)
        .firstOrNull;
    final field = face;
    return _el(
      'button',
      attrs: {
        ...attributes,
        ...control.attributes..remove('required'),
        'type': 'button',
        'role': 'combobox',
        'data-select-trigger': '',
        if (field == null) 'data-default-arrow': '',
        'aria-haspopup': 'listbox',
        'aria-expanded': '$open',
        'aria-label': ?model.ariaLabel,
        if (required) 'aria-required': 'true',
        if (invalid) 'aria-invalid': 'true',
        if (!enabled) 'disabled': '',
        'value': selected?.value ?? '',
      },
      css: {
        'text-align': 'start',
        if (field != null || model.fullWidth) 'width': '100%',
        if (field == null) ...{
          ..._controlStyle(model.size.buttonSize),
          'position': 'relative',
          'font-weight': 'inherit',
          'padding-inline-end': '2rem',
        } else ...{
          ..._fieldStyle(field),
        },
        if (selected == null) ..._hintInk(field),
      },
      events: events,
      // No list has the words of a prompt, so it is not cut.
      children: [
        if (selected != null)
          _oneLine(selected.label)
        else
          h.Component.text(model.placeholder ?? ''),
      ],
    );
  }

  // Only named or required fields need a form control. A hidden text field
  // participates in constraint validation, unlike an input of type hidden.
  h.Component formValue(a.VoidCallback invalid) => _el(
    'input',
    attrs: {
      'type': required ? 'text' : 'hidden',
      'hidden': '',
      'name': ?model.name,
      'value': model.selection ?? '',
      if (required) 'required': '',
      if (disabled) 'disabled': '',
    },
    events: {
      if (required)
        'invalid': (event) {
          event.preventDefault();
          final input = event.currentTarget as web.HTMLInputElement;
          final trigger = input.previousElementSibling as web.HTMLElement;
          invalid();
          trigger.focus();
        },
    },
  );
}
