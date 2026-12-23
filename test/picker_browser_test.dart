@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/skins.dart';

void _nothing([Object? _]) {}

Future<void> _show(
  ClientTester tester,
  Skin skin,
  List<a.Widget> children,
) async {
  tester.pumpComponent(
    ArcaneApp(
      child: a.Theme(
        data: skin.theme,
        child: a.Collection(children: children),
      ),
    ),
  );
  await pumpEventQueue();
}

List<web.HTMLElement> _all(String selector) {
  final web.NodeList found = web.document.querySelectorAll(selector);
  return <web.HTMLElement>[
    for (int i = 0; i < found.length; i++) found.item(i)! as web.HTMLElement,
  ];
}

String _style(web.Element element, String property) =>
    web.window.getComputedStyle(element).getPropertyValue(property);

/// What a reader sees of a trigger, apart from the words in it.
Map<String, String> _look(web.Element trigger) => <String, String>{
  for (final String property in <String>[
    'background-color',
    'border-top-color',
    'border-bottom-width',
    'box-shadow',
    'color',
    'font-size',
    'font-variant-numeric',
    'opacity',
    'outline-color',
    'outline-style',
    'outline-width',
    '--control-hover',
    '--control-pressed',
    '--control-lift',
    '--control-push',
  ])
    property: _style(trigger, property),
};

/// A list, a dialog and a date with the same words.
List<a.Widget> _pickers({bool disabled = false, String? error}) => <a.Widget>[
  a.ArcaneCombobox<int>(
    placeholder: 'Pick',
    options: const <a.ComboboxOption<int>>[],
    error: error,
    disabled: disabled,
    onChanged: _nothing,
  ),
  a.ArcaneSelectDialog<int>(
    placeholder: 'Pick',
    options: const <a.ComboboxOption<int>>[],
    error: error,
    disabled: disabled,
    onToggle: _nothing,
  ),
  a.ArcaneDatePicker(
    placeholder: 'Pick',
    error: error,
    disabled: disabled,
    onChanged: _nothing,
  ),
];

/// The rules for a coarse pointer, which the test browser does not have.
void _fingerRules() {
  final StringBuffer rules = StringBuffer();
  final web.StyleSheetList sheets = web.document.styleSheets;
  for (int i = 0; i < sheets.length; i++) {
    final web.CSSRuleList list = sheets.item(i)!.cssRules;
    for (int j = 0; j < list.length; j++) {
      final String rule = list.item(j)!.cssText;
      if (rule.startsWith('@media (pointer: coarse)')) {
        rules.writeln(rule.replaceFirst('(pointer: coarse)', 'all'));
      }
    }
  }
  expect(rules.length, greaterThan(0));
  final web.Element touch = web.document.createElement('style')
    ..textContent = '$rules';
  web.document.head!.append(touch);
  addTearDown(() => touch.remove());
}

/// Turns the hover rules of the page on for parts marked with data-hover.
void _hoverRules() {
  final web.Element rules = web.document.createElement('style')
    ..textContent =
        <String>[
              for (final web.HTMLElement style in _all('style'))
                style.textContent!,
              '*{transition:none!important}',
            ]
            .join()
            .replaceAll('(hover:hover)', '(min-width:0)')
            .replaceAll(':hover', '[data-hover]');
  web.document.head!.append(rules);
  addTearDown(() => rules.remove());
}

/// The error color of the page.
String _danger() {
  final web.HTMLElement probe =
      web.document.createElement('i') as web.HTMLElement
        ..style.color = 'var(--danger)';
  web.document.querySelector('.arcane-ui')!.append(probe);
  final String color = _style(probe, 'color');
  probe.remove();
  return color;
}

/// The colors and the least width of the edge drawn on [part], with the lines
/// that a shadow adds inside the border.
({Set<String> colors, double width}) _edge(web.HTMLElement part) {
  final double border = double.parse(
    _style(part, 'border-bottom-width').replaceAll('px', ''),
  );
  final RegExpMatch? line = RegExp(
    r'(rgba?\([^)]*\)) 0px (-?\d+)px 0px (\d+)px inset',
  ).firstMatch(_style(part, 'box-shadow'));
  final int inner = line == null
      ? 0
      : int.parse(line[2]!).abs() + int.parse(line[3]!);
  return (
    colors: <String>{
      if (border > 0) _style(part, 'border-bottom-color'),
      if (inner > 0) line![1]!,
    },
    width: border + inner,
  );
}

