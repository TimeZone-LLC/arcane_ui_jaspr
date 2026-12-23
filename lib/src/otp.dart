part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// One editor holds the whole code. Every digit is as wide as the next in the
/// mono face, so the tracking alone puts each of them in its place.
h.Component _codeFrame(a.FieldFace f, a.OtpField field, h.Component editor) =>
    f.neon
    ? _neonCode(f, field, editor)
    : f.classic
    ? _codeCells(f, field.length, field.value?.length ?? 0, editor)
    : _codeSlots(f, field.length, editor);

/// Win95 sinks a cell for each digit under the editor.
h.Component _codeCells(a.FieldFace f, int length, int at, h.Component editor) {
  final String gap = _px(f.digitGap);
  return _el(
    'div',
    css: {'container-type': 'inline-size', 'overflow': 'clip'},
    children: [
      _el(
        'div',
        attrs: {'data-code': 'win95'},
        css: {
          '--cell':
              'min(max(${_px(f.digitWidth)},var(--touch,0px)),'
              'round(down,(100cqi - $gap*${length - 1})/$length,2px))',
          '--at': '${math.min(at, length - 1)}',
          'position': 'relative',
          'display': 'flex',
          'direction': 'ltr',
          'gap': gap,
          'width': 'fit-content',
        },
        children: [
          for (int i = 0; i < length; i++)
            _el(
              'span',
              attrs: {'aria-hidden': 'true'},
              css: {
                'width': 'var(--cell)',
                'height': 'max(${_px(f.digitHeight)},var(--touch,0px))',
                'background': 'var(--field-state-fill,${_color(f.fill)})',
                'box-shadow': 'var(--field-state-shadow,$_well)',
              },
            ),
          _el(
            'span',
            attrs: {'aria-hidden': 'true', 'data-code-caret': ''},
            css: {
              'position': 'absolute',
              'inset-block': '0',
              'left': 'calc(var(--at)*(var(--cell) + $gap))',
              'width': 'var(--cell)',
              'color': _color(f.ink),
            },
          ),
          editor,
        ],
      ),
    ],
  );
}

/// ShadCN and Studio rule the editor into a slot for each digit.
h.Component _codeSlots(a.FieldFace f, int length, h.Component editor) => _el(
  'div',
  attrs: {'data-frame': f.style.name},
  css: {
    ..._fieldStyle(f),
    'box-sizing': 'border-box',
    'direction': 'ltr',
    'container-type': 'inline-size',
    'overflow': 'hidden',
    'width': 'min(100%,max(${f.height / 16}rem,var(--touch,0px)) * $length)',
    'padding': '0',
    'background': [
      for (int i = 1; i < length; i++)
        'linear-gradient(var(--field-edge),var(--field-edge)) '
            '${i * 100 / length}% 0/1px 100% no-repeat',
      'var(--field-state-fill,${_color(f.fill)})',
    ].join(','),
  },
  children: [editor],
);

/// The editor is wider than its frame, so the caret after the last digit does
/// not scroll the others out of sight.
Map<String, String> _codeEditor(a.FieldFace f, int length) {
  if (f.neon) return _neonDigits(f, length);
  final String slot = f.classic ? 'var(--cell)' : '100cqi/$length';
  final String gap = f.classic ? ' + ${_px(f.digitGap)}' : '';
  return {
    ..._frameless,
    if (f.classic) ...{
      'position': 'absolute',
      'inset': '0 auto 0 0',
      'font-weight': '${f.digitWeight}',
    } else
      'font-size': '1rem',
    'width': 'calc(100% + 4ch)',
    'max-width': 'none',
    'height': '100%',
    'padding': '0 0 0 calc(($slot - 1ch)/2)',
    'font-family': 'var(--font-mono)',
    'letter-spacing': 'calc($slot$gap - 1ch)',
    'text-align': 'left',
  };
}

