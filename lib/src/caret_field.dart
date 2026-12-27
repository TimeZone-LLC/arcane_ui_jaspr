part of 'package:arcane_ui_jaspr/src/host.dart';

/// The parts of a caret field. The real text lies in a box that its colored
/// letters make as large as they are, so both scroll as one. The ids in the
/// selectors rank them as those of a bare box.
const String _caretText = '.ab-caret-text$_bareRank';
const String _caretInk = '.ab-caret-ink$_bareRank';
const String _caretLive = '.ab-caret-body[data-live]>$_caretText';
const List<String> _caretRules = [
  '.ab-caret$_bareRank{display:grid;overflow:auto;'
      'grid-template-columns:minmax(min-content,1fr);line-height:1.5;'
      'text-align:start;cursor:text}',
  '.ab-caret$_bareRank:focus-within{outline:auto}',
  '.ab-caret[data-caret=wrap]$_bareRank{grid-template-columns:minmax(0,1fr)}',
  '.ab-caret[data-caret=one]$_bareRank{scrollbar-width:none}',
  '.ab-caret[data-caret=one][dir]$_bareRank{text-align:-webkit-match-parent;text-align:match-parent}',
  '.ab-caret[data-caret=one]$_bareRank::-webkit-scrollbar{display:none}',
  '.ab-caret-body$_bareRank{display:grid;position:relative;isolation:isolate;'
      'grid-template-columns:inherit;white-space:pre;font-kerning:none;'
      'font-variant-ligatures:none;overflow-wrap:normal}',
  '[data-caret=wrap]>.ab-caret-body$_bareRank{white-space:pre-wrap;'
      'overflow-wrap:break-word}',
  '$_caretText{display:block;width:100%;height:100%;resize:none;'
      'overflow:hidden;opacity:1;box-shadow:none;overflow-wrap:inherit;'
      'cursor:text;padding-inline:calc(var(--ab-side,-8px) + 8px) 2px}',
  '.ab-caret-text$_focusRank{outline:none}',
  '$_caretLive{position:absolute;top:0;left:0;'
      '-webkit-text-fill-color:transparent}',
  // Safari leaves out the colored emoji over an invisible one of the same look.
  '$_caretLive:not(:placeholder-shown){-webkit-font-smoothing:auto}',
  '$_caretLive::selection{color:transparent;'
      '-webkit-text-fill-color:transparent}',
  '.arcane-ui $_caretLive::selection{background:var(--selection-under)}',
  '$_caretText::placeholder{color:inherit;opacity:1;'
      '-webkit-text-fill-color:currentcolor}',
  // Safari on a phone keeps three pixels on both sides of a text area.
  '@supports (-webkit-touch-callout:none){'
      '[data-caret]:not([data-caret=one])>$_caretLive{left:-3px;'
      'width:calc(100% + 6px)}}',
  // Each box that cuts its content starts at a whole pixel of the screen. The
  // letters have as many of them around them as the real text has.
  '$_caretInk{position:relative;grid-area:1/1;z-index:1;overflow:hidden;'
      'pointer-events:none;user-select:none;-webkit-user-select:none;'
      'padding-inline:calc(var(--ab-side,-8px) + 8px) 2px}',
  '[data-caret=one] $_caretInk{align-self:center}',
  '[data-caret=one] .ab-caret-sheet$_bareRank{overflow:hidden}',
  '[data-caret=scroll] .ab-caret-sheet$_bareRank{position:absolute;top:0}',
  '.ab-caret-ink [data-strong]{-webkit-text-stroke:.05em currentcolor;'
      'paint-order:stroke fill}',
  '.ab-caret-ink span{text-decoration-skip-ink:none;text-underline-offset:2px}',
  '.ab-caret-side$_bareRank{position:sticky;inset-inline-start:0;'
      'grid-area:1/1;justify-self:start;width:var(--ab-side);z-index:2;'
      'text-align:end;font-variant-numeric:tabular-nums;pointer-events:none;'
      'user-select:none;-webkit-user-select:none}',
  '.ab-caret-side .ab-caret-sheet$_bareRank{inset-inline:0}',
  '.ab-caret-side .ab-caret-sheet>div{position:relative;'
      'padding-inline-end:10px}',
  '.ab-caret-side [data-active]{color:var(--ab-side-active)}',
  '.ab-caret-side [data-flag]::before{content:"";position:absolute;'
      'inset-inline-start:6px;top:calc(50% - 3.5px);width:7px;height:7px;'
      'border-radius:50%;background:var(--ab-flag);forced-color-adjust:none}',
  '.ab-caret-probe$_bareRank{position:absolute;top:0;left:0;height:0;'
      'overflow:hidden;visibility:hidden}',
  '.ab-caret-probe span{display:block}',
  '.ab-caret-spot$_bareRank{position:absolute;width:1px}',
  '.ab-caret-said$_bareRank{position:absolute;top:0;width:1px;height:1px;'
      'overflow:hidden;clip-path:inset(50%)}',
  // A theme of the reader colors the real letters, and keeps the underlines.
  '@media (forced-colors:active){'
      '$_caretLive,$_caretLive::selection{'
      '-webkit-text-fill-color:currentcolor}'
      '$_caretLive::selection{color:HighlightText}'
      '$_caretInk{-webkit-text-fill-color:transparent}'
      '.ab-caret-ink [data-strong]{-webkit-text-stroke:0}'
      '.ab-caret-ink span{background:none!important}}',
];

