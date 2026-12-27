@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/live_page.dart';

const Color _red = Color(0xffff0000), _blue = Color(0xff0000ff);
const BoxStyle _look = BoxStyle(
  width: Length.px(300),
  height: Length.px(180),
  fonts: ['monospace'],
  fontSize: Length.px(13),
  leading: 1.5,
  padding: Insets.all(Length.px(6)),
);

/// A field that an app follows, as an editor does.
class _Field {
  final Bench bench;
  final CaretControl control = CaretControl();
  final List<CaretText> texts = [], moves = [];
  final List<BoxArea?> areas = [];
  final List<int?> pointed = [];
  final List<KeyPress> keys = [];
  bool Function(KeyPress press) onKey = (_) => false;
  String text;
  List<CaretMark> marks = const [];
  _Field._(this.bench, this.text);

  static Future<_Field> show(
    ClientTester tester,
    String text, {
    bool multiline = true,
    bool wraps = false,
    bool numbers = false,
    bool mirrored = false,
    BoxReading? reading,
    int? maxLines,
    List<BoxStyle> styles = const [_look],
    List<CaretInk> Function(int line, String text)? lineInks,
  }) async {
    late final _Field field;
    final Bench bench = Bench(
      tester,
      () => StyledBox(
        children: [
          CaretField(
            id: 'field',
            control: field.control,
            text: field.text,
            multiline: multiline,
            wraps: wraps,
            maxLines: maxLines,
            reading: reading,
            marks: field.marks,
            lineInks: lineInks,
            gutter: numbers
                ? const CaretGutter(
                    ink: _blue,
                    active: _red,
                    ground: Color(0xff202020),
                    flags: {1: _red},
                  )
                : null,
            styles: styles,
            onKey: (press) {
              field.keys.add(press);
              return field.onKey(press);
            },
            onPoint: (offset, _) => field.pointed.add(offset),
            onCaret: (now, area) {
              field.moves.add(now);
              field.areas.add(area);
            },
            onChanged: (now) {
              field.texts.add(now);
              field.bench.change(() => field.text = now.text);
            },
          ),
        ],
      ),
    );
    field = _Field._(bench, text);
    await bench.show(mirrored: mirrored);
    return field;
  }

  web.HTMLElement get box => one('field');
  web.HTMLElement get frame => box.closest('.ab-caret')! as web.HTMLElement;
  web.HTMLElement get ink =>
      frame.querySelector('.ab-caret-ink')! as web.HTMLElement;
  String get shown =>
      (box as web.HTMLTextAreaElement).value.replaceAll('\r', '');

  /// Types as a keyboard does, so that a browser keeps it for Undo.
  Future<void> type(String words) async {
    box.focus();
    web.document.execCommand('insertText', false, words);
    await frames();
  }

  Future<void> undo() async {
    web.document.execCommand('undo');
    await frames();
  }
}

