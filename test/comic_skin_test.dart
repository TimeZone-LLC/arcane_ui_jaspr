@TestOn('vm')
library;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:html/dom.dart';
import 'package:jaspr_test/server_test.dart';

Future<Document> _page(
  ServerTester tester,
  a.ArcaneTheme theme,
  List<a.Widget> children,
) async {
  tester.pumpComponent(
    ArcaneApp(
      child: a.Theme(
        data: theme,
        child: a.Collection(children: children),
      ),
    ),
  );
  return (await tester.request('/')).document!;
}

String _style(Element element) => element.attributes['style'] ?? '';

void _nothing([Object? _, Object? _]) {}

void main() {
  testServer('draws plain panels in high contrast', (tester) async {
    final Document page = await _page(
      tester,
      a.ArcaneTheme.neuComic.preferences(highContrast: true),
      [
        const a.ArcaneSkeleton(),
        a.ArcaneFlexiCardsSimple(
          items: [
            a.FlexiCardItem(
              icon: a.ArcaneIcon.save(),
              shortText: 'Walden',
              longText: 'Notes on Walden',
            ),
          ],
        ),
        a.Button.destructive(label: 'Remove', onPressed: _nothing),
      ],
    );
    final Element tile = page.querySelector('[data-flexi-card]')!;
    expect(_style(tile), isNot(contains('border-image')));
    expect(page.querySelector('[data-skeleton]'), isNotNull);
  });

  for (final bool dark in <bool>[false, true]) {
    final a.ArcaneTheme theme = a.ArcaneTheme.neuComic.preferences(dark: dark);

    group(dark ? 'dark' : 'light', () {
      testServer('letters labels with the font, never with their text', (
        tester,
      ) async {
        final Document page = await _page(tester, theme, [
          a.Button.primary(label: 'Save guide', onPressed: _nothing),
          const a.ArcaneStatusBadge(label: 'Due soon'),
          a.TextInput(label: 'Shelf name', onChanged: _nothing),
          a.ArcaneTabBar(
            tabs: const [
              a.ArcaneTabBarItem(label: 'Chapters'),
              a.ArcaneTabBarItem(label: 'Notes'),
            ],
            selectedIndex: 0,
            onChanged: _nothing,
          ),
        ]);
        final Element root = page.querySelector('.arcane-ui')!;
        for (final String label in [
          'Save guide',
          'Due soon',
          'Shelf name',
          'Chapters',
        ]) {
          expect(root.text, contains(label));
        }
        for (final Element element in root.querySelectorAll('[style]')) {
          expect(_style(element), isNot(contains('uppercase')));
        }
        for (final String control in ['button', '[role=tab]']) {
          final Element face = root.querySelector(control)!;
          expect(_style(face), contains('ArcaneComic'));
          expect(face.attributes, isNot(contains('aria-label')));
        }
      });

      testServer('rules a card and ends its paper at the inner edge', (
        tester,
      ) async {
        final Element card = (await _page(tester, theme, const [
          a.Card(child: a.Text('Walden')),
        ])).querySelector('[style*="border-image"]')!;
        final String style = _style(card);
        expect(card.text, contains('Walden'));
        expect(style, contains('background-clip: padding-box'));
        expect(
          style.indexOf('background-clip'),
          greaterThan(style.indexOf('background:')),
        );
        expect(style, isNot(contains('box-shadow: 4px')));
      });

      testServer('keeps the yellow plate away from yellow stars', (
        tester,
      ) async {
        final a.ComicPrint print = a.ComicPrint.of(theme)!;
        String plate(int color) =>
            '--button-hover-fill: #${(color & 0xffffff).toRadixString(16)}';
        final Document page = await _page(tester, theme, [
          a.Button.ghost(label: 'Skip', onPressed: _nothing),
          const a.RatingStars(
            rating: 3,
            interactive: true,
            onRatingChanged: _nothing,
          ),
        ]);
        final [Element skip, ...List<Element> stars] = page.querySelectorAll(
          'button',
        );
        expect(_style(skip), contains(plate(print.caption)));
        expect(stars, hasLength(5));
        for (final Element star in stars) {
          expect(_style(star), contains(plate(print.hover)));
        }
      });
    });
  }
}
