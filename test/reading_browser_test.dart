@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/skins.dart';

/// Every theme in light, and the look of high contrast.
final List<Skin> _light = [
  for (final Skin skin in skins)
    if (skin.name.endsWith('light')) skin,
  (
    name: 'high contrast',
    family: '',
    theme: a.ArcaneTheme.arcane.preferences(highContrast: true),
  ),
];

Future<void> _show(ClientTester tester, Skin skin, a.Widget child) async {
  tester.pumpComponent(
    ArcaneApp(
      child: a.Theme(data: skin.theme, child: child),
    ),
  );
  await _settled();
}

Future<void> _settled() async {
  await pumpEventQueue();
  for (int frame = 0; frame < 3; frame++) {
    final Completer<void> drawn = Completer<void>();
    web.window.requestAnimationFrame(((JSNumber _) => drawn.complete()).toJS);
    await drawn.future;
  }
  await pumpEventQueue();
}

/// Reads the page from right to left until the test ends.
void _rtl() {
  final web.HTMLElement page = web.document.documentElement! as web.HTMLElement;
  page.dir = 'rtl';
  addTearDown(() => page.dir = '');
}

/// Sets the text size of the page until the test ends.
Future<void> _textSize(int percent) async {
  final web.HTMLElement page = web.document.documentElement! as web.HTMLElement;
  page.style.fontSize = '$percent%';
  addTearDown(() => page.style.fontSize = '');
  await _settled();
}

