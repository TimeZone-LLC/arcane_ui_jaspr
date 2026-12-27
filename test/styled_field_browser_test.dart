@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/styled.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/live_page.dart';

web.HTMLInputElement _field([String id = 'field']) =>
    one(id) as web.HTMLInputElement;

/// Types [text] at the caret, as a keyboard would.
Future<void> _type(String text) async {
  final web.HTMLInputElement field = _field();
  final int caret = field.selectionEnd!;
  field.value =
      field.value.substring(0, caret) + text + field.value.substring(caret);
  field.setSelectionRange(caret + text.length, caret + text.length);
  field.dispatchEvent(web.InputEvent('input'));
  await pumpEventQueue();
}

/// Presses a key and tells whether the browser goes on with it.
bool _key(web.HTMLElement at, String key, {bool composing = false}) =>
    at.dispatchEvent(
      web.KeyboardEvent(
        'keydown',
        web.KeyboardEventInit(
          key: key,
          bubbles: true,
          cancelable: true,
          isComposing: composing,
        ),
      ),
    );

/// Shows the field that [field] builds, and a function to build it anew.
Future<void Function(VoidCallback change)> _show(
  ClientTester tester,
  Widget Function() field,
) async {
  late void Function(VoidCallback change) set;
  tester.pumpComponent(StyledApp(child: Live(field, (hand) => set = hand)));
  await pumpEventQueue();
  return set;
}

