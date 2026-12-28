@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/live_page.dart';

const BoxStyle _fixed = BoxStyle(fontSize: Length.px(10));

void _send(String id, web.Event event) => one(id).dispatchEvent(event);

web.Event _event(String name) =>
    web.Event(name, web.EventInit(bubbles: true, cancelable: true));

String _piece(String id, String property) =>
    web.window.getComputedStyle(one(id), '::before').getPropertyValue(property);

String? _focused() => web.document.activeElement?.id;

void main() {
  testClient('a field with several lines keeps its breaks', (tester) async {
    String note = '\none\ntwo';
    int sent = 0;
    late void Function(VoidCallback change) set;
    final PageWindow window = showPage(tester, [
      Live(
        () => StyledField(
          id: 'note',
          lines: 3,
          maxLength: 40,
          value: note,
          styles: const [_fixed],
          onChanged: (text) => set(() => note = text),
          onSubmitted: (_) => sent++,
        ),
        (hand) => set = hand,
      ),
    ]);
    await pumpEventQueue();
    final web.HTMLTextAreaElement field =
        one('note') as web.HTMLTextAreaElement;
    expect((field.value, field.rows, field.maxLength), (note, 3, 40));
    field.value = 'one\ntwo\nthree';
    _send('note', _event('input'));
    await pumpEventQueue();
    expect(note, 'one\ntwo\nthree');
    _send(
      'note',
      web.KeyboardEvent(
        'keydown',
        web.KeyboardEventInit(key: 'Enter', bubbles: true),
      ),
    );
    expect(sent, 0);
    set(() => note = 'new');
    await pumpEventQueue();
    expect(field.value, 'new');
    field.setSelectionRange(1, 1);
    window.focus('note');
    expect((field.selectionStart, field.selectionEnd), (1, 1));
  });

  testClient('a list of choices shows what the app says', (tester) async {
    String? room = 'b';
    final List<Object> heard = [];
    late void Function(VoidCallback change) set;
    showPage(tester, [
      Live(
        () => StyledSelect(
          id: 'room',
          items: const [SelectItem('a'), SelectItem('b'), SelectItem('c')],
          value: room,
          placeholder: 'Room',
          onChanged: heard.add,
          onFocus: heard.add,
        ),
        (hand) => set = hand,
      ),
    ]);
    await pumpEventQueue();
    final web.HTMLSelectElement list = one('room') as web.HTMLSelectElement;
    expect((list.value, list.options.length), ('b', 3));
    list.focus();
    await pumpEventQueue();
    list.value = 'c';
    _send('room', _event('change'));
    await pumpEventQueue();
    expect(heard, [true, 'c']);
    expect(list.value, 'b');
    for (final (String? next, int at, int length) in const [
      (null, 0, 4),
      ('c', 2, 3),
      ('gone', 0, 4),
    ]) {
      set(() => room = next);
      await pumpEventQueue();
      expect((list.selectedIndex, list.options.length), (at, length));
    }
    expect(list.selectedOptions.item(0)!.textContent, isEmpty);
  });

  testClient('a dialog asks to go and hands the focus back', (tester) async {
    bool open = false, stays = true;
    late void Function(VoidCallback change) set;
    showPage(tester, [
      Live(
        () => StyledBox(
          children: [
            const StyledBox(id: 'opener', tag: BoxTag.button),
            if (open)
              StyledBox(
                id: 'dialog',
                tag: BoxTag.dialog,
                styles: const [
                  BoxStyle(on: [BoxOn(BoxWhen.open, BoxStyle(opacity: .5))]),
                ],
                onDismiss: () => set(() => open = stays),
                children: const [StyledBox(id: 'inside', tag: BoxTag.button)],
              ),
          ],
        ),
        (hand) => set = hand,
      ),
    ]);
    one('opener').focus();
    set(() => open = true);
    await pumpEventQueue();
    final web.HTMLDialogElement dialog = one('dialog') as web.HTMLDialogElement;
    expect(dialog.matches(':modal'), isTrue);
    expect(web.window.getComputedStyle(dialog).opacity, '0.5');
    expect(_focused(), 'inside');
    // A browser that asks twice closes it without a question.
    dialog.close();
    await until(() => dialog.matches(':modal'));
    stays = false;
    expect(dialog.dispatchEvent(_event('cancel')), isFalse);
    await pumpEventQueue();
    expect(web.document.getElementById('dialog'), isNull);
    expect(_focused(), 'opener');
  });

  testClient('a piece comes with each condition that brings it', (
    tester,
  ) async {
    showPage(tester, const [
      StyledBox(
        id: 'box',
        tag: BoxTag.button,
        styles: [
          BoxStyle(
            on: [
              BoxOn(
                BoxWhen.atLeast(99999),
                BoxStyle(before: BoxPiece(BoxStyle(), text: 'wide')),
              ),
              BoxOn(
                BoxWhen.focusWithin,
                BoxStyle(before: BoxPiece(BoxStyle(width: Length.px(9)))),
              ),
            ],
          ),
        ],
      ),
      StyledBox(
        id: 'sign',
        styles: [BoxStyle(before: BoxPiece(BoxStyle(), text: '/'))],
      ),
    ]);
    await pumpEventQueue();
    expect(_piece('box', 'content'), 'none');
    one('box').focus();
    expect(_piece('box', 'content'), '""');
    expect(_piece('box', 'width'), '9px');
    expect(_piece('sign', 'content'), '"/" / ""');
  });
}