void main() {
  testClient('a letter is reported with its caret, and drawn', (tester) async {
    final _Field field = await _Field.show(tester, 'one\ntwo');
    field.control.select(3);
    await frames();
    await field.type('!');
    expect(field.texts.last, const CaretText('one!\ntwo', caret: 4));
    expect(field.moves.last, field.texts.last);
    expect(field.ink.textContent, 'one!\ntwo\n');
    final BoxArea area = field.areas.last!;
    final web.DOMRect box = areaOf(field.frame);
    expect(area.top, greaterThanOrEqualTo(box.top));
    expect(area.left, greaterThan(box.left + 20));
    expect(area.height, greaterThan(10));
  });

  testClient('selected letters are drawn once', (tester) async {
    final _Field field = await _Field.show(tester, 'some words');
    final web.CSSStyleDeclaration picked = web.window.getComputedStyle(
      field.box,
      '::selection',
    );
    expect(picked.color, 'rgba(0, 0, 0, 0)');
    expect(
      picked.getPropertyValue('-webkit-text-fill-color'),
      'rgba(0, 0, 0, 0)',
    );
  });

  testClient('Tab into a field that the app has changed selects its text', (
    tester,
  ) async {
    final _Field field = await _Field.show(tester, 'one', multiline: false);
    final web.HTMLInputElement input = field.box as web.HTMLInputElement;
    await field.bench.change(() => field.text = 'twelve');
    await frames();
    // Tab selects the text of a field before the field hears of its focus.
    input
      ..setSelectionRange(0, 6)
      ..focus();
    await frames();
    expect((input.selectionStart, input.selectionEnd), (0, 6));
    expect(field.control.value, const CaretText('twelve', anchor: 0, caret: 6));
  });

  testClient('a caret of the app outlives the way back to its field', (
    tester,
  ) async {
    final _Field field = await _Field.show(tester, 'say hi', multiline: false);
    final web.HTMLInputElement input = field.box as web.HTMLInputElement;
    field.control.select(3, focuses: false);
    input
      ..setSelectionRange(0, 6)
      ..focus();
    await frames();
    expect((input.selectionStart, input.selectionEnd), (3, 3));
  });

  testClient('an edit of the app can be undone like a key', (tester) async {
    final _Field field = await _Field.show(tester, 'say <go to all');
    field.control.edit(
      const CaretText('say <go to all', caret: 7).replace(4, 7, '<gold>'),
    );
    await frames();
    expect(field.text, 'say <gold> to all');
    expect(field.control.value!.caret, 10);
    expect(field.texts, hasLength(1));
    await field.type('x');
    expect(field.text, 'say <gold>x to all');
    await field.undo();
    await field.undo();
    expect(field.text, 'say <go to all');
  });

  testClient('one step of Undo takes back the words typed in one go', (
    tester,
  ) async {
    final _Field field = await _Field.show(
      tester,
      'first',
      numbers: true,
      lineInks: (_, text) => [CaretInk(0, text.length ~/ 2, color: _red)],
    );
    field.control.select(5);
    await frames();
    for (final String letter in ' two three'.split('')) {
      await field.type(letter);
    }
    expect(field.text, 'first two three');
    await field.undo();
    expect(field.text, 'first');
  });

  testClient('a text of the app keeps the caret at its letters', (
    tester,
  ) async {
    final _Field field = await _Field.show(tester, 'one two');
    field.control.select(4, caret: 7);
    await frames();
    await field.bench.change(() => field.text = 'one large two');
    expect(field.shown, 'one large two');
    expect(field.control.value!.selected, 'two');
    expect(field.texts, isEmpty, reason: 'The app knows its own text');
  });

  testClient('a build with the older text leaves what is typed alone', (
    tester,
  ) async {
    late final Bench bench;
    int caret = 0;
    bench = Bench(
      tester,
      () => CaretField(
        id: 'field',
        text: 'a',
        // Builds at each move, as a list of matches does.
        onCaret: (now, _) => bench.change(() => caret = now.caret),
        onChanged: (_) {},
        styles: const [_look],
      ),
    );
    await bench.show();
    one('field').focus();
    (one('field') as web.HTMLInputElement).setSelectionRange(1, 1);
    web.document.execCommand('insertText', false, 'b');
    await frames();
    web.document.execCommand('insertText', false, 'c');
    await frames();
    expect((one('field') as web.HTMLInputElement).value, 'abc');
    expect(caret, 3);
    one('field').blur();
    await bench.change(() {});
    expect((one('field') as web.HTMLInputElement).value, 'a');
  });

  testClient('a file from Windows is left alone and can be undone', (
    tester,
  ) async {
    final _Field field = await _Field.show(tester, 'one\r\ntwo\r\nthree');
    field.box.focus();
    field.control.select(3);
    await frames();
    expect(field.texts, isEmpty);
    expect(field.control.value!.caret, 3);
    web.document.execCommand('insertText', false, '!');
    await frames();
    expect(field.text, 'one!\ntwo\nthree');
    await field.bench.change(() => field.text = 'one!\r\ntwo\r\nthree');
    expect(field.control.value!.caret, 4);
    web.document.execCommand('undo');
    await frames();
    expect(field.shown, 'one\ntwo\nthree');
  });

  testClient('the app has each key first', (tester) async {
    final _Field field = await _Field.show(tester, 'one', multiline: false);
    field.box.focus();
    field.onKey = (press) => press.key == BoxKey.enter;
    expect(await key('Enter'), isTrue);
    expect(await key('ArrowLeft'), isFalse);
    expect(field.keys.map((press) => press.key), [
      BoxKey.enter,
      BoxKey.arrowLeft,
    ]);
  });

  testClient('the letters stay with an input method until it ends', (
    tester,
  ) async {
    final _Field field = await _Field.show(tester, 'ab');
    field.control.select(1);
    await frames();
    final web.HTMLTextAreaElement box = field.box as web.HTMLTextAreaElement;
    void say(String type, String data) => box.dispatchEvent(
      web.CompositionEvent(
        type,
        web.CompositionEventInit(data: data, bubbles: true),
      ),
    );
    say('compositionstart', '');
    say('compositionupdate', '\u304b');
    box
      ..value = 'a\u304bb'
      ..setSelectionRange(2, 2)
      ..dispatchEvent(web.InputEvent('input'));
    // The app is slow and still has the old text.
    await frames();
    await field.bench.change(() => field.text = 'ab');
    expect(field.shown, 'a\u304bb');
    Iterable<String?> lined() => all('span[style]', field.ink)
        .where((part) => part.style.textDecorationLine == 'underline')
        .map((part) => part.textContent);
    expect(lined(), ['\u304b']);
    say('compositionend', '\u304b');
    await frames();
    expect(lined(), isEmpty);
  });

  testClient('a mark has a waved line and is said at the caret', (
    tester,
  ) async {
    final _Field field = await _Field.show(tester, 'one bad');
    await field.bench.change(
      () => field.marks = const [CaretMark(4, 7, 'No such word', tone: _red)],
    );
    final web.HTMLElement part = all('span[style]', field.ink).single;
    expect(part.textContent, 'bad');
    expect(web.window.getComputedStyle(part).textDecorationStyle, 'wavy');
    final web.Element said = field.frame.querySelector('.ab-caret-said')!;
    expect(
      field.box.getAttribute('aria-describedby')!.split(' '),
      contains(said.id),
    );
    field.control.select(1);
    await frames();
    expect(said.textContent, '');
    field.control.select(5);
    await frames();
    expect(said.textContent, 'No such word');
  });

  testClient('a pointer finds the letter under it', (tester) async {
    final _Field field = await _Field.show(tester, 'one\ntwo');
    final BoxArea at = field.control.areaAt(5)!;
    field.box.dispatchEvent(
      web.PointerEvent(
        'pointermove',
        web.PointerEventInit(
          clientX: at.left.ceil() + 2,
          clientY: at.top.ceil() + 4,
          pointerType: 'mouse',
          bubbles: true,
        ),
      ),
    );
    await until(() => field.pointed.isNotEmpty);
    expect(field.pointed, [5]);
    field.box.dispatchEvent(web.PointerEvent('pointerleave'));
    await until(() => field.pointed.length > 1);
    expect(field.pointed.last, isNull);
  });

  testClient('a long text has only the lines in sight on the page', (
    tester,
  ) async {
    final String text = [for (int i = 1; i <= 5000; i++) 'line $i'].join('\n');
    int asked = 0;
    final _Field field = await _Field.show(
      tester,
      text,
      numbers: true,
      lineInks: (line, text) {
        asked++;
        return [const CaretInk(0, 4, color: _red)];
      },
    );
    List<web.HTMLElement> rows() =>
        all('.ab-caret-ink > .ab-caret-sheet > div', field.frame);
    expect(rows().length, lessThan(80));
    expect(asked, lessThan(400));
    field.control.goTo(4000, column: 3);
    await until(() => rows().first.textContent != 'line 1\n');
    await frames(3);
    final BoxArea caret = field.control.area!;
    final web.DOMRect frame = areaOf(field.frame);
    expect(caret.top, greaterThan(frame.top + 40));
    expect(caret.bottom, lessThan(frame.bottom - 40));
    final web.HTMLElement row = rows().singleWhere(
      (row) => row.textContent == 'line 4000\n',
    );
    expect(areaOf(row).top, closeTo(caret.top, 3));
    final web.HTMLElement number = all(
      '.ab-caret-side [data-active]',
      field.frame,
    ).single;
    expect(number.textContent, '4000');
    expect(areaOf(number).top, closeTo(areaOf(row).top, 1));
    expect(field.moves.last.line, 3999);
  });

  testClient('a page of lines goes by with Page Down', (tester) async {
    final _Field field = await _Field.show(
      tester,
      [for (int i = 0; i < 100; i++) 'line $i'].join('\n'),
    );
    field.control.select(3);
    await frames();
    expect(await key('PageDown'), isTrue);
    final int line = field.control.value!.line;
    expect(line, inInclusiveRange(5, 10));
    expect(await key('PageDown', shift: true), isTrue);
    expect(field.control.value!.line, line * 2);
    expect(field.control.value!.hasSelection, isTrue);
  });

  for (final bool mirrored in const [false, true]) {
    testClient('a long line scrolls with its caret, right to left: $mirrored', (
      tester,
    ) async {
      final _Field field = await _Field.show(
        tester,
        'word ' * 60,
        multiline: false,
        mirrored: mirrored,
        reading: BoxReading.leftToRight,
        styles: const [_line],
      );
      field.control.select(299);
      await frames();
      final web.DOMRect frame = areaOf(field.frame);
      final BoxArea end = field.control.area!;
      expect(end.right, inInclusiveRange(frame.left, frame.right));
      expect(field.frame.scrollLeft.abs(), greaterThan(100));
      field.control.select(0);
      await frames();
      final BoxArea start = field.control.area!;
      expect(start.left, closeTo(frame.left + 7, 2));
    });
  }

  testClient('a short code stands at the side where the page begins', (
    tester,
  ) async {
    final _Field field = await _Field.show(
      tester,
      '-5',
      multiline: false,
      mirrored: true,
      reading: BoxReading.leftToRight,
      styles: const [_line],
    );
    final web.DOMRect frame = areaOf(field.frame);
    final BoxArea first = field.control.areaAt(0)!;
    final BoxArea last = field.control.areaAt(2)!;
    expect(first.left, lessThan(last.left), reason: 'The sign comes first');
    expect(last.left, closeTo(frame.right - 9, 3));
    expect(web.window.getComputedStyle(field.box).textAlign, 'right');
  });

  for (final (String text, bool mirrored) in const [
    ('12 שלום!', false),
    ('abc!', true),
  ]) {
    testClient('a text is read from the side of its first letter: $text', (
      tester,
    ) async {
      final _Field field = await _Field.show(
        tester,
        text,
        multiline: false,
        mirrored: mirrored,
        reading: BoxReading.ofText,
        styles: const [_line],
      );
      expect(field.frame.dir, mirrored ? 'ltr' : 'rtl');
      final web.DOMRect frame = areaOf(field.frame);
      final double start = field.control.areaAt(0)!.left;
      final double end = field.control.areaAt(text.length)!.left;
      expect(start < end, mirrored);
      // It stands at the side where the page begins.
      expect(end, closeTo(mirrored ? frame.right - 9 : frame.left + 7, 3));
    });
  }

  testClient('a text grows with its lines up to the most', (tester) async {
    final _Field field = await _Field.show(
      tester,
      'one',
      wraps: true,
      maxLines: 3,
      styles: const [
        BoxStyle(width: Length.px(200), fontSize: Length.px(13), leading: 1.5),
      ],
    );
    final double line = areaOf(field.frame).height;
    await field.type('\ntwo');
    expect(areaOf(field.frame).height, closeTo(line * 2, 1));
    await field.type('\nthree\nfour\nfive');
    expect(areaOf(field.frame).height, closeTo(line * 3, 1));
    expect(field.control.area, isNotNull, reason: 'It follows the caret');
  });
}

const BoxStyle _line = BoxStyle(
  width: Length.px(220),
  fonts: ['monospace'],
  fontSize: Length.px(13),
  leading: 1.5,
  padding: Insets.symmetric(horizontal: Length.px(7)),
);
