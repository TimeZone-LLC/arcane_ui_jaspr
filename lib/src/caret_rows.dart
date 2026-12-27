import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/src/caret_side.dart';
import 'package:arcane_ui_jaspr/src/dom_tools.dart';
import 'package:web/web.dart' as web;

class _Row {
  final int line;
  final web.HTMLElement box;
  List<a.CaretPiece> pieces;
  _Row(this.line, this.box, this.pieces);
}

/// The colored letters of a caret field, line by line.
///
/// A text whose lines do not break has only those near the part in sight on
/// the page. Their places come from the height of a line, which is measured
/// over many of them: a browser rounds the height that a style gives, and
/// after a thousand lines that would be a line too much.
///
/// Chrome ends a step of its Undo whenever something leaves the page. So what
/// is no longer needed is hidden while the reader types.
class CaretRows {
  final web.HTMLElement _frame, _body, _text;
  final String Function(a.Color color) tone;
  CaretRows(this._frame, this._body, this._text, {required this.tone}) {
    _ink
      ..append(_sheet)
      ..append(_spot);
    _body.append(_ink);
  }

  static web.HTMLElement _part(String name) => web.HTMLDivElement()
    ..className = 'ab-caret-$name'
    ..setAttribute('aria-hidden', 'true');

  final web.HTMLElement _ink = _part('ink'), _sheet = _part('sheet');
  web.HTMLElement? _side, _numbers, _probe;
  final web.HTMLElement _spot = _part('spot');
  final web.Range _range = web.Range();

  /// Whether only the lines near the part in sight are on the page.
  bool windowed = false;

  /// The height of a line in [windowed] texts.
  double pitch = 0;

  List<_Row> _rows = [];
  a.CaretPaint? _shown;
  int _active = 0, _longest = 0;
  double _wide = 0;
  bool _stale = true;

  /// The hidden lines, which leave the page once the typing pauses.
  final Set<web.HTMLElement> _gone = {};
  Timer? _clears;

  static const int _probed = 200;

  int get linesInSight =>
      math.max(1, (_frame.clientHeight / pitch).floor() - 1);

  /// Runs [onChange] when another part comes into sight or the letters change
  /// their size. The result ends that.
  a.VoidCallback follow(a.VoidCallback onChange) {
    final web.ResizeObserver sizes = web.ResizeObserver(
      (JSArray<web.ResizeObserverEntry> _, web.ResizeObserver _) {
        _stale = true;
        onChange();
      }.toJS,
    )..observe(_frame);
    if (_probe case final web.HTMLElement probe) sizes.observe(probe);
    final a.VoidCallback stop = listen(web.document, 'scroll', (event) {
      if ((event.target as web.Node?)?.contains(_frame) ?? false) onChange();
    }, capture: true);
    return () {
      _clears?.cancel();
      sizes.disconnect();
      stop();
    };
  }

  void _measure() {
    if (!_stale) return;
    web.HTMLElement? probe = _probe;
    if (probe == null) {
      probe = _probe = web.HTMLSpanElement()..textContent = '\n' * _probed;
      _body.append(_part('probe')..append(probe));
    }
    final double height = probe.getBoundingClientRect().height / _probed;
    if (height == 0) return;
    pitch = height;
    _stale = false;
  }

  /// Draws what is in sight. Returns whether the longest line may have become
  /// shorter.
  bool show(a.CaretField field, a.CaretPaint paint, {required bool changed}) {
    windowed = field.multiline && !field.wraps;
    if (!windowed) {
      if (changed) _sync(paint, 0, paint.lines - 1);
      return false;
    }
    _measure();
    if (pitch == 0) return false;
    if (changed) {
      _number(field, paint);
      _ink.style.height = '${paint.lines * pitch + 1}px';
    }
    final web.DOMRect frame = _frame.getBoundingClientRect();
    final double top = _ink.getBoundingClientRect().top;
    final double from = math.max(frame.top, 0);
    final double to = math.min(frame.bottom, web.window.innerHeight * 1.0);
    final int first = ((from - top) / pitch).floor();
    final int last = ((to - top) / pitch).ceil();
    if (!changed &&
        _rows.isNotEmpty &&
        (first >= _rows.first.line || _rows.first.line == 0) &&
        (last <= _rows.last.line || _rows.last.line == paint.lines - 1)) {
      return false;
    }
    final int over = math.max(20, last - first);
    final int begin = (first - over).clamp(0, paint.lines - 1);
    _sync(paint, begin, (last + over).clamp(begin, paint.lines - 1));
    if (!changed) _clear();
    final String at = '${_rows.first.line * pitch}px';
    _sheet.style.top = at;
    if (_numbers case final web.HTMLElement numbers) {
      numbers.style.top = at;
      _drawNumbers(field.gutter!);
    }
    return changed && _widen(paint);
  }

