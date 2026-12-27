import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/src/box_drag.dart';
import 'package:arcane_ui_jaspr/src/caret_rows.dart';
import 'package:arcane_ui_jaspr/src/dom_tools.dart';
import 'package:jaspr/jaspr.dart' as h;
import 'package:web/web.dart' as web;

/// What a text area and a line of text have in common.
extension type _Letters(web.HTMLElement _) implements web.HTMLElement {
  external String value;
  external String get defaultValue;
  external int? get selectionStart;
  external int? get selectionEnd;
  external String? get selectionDirection;
  external void setSelectionRange(int start, int end, String direction);
}

/// Draws the letters of a caret field under its real text, whose own letters
/// cannot be seen, and moves its caret.
class CaretEditor implements a.CaretHost {
  /// Tells whether the app has used a key.
  final bool Function(web.Event event) onKey;

  /// Hands what the reader has made of the text to the app.
  final a.ValueChanged<a.CaretText> report;
  final a.TypedText typed;
  final String Function(a.Color color) tone;
  CaretEditor({
    required this.onKey,
    required this.report,
    required this.typed,
    required this.tone,
  });

  late a.CaretField _field;
  bool _attached = false;
  late final web.HTMLElement _frame;
  late final _Letters _text;
  late final CaretRows _rows;
  late final web.HTMLElement _said;
  final List<a.VoidCallback> _stops = [];
  a.VoidCallback? _leave;

  /// The text on screen with its looks.
  late a.CaretPaint _paint;

  /// What the app has heard of last.
  a.CaretText? _told;

  /// A selection that waits for the focus. Safari gives a field the focus
  /// with its selection.
  a.CaretText? _held;

  /// Whether the app asked for [_held]. Otherwise it only followed a new text.
  bool _asked = false;
  bool _writes = false, _gone = false;

  /// Whether the caret has to come into sight, as after a key.
  bool _follows = false;

  /// The piece that an input method puts together.
  ({int start, int length})? _composed;
  Timer? _narrows;

  bool get _hasFocus => web.document.activeElement == _text;

  /// What the element shows, or null before there is one.
  String? get text => _attached ? _text.value : null;

  void attach(h.BuildContext context, a.CaretField field) {
    _field = field;
    late final web.Element root;
    context.visitChildElements((child) {
      root = (child as h.RenderObjectElement).renderObject.node! as web.Element;
    });
    _frame = root as web.HTMLElement;
    _text = _Letters(
      _frame.querySelector('.ab-caret-text')! as web.HTMLElement,
    );
    final web.Element body = _text.parentElement!;
    _said = web.HTMLSpanElement()
      ..id = '${body.id}-said'
      ..className = 'ab-caret-said'
      ..append(web.Text(''))
      ..setAttribute('aria-live', 'polite');
    _attached = true;
    // What was typed before the app started stays.
    final bool early = _text.value != _text.defaultValue;
    if (field.shown case final String text when !early && text != _text.value) {
      _text.value = text;
    }
    _paint = field.paint(_text.value);
    _told = value;
    _rows = CaretRows(_frame, body as web.HTMLElement, _text, tone: tone);
    body.append(_said);
    _hear();
    _show(true);
    _stops.add(_rows.follow(() => _show(false)));
    _leave = field.control?.attach(this);
    if (field.autofocus && !field.disabled) {
      final web.Element? active = web.document.activeElement;
      if (active == null || !active.matches('input,textarea')) focus();
    }
    if (_hasFocus) field.onFocus?.call(true);
    if (early) report(value);
  }

  void _hear() {
    void on(
      web.EventTarget source,
      String type,
      void Function(web.Event event) onEvent,
    ) => _stops.add(listen(source, type, onEvent));
    on(_text, 'input', (_) => _onInput());
    on(_text, 'keydown', _onKeyDown);
    on(_text, 'compositionstart', (_) {
      _composed = (start: _place(_text.selectionStart), length: 0);
    });
    on(_text, 'compositionupdate', (event) {
      final String data = (event as web.CompositionEvent).data;
      if (_composed case (:final int start, length: _)) {
        _composed = (start: start, length: data.length);
      }
    });
    on(_text, 'compositionend', (_) {
      _composed = null;
      // The line under the piece goes, also where the text stays the same.
      _settle(anew: true);
    });
    // The text has all the room it needs. A browser moves it anyway when a
    // line grows, until the box around it has grown as well.
    on(_text, 'scroll', (_) {
      _text
        ..scrollTop = 0
        ..scrollLeft = 0;
    });
    on(_text, 'focus', (_) {
      if (_held case final a.CaretText held?) {
        _held = null;
        // Tab has selected the whole text by now, and typing replaces it.
        if (_asked || _field.multiline || !_isAllSelected) {
          _select(held.anchor, held.caret);
        }
      }
    });
    on(_text, 'blur', (_) {
      typed.settle();
      if (!_field.multiline) _frame.scrollLeft = 0;
    });
    on(_frame, 'focusin', (_) => _focused(true));
    on(_frame, 'focusout', (_) => _focused(false));
    on(_frame, 'pointerdown', (_) => _follows = false);
    on(_frame, 'mousedown', (event) {
      final web.Element pressed = event.target! as web.Element;
      if (pressed == _text || _field.disabled) return;
      // On the bars of the box the place is beyond its content.
      final web.MouseEvent press = event as web.MouseEvent;
      if (pressed == _frame &&
          (press.offsetX > _frame.clientWidth ||
              press.offsetY > _frame.clientHeight)) {
        return;
      }
      event.preventDefault();
      _text.focus(web.FocusOptions(preventScroll: true));
    });
    on(web.document, 'selectionchange', (_) {
      if (_hasFocus && !_writes) _moved();
    });
    on(_text, 'pointermove', _onPoint);
    on(_text, 'pointerleave', (_) => _point(null));
  }

