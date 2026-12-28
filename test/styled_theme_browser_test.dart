@TestOn('browser')
@Timeout(Duration(minutes: 2))
library;

import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/live_page.dart';
import 'support/skins.dart';
import 'support/styled_tags.dart';

List<web.HTMLElement> _all(String selector) {
  final web.NodeList found = web.document.querySelectorAll(selector);
  return [
    for (int i = 0; i < found.length; i++) found.item(i)! as web.HTMLElement,
  ];
}

/// How a browser draws [element], as one text for each property.
List<String> _look(web.Element element) => [
  for (final String part in const ['', '::before', '::after', '::placeholder'])
    if (part != '::placeholder' || element.localName == 'input')
      ...() {
        final web.CSSStyleDeclaration look = web.window.getComputedStyle(
          element,
          part,
        );
        return [
          for (int i = 0; i < look.length; i++)
            // A name that only the rules of the theme read.
            if (!look.item(i).startsWith('--'))
              '$part ${look.item(i)}: ${look.getPropertyValue(look.item(i))}',
        ];
      }(),
];

String _name(web.Element box) =>
    (box.cloneNode(false) as web.Element).outerHTML.toString();

/// The style rules of a sheet, also those in queries.
Iterable<web.CSSStyleRule> _rules(web.CSSRuleList rules) sync* {
  for (int i = 0; i < rules.length; i++) {
    final web.CSSRule rule = rules.item(i)!;
    if (rule.isA<web.CSSStyleRule>()) {
      yield rule as web.CSSStyleRule;
    } else if (rule.isA<web.CSSGroupingRule>()) {
      yield* _rules((rule as web.CSSGroupingRule).cssRules);
    }
  }
}

/// Whether a rule wins over the look of a box, which has no picture frame.
bool _isStrong(web.CSSStyleDeclaration rule) {
  for (int i = 0; i < rule.length; i++) {
    final String name = rule.item(i);
    if (rule.getPropertyPriority(name) == 'important' &&
        !name.startsWith('border-image')) {
      return true;
    }
  }
  return false;
}

void main() {
  for (final Skin skin in skins.where((skin) => skin.name.endsWith('light'))) {
    testClient('a theme leaves styled boxes alone: ${skin.name}', (
      tester,
    ) async {
      tester.pumpComponent(
        ArcaneApp(
          child: Theme(
            data: skin.theme,
            child: StyledBox(
              id: 'boxes',
              styles: const [
                BoxStyle(
                  position: BoxPosition.fixed,
                  top: Length.px(0),
                  left: Length.px(0),
                  width: Length.px(600),
                ),
              ],
              children: styledTags(),
            ),
          ),
        ),
      );
      await pumpEventQueue();
      // The theme makes the page higher, and its scrollbar would narrow a
      // dialog, which is as wide as the window.
      final web.HTMLElement page =
          web.document.documentElement! as web.HTMLElement;
      page.style.setProperty('overflow', 'hidden');
      addTearDown(() => page.style.removeProperty('overflow'));
      // What text inherits stays, with the theme or without its sheets.
      one('boxes').parentElement! as web.HTMLElement
        ..style.setProperty('line-height', '1.45')
        ..style.setProperty('overflow-wrap', 'anywhere');
      final List<web.HTMLStyleElement> sheets = [
        for (final web.HTMLElement sheet in _all('.arcane-ui > style'))
          sheet as web.HTMLStyleElement,
      ];
      expect(sheets, isNotEmpty);
      final List<web.HTMLElement> boxes = _all('#boxes [class^=ab-]');
      final Set<String> changes = {};
      void compare(List<web.HTMLElement> boxes, {String state = ''}) {
        final List<List<String>> themed = boxes.map(_look).toList();
        for (final web.HTMLStyleElement sheet in sheets) {
          sheet.disabled = true;
        }
        final List<Set<String>> plain = [
          for (final web.HTMLElement box in boxes) _look(box).toSet(),
        ];
        for (final web.HTMLStyleElement sheet in sheets) {
          sheet.disabled = false;
        }
        for (final (int i, web.HTMLElement box) in boxes.indexed) {
          for (final String line in themed[i]) {
            if (!plain[i].contains(line)) {
              changes.add('${_name(box)}$state $line');
            }
          }
        }
      }

      compare(boxes);
      for (final web.HTMLElement box in boxes) {
        box.focus();
        if (web.document.activeElement == box) {
          compare([box], state: ' in focus');
        }
      }
      expect(changes, isEmpty);

      // The states that no script can bring about.
      final RegExp state = RegExp(
        ':(?:hover|active|focus-visible|focus-within|focus|enabled)',
      );
      final List<String> strong = [
        for (final web.HTMLStyleElement sheet in sheets)
          for (final web.CSSStyleRule rule in _rules(sheet.sheet!.cssRules))
            if (_isStrong(rule.style as web.CSSStyleDeclaration))
              for (final web.HTMLElement box in boxes)
                if (box.matches(
                  rule.selectorText
                      .replaceAll(state, ':not(#_)')
                      .replaceAll(RegExp('::[a-z-]+'), ''),
                ))
                  '${_name(box)} ${rule.selectorText}',
      ];
      expect(strong, isEmpty);
    });
  }
}