  /// Gives the longest line its room.
  bool _widen(a.CaretPaint paint) {
    if (_text.scrollWidth > _text.clientWidth) {
      _wide = _text.scrollWidth + 24;
      _ink.style.minWidth = '${_wide}px';
    }
    int longest = 0;
    for (int line = 1; line <= paint.lines; line++) {
      final int end = line < paint.lines
          ? paint.starts[line]
          : paint.text.length;
      longest = math.max(longest, end - paint.starts[line - 1]);
    }
    final bool shorter = longest < _longest && _wide > 0;
    if (!shorter) _longest = longest;
    return shorter;
  }

  /// Takes back the room of a long line that is gone.
  void narrow() {
    _ink.style.minWidth = '0';
    final int needed = _text.scrollWidth;
    _wide = needed > _text.clientWidth ? needed + 24 : 0;
    _longest = 0;
    _ink.style.minWidth = '${_wide}px';
  }

  void _number(a.CaretField field, a.CaretPaint paint) {
    final a.CaretGutter? gutter = field.gutter;
    if (gutter == null) {
      _side?.remove();
      _side = _numbers = null;
      return;
    }
    if (_side == null) {
      _side = _part('side')..append(_numbers = _part('sheet'));
      _body.append(_side!);
    }
    _side!.style
      ..color = tone(gutter.ink)
      ..backgroundColor = tone(gutter.ground)
      ..setProperty('--ab-side-active', tone(gutter.active));
    // The reader may be ahead of what the app has built.
    final String width = caretSideWidth(paint.lines);
    if (_body.style.getPropertyValue('--ab-side') != width) {
      _body.style.setProperty('--ab-side', width);
    }
  }

  void _drawNumbers(a.CaretGutter gutter) {
    final web.HTMLElement numbers = _numbers!;
    while (numbers.childElementCount < _rows.length) {
      numbers.append(web.HTMLDivElement()..append(web.Text('')));
    }
    web.Element? box = numbers.firstElementChild;
    for (final _Row row in _rows) {
      _mark(box!, 'hidden', null);
      final String number = '${row.line + 1}';
      if (box.textContent != number) box.firstChild!.textContent = number;
      final String? flag = switch (gutter.flags[row.line]) {
        final a.Color color => tone(color),
        null => null,
      };
      _mark(box, 'data-active', row.line == _active ? '' : null);
      _mark(box, 'data-flag', flag == null ? null : '');
      if (flag != null) {
        (box as web.HTMLElement).style.setProperty('--ab-flag', flag);
      }
      box = box.nextElementSibling;
    }
    for (; box != null; box = box.nextElementSibling) {
      _mark(box, 'hidden', '');
    }
  }

  static void _mark(web.Element box, String name, String? value) {
    if (value == null) {
      box.removeAttribute(name);
    } else if (!box.hasAttribute(name)) {
      box.setAttribute(name, value);
    }
  }

  /// Tells the numbers which line has the caret.
  void activate(int line) {
    if (line == _active) return;
    final web.HTMLElement? numbers = _numbers;
    final int before = _active;
    _active = line;
    if (numbers == null || _rows.isEmpty) return;
    final int first = _rows.first.line;
    final web.HTMLCollection boxes = numbers.children;
    for (final (int at, String? value) in [(before, null), (line, '')]) {
      final int index = at - first;
      if (index >= 0 && index < boxes.length) {
        _mark(boxes.item(index)!, 'data-active', value);
      }
    }
  }

  /// Puts the lines from [first] to [last] on the page. A line keeps its
  /// element when another one comes or goes above it.
  void _sync(a.CaretPaint paint, int first, int last) {
    final int Function(int line) before = _before(paint);
    final Map<int, _Row> old = {for (final _Row row in _rows) row.line: row};
    final List<_Row> rows = [];
    for (int line = first; line <= last; line++) {
      final List<a.CaretPiece> pieces = paint.pieces(line);
      final _Row? known = old.remove(before(line));
      if (known == null) {
        final web.HTMLElement box = web.HTMLDivElement();
        _draw(box, pieces);
        rows.add(_Row(line, box, pieces));
        continue;
      }
      if (!_same(known.pieces, pieces)) _draw(known.box, pieces);
      rows.add(_Row(line, known.box, pieces));
    }
    for (final _Row row in old.values) {
      row.box.hidden = true.toJS;
      _gone.add(row.box);
    }
    if (_gone.isNotEmpty) {
      _clears?.cancel();
      _clears = Timer(const Duration(seconds: 1), _clear);
    }
    web.Element? next = _sheet.firstElementChild;
    for (final _Row row in rows) {
      while (next != null && next != row.box && _gone.contains(next)) {
        next = next.nextElementSibling;
      }
      if (row.box == next) {
        next = next!.nextElementSibling;
      } else {
        _sheet.insertBefore(row.box, next);
      }
    }
    _rows = rows;
    _shown = paint;
  }