/// The height that a number of lines and the rim of their box take.
String _linesHigh(int lines, List<a.BoxStyle> styles) {
  a.Length? top, bottom;
  double lineTop = 0, lineBottom = 0;
  for (final a.BoxLayer layer in a.layersOf(styles)) {
    if (layer.when != null) continue;
    top = layer.style.padding?.top ?? top;
    bottom = layer.style.padding?.bottom ?? bottom;
    lineTop = layer.style.border?.top?.width ?? lineTop;
    lineBottom = layer.style.border?.bottom?.width ?? lineBottom;
  }
  return 'calc(${['${lines}lh', ?top?.css, ?bottom?.css, if (lineTop + lineBottom > 0) _dist(lineTop + lineBottom)].join(' + ')})';
}

class _CaretField extends h.StatefulComponent {
  final a.CaretField field;
  final Host host;
  _CaretField(this.field, this.host)
    // The two kinds of text are different elements.
    : super(key: h.ValueKey(field.multiline));

  @override
  h.State<_CaretField> createState() => _CaretFieldState();
}

class _CaretFieldState extends h.State<_CaretField> {
  static int _made = 0;

  final String _name = 'caret-${_made++}';
  late final caret.CaretEditor _editor = caret.CaretEditor(
    onKey: (event) => switch (component.field.onKey) {
      final a.KeyHandler onKey => _press(event, onKey),
      null => false,
    },
    report: _report,
    typed: _typed,
    tone: _tone,
  );
  late final a.TypedText _typed = a.TypedText(component.field.shown);

  /// The first text of a text area is its content. From then on it goes to
  /// the element, which remembers it for the reader to undo.
  late final String _first = component.field.shown ?? '';

  @override
  void initState() {
    super.initState();
    if (!h.kIsWeb) return;
    context.binding.addPostFrameCallback(() {
      if (mounted) _editor.attach(context, component.field);
    });
  }

  @override
  void didUpdateComponent(_CaretField oldComponent) {
    super.didUpdateComponent(oldComponent);
    final String? text = component.field.shown;
    final bool takes = text != null && _typed.takes(text);
    context.binding.addPostFrameCallback(() {
      if (mounted) _editor.update(component.field, takes: takes);
    });
  }

  void _report(a.CaretText now) {
    final a.ValueChanged<a.CaretText>? hear = component.field.onChanged;
    if (hear == null) return;
    _typed.typed(now.text);
    hear(now);
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final a.CaretField field = component.field;
    final BoxSheet boxes = component.host.boxes..useRules(_caretRules);
    final bool multiline = field.multiline;
    final String text = field.shown ?? _editor.text ?? _first;
    final int lines = a.CaretPaint.lineStarts(text).length;
    return h.Component.element(
      tag: 'div',
      classes: '${boxes.use(field.styles)} ab-caret',
      styles: Styles(
        raw: {
          if (field.maxLines case final int most)
            'max-height': _linesHigh(most, field.styles),
        },
      ),
      attributes: {
        'data-caret': !multiline
            ? 'one'
            : field.wraps
            ? 'wrap'
            : 'scroll',
        // Firefox stops at any box that scrolls.
        'tabindex': '-1',
        'dir': ?field.side?.css,
      },
      children: [
        h.Component.element(
          tag: 'div',
          id: _name,
          classes: 'ab-caret-body',
          styles: Styles(
            raw: {
              'tab-size': '${field.tabWidth}',
              if (field.minLines case final int least)
                'min-height': '${least}lh',
              if (field.gutter != null) '--ab-side': caretSideWidth(lines),
            },
          ),
          attributes: {if (h.kIsWeb) 'data-live': ''},
          children: [
            h.Component.element(
              tag: multiline ? 'textarea' : 'input',
              id: field.id,
              classes:
                  'ab-caret-text '
                  '${boxes.useField(const [], field.placeholderStyle)}',
              attributes: {
                if (multiline)
                  'rows': h.kIsWeb ? '1' : '$lines'
                else ...{
                  'type': 'text',
                  if (!h.kIsWeb) 'value': text,
                },
                'placeholder': ?field.placeholder,
                'spellcheck': 'false',
                'autocorrect': 'off',
                'autocapitalize': 'off',
                'autocomplete': 'off',
                'translate': 'no',
                // Asks a checker of grammar to keep out of the text.
                'data-gramm': 'false',
                if (field.readOnly) 'readonly': '',
                if (field.disabled) 'disabled': '',
                if (field.tabIndex case final int index) 'tabindex': '$index',
                if (field.semantics.role == a.BoxRole.combobox)
                  'aria-autocomplete': 'list',
                ..._spoken(field.semantics),
                'aria-describedby': [
                  ?field.semantics.describedBy,
                  '$_name-said',
                ].join(' '),
              },
              children: [if (multiline) browser.multilineText(_first)],
            ),
          ],
        ),
      ],
    );
  }
}
