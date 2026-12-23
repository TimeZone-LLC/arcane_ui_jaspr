@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/skins.dart';

/// How far the ring reaches out of a radio mark, a page, a name in a menubar
/// and the chosen day. The Flutter adapter tests the same table.
const Map<a.ButtonStyleId, ({int mark, int page, int name, int day})> _reach = {
  a.ButtonStyleId.arcane: (mark: 4, page: 4, name: 0, day: 4),
  a.ButtonStyleId.studio: (mark: 3, page: 3, name: 0, day: 3),
  a.ButtonStyleId.shadcn: (mark: 4, page: 4, name: 4, day: 4),
  a.ButtonStyleId.ascii: (mark: 5, page: 0, name: 0, day: -2),
  a.ButtonStyleId.minimalism: (mark: 5, page: 0, name: 0, day: -2),
  a.ButtonStyleId.neon: (mark: 4, page: 4, name: 0, day: 4),
  a.ButtonStyleId.neubrutalism: (mark: 6, page: 6, name: -4, day: 6),
  a.ButtonStyleId.neucomic: (mark: 6, page: 6, name: 6, day: 6),
  a.ButtonStyleId.win95: (mark: 2, page: -3, name: -3, day: 0),
  a.ButtonStyleId.knowledgeBase: (mark: 6, page: 6, name: 0, day: 6),
};

void _nothing([Object? _, Object? _]) {}

