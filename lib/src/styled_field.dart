part of 'package:arcane_ui_jaspr/src/host.dart';

const List<String> _fieldDirection = [
  ':is(input,textarea)[dir=ltr]$_bareRank{text-align:-webkit-match-parent;text-align:match-parent}',
];

/// Lines break where a browser breaks them in a field, whatever the text around
/// it does.
const List<String> _fieldLines = [
  ':where(textarea)$_bareBox{display:block;cursor:text;opacity:1;'
      'box-shadow:none;overflow:auto;resize:none;white-space:pre-wrap;'
      'overflow-wrap:break-word}',
];

class _StyledField extends h.StatefulComponent {
  final a.StyledField field;
  final Host host;
  _StyledField(this.field, this.host)
    // The two kinds of text are different elements.
    : super(key: h.ValueKey(field.lines == null));

  @override
  h.State<_StyledField> createState() => _StyledFieldState();
}

class _StyledFieldState extends h.State<_StyledField> {
  late final String _tag = component.field.lines == null ? 'input' : 'textarea';

  /// What the reader has typed before the app started.
  late final String? _early = browser.sentText(context, _tag);

  /// Whether the element carries a text that this app gave it.
  late bool _filled = _early != null;
  bool _built = false;
  late final a.TypedText _typed = a.TypedText(component.field.value);

  /// The first text of a text area is its content. The later ones go to the
  /// element.
  late final String _first = component.field.value ?? '';

  @override
  void initState() {
    super.initState();
    if (!h.kIsWeb) return;
    context.binding.addPostFrameCallback(() {
      if (!mounted) return;
      final a.StyledField field = component.field;
      if (_early case final String text) _onChanged(text);
      if (browser.hasFocus(context)) {
        field.onFocus?.call(true);
      } else if (field.autofocus && !field.disabled) {
        browser.focusEditor(context);
      }
    });
  }

  @override
  void didUpdateComponent(_StyledField oldComponent) {
    super.didUpdateComponent(oldComponent);
    final String? value = component.field.value;
    if (value == null || !_typed.takes(value)) return;
    context.binding.addPostFrameCallback(() {
      if (mounted) browser.replaceText(context, value);
    });
  }

  void _onChanged(String text) {
    final a.ValueChanged<String>? hear = component.field.onChanged;
    if (hear == null) return;
    _typed.typed(text);
    hear(text);
  }

  void _onKey(web.Event event) {
    final a.StyledField field = component.field;
    if (field.onKey case final a.KeyHandler onKey) {
      if (_press(event, onKey)) return;
    }
    final web.KeyboardEvent press = event as web.KeyboardEvent;
    if (field.lines != null ||
        field.onSubmitted == null ||
        press.key != 'Enter' ||
        _composes(press)) {
      return;
    }
    // A form around the field would load the page again.
    press.preventDefault();
    _typed.settle();
    field.onSubmitted!(browser.textOf(press));
  }

  void _paste(web.Event event, a.PasteHandler onPaste) {
    final a.StyledField field = component.field;
    if (field.readOnly || field.disabled) return;
    final String? text = (event as web.ClipboardEvent).clipboardData?.getData(
      'text/plain',
    );
    if (text != null && text.isNotEmpty && onPaste(text)) {
      event.preventDefault();
    }
  }

