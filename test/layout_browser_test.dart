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

void _nothing([Object? _, Object? _]) {}

Future<void> _show(ClientTester tester, Skin skin, a.Widget child) async {
  tester.pumpComponent(
    ArcaneApp(
      child: a.Theme(data: skin.theme, child: child),
    ),
  );
  await pumpEventQueue();
}

/// A strip looks at its size after the frame that changed it.
Future<void> _drawn() async {
  for (int frame = 0; frame < 3; frame++) {
    final Completer<void> drawn = Completer<void>();
    web.window.requestAnimationFrame(((JSNumber _) => drawn.complete()).toJS);
    await drawn.future;
  }
  await pumpEventQueue();
}

web.HTMLElement _one(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

List<web.HTMLElement> _all(String selector) {
  final web.NodeList found = web.document.querySelectorAll(selector);
  return [
    for (int i = 0; i < found.length; i++) found.item(i)! as web.HTMLElement,
  ];
}

web.DOMRect _box(web.Element part) => part.getBoundingClientRect();

double _middle(web.Element part) {
  final web.DOMRect box = _box(part);
  return (box.top + box.bottom) / 2;
}

/// Gives the page a finger, which asks for 44 pixels.
void _finger() {
  final web.Element touch = web.document.createElement('style')
    ..textContent = '.arcane-ui{--touch:44px!important}';
  web.document.head!.append(touch);
  addTearDown(() => touch.remove());
}

void _window(int width) {
  final web.HTMLElement frame = web.window.frameElement! as web.HTMLElement;
  frame.style.setProperty('width', '${width}px', 'important');
  addTearDown(() => frame.style.removeProperty('width'));
}

/// The parts of [text] that the browser had to cut in two.
List<String> _cutWords(web.Element text) {
  final web.TreeWalker texts = web.document.createTreeWalker(text, 4);
  final List<String> cut = [];
  while (texts.nextNode() != null) {
    final web.Text node = texts.currentNode as web.Text;
    for (final RegExpMatch word in RegExp(r'\S+').allMatches(node.data)) {
      final web.Range place = web.document.createRange()
        ..setStart(node, word.start)
        ..setEnd(node, word.end);
      if (place.getClientRects().length > 1) cut.add(word[0]!);
    }
  }
  return cut;
}

/// Where [words] stand in the page.
web.DOMRect _words(String words) {
  final web.TreeWalker texts = web.document.createTreeWalker(
    _one('.arcane-ui'),
    4,
  );
  while (texts.nextNode() != null) {
    final web.Text text = texts.currentNode as web.Text;
    final int start = text.data.indexOf(words);
    if (start < 0) continue;
    return (web.document.createRange()
          ..setStart(text, start)
          ..setEnd(text, start + words.length))
        .getBoundingClientRect();
  }
  throw StateError('No $words');
}

const List<String> _chapters = [
  'Economy',
  'Reading',
  'Sounds',
  'Solitude',
  'Visitors',
  'The village',
];

final Map<String, a.Widget> _iconRows = {
  'card': a.FeatureCard(
    title: 'Themes',
    description: 'Light and dark palettes from one source.',
    icon: a.ArcaneIcon.palette(),
    horizontal: true,
    onTap: _nothing,
  ),
  'alert': const a.ArcaneAlert.info(
    title: 'Chapter',
    message: 'Three notes were imported.',
  ),
  'figure': a.StatCard(
    label: 'Longest borrowed volume',
    value: '61',
    icon: a.ArcaneIcon.book(),
  ),
  'button': a.Button.primary(
    icon: a.ArcaneIcon.bookmark(),
    label: 'Save bookmarks',
    onPressed: _nothing,
  ),
  'list': const a.ArcaneCheckList(items: ['Keyboard bookmarks']),
  'feature': const a.ArcaneFeatureRow(feature: 'Reduced transparency'),
};

void main() {
  for (final Skin skin in skins) {
    group(skin.name, () {
      for (final MapEntry<String, a.Widget> row in _iconRows.entries) {
        testClient('keeps words whole in a narrow ${row.key}', (tester) async {
          for (final double width in [150, 180, 210]) {
            await _show(
              tester,
              skin,
              a.Align(
                alignment: a.Alignment.topLeft,
                child: a.SizedBox(width: width, child: row.value),
              ),
            );
            expect(_cutWords(_one('.arcane-ui')), isEmpty, reason: '$width');
          }
        });
      }

      testClient('stands words beside an icon where they fit', (tester) async {
        for (final (String words, a.Widget row) in [
          (
            'Command',
            a.IconCard(
              title: 'Command line',
              subtitle: 'https://example.com/a/very/long/address/of/a/page',
              icon: a.ArcaneIcon.terminal(),
            ),
          ),
          (
            'https',
            const a.ArcaneAlert.info(
              message: 'https://example.com/another/very/long/address',
            ),
          ),
          ('Light', const a.ArcaneFeatureRow(feature: 'Light and dark')),
        ]) {
          await _show(tester, skin, a.SizedBox(width: 320, child: row));
          final web.DOMRect place = _words(words);
          expect(
            _all('.arcane-ui *')
                .map(_box)
                .where((box) => box.width > 0 && box.right <= place.left),
            isNotEmpty,
            reason: words,
          );
        }
      });

      testClient('keeps a name in a table whole on a phone', (tester) async {
        _window(320);
        await _show(
          tester,
          skin,
          const a.StaticTable(
            headers: ['Package', 'Purpose'],
            rows: [
              [a.Text.code('arcane_ui_platform'), a.Text('Platform services')],
              [a.Text.code('arcane_ui'), a.Text('Core framework')],
            ],
          ),
        );
        expect(_cutWords(_one('table')), isEmpty);
      });

      testClient('keeps the pager of a carousel on one row', (tester) async {
        _finger();
        for (final double width in [288, 326, 358, 420, 480, 560]) {
          await _show(
            tester,
            skin,
            a.SizedBox(
              width: width,
              child: a.ArcaneNavigableCarousel(
                label: 'Shelf',
                visibleItems: 1,
                children: [for (int i = 0; i < 5; i++) a.Text('Book $i')],
              ),
            ),
          );
          final List<web.HTMLElement> turns = _all('button');
          final double middle = _middle(turns.first);
          for (final web.HTMLElement turn in turns) {
            expect(_middle(turn), closeTo(middle, 1), reason: '$width');
          }
          if (width > 520) expect(turns, hasLength(7));
        }
      });

      testClient('keeps both steps of a simple pager on one row', (
        tester,
      ) async {
        _window(320);
        _finger();
        await _show(
          tester,
          skin,
          const a.ArcanePagination.simple(
            currentPage: 4,
            totalPages: 12,
            onPageChange: _nothing,
          ),
        );
        final [web.HTMLElement back, web.HTMLElement next] = _all('button');
        expect(_middle(back), closeTo(_middle(next), 1));
      });

      testClient('keeps an orbit inside a low box', (tester) async {
        for (final List<a.Widget> marks in [
          const <a.Widget>[],
          const <a.Widget>[a.Text('One'), a.Text('Two'), a.Text('Six')],
        ]) {
          await _show(
            tester,
            skin,
            a.SizedBox(
              width: 320,
              height: 180,
              child: a.MinimalismOrbit(animated: false, children: marks),
            ),
          );
          final web.HTMLElement orbit = _one('.au-orbit');
          final web.DOMRect room = _box(orbit.parentElement!);
          for (final web.HTMLElement part in _all('.au-ring,.au-track')) {
            final web.DOMRect box = _box(part);
            expect(box.top, greaterThanOrEqualTo(room.top - 1));
            expect(box.bottom, lessThanOrEqualTo(room.bottom + 1));
          }
          final web.DOMRect ring = _box(_all('.au-ring').first);
          expect(ring.width, closeTo(ring.height, .5));
          expect(ring.height, closeTo(180 * .64, .5));
          expect(
            ring.left + ring.width / 2,
            closeTo(room.left + room.width / 2, .5),
          );
        }
      });

      testClient('gives a described choice no room of a second row', (
        tester,
      ) async {
        _finger();
        await _show(
          tester,
          skin,
          a.Collection(
            children: [
              const a.SizedBox(height: 40),
              const a.Checkbox(
                label: 'Reminders',
                description: 'Two days ahead.',
                value: true,
                onChanged: _nothing,
              ),
              a.ArcaneRadioGroup<int>(
                label: 'Notify',
                value: 0,
                onChanged: _nothing,
                options: const [
                  a.RadioOption(
                    value: 0,
                    label: 'Loans',
                    description: 'When a book is due.',
                  ),
                ],
              ),
            ],
          ),
        );
        for (final web.HTMLElement row in _all('.check')) {
          double pixels(String property, [String part = '']) => double.parse(
            web.window
                .getComputedStyle(row, part)
                .getPropertyValue(property)
                .replaceFirst('px', ''),
          );
          final web.HTMLElement mark =
              row.querySelector('input')! as web.HTMLElement;
          final double text = _box(row.lastElementChild!).height;
          final double over = _box(mark).height - pixels('line-height');
          expect(_box(row).height, closeTo(text + math.max(0, over), 1));
          expect(pixels('height', '::after'), greaterThanOrEqualTo(43.99));
          mark.scrollIntoView(web.ScrollIntoViewOptions(block: 'center'));
          for (final int reach in [-21, 21]) {
            expect(
              row.contains(
                web.document.elementFromPoint(
                  (_box(mark).left + _box(mark).right) / 2,
                  _middle(mark) + reach,
                ),
              ),
              isTrue,
              reason: 'a finger $reach from the mark',
            );
          }
        }
      });

      testClient('gives the rows of a sidebar the height of a finger', (
        tester,
      ) async {
        _window(1200);
        _finger();
        await _show(
          tester,
          skin,
          a.ArcaneSidebarItem(
            label: 'Library',
            icon: a.ArcaneIcon.book(),
            onTap: _nothing,
          ),
        );
        expect(
          _box(_one('[data-sidebar-item]')).height,
          greaterThanOrEqualTo(43.99),
        );
      });

      testClient('keeps a second line of a label off the edge', (tester) async {
        await _show(
          tester,
          skin,
          const a.SizedBox(
            width: 120,
            child: a.Button.outline(
              label: 'Save every change now',
              onPressed: _nothing,
            ),
          ),
        );
        final web.DOMRect button = _box(_one('button'));
        final web.DOMRect words = _words('Save every change now');
        expect(words.top - button.top, greaterThanOrEqualTo(4));
        expect(button.bottom - words.bottom, greaterThanOrEqualTo(4));
      });

      testClient('starts every row of a toggle group at its edge', (
        tester,
      ) async {
        _finger();
        await _show(
          tester,
          skin,
          a.SizedBox(
            width: 130,
            child: a.ArcaneToggleGroup(
              ariaLabel: 'Align',
              items: [
                for (final String label in ['Left', 'Center', 'Right'])
                  a.ToggleGroupItem.text(label),
              ],
              value: 'Left',
              onChanged: _nothing,
            ),
          ),
        );
        final List<web.DOMRect> keys = [
          for (final web.HTMLElement key in _all('[data-toggle]')) _box(key),
        ];
        final List<web.DOMRect> starts = [
          for (final (int i, web.DOMRect key) in keys.indexed)
            if (i == 0 || key.top > keys[i - 1].bottom - 2) key,
        ];
        for (int i = 1; i < starts.length; i++) {
          expect(starts[i].left, closeTo(starts.first.left, 1));
          expect(
            (starts[i].top + starts[i].bottom) / 2 -
                (starts[i - 1].top + starts[i - 1].bottom) / 2,
            greaterThanOrEqualTo(43.5),
          );
        }
        expect(starts.length, greaterThan(1));
      });

      testClient('brings the selected tab into view', (tester) async {
        _window(320);
        Future<void> select(int index) => _show(
          tester,
          skin,
          a.ArcaneTabBar(
            tabs: [
              for (final String label in _chapters)
                a.ArcaneTabBarItem(label: label),
            ],
            selectedIndex: index,
            onChanged: _nothing,
          ),
        );
        for (final int index in [_chapters.length - 1, 0]) {
          await select(index);
          await pumpEventQueue();
          final web.DOMRect row = _box(_one('[role=tablist]'));
          final web.DOMRect tab = _box(_one('[aria-selected=true]'));
          expect(tab.left, greaterThanOrEqualTo(row.left - 1));
          expect(tab.right, lessThanOrEqualTo(row.right + 1));
        }
      });

      testClient('shows the selected tab again when a font or turn moves it', (
        tester,
      ) async {
        _window(320);
        await _show(
          tester,
          skin,
          a.ArcaneTabBar(
            tabs: [
              for (final String label in _chapters)
                a.ArcaneTabBarItem(label: label),
            ],
            selectedIndex: _chapters.length - 1,
            onChanged: _nothing,
          ),
        );
        final web.HTMLElement strip = _one('[role=tablist]');
        final web.HTMLElement tab = _one('[aria-selected=true]');
        Future<void> spaced(String space) async {
          strip.style.wordSpacing = strip.style.letterSpacing = space;
          await _drawn();
        }

        Future<void> shown() async {
          await _drawn();
          expect(_box(tab).left, greaterThanOrEqualTo(_box(strip).left - 1));
          expect(_box(tab).right, lessThanOrEqualTo(_box(strip).right + 1));
        }

        await spaced('4px');
        await shown();
        for (final int width in [1200, 320]) {
          _window(width);
          await shown();
        }
        if (strip.scrollWidth <= strip.clientWidth) return;
        // Somebody who scrolled since keeps the place.
        strip.scrollLeft = 0;
        _window(340);
        await spaced('5px');
        expect(strip.scrollLeft, 0);
      });

      testClient('takes the height of a data table from its words', (
        tester,
      ) async {
        Future<void> table(bool selectable) => _show(
          tester,
          skin,
          a.DataTable<String>(
            items: const ['Emma', 'Walden'],
            rowLabel: (String title) => title,
            columns: [
              a.DataColumn<String>(
                header: 'Title',
                builder: (String title) => a.Text(title),
              ),
            ],
            selectable: selectable,
          ),
        );
        final List<double> heights = [];
        for (final bool selectable in [false, true]) {
          await table(selectable);
          heights.add(_box(_all('tbody tr').last).height);
        }
        expect(heights.last, closeTo(heights.first, 5));
        // Ascii gives every row room for a finger, as on native.
      }, skip: skin.family == 'ascii');

      testClient('insets a page by the room it has', (tester) async {
        _window(1200);
        await _show(
          tester,
          skin,
          const a.SizedBox(
            width: 380,
            child: a.ArcanePage(
              title: 'Walden',
              standalone: false,
              body: a.Text('Economy'),
            ),
          ),
        );
        final web.HTMLElement page = _one('[data-arcane-page-width]');
        expect(_box(page).width, 380);
        expect(web.window.getComputedStyle(page).paddingLeft, '16px');
      });

      // The faults behind these two values show in Safari only.
      testClient('gives words beside an icon the room they need', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          a.Button(
            label: 'Rename shelf',
            icon: a.ArcaneIcon.pencil(),
            onPressed: _nothing,
          ),
        );
        final web.Element words = _all('.arcane-ui button span').singleWhere(
          (web.HTMLElement part) =>
              part.children.length == 0 && part.textContent == 'Rename shelf',
        );
        expect(web.window.getComputedStyle(words).maxWidth, 'fit-content');
      }, skip: skin.family == 'win95');

      testClient('holds a column to the height of its box', (tester) async {
        await _show(
          tester,
          skin,
          const a.SizedBox(
            height: 500,
            child: a.Column(
              children: [
                a.Text('Walden'),
                a.Expanded(child: a.Text('Economy')),
              ],
            ),
          ),
        );
        final web.Element box = _all('.arcane-ui [style*="500px"]').single;
        expect(
          (box as web.HTMLElement).style.gridTemplateRows,
          startsWith('minmax(0px, auto)'),
        );
        expect(_box(box.firstElementChild!).height, 500);
      });

      testClient('fills a bounded box with its expanded card', (tester) async {
        const a.Widget card = a.Expanded(
          child: a.Card(fillWidth: true, child: a.Text('Economy')),
        );
        const a.Widget column = a.Column(children: [a.Text('Walden'), card]);
        final Map<String, a.Widget> boxes = {
          'column': const a.SizedBox(height: 300, child: column),
          'row': const a.SizedBox(
            height: 300,
            child: a.Row(
              crossAxisAlignment: a.CrossAxisAlignment.stretch,
              children: [card],
            ),
          ),
          'layer': const a.SizedBox(
            height: 300,
            child: a.Stack(
              children: [
                a.Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 300,
                  child: column,
                ),
              ],
            ),
          ),
          'column in a column': const a.SizedBox(
            height: 300,
            child: a.Column(children: [a.Expanded(child: column)]),
          ),
        };
        for (final MapEntry<String, a.Widget> box in boxes.entries) {
          await _show(tester, skin, box.value);
          final web.Element slot = _all('.arcane-ui .arcane-expanded').last;
          expect(_box(slot).height, greaterThan(200), reason: box.key);
          expect(
            _box(slot.firstElementChild!).height,
            closeTo(_box(slot).height, .5),
            reason: box.key,
          );
        }
      });

      testClient('fills its slot with a picture card', (tester) async {
        // At the height of the card this picture is narrower than the slot.
        final String picture =
            'data:image/svg+xml,${Uri.encodeComponent('<svg xmlns="http://www.w3.org/2000/svg" width="60" height="60"/>')}';
        for (final a.VoidCallback? onTap in [null, _nothing]) {
          await _show(
            tester,
            skin,
            a.Align(
              alignment: a.Alignment.topLeft,
              child: a.SizedBox(
                width: 258,
                child: a.ArcaneImageCard(
                  imageUrl: picture,
                  title: 'Walden',
                  onTap: onTap,
                ),
              ),
            ),
          );
          expect(
            _box(_one('[data-card-style]')).width,
            closeTo(258, .5),
            reason: onTap == null ? 'still' : 'tappable',
          );
        }
      });

      testClient('leaves the margin of an expanded child free', (tester) async {
        const a.Widget child = a.Expanded(
          child: a.Container(
            margin: a.EdgeInsets.only(top: 12, bottom: 8),
            child: a.Text('Economy'),
          ),
        );
        for (final a.Widget line in const <a.Widget>[
          a.Column(children: [child, a.Text('Walden')]),
          a.Row(
            crossAxisAlignment: a.CrossAxisAlignment.stretch,
            children: [child],
          ),
        ]) {
          await _show(tester, skin, a.SizedBox(height: 200, child: line));
          final web.Element slot = _one('.arcane-ui .arcane-expanded');
          final web.DOMRect inner = _box(slot.firstElementChild!);
          expect(inner.top, closeTo(_box(slot).top + 12, .5));
          expect(inner.bottom, closeTo(_box(slot).bottom - 8, .5));
        }
      });

      testClient('scrolls an area in an expanded cell', (tester) async {
        final a.Widget chapters = a.ArcaneScrollArea(
          child: a.Column(
            children: [for (int i = 0; i < 20; i++) a.Text('Chapter $i')],
          ),
        );
        for (final a.Widget child in [
          chapters,
          a.Padding(padding: const a.EdgeInsets.all(8), child: chapters),
          a.Container(margin: const a.EdgeInsets.all(8), child: chapters),
        ]) {
          await _show(
            tester,
            skin,
            a.SizedBox(
              height: 160,
              child: a.Column(
                children: [
                  a.Expanded(child: child),
                  const a.Text('Walden'),
                ],
              ),
            ),
          );
          final web.HTMLElement area = _one('.scroll-area');
          expect(
            _box(area).bottom,
            lessThanOrEqualTo(_box(_one('.arcane-expanded')).bottom + .5),
          );
          expect(area.scrollHeight, greaterThan(area.clientHeight));
        }
      });

      testClient('prints a drawing in the accent of its text', (tester) async {
        await _show(tester, skin, const a.AsciiArt('/\\_/\\'));
        final int ink = skin.theme.colors.accentInk;
        expect(
          web.window
              .getComputedStyle(_one('.arcane-ui pre'))
              .getPropertyValue('color'),
          'rgb(${ink >> 16 & 255}, ${ink >> 8 & 255}, ${ink & 255})',
        );
      });
    });
  }
}
