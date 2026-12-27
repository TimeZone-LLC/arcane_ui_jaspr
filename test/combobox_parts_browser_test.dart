@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/live_page.dart';

void _nothing([Object? _]) {}

final List<ComboboxOption<int>> _many = <ComboboxOption<int>>[
  for (int i = 0; i < 1500; i++)
    ComboboxOption<int>(value: i, label: 'Item $i'),
];

web.HTMLElement get _held => web.document.activeElement! as web.HTMLElement;
int get _drawn => all('[role=option]').length;

Future<void> _type(String text) async {
  (_held as web.HTMLInputElement).value = text;
  _held.dispatchEvent(
    web.InputEvent('input', web.InputEventInit(bubbles: true)),
  );
  await frames(3);
}

void main() {
  testClient('a name for a screen reader should not show a second time', (
    ClientTester tester,
  ) async {
    await Bench(
      tester,
      () => StyledBox(
        children: <Widget>[
          const ArcaneCombobox<int>(
            id: 'own',
            ariaLabel: 'Language',
            clearLabel: 'Auswahl leeren',
            clearable: true,
            value: 1,
            options: <ComboboxOption<int>>[
              ComboboxOption<int>(value: 1, label: 'Deutsch'),
            ],
            onChanged: _nothing,
          ),
          WorkProperties(
            children: <Widget>[
              WorkProperty(
                label: 'Block',
                problem: 'Unknown block',
                control: ArcaneCombobox<int>(
                  id: 'block',
                  placeholder: 'Choose',
                  options: _many,
                  onChanged: _nothing,
                ),
              ),
            ],
          ),
        ],
      ),
    ).show();
    expect(one('own-trigger').ariaLabel, 'Language, Deutsch');
    expect(web.document.body!.textContent, isNot(contains('Language')));
    expect(all('[aria-label="Auswahl leeren"]'), hasLength(1));
    expect(one('block-trigger').ariaLabel, 'Block, Choose');
    final String said = one('block-trigger').getAttribute('aria-describedby')!;
    expect(
      <String>[for (final String id in said.split(' ')) one(id).textContent!],
      <String>['Unknown block'],
    );
  });

  testClient('a long list should draw its options step by step', (
    ClientTester tester,
  ) async {
    windowSize(900, 700);
    String query = '';
    await Bench(
      tester,
      () => ArcaneCombobox<int>(
        id: 'item',
        options: _many,
        onChanged: _nothing,
        onSearch: (String text) => query = text,
      ),
    ).show();
    one('item-trigger').click();
    await until(() => web.document.activeElement?.localName == 'input');
    expect(_drawn, 100);
    expect(all('[role=option]').first.getAttribute('aria-setsize'), '1500');
    final web.HTMLElement popup = one('item');
    popup.scrollTop = popup.scrollHeight;
    await until(() => _drawn == 200);

    await _type('Item 14');
    expect(query, 'Item 14');
    expect(_drawn, 100);
    await _type('Item 149');
    expect(_drawn, 11);
    expect(all('[role=option]').first.getAttribute('aria-setsize'), isNull);
    await _type('');
    expect(_drawn, 100);

    all('[role=option]').last.focus();
    await key('ArrowDown');
    await frames(3);
    expect(_held.textContent, contains('Item 100'));
    await key('End');
    await frames(3);
    expect(_held.textContent, contains('Item 1499'));
    await key('ArrowDown');
    expect(_held.textContent, contains('Item 0'));
  });
}