web.HTMLElement _one(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

List<web.HTMLElement> _all(String selector) {
  final web.NodeList found = web.document.querySelectorAll(selector);
  return [
    for (int i = 0; i < found.length; i++) found.item(i)! as web.HTMLElement,
  ];
}

String _style(web.Element element, String property, [String? part]) {
  final web.CSSStyleDeclaration style = part == null
      ? web.window.getComputedStyle(element)
      : web.window.getComputedStyle(element, part);
  return style.getPropertyValue(property);
}

double _pixels(web.Element element, String property, [String? part]) =>
    double.parse(_style(element, property, part).replaceFirst('px', ''));

bool _turned(web.Element element) =>
    _style(element, 'scale') == '-1 1' &&
    _style(element, 'display') != 'inline';

/// Left edge of the first [words] in [element].
double _left(web.Element element, String words) {
  final web.TreeWalker texts = web.document.createTreeWalker(element, 4);
  while (texts.nextNode() != null) {
    final web.Text text = texts.currentNode as web.Text;
    final int start = text.data.indexOf(words);
    if (start < 0) continue;
    final web.Range range = web.document.createRange()
      ..setStart(text, start)
      ..setEnd(text, start + words.length);
    final web.DOMRect box = range.getBoundingClientRect();
    if (box.width > 0) return box.left;
  }
  throw StateError('No "$words" in ${element.textContent}');
}

void main() {
  for (final Skin skin in _light) {
    group(skin.name, () {
      testClient('arrows point along the line from right to left', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          a.Collection(
            children: [
              const a.ArcaneBreadcrumbs(
                separator: a.BreadcrumbSeparator.arrow,
                items: [
                  a.BreadcrumbItem(label: 'Home', href: '/'),
                  a.BreadcrumbItem(label: 'Novels'),
                ],
              ),
              a.ArcanePagination(
                currentPage: 2,
                totalPages: 5,
                variant: a.PaginationStyle.simple,
                previousText: '← Previous',
                nextText: 'Next →',
                onPageChange: (_) {},
              ),
              const a.Icon.catalogue(a.ArcaneIcon.arrowRight, label: 'Onward'),
              a.ArcaneIcon.cornerDownRight(),
            ],
          ),
        );
        Iterable<web.HTMLElement> arrows() =>
            _all('.arcane-ui *').where((web.HTMLElement part) {
              return part.childElementCount == 0 &&
                  const ['←', '→'].contains(part.textContent?.trim());
            });
        final web.HTMLElement icon = _one('[aria-label=Onward]');
        final web.HTMLElement corner = _all('[data-directional]').last;
        expect(_turned(icon), isFalse);
        expect(arrows().map(_turned), everyElement(isFalse));
        _rtl();
        expect(_turned(icon), isTrue);
        expect(_turned(corner), isTrue);
        final List<web.HTMLElement> steps = _all('.arcane-ui button');
        expect(steps, hasLength(2));
        for (final web.HTMLElement step in steps) {
          expect(
            step.querySelector('[data-directional],[data-arrow]'),
            isNotNull,
            reason: step.outerHTML.toString(),
          );
        }
        for (final web.HTMLElement arrow in arrows()) {
          final web.Element? held = arrow.closest('[data-directional]');
          expect(
            _turned(held ?? arrow),
            isTrue,
            reason: arrow.outerHTML.toString(),
          );
        }
      });

      testClient('a closed disclosure points at its words', (tester) async {
        await _show(
          tester,
          skin,
          const a.ArcaneDisclosure(
            summary: a.Text('Dracula'),
            child: a.Text('Bram Stoker'),
          ),
        );
        // High contrast prints a sign that is the same both ways.
        final web.HTMLElement? mark = _all('[data-disclosure-icon]')
            .firstOrNull;
        if (mark == null) return;
        mark.style.transition = 'none';
        final web.DOMMatrix plain = web.DOMMatrix(
          _style(mark, 'transform').toJS,
        );
        _rtl();
        final web.DOMMatrix turned = web.DOMMatrix(
          _style(mark, 'transform').toJS,
        );
        // A quarter turn goes the other way, a half turn stays.
        expect(turned.b, closeTo(-plain.b, .001));
        expect(turned.a, closeTo(plain.a, .001));
      });

      testClient('a counter keeps its order', (tester) async {
        await _show(
          tester,
          skin,
          const a.SizedBox(
            width: 300,
            child: a.Column(
              crossAxisAlignment: a.CrossAxisAlignment.stretch,
              children: [
                a.Text('10 of 25', ownDirection: true),
                a.ArcaneSlider.range(
                  minValue: 1815,
                  maxValue: 1883,
                  min: 1800,
                  max: 1900,
                ),
              ],
            ),
          ),
        );
        _rtl();
        final web.HTMLElement page = _one('.arcane-ui');
        expect(_left(page, '10'), lessThan(_left(page, '25')));
        expect(_left(page, '1815'), lessThan(_left(page, '1883')));
        final web.HTMLElement line = _one('bdi');
        final web.DOMRect box = line.parentElement!.getBoundingClientRect();
        expect(line.getBoundingClientRect().right, closeTo(box.right, 1));
      });

      testClient('marks in a field and a month grow with their words', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          a.SizedBox(
            width: 640,
            child: a.Collection(
              children: [
                a.TextInput(
                  value: 'Dracula',
                  label: 'Search',
                  prefix: a.ArcaneIcon.search(),
                  onChanged: (_) {},
                ),
                a.ArcaneDatePicker(
                  value: DateTime(2026, 7, 9),
                  onChanged: (_) {},
                ),
                a.ArcaneCalendar(
                  selected: DateTime(2026, 7, 9),
                  onSelect: (_) {},
                ),
              ],
            ),
          ),
        );
        // Drawings, icons set as text, and signs a theme prints instead.
        List<double> marks() => [
          for (final web.HTMLElement mark in _all('.arcane-ui *'))
            if (mark.hasAttribute('data-pixels'))
              mark.getBoundingClientRect().height
            else if (mark.childElementCount == 0 &&
                (_style(mark, 'font-family').startsWith('ArcaneLucide') ||
                    const ['‹', '›', '⌕'].contains(mark.textContent)))
              _pixels(mark, 'font-size'),
        ];
        final List<double> plain = marks();
        expect(plain, isNotEmpty);
        await _textSize(200);
        final List<double> grown = marks();
        expect(grown, hasLength(plain.length));
        for (int i = 0; i < plain.length; i++) {
          expect(grown[i], closeTo(plain[i] * 2, 1));
        }
      });

      testClient('a month follows the text size of an open page', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          a.SizedBox(
            width: 640,
            child: a.ArcaneCalendar(
              selected: DateTime(2026, 7, 9),
              onSelect: (_) {},
            ),
          ),
        );
        List<int> sizes() => [
          for (final web.HTMLElement button in _all('.arcane-ui button')) ...[
            button.getBoundingClientRect().width.round(),
            button.getBoundingClientRect().height.round(),
          ],
        ];
        final List<int> plain = sizes();
        await _textSize(200);
        final List<int> grown = sizes();
        expect(grown, isNot(plain));
        web.window.dispatchEvent(web.Event('resize'));
        await _settled();
        expect(sizes(), grown);
      });

      testClient('words in a ring keep their distance to it', (tester) async {
        for (final String? label in [null, 'Read']) {
          await _show(
            tester,
            skin,
            a.ArcaneCircularProgress(value: .5, label: label),
          );
          final web.HTMLElement ring = _one('[role=progressbar]');
          double share() {
            final web.TreeWalker texts = web.document.createTreeWalker(ring, 4);
            double widest = 0;
            while (texts.nextNode() != null) {
              final web.Range range = web.document.createRange()
                ..selectNodeContents(texts.currentNode);
              widest = math.max(widest, range.getBoundingClientRect().width);
            }
            return widest / ring.getBoundingClientRect().width;
          }

          // Win95 and Ascii set the words beside their mark.
          if (const ['win95', 'ascii'].contains(skin.family)) return;
          final double plain = share();
          expect(plain, lessThan(.9));
          final double side = ring.getBoundingClientRect().width;
          await _textSize(200);
          expect(share(), closeTo(plain, .03));
          expect(ring.getBoundingClientRect().width, closeTo(side * 2, 1));
          await _textSize(100);
        }
      });

      testClient('the default scrollbar is the widest', (tester) async {
        await _show(
          tester,
          skin,
          a.Collection(
            children: [
              for (final a.ScrollbarStyle style in a.ScrollbarStyle.values)
                a.ArcaneScrollArea.vertical(
                  label: style.name,
                  height: 80,
                  scrollbar: a.ScrollbarVisibility.always,
                  scrollbarStyle: style,
                  child: const a.SizedBox(width: 40, height: 400),
                ),
            ],
          ),
        );
        double bar(a.ScrollbarStyle style) => _pixels(
          _one('.scroll-area[aria-label="${style.name}"]'),
          'width',
          '::-webkit-scrollbar',
        );
        final double full = bar(a.ScrollbarStyle.default_);
        final double thin = bar(a.ScrollbarStyle.thin);
        expect(full, greaterThanOrEqualTo(thin));
        expect(thin, greaterThanOrEqualTo(bar(a.ScrollbarStyle.minimal)));
      });
    });
  }
}
