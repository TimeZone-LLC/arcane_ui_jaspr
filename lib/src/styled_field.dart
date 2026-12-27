part of 'package:arcane_ui_jaspr/src/host.dart';

const List<String> _fieldDirection = [
  'input[dir=ltr]$_bareRank{text-align:-webkit-match-parent;text-align:match-parent}',
];

class _StyledField extends h.StatefulComponent {
  final a.StyledField field;
  final Host host;
  const _StyledField(this.field, this.host);

  @override
  h.State<_StyledField> createState() => _StyledFieldState();
}

class _StyledFieldState extends h.State<_StyledField> {
  /// What the reader has typed before the app started.
  late final String? _early = browser.sentText(context);

  /// Whether the element carries a text that this app gave it.
  late bool _filled = _early != null;
  bool _built = false;
  late final a.TypedText _typed = a.TypedText(component.field.value);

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
    if (field.onSubmitted == null || press.key != 'Enter' || _composes(press)) {
      return;
    }
    // A form around the field would load the page again.
    press.preventDefault();
    _typed.settle();
    field.onSubmitted!((press.currentTarget! as web.HTMLInputElement).value);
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
    final String? text = _built && _filled
        ? browser.fieldText(context)
        : _early ?? field.value;
    _filled = _filled || field.value != null;
    _built = h.kIsWeb;
    final bool secret = field.type == a.TextInputType.password;
    if (field.leftToRight) component.host.boxes.useRules(_fieldDirection);
    return h.Component.element(
      tag: 'input',
      id: field.id,
      classes: component.host.boxes.useField(
        field.styles,
        field.placeholderStyle,
      ),
      attributes: {
        'type': field.type.name,
        if (field.keypad != a.FieldKeypad.letters)
          'inputmode': field.keypad == a.FieldKeypad.whole
              ? 'numeric'
              : 'decimal',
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
          'input': (event) =>
              _onChanged((event.currentTarget! as web.HTMLInputElement).value),
        if (field.value != null) 'blur': (_) => _typed.settle(),
        if (field.onKey != null || field.onSubmitted != null) 'keydown': _onKey,
        if (field.onPaste case final a.PasteHandler onPaste)
          'paste': (event) => _paste(event, onPaste),
        if (field.onFocus case final a.ValueChanged<bool> onFocus)
          ..._focusEvents(onFocus),
        if (field.onTap case final a.VoidCallback onTap)
          'click': (event) => _tap(event, onTap),
      },
    );
  }
}