web.HTMLElement _one(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

web.HTMLElement _named(String selector, String name) {
  final web.NodeList found = web.document.querySelectorAll(selector);
  return [
    for (int i = 0; i < found.length; i++) found.item(i)! as web.HTMLElement,
  ].firstWhere((web.HTMLElement e) => e.textContent!.trim() == name);
}

double _ring(web.HTMLElement element) {
  final web.CSSStyleDeclaration style = web.window.getComputedStyle(element);
  expect(style.outlineStyle, isNot('none'));
  double length(String value) => double.parse(value.replaceAll('px', ''));
  return length(style.outlineWidth) + length(style.outlineOffset);
}

int _argb(String css) {
  final List<double> parts = [
    for (final RegExpMatch part in RegExp(r'[\d.]+').allMatches(css))
      double.parse(part[0]!),
  ];
  return 0xff000000 |
      parts[0].round() << 16 |
      parts[1].round() << 8 |
      parts[2].round();
}

/// The one card of a radio group, which is the chosen one.
const a.Widget _card = a.ArcaneRadioGroup<int>(
  label: 'Shelf order',
  variant: a.RadioGroupVariant.cards,
  value: 1,
  options: [a.RadioOption(value: 1, label: 'Author', description: 'Last')],
  onChanged: _nothing,
);

Future<web.HTMLElement> _focus(
  ClientTester tester,
  Skin skin,
  a.Widget part,
  web.HTMLElement Function() find,
) async {
  tester.pumpComponent(
    ArcaneApp(
      child: a.Theme(data: skin.theme, child: part),
    ),
  );
  await pumpEventQueue();
  final web.HTMLElement element = find();
  element.focus(web.FocusOptions(focusVisible: true));
  expect(element.matches(':focus-visible'), isTrue);
  return element;
}

void main() {
  for (final Skin skin in skins) {
    // The dots of Win95 have the ink of the words they go around.
    if (skin.theme.controls.buttonStyle == a.ButtonStyleId.win95) continue;
    testClient('${skin.name} shows the ring on the fill of a chosen card', (
      tester,
    ) async {
      final web.HTMLElement radio = await _focus(
        tester,
        skin,
        _card,
        () => _one('input[type=radio]'),
      );
      expect(
        a.contrastRatio(
          _argb(web.window.getComputedStyle(radio).outlineColor),
          _argb(web.window.getComputedStyle(_one('.check')).backgroundColor),
        ),
        greaterThanOrEqualTo(3),
      );
    });
  }

  for (final Skin skin in skins) {
    if (!skin.name.endsWith('light')) continue;
    final a.ButtonStyleId family = skin.theme.controls.buttonStyle;
    final ({int mark, int page, int name, int day}) reach = _reach[family]!;

    testClient('${skin.name} keeps the ring of a radio card on its mark', (
      tester,
    ) async {
      final web.HTMLElement radio = await _focus(
        tester,
        skin,
        _card,
        () => _one('input[type=radio]'),
      );
      expect(
        _ring(
          family == a.ButtonStyleId.win95 ? _one('.check>:last-child') : radio,
        ),
        reach.mark,
      );
    });

    if (family == a.ButtonStyleId.minimalism) {
      for (final (bool joined, int ring) in [(false, 5), (true, 0)]) {
        testClient('${skin.name} rings a toggle '
            '${joined ? 'inside its shared' : 'around its own'} frame', (
          tester,
        ) async {
          final web.HTMLElement toggle = await _focus(
            tester,
            skin,
            a.ArcaneToggleGroup(
              value: 'left',
              items: [
                a.ToggleGroupItem.text('left', label: 'Left'),
                a.ToggleGroupItem.text('right', label: 'Right'),
              ],
              variant: joined
                  ? a.ToggleGroupVariant.defaultVariant
                  : a.ToggleGroupVariant.outline,
              joined: joined,
              onChanged: _nothing,
            ),
            () => _one('[data-toggle]'),
          );
          expect(_ring(toggle), ring);
        });
      }
    }

    testClient('${skin.name} keeps one place for the ring of its pages', (
      tester,
    ) async {
      final web.HTMLElement page = await _focus(
        tester,
        skin,
        const a.ArcanePagination(
          currentPage: 1,
          totalPages: 3,
          onPageChange: _nothing,
        ),
        () => _named('button', '2'),
      );
      expect(_ring(page), reach.page);
    });

    testClient('${skin.name} keeps one place for the ring of a menu name', (
      tester,
    ) async {
      final web.HTMLElement name = await _focus(
        tester,
        skin,
        const a.ArcaneMenubar(
          menus: [
            a.ArcaneMenubarMenu(
              label: 'File',
              items: [a.MenuItemAction(label: 'New list', onSelect: _nothing)],
            ),
          ],
        ),
        () => _named('button', 'File'),
      );
      expect(_ring(name), reach.name);
    });

    // The other families answer a pointer inside the field.
    if (const {
      a.ButtonStyleId.arcane,
      a.ButtonStyleId.neucomic,
      a.ButtonStyleId.knowledgeBase,
    }.contains(family)) {
      testClient('${skin.name} rings the first list of a time dialog', (
        tester,
      ) async {
        final web.HTMLElement hour = await _focus(
          tester,
          skin,
          const a.DialogTime(
            title: 'Reading time',
            value: a.TimeOfDay(hour: 20, minute: 30),
            isOpen: true,
            onConfirm: _nothing,
            onCancel: _nothing,
          ),
          () => _one('dialog [data-select-trigger]'),
        );
        final double ring = _ring(hour);
        hour.blur();
        hour.focus(web.FocusOptions(focusVisible: false));
        expect(hour.matches(':focus-visible'), isFalse);
        expect(_ring(hour), ring);
      });

      testClient('${skin.name} leaves a clicked select without a ring', (
        tester,
      ) async {
        final web.HTMLElement select = await _focus(
          tester,
          skin,
          const a.ArcaneSelect(
            options: [a.ArcaneSelectOption(label: 'Walden', value: 'walden')],
            onChanged: _nothing,
          ),
          () => _one('[data-select-trigger]'),
        );
        select.blur();
        final String rest = web.window.getComputedStyle(select).outlineStyle;
        select.focus(web.FocusOptions(focusVisible: false));
        expect(select.matches(':focus-visible'), isFalse);
        expect(rest, 'none');
        expect(web.window.getComputedStyle(select).outlineStyle, rest);
      });
    }

    testClient('${skin.name} keeps one place for the ring of the chosen day', (
      tester,
    ) async {
      final web.HTMLElement day = await _focus(
        tester,
        skin,
        a.ArcaneCalendar(
          month: DateTime(2026, 4),
          selected: DateTime(2026, 4, 15),
          onSelect: _nothing,
        ),
        () => _one('[data-day="2026-04-15"]'),
      );
      expect(_ring(day), reach.day);
    });
  }
}