  void _clear() {
    _clears?.cancel();
    for (final web.HTMLElement box in _gone) {
      box.remove();
    }
    _gone.clear();
  }

  /// Where a line of [paint] was in the text on the page, or -1.
  int Function(int line) _before(a.CaretPaint paint) {
    final a.CaretPaint? shown = _shown;
    if (shown == null || shown.text == paint.text) return (line) => line;
    final a.CaretEdit edit = a.CaretEdit.between(shown.text, paint.text);
    final int head = shown.lineAt(edit.start);
    final int grown = paint.lines - shown.lines;
    final int tail = shown.lineAt(edit.end) + grown;
    return (line) => line <= head
        ? line
        : line > tail || line == tail && grown != 0
        ? (line - grown > head ? line - grown : -1)
        : line < tail && line <= tail - grown
        ? line
        : -1;
  }

  static bool _same(List<a.CaretPiece> one, List<a.CaretPiece> other) {
    if (one.length != other.length) return false;
    for (int i = 0; i < one.length; i++) {
      if (one[i] != other[i]) return false;
    }
    return true;
  }

  void _draw(web.HTMLElement box, List<a.CaretPiece> pieces) {
    // Without letters the line would have no height.
    if (box.lastChild == null) box.append(web.Text('\n'));
    final web.Node end = box.lastChild!;
    web.Element? part = box.firstElementChild;
    for (final a.CaretPiece piece in pieces) {
      if (part == null) {
        part = web.HTMLSpanElement()..append(web.Text(''));
        box.insertBefore(part, end);
      }
      _write(part as web.HTMLElement, piece.text, piece.ink);
      part = part.nextElementSibling;
    }
    for (; part != null; part = part.nextElementSibling) {
      _write(part as web.HTMLElement, '', null);
    }
  }

  void _write(web.HTMLElement part, String text, a.CaretInk? ink) {
    if (part.textContent != text) part.firstChild!.textContent = text;
    _mark(part, 'data-strong', ink?.strong ?? false ? '' : null);
    final String style = [
      if (ink?.color case final a.Color color) 'color:${tone(color)}',
      if (ink?.ground case final a.Color color) 'background:${tone(color)}',
      if (ink?.underline case final a.Color color)
        'text-decoration:underline ${ink!.wavy ? 'wavy' : 'solid'} '
            '${tone(color)} 1px',
    ].join(';');
    if (style.isEmpty) {
      part.removeAttribute('style');
    } else if (part.getAttribute('style') != style) {
      part.setAttribute('style', style);
    }
  }

  _Row? _rowOf(int line) {
    if (_rows.isEmpty) return null;
    final int at = line - _rows.first.line;
    return at < 0 || at >= _rows.length ? null : _rows[at];
  }

  Iterable<web.Text> _letters(_Row row) sync* {
    for (
      web.Element? part = row.box.firstElementChild;
      part != null;
      part = part.nextElementSibling
    ) {
      final web.Text letters = part.firstChild! as web.Text;
      if (letters.length > 0) yield letters;
    }
    yield row.box.lastChild! as web.Text;
  }

  /// The place of the caret in front of the letter at [offset], or null while
  /// it is out of sight.
  a.BoxArea? areaAt(a.CaretPaint paint, int offset) {
    if (paint != _shown) return null;
    final a.BoxArea? area = _placeOf(paint, offset);
    if (area == null) return null;
    final web.DOMRect frame = _frame.getBoundingClientRect();
    final bool seen =
        area.bottom > frame.top &&
        area.top < frame.bottom &&
        area.right >= frame.left &&
        area.left <= frame.right &&
        area.bottom > 0 &&
        area.top < web.window.innerHeight;
    return seen ? area : null;
  }

  a.BoxArea? _placeOf(a.CaretPaint paint, int offset) {
    final int line = paint.lineAt(offset);
    final _Row? row = _rowOf(line);
    if (row == null) return null;
    int column = offset - paint.starts[line];
    for (final web.Text letters in _letters(row)) {
      if (column > letters.length) {
        column -= letters.length;
        continue;
      }
      _range
        ..setStart(letters, column)
        ..setEnd(letters, column);
      final web.DOMRectList places = _range.getClientRects();
      if (places.length > 0) {
        // At the end of a broken line the caret is also in front of the next.
        final web.DOMRect at = places.item(places.length - 1)!;
        return a.BoxArea(at.left, at.top, 1, at.height);
      }
      break;
    }
    // Safari has no place for a caret without a letter.
    final web.DOMRect box = row.box.getBoundingClientRect();
    final bool mirrored = web.window.getComputedStyle(_body).direction == 'rtl';
    return a.BoxArea(
      mirrored ? box.right - 1 : box.left,
      box.top,
      1,
      box.height,
    );
  }