  @override
  h.Component build(h.BuildContext context) {
    final a.StyledField field = component.field;
    // The text on screen stays as it is until the frame is done, so that a new
    // one can keep the caret where it belongs.
    final int? lines = field.lines;
    final String? text = lines != null
        ? null
        : _built && _filled
        ? browser.fieldText(context)
        : _early ?? field.value;
    _filled = _filled || field.value != null;
    _built = h.kIsWeb;
    final bool secret = field.type == a.TextInputType.password;
    if (field.leftToRight) component.host.boxes.useRules(_fieldDirection);
    if (lines != null) component.host.boxes.useRules(_fieldLines);
    return h.Component.element(
      tag: _tag,
      id: field.id,
      classes: component.host.boxes.useField(
        field.styles,
        field.placeholderStyle,
      ),
      attributes: {
        if (lines == null) 'type': field.type.name else 'rows': '$lines',
        if (field.groups.isNotEmpty) 'data-group': field.groups.join(' '),
        if (field.maxLength case final int most) 'maxlength': '$most',
        'inputmode': ?switch (field.keypad) {
          a.FieldKeypad.letters => null,
          a.FieldKeypad.whole => 'numeric',
          a.FieldKeypad.decimal => 'decimal',
          a.FieldKeypad.address => 'url',
        },
        if (h.kIsWeb || !secret) 'value': ?text,
        if (field.leftToRight) 'dir': 'ltr',
        'placeholder': ?field.placeholder,
        'name': ?field.name,
        'autocomplete': ?field.autocomplete,
        if (!field.spellcheck) 'spellcheck': 'false',
        if (field.autofocus) 'autofocus': '',
        if (field.required) 'required': '',
        if (field.readOnly) 'readonly': '',
        if (field.clearable) 'data-clears': '',
        if (field.disabled) 'disabled': '',
        if (field.tabIndex case final int index) 'tabindex': '$index',
        // The field of a combobox only offers its choices. It does not fill
        // them in.
        if (field.semantics.role == a.BoxRole.combobox)
          'aria-autocomplete': 'list',
        ..._spoken(field.semantics),
      },
      events: {
        if (field.onChanged != null)
          'input': (event) => _onChanged(browser.textOf(event)),
        if (field.value != null) 'blur': (_) => _typed.settle(),
        if (field.onKey != null || field.onSubmitted != null) 'keydown': _onKey,
        if (field.onPaste case final a.PasteHandler onPaste)
          'paste': (event) => _paste(event, onPaste),
        if (field.onFocus case final a.ValueChanged<bool> onFocus)
          ..._focusEvents(onFocus),
        if (field.onTap case final a.VoidCallback onTap)
          'click': (event) => _tap(event, onTap),
      },
      children: [if (lines != null) browser.multilineText(_first)],
    );
  }
}

const List<String> _bareSelectRules = [
  ':where(select)$_bareBox{cursor:pointer;opacity:1}',
];

class _StyledSelect extends h.StatefulComponent {
  final a.StyledSelect select;
  final Host host;
  const _StyledSelect(this.select, this.host);

  @override
  h.State<_StyledSelect> createState() => _StyledSelectState();
}

class _StyledSelectState extends h.State<_StyledSelect> {
  /// What the reader has chosen before the app started.
  late final String? _early = browser.sentChoice(context);

  /// The place of the chosen item, or -1 for one that is not in the list.
  int get _chosen => component.select.items.indexWhere(
    (item) => item.value == component.select.value,
  );

  void _show() {
    context.binding.addPostFrameCallback(() {
      final int chosen = _chosen;
      if (mounted) browser.writeChoice(context, chosen < 0 ? 0 : chosen);
    });
  }

  @override
  void initState() {
    super.initState();
    if (!h.kIsWeb) return;
    if (_early == null) _show();
    context.binding.addPostFrameCallback(() {
      if (!mounted) return;
      if (_early case final String early) _choose(early);
      if (browser.hasFocus(context)) component.select.onFocus?.call(true);
    });
  }

  @override
  void didUpdateComponent(_StyledSelect oldComponent) {
    super.didUpdateComponent(oldComponent);
    _show();
  }

  /// The list goes back to what the app says, which may not follow the reader.
  void _choose(String value) {
    component.select.onChanged?.call(value);
    if (mounted) setState(_show);
  }

  static h.Component _option(
    a.SelectItem item, {
    required bool chosen,
    h.Key? key,
  }) => h.Component.element(
    key: key,
    tag: 'option',
    attributes: {
      'value': item.value,
      if (chosen) 'selected': '',
      if (item.disabled) 'disabled': '',
    },
    children: [
      if (item.text ?? item.value case final String text when text.isNotEmpty)
        h.Component.text(text),
    ],
  );

  @override
  h.Component build(h.BuildContext context) {
    final a.StyledSelect select = component.select;
    final int chosen = _chosen;
    component.host.boxes.useRules(_bareSelectRules);
    return h.Component.element(
      tag: 'select',
      id: select.id,
      classes: component.host.boxes.use(select.styles),
      attributes: {
        if (select.groups.isNotEmpty) 'data-group': select.groups.join(' '),
        'name': ?select.name,
        if (select.disabled) 'disabled': '',
        if (select.tabIndex case final int index) 'tabindex': '$index',
        ..._spoken(select.semantics),
      },
      events: {
        'change': (event) => _choose(browser.textOf(event)),
        if (select.onFocus case final a.ValueChanged<bool> onFocus)
          ..._focusEvents(onFocus),
      },
      children: [
        // A browser would show the first item where none is chosen.
        if (chosen < 0)
          _option(
            a.SelectItem(
              '',
              text: select.value == null ? select.placeholder : '',
              disabled: true,
            ),
            chosen: true,
            key: const h.ValueKey<int>(-1),
          ),
        for (final (int at, a.SelectItem item) in select.items.indexed)
          _option(item, chosen: at == chosen),
      ],
    );
  }
}
