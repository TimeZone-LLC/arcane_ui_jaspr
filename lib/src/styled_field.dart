part of 'package:arcane_ui_jaspr/src/host.dart';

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

  @override
  void initState() {
    super.initState();
    if (!h.kIsWeb) return;
    context.binding.addPostFrameCallback(() {
      if (!mounted) return;
      final a.StyledField field = component.field;
      if (_early case final String text) field.onChanged?.call(text);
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
    context.binding.addPostFrameCallback(() {
      if (!mounted) return;
      if (component.field.value case final String value) {
        browser.replaceText(context, value);
      }
    });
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
    field.onSubmitted!((press.currentTarget! as web.HTMLInputElement).value);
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
    return h.Component.element(
      tag: 'input',
      id: field.id,
      classes: component.host.boxes.useField(
        field.styles,
        field.placeholderStyle,
      ),
      attributes: {
        'type': field.type.name,
        if (h.kIsWeb || !secret) 'value': ?text,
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
        if (field.onChanged case final a.ValueChanged<String> onChanged)
          'input': (event) =>
              onChanged((event.currentTarget! as web.HTMLInputElement).value),
        if (field.onKey != null || field.onSubmitted != null) 'keydown': _onKey,
        if (field.onFocus case final a.ValueChanged<bool> onFocus)
          ..._focusEvents(onFocus),
        if (field.onTap case final a.VoidCallback onTap)
          'click': (event) => _tap(event, onTap, link: false),
      },
    );
  }
}