void _followCodeCaret(web.Event event) {
  final web.HTMLInputElement input = event.target as web.HTMLInputElement;
  final web.HTMLElement cells = input.parentElement as web.HTMLElement;
  final int last = cells.childElementCount - 3;
  cells.style.setProperty(
    '--at',
    '${(input.selectionStart ?? 0).clamp(0, last)}',
  );
}

h.Component _otpSlots(
  a.OtpSlots slots,
  _Host host,
  a.ArcaneTheme theme,
  a.ArcaneFieldScope? scope,
) => _WithId(host, (fallback, _) {
  final config = slots.config;
  final control = _Control(scope, fallback, config.error);
  final disabled = control.disabled || config.disabled;
  final size = a.ComponentSize.values.byName(config.size.name).buttonSize;
  final face = theme.fieldFace(size);
  final double step = size.pick(-4, 0, 8);
  final compact = face != null && (face.minimal || face.shadcn);
  final shrinkDigits = face != null && (face.comic || face.brutal || compact);
  final width = math.max(44.0, theme.controlHeight(size));
  final bool divided =
      config.separator != null && slots.separatorPosition != null;

  void focus(web.HTMLInputElement field, int index) {
    final root = field.closest('[data-code-fields]');
    final next =
        root?.querySelector('[data-digit="$index"]') as web.HTMLInputElement?;
    if (next == null || next.matches(':disabled')) return;
    next.focus();
    next.select();
  }

  h.Component digit(int i) {
    void apply(web.HTMLInputElement field, String raw) {
      if (disabled || field.matches(':disabled') || field.readOnly) return;
      final result = slots.edit(i, raw);
      if (result == null) return;
      if (field.value != result.value) field.value = result.value;
      if (result.focus case final index?) focus(field, index);
    }

    final int fill = face?.digitFill(slots.values[i].isNotEmpty) ?? 0;

    // Write the value only after hydration. The server never serializes
    // the user's digits, even when the editor is configured for clear text.
    return _Editable(
      slots.values[i],
      key: h.ValueKey(i),
      hydrateValue: true,
      controlled: true,
      _el(
        'span',
        css: {
          if (face?.ascii == true) ...{
            'position': 'relative',
            'flex': '0 1 2.5rem',
            'min-width': '0',
          } else if (shrinkDigits) ...{
            // Wrap before the borders and a scaled digit consume the slot.
            'width': _px(face.digitWidth + step),
            'flex': face.brutal ? '1 1 1.2rem' : '1 1 1.25rem',
            'max-width':
                'max(${_px(face.digitWidth + step)}, 1.25rem, var(--touch, 0px))',
            'min-width': '0',
          },
        },
        children: [
          _el(
            'input',
            attrs: {
              ...control.attributes,
              if (i > 0) 'id': '${control.id}-$i',
              'data-digit': '$i',
              'aria-label': slots.name(i, scope?.label?.text),
              'type': config.obscure ? 'password' : 'tel',
              'inputmode': 'numeric',
              'autocomplete': i == 0 ? 'one-time-code' : 'off',
              'pattern': '[0-9]',
              if (disabled) 'disabled': '',
              if (config.readOnly) 'readonly': '',
            },
            css: {
              'text-align': 'center',
              if (face == null) ...{
                ..._controlStyle(size),
                'width': 'max(${_px(width)}, 2em)',
                'min-height': _px(width),
                'padding-inline': '2px',
              } else ...{
                ..._fieldStyle(face),
                'display': 'block',
                'box-sizing': 'border-box',
                'width': shrinkDigits || face.ascii
                    ? '100%'
                    : 'max(${_px(face.digitWidth + step)}, 1.5em, var(--touch, 0px))',
                'min-height':
                    'max(${_px(face.digitHeight + step)}, 1.5em, var(--touch, 0px))',
                if (!face.ascii) 'height': _px(face.digitHeight + step),
                if (face.ascii) ...{
                  'line-height': '1.6',
                  '--field-focus': _color(face.palette.primaryContainer),
                },
                'padding': '0',
                'font-family': _family(face.digitFont),
                'font-size': _rem(face.digitSize),
                'font-weight': '${face.digitWeight}',
                if (face.brutal || face.classic) 'line-height': 'normal',
                'color': _color(face.digitInk(slots.values[i].isNotEmpty)),
                if (face.ruled)
                  ..._ruledField(face, fill)
                else
                  'background': face.comic
                      ? 'var(--field-state-fill,${_color(fill)})'
                      : _color(fill),
                if (face.brutal && slots.values[i].isNotEmpty) ...{
                  '--field-edge': _color(face.shadowColor),
                  '--field-active': _color(face.shadowColor),
                },
              },
            },
            events: {
              'focus': (e) => (e.target as web.HTMLInputElement).select(),
              'click': (e) {
                final field = e.target as web.HTMLInputElement;
                // WebKit positions the caret after the touch click finishes.
                Timer.run(() {
                  if (field.isConnected && field.matches(':focus')) {
                    field.select();
                  }
                });
              },
              'input': (e) {
                if ((e as web.InputEvent).isComposing) return;
                final field = e.target as web.HTMLInputElement;
                apply(field, field.value);
              },
              'paste': (e) {
                final raw = (e as web.ClipboardEvent).clipboardData?.getData(
                  'text/plain',
                );
                if (raw == null) return;
                e.preventDefault();
                if (raw.contains(RegExp('[0-9]'))) {
                  apply(e.target as web.HTMLInputElement, raw);
                }
              },
              'keydown': (e) {
                final key = e as web.KeyboardEvent;
                if (key.isComposing ||
                    key.ctrlKey ||
                    key.altKey ||
                    key.metaKey) {
                  return;
                }
                final field = key.target as web.HTMLInputElement;
                if (disabled || field.matches(':disabled')) return;
                if (field.value.isNotEmpty &&
                    !field.readOnly &&
                    (key.key == 'Backspace' ||
                        key.key == 'Delete' ||
                        RegExp(r'^[0-9]$').hasMatch(key.key))) {
                  field.select();
                }
                final delta = switch (key.key) {
                  'ArrowLeft' => -1,
                  'ArrowRight' => 1,
                  'Backspace' when field.value.isEmpty && !field.readOnly => -1,
                  _ => 0,
                };
                if (delta == 0) return;
                e.preventDefault();
                focus(field, (i + delta).clamp(0, config.length - 1));
              },
            },
          ),
        ],
      ),
    );
  }

  return control.wrap(
    config.label,
    _el(
      'div',
      attrs: {
        'data-code-fields': '',
        if (face != null) 'data-field': face.style.name,
        'role': 'group',
        'aria-label': config.label ?? scope?.label?.text ?? 'Verification code',
      },
      css: {
        'display': 'flex',
        if (face?.ascii == true)
          'padding': '0 ${_px(_cellWidth / 2)}'
        else ...{
          'flex-wrap': 'wrap',
          'gap': face != null && (face.comic || face.brutal)
              // Slabs shrink to the width of a finger before their gaps close.
              // NeuComic closes the gaps first.
              ? '6px clamp(4px, (100% - ${_px(face.brutal ? 44 : face.digitWidth + step)} * ${config.length} - 1ch) / ${math.max(1, config.length - (divided ? 0 : 1))}, ${_px(face.digitGap)})'
              : _px(face?.digitGap ?? 6),
        },
        'align-items': 'center',
      },
      children: [
        for (var i = 0; i < config.length; i++) ...[
          if (i == slots.separatorPosition && config.separator != null)
            _el(
              'span',
              attrs: {'aria-hidden': 'true'},
              children: [h.Component.text(config.separator!)],
            ),
          digit(i),
        ],
      ],
    ),
    face: face,
  );
});