  static bool _holds(web.DOMRect area, double x, double y) =>
      x >= area.left && x < area.right && y >= area.top && y < area.bottom;

  /// The letter under a point of the window.
  int? offsetAt(a.CaretPaint paint, double x, double y) {
    if (paint != _shown || _rows.isEmpty) return null;
    _Row? row;
    if (windowed) {
      final double top = _ink.getBoundingClientRect().top;
      row = _rowOf(((y - top) / pitch).floor());
    } else {
      for (final _Row one in _rows) {
        if (_holds(one.box.getBoundingClientRect(), x, y)) {
          row = one;
          break;
        }
      }
    }
    if (row == null) return null;
    int at = paint.starts[row.line];
    for (final web.Text letters in _letters(row)) {
      _range.selectNodeContents(letters);
      final web.DOMRectList places = _range.getClientRects();
      for (int i = 0; i < places.length; i++) {
        if (!_holds(places.item(i)!, x, y)) continue;
        final int? inside = _letterAt(
          letters,
          x,
          y,
          straight: places.length == 1,
        );
        return inside == null ? null : at + inside;
      }
      at += letters.length;
    }
    return null;
  }

  web.DOMRect _letter(web.Text letters, int index) {
    _range
      ..setStart(letters, index)
      ..setEnd(letters, index + 1);
    return _range.getBoundingClientRect();
  }

  int? _letterAt(
    web.Text letters,
    double x,
    double y, {
    required bool straight,
  }) {
    int low = 0, high = letters.length - 1;
    if (straight &&
        high > 0 &&
        _letter(letters, 0).left < _letter(letters, high).left) {
      while (low < high) {
        final int middle = (low + high + 1) >> 1;
        _letter(letters, middle).left <= x ? low = middle : high = middle - 1;
      }
      return low;
    }
    for (int i = 0; i <= high; i++) {
      if (_holds(_letter(letters, i), x, y)) return i;
    }
    return null;
  }

  /// Scrolls until the caret at [offset] is in sight.
  void reveal(
    a.CaretField field,
    a.CaretPaint paint,
    int offset, {
    required bool centers,
  }) {
    if (paint != _shown) return;
    final int line = paint.lineAt(offset);
    if (windowed) {
      final web.DOMRect frame = _frame.getBoundingClientRect();
      final double top = _ink.getBoundingClientRect().top + line * pitch;
      final double above = math.max(frame.top + _frame.clientTop, 0);
      final double below = math.min(
        frame.top + _frame.clientTop + _frame.clientHeight,
        web.window.innerHeight * 1.0,
      );
      final double room = centers ? pitch * 2 : 0;
      if (top < above + room || top + pitch > below - room) {
        _spot.style
          ..top = '${line * pitch}px'
          ..left = '${frame.left - _ink.getBoundingClientRect().left + 9}px'
          ..height = '${pitch}px';
        _spot.scrollIntoView(
          web.ScrollIntoViewOptions(
            block: centers ? 'center' : 'nearest',
            inline: 'nearest',
            behavior: 'instant',
          ),
        );
        show(field, paint, changed: false);
      }
    }
    final a.BoxArea? area = _placeOf(paint, offset);
    if (area == null) return;
    final web.DOMRect frame = _frame.getBoundingClientRect();
    if (!windowed && field.multiline) {
      final double above = frame.top + _frame.clientTop;
      final double below = above + _frame.clientHeight;
      if (area.top < above) {
        _frame.scrollTop -= above - area.top;
      } else if (area.bottom > below) {
        _frame.scrollTop += area.bottom - below;
      }
    }
    if (field.wraps && field.multiline) return;
    final double left =
        frame.left +
        _frame.clientLeft +
        (_side?.getBoundingClientRect().width ?? 0);
    final double right = frame.left + _frame.clientLeft + _frame.clientWidth;
    final double room = math.min(24, (right - left) / 4);
    if (area.left < left + (_frame.scrollLeft == 0 ? 0 : 1)) {
      _frame.scrollLeft -= left - area.left + room;
    } else if (area.right > right - 1) {
      _frame.scrollLeft += area.right - right + room;
    }
  }
}