  void _focused(bool on) => scheduleMicrotask(() {
    if (!_gone) _field.onFocus?.call(on);
  });

  static int _place(int? offset) => offset ?? 0;

  bool get _isAllSelected =>
      _place(_text.selectionStart) == 0 &&
      _place(_text.selectionEnd) == _text.value.length;

  @override
  a.CaretText get value {
    if (_held case final a.CaretText held?) return held;
    final int start = _place(_text.selectionStart);
    final int end = _place(_text.selectionEnd);
    return _text.selectionDirection == 'backward'
        ? a.CaretText(_text.value, anchor: end, caret: start)
        : a.CaretText(_text.value, anchor: start, caret: end);
  }

  void _onInput() {
    if (_writes) return;
    _held = null;
    _follows = true;
    report(value);
    _settle();
  }

  /// Draws once the app has had its turn. Its new looks come in a microtask
  /// of the build, which was asked for before this one.
  void _settle({bool anew = false}) => scheduleMicrotask(() {
    if (_gone) return;
    if (anew || _paint.text != _text.value) _paint = _painted();
    _show(true);
  });

  a.CaretPaint _painted() => _field.paint(
    _text.value,
    over: [
      if (_composed case (:final int start, :final int length))
        a.CaretInk(start, start + length, underline: const a.TextInk()),
    ],
  );

  void _onKeyDown(web.Event event) {
    final web.KeyboardEvent press = event as web.KeyboardEvent;
    _follows = true;
    if (onKey(event)) return;
    if (press.isComposing || press.keyCode == 229) return;
    if (press.key == 'Enter' && !_field.multiline) {
      press.preventDefault();
      typed.settle();
      _field.onSubmitted?.call(_text.value);
      return;
    }
    final int? pages = switch (press.key) {
      'PageUp' => -1,
      'PageDown' => 1,
      _ => null,
    };
    if (pages == null || !_rows.windowed) return;
    if (press.ctrlKey || press.altKey || press.metaKey) return;
    // A browser takes the height of the text for a page, and so all of it.
    press.preventDefault();
    _turnPage(pages, extends_: press.shiftKey);
  }

  void _turnPage(int pages, {required bool extends_}) {
    final a.CaretText now = value;
    final int line = _paint.lineAt(now.caret);
    final int column = now.caret - _paint.starts[line];
    final int to = (line + pages * _rows.linesInSight).clamp(
      0,
      _paint.lines - 1,
    );
    final int caret = to == line
        ? (pages < 0 ? 0 : now.text.length)
        : _paint.starts[to] + math.min(column, _paint.lineText(to).length);
    _frame.scrollTop += (to - line) * _rows.pitch;
    _select(extends_ ? now.anchor : caret, caret);
    _moved();
  }

  void _moved() {
    if (_composed != null) return;
    _tell();
  }

  /// Reports the caret where it is new, and brings it into sight after a key.
  void _tell() {
    final a.CaretText now = value;
    final bool typed = now.text != _told?.text;
    if (!typed && now == _told) return;
    _told = now;
    _rows.activate(_paint.lineAt(now.caret));
    _say(now);
    if (_follows) reveal(now.caret, centers: false);
    _field.onCaret?.call(now, areaAt(now.caret));
  }

  /// Speaks of a mistake at the caret, also of one that has just come up.
  void _say(a.CaretText now) {
    final String said = _hasFocus ? _field.reasonAt(now.text, now.caret) : '';
    if (_said.textContent != said) _said.firstChild!.textContent = said;
  }

  void _show(bool changed) {
    if (_gone) return;
    if (_rows.show(_field, _paint, changed: changed)) {
      // The width of the longest line can only be seen in a narrower box.
      _narrows?.cancel();
      _narrows = Timer(const Duration(milliseconds: 400), () {
        if (!_gone) _rows.narrow();
      });
    }
    if (!changed) return;
    _say(value);
    _tell();
  }