void main() {
  testClient('a bare field has the look of the text around it', (tester) async {
    await _show(
      tester,
      () => const StyledBox(
        styles: [BoxStyle(fontSize: Length.px(21), color: Color(0xff112233))],
        children: [
          StyledField(id: 'field', placeholder: 'Name', disabled: true),
        ],
      ),
    );
    final web.CSSStyleDeclaration look = web.window.getComputedStyle(_field());
    expect(look.borderTopWidth, '0px');
    expect(look.padding, '0px');
    expect(look.margin, '0px');
    expect(look.fontSize, '21px');
    expect(look.color, 'rgb(17, 34, 51)');
    expect(look.backgroundColor, 'rgba(0, 0, 0, 0)');
    final web.CSSStyleDeclaration hint = web.window.getComputedStyle(
      _field(),
      '::placeholder',
    );
    expect(hint.color, 'rgb(17, 34, 51)');
    expect(hint.opacity, '1');
  });

  testClient('the look of the hint lies over that of the field', (
    tester,
  ) async {
    await _show(
      tester,
      () => const StyledField(
        id: 'field',
        placeholder: 'Name',
        styles: [BoxStyle(color: Color(0xff112233))],
        placeholderStyle: BoxStyle(
          color: Color(0xff445566),
          on: [BoxOn(BoxWhen.focused, BoxStyle(opacity: .25))],
        ),
      ),
    );
    String hint(String property) => web.window
        .getComputedStyle(_field(), '::placeholder')
        .getPropertyValue(property);
    expect(hint('color'), 'rgb(68, 85, 102)');
    expect(hint('opacity'), '1');
    _field().focus();
    expect(hint('opacity'), '0.25');
    expect(web.window.getComputedStyle(_field()).color, 'rgb(17, 34, 51)');
  });

  testClient('every setting reaches the element', (tester) async {
    await _show(
      tester,
      () => const StyledField(
        id: 'field',
        type: TextInputType.email,
        value: 'a@b.c',
        placeholder: 'Mail',
        name: 'mail',
        autocomplete: 'email',
        spellcheck: false,
        required: true,
        readOnly: true,
        tabIndex: 3,
        semantics: BoxSemantics(
          role: BoxRole.combobox,
          label: 'Mail',
          expanded: false,
          invalid: true,
        ),
      ),
    );
    final web.HTMLInputElement field = _field();
    expect(field.value, 'a@b.c');
    expect(
      {
        for (final String name in const [
          'type',
          'placeholder',
          'name',
          'autocomplete',
          'spellcheck',
          'required',
          'readonly',
          'tabindex',
          'role',
          'aria-label',
          'aria-expanded',
          'aria-invalid',
        ])
          name: field.getAttribute(name),
      },
      {
        'type': 'email',
        'placeholder': 'Mail',
        'name': 'mail',
        'autocomplete': 'email',
        'spellcheck': 'false',
        'required': '',
        'readonly': '',
        'tabindex': '3',
        'role': 'combobox',
        'aria-label': 'Mail',
        'aria-expanded': 'false',
        'aria-invalid': 'true',
      },
    );
  });

  testClient('only a clearable search field keeps the button that empties it', (
    tester,
  ) async {
    await _show(
      tester,
      () => const StyledBox(
        children: [
          StyledField(id: 'plain', type: TextInputType.search, value: 'a'),
          StyledField(
            id: 'field',
            type: TextInputType.search,
            value: 'a',
            clearable: true,
          ),
        ],
      ),
    );
    expect(markless(one('plain')), isTrue);
    expect(markless(one('field')), isFalse);
  });

  testClient('a field without a text keeps what the reader types', (
    tester,
  ) async {
    final List<String> heard = [];
    int builds = 0;
    final void Function(VoidCallback) set = await _show(
      tester,
      () => StyledField(
        id: 'field',
        placeholder: 'Build ${builds++}',
        onChanged: heard.add,
      ),
    );
    await _type('hello');
    set(() {});
    await pumpEventQueue();
    expect(_field().placeholder, 'Build 1');
    expect(_field().value, 'hello');
    expect(heard, ['hello']);
  });

  testClient('the caret stays in place while a text is typed', (tester) async {
    String text = 'one two';
    late void Function(VoidCallback) set;
    set = await _show(
      tester,
      () => StyledField(
        id: 'field',
        value: text,
        onChanged: (next) => set(() => text = next),
      ),
    );
    _field().focus();
    _field().setSelectionRange(3, 3);
    await _type('s');
    expect(_field().value, 'ones two');
    expect(_field().selectionStart, 4);
    expect(_field().selectionEnd, 4);
  });

  testClient('a text that the app corrects keeps the caret after the key', (
    tester,
  ) async {
    String text = '1234';
    late void Function(VoidCallback) set;
    set = await _show(
      tester,
      () => StyledField(
        id: 'field',
        value: text,
        onChanged: (next) =>
            set(() => text = next.replaceAll(RegExp('[^0-9]'), '')),
      ),
    );
    _field().focus();
    _field().setSelectionRange(2, 2);
    await _type('5x');
    expect(_field().value, '12534');
    expect(_field().selectionEnd, 3);
    set(() => text = '');
    await pumpEventQueue();
    expect(_field().value, '');
  });

  testClient('a text that the app refuses goes once the field is left', (
    tester,
  ) async {
    late final void Function(VoidCallback) set;
    set = await _show(
      tester,
      () => StyledField(id: 'field', value: '12', onChanged: (_) => set(() {})),
    );
    _field().focus();
    await _type('x');
    expect(_field().value, contains('x'));
    _field().blur();
    set(() {});
    await pumpEventQueue();
    expect(_field().value, '12');
  });

  testClient('a build with the older text leaves what is typed alone', (
    tester,
  ) async {
    String text = 'a';
    final List<String> heard = [];
    final void Function(VoidCallback) set = await _show(
      tester,
      () => StyledField(id: 'field', value: text, onChanged: heard.add),
    );
    _field().focus();
    _field().setSelectionRange(1, 1);
    await _type('b');
    await _type('c');
    set(() {});
    await pumpEventQueue();
    expect(_field().value, 'abc');
    // A server that answers one key late.
    set(() => text = 'ab');
    await pumpEventQueue();
    expect(_field().value, 'abc');
    expect(_field().selectionEnd, 3);
    set(() => text = 'Undone');
    await pumpEventQueue();
    expect(_field().value, 'Undone');
    expect(heard, ['ab', 'abc']);
  });

  testClient('a text that the app did not take goes once the focus has', (
    tester,
  ) async {
    final void Function(VoidCallback) set = await _show(
      tester,
      () => StyledField(id: 'field', value: 'a', onChanged: (_) {}),
    );
    _field().focus();
    await _type('b');
    _field().blur();
    set(() {});
    await pumpEventQueue();
    expect(_field().value, 'a');
  });

  testClient('a field that hands its text in can be emptied', (tester) async {
    String text = '';
    late void Function(VoidCallback) set;
    set = await _show(
      tester,
      () => StyledField(
        id: 'field',
        value: text,
        onChanged: (next) => text = next,
        onSubmitted: (_) => set(() => text = ''),
      ),
    );
    _field().focus();
    await _type('hello');
    _key(_field(), 'Enter');
    await pumpEventQueue();
    expect(_field().value, '');
  });

  testClient('the Enter key hands in the text, but not to a form', (
    tester,
  ) async {
    final List<String> sent = [];
    await _show(
      tester,
      () => StyledBox(
        tag: BoxTag.form,
        children: [StyledField(id: 'field', onSubmitted: sent.add)],
      ),
    );
    await _type('query');
    expect(_key(_field(), 'a'), isTrue);
    expect(_key(_field(), 'Enter', composing: true), isTrue);
    expect(sent, isEmpty);
    expect(_key(_field(), 'Enter'), isFalse);
    expect(sent, ['query']);
  });

  testClient('a key that the field has used goes no further', (tester) async {
    final List<String> heard = [];
    await _show(
      tester,
      () => StyledBox(
        onKey: (press) {
          heard.add('box ${press.key.name}');
          return false;
        },
        children: [
          StyledField(
            id: 'field',
            onSubmitted: (_) => heard.add('submit'),
            onKey: (press) {
              heard.add('field ${press.key.name}');
              return press.key != BoxKey.tab;
            },
          ),
        ],
      ),
    );
    expect(_key(_field(), 'Enter'), isFalse);
    expect(_key(_field(), 'ArrowDown'), isFalse);
    expect(_key(_field(), 'Tab'), isTrue);
    expect(heard, ['field enter', 'field arrowDown', 'field tab', 'box tab']);
  });

  testClient('a new field takes the focus it asks for, and tells', (
    tester,
  ) async {
    final List<Object> heard = [];
    bool shown = false;
    final void Function(VoidCallback) set = await _show(
      tester,
      () => StyledBox(
        children: [
          if (shown)
            StyledField(
              id: 'field',
              autofocus: true,
              onFocus: heard.add,
              onTap: () => heard.add('tap'),
            ),
        ],
      ),
    );
    set(() => shown = true);
    await pumpEventQueue();
    expect(web.document.activeElement, _field());
    await pumpEventQueue();
    _field().click();
    _field().blur();
    await pumpEventQueue();
    expect(heard, [true, 'tap', false]);
  });

  testClient('a build may remove the field in focus', (tester) async {
    bool shown = true, focused = false;
    late void Function(VoidCallback) set;
    set = await _show(
      tester,
      () => StyledBox(
        id: 'box',
        onFocus: (next) => set(() => focused = next),
        children: [
          if (shown) const StyledField(id: 'field'),
          TextRun('$focused'),
        ],
      ),
    );
    _field().focus();
    await pumpEventQueue();
    expect(one('box').textContent, 'true');
    set(() => shown = false);
    await pumpEventQueue();
    // WebKit is silent about it.
    final bool told = web.window.navigator.userAgent.contains('Chrome');
    expect(one('box').textContent, told ? 'false' : 'true');
  });
}