const List<a.RadioOption<int>> _orders = <a.RadioOption<int>>[
  a.RadioOption<int>(value: 1, label: 'Author'),
  a.RadioOption<int>(value: 2, label: 'Title'),
];

void main() {
  for (final Skin skin in skins) {
    testClient('outlines the cards of a rejected group in one color in '
        '${skin.name}', (tester) async {
      _hoverRules();
      for (final bool form in <bool>[false, true]) {
        await _show(tester, skin, <a.Widget>[
          a.ArcaneFormField(
            key: a.ValueKey<bool>(form),
            children: <a.Widget>[
              a.ArcaneRadioGroup<int>(
                variant: a.RadioGroupVariant.cards,
                error: form ? null : 'Choose one',
                value: 1,
                options: _orders,
                onChanged: _nothing,
              ),
              if (form) const a.ArcaneFieldError('Choose one'),
            ],
          ),
        ]);
        final List<web.HTMLElement> marked = skin.family == 'win95'
            ? _all('fieldset[role=radiogroup]')
            : _all('[data-option]');
        expect(marked, isNotEmpty);
        final String danger = _danger();
        for (final web.HTMLElement part in marked) {
          if (skin.family == 'ascii') {
            expect(
              web.window
                  .getComputedStyle(part, '::after')
                  .getPropertyValue('background-color'),
              danger,
            );
            continue;
          }
          for (final bool hover in <bool>[false, true]) {
            part.toggleAttribute('data-hover', hover);
            final (:Set<String> colors, :double width) = _edge(part);
            final String reason = 'form $form, hover $hover';
            expect(colors, <String>{danger}, reason: reason);
            expect(width, greaterThanOrEqualTo(2), reason: reason);
          }
        }
      }
    });
    testClient('draws the trigger of a dialog like that of a list in '
        '${skin.name}', (tester) async {
      for (final (bool disabled, String? error) in <(bool, String?)>[
        (false, null),
        (true, null),
        (false, 'Gone'),
      ]) {
        await _show(tester, skin, _pickers(disabled: disabled, error: error));
        final [list, dialog, date] = _all('[aria-haspopup=dialog]');
        final String reason = 'disabled $disabled, error $error';
        expect(_look(dialog), _look(list), reason: reason);
        expect(_look(dialog), _look(date), reason: reason);
        if (disabled) continue;
        list.focus();
        final Map<String, String> held = _look(list);
        dialog.focus();
        expect(_look(dialog), held, reason: '$reason, focused');
      }
    });

    testClient('grows every trigger under a finger in ${skin.name}', (
      tester,
    ) async {
      await _show(tester, skin, <a.Widget>[
        const a.ArcaneSelect(placeholder: 'Pick', options: []),
        ..._pickers(),
      ]);
      _fingerRules();
      final List<web.HTMLElement> triggers = _all('[aria-haspopup]');
      final Set<String> sizes = {
        for (final web.HTMLElement trigger in triggers)
          _style(trigger, 'font-size'),
      };
      expect(sizes, hasLength(1));
      // Triggers do not zoom a phone. 14 pixels fit the grid of pixel type and
      // keep a range of dates on one line.
      if (skin.family == 'win95') expect(sizes, <String>{'14px'});
    });

    testClient('reads a time from left to right in ${skin.name}', (
      tester,
    ) async {
      final web.Element page = web.document.documentElement!;
      page.setAttribute('dir', 'rtl');
      addTearDown(() => page.removeAttribute('dir'));
      await _show(tester, skin, <a.Widget>[
        a.ArcaneTimePicker(
          label: 'Closes at',
          value: const a.TimeOfDay(hour: 20, minute: 30),
          onChanged: _nothing,
        ),
      ]);
      final web.Text words =
          _all('[aria-haspopup=dialog] bdi').single.firstChild! as web.Text;
      expect(words.data, '08:30 PM');
      double left(int start, int end) =>
          (web.document.createRange()
                ..setStart(words, start)
                ..setEnd(words, end))
              .getBoundingClientRect()
              .left;
      expect(left(0, 5), lessThan(left(6, 8)));
    });
  }
}