  /// Goes on with the next build of [field], and with its text if that
  /// [takes] the place of what is on screen.
  void update(a.CaretField field, {required bool takes}) {
    if (!_attached) return;
    final a.CaretControl? before = _field.control;
    final bool shown = _field.text != null;
    _field = field;
    if (before != field.control) {
      _leave?.call();
      _leave = field.control?.attach(this);
    }
    if (field.shown case final String text
        when takes && _composed == null && text != _text.value) {
      _rewrite(text, sameText: shown);
    }
    _paint = _painted();
    _show(true);
  }

  /// Takes over a text of the app. In a field with the focus the reader can
  /// undo it.
  void _rewrite(String text, {required bool sameText}) {
    final a.CaretText before = value;
    final a.CaretEdit edit = a.CaretEdit.between(before.text, text);
    final int anchor = edit.moved(before.anchor);
    final int caret = edit.moved(before.caret);
    if (_hasFocus && sameText) {
      _replace(edit, text);
      _select(anchor, caret);
    } else {
      _text.value = text;
      _hold(a.CaretText(text, anchor: anchor, caret: caret), asked: false);
    }
    _told = value;
  }

  /// Changes the text the way a key does, so that it can be undone.
  void _replace(a.CaretEdit edit, String text) {
    if (edit.isEmpty) return;
    _writes = true;
    try {
      _select(edit.start, edit.end);
      final bool deletes = edit.inserted.isEmpty;
      web.document.execCommand(
        deletes ? 'delete' : 'insertText',
        false,
        edit.inserted,
      );
      if (_text.value != text) _text.value = text;
    } finally {
      _writes = false;
    }
  }

  void _select(int anchor, int caret) => _text.setSelectionRange(
    math.min(anchor, caret),
    math.max(anchor, caret),
    caret < anchor ? 'backward' : 'forward',
  );

  void _hold(a.CaretText next, {required bool asked}) {
    if (_hasFocus) {
      _select(next.anchor, next.caret);
    } else {
      _held = next;
      _asked = asked;
    }
  }

  @override
  void edit(a.CaretText next) {
    if (_field.readOnly || _field.disabled) return;
    final a.CaretText before = value;
    _text.focus(web.FocusOptions(preventScroll: true));
    if (before.text != next.text) {
      _replace(
        a.CaretEdit.between(before.text, next.text, caret: next.end),
        next.text,
      );
    }
    _select(next.anchor, next.caret);
    _onInputOf(next, changed: before.text != next.text);
  }

  void _onInputOf(a.CaretText next, {required bool changed}) {
    _held = null;
    _follows = true;
    if (changed) report(next);
    _settle();
  }

  @override
  void select(int anchor, int caret, {required bool focuses}) {
    final a.CaretText next = a.CaretText(
      _text.value,
      anchor: anchor,
      caret: caret,
    ).clamped();
    if (focuses) _text.focus(web.FocusOptions(preventScroll: true));
    _hold(next, asked: true);
    _follows = true;
    _tell();
  }

  @override
  void focus() {
    _text.focus(web.FocusOptions(preventScroll: true));
    _follows = true;
    reveal(value.caret, centers: false);
  }

  @override
  a.BoxArea? areaAt(int offset) => _rows.areaAt(_paint, offset);

  @override
  void reveal(int offset, {required bool centers}) =>
      _rows.reveal(_field, _paint, offset, centers: centers);

  ({double x, double y})? _pointer;
  int? _pointerFrame, _pointed;

  void _onPoint(web.Event event) {
    if (_field.onPoint == null) return;
    final web.PointerEvent at = event as web.PointerEvent;
    if (at.pointerType == 'touch') return;
    _point(at.buttons == 0 ? (x: at.left, y: at.top) : null);
  }

  void _point(({double x, double y})? at) {
    _pointer = at;
    _pointerFrame ??= web.window.requestAnimationFrame(
      ((JSNumber _) {
        _pointerFrame = null;
        if (_gone) return;
        final ({double x, double y})? now = _pointer;
        final int? offset = now == null
            ? null
            : _rows.offsetAt(_paint, now.x, now.y);
        if (offset == _pointed) return;
        _pointed = offset;
        _field.onPoint?.call(offset, offset == null ? null : areaAt(offset));
      }).toJS,
    );
  }

  void dispose() {
    if (!_attached) return;
    _gone = true;
    _narrows?.cancel();
    _leave?.call();
    for (final a.VoidCallback stop in _stops) {
      stop();
    }
    if (_pointerFrame case final int frame) {
      web.window.cancelAnimationFrame(frame);
    }
  }
}
