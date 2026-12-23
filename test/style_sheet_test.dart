@TestOn('vm')
library;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:html/dom.dart';
import 'package:jaspr_test/server_test.dart';

import 'support/skins.dart';

final List<Skin> _light = [
  for (final Skin skin in skins)
    if (skin.name.endsWith('light')) skin,
];

final String _families = _light.map((skin) => skin.family).join('|');

Future<Document> _page(ServerTester tester, a.Widget child) async {
  tester.pumpComponent(ArcaneApp(child: child));
  return (await tester.request('/')).document!;
}

List<String> _sheets(Document page) => [
  for (final Element sheet in page.querySelectorAll('style')) sheet.text.trim(),
];

/// The top level rules of [sheet].
List<String> _rules(String sheet) {
  final List<String> rules = [];
  int depth = 0, start = 0;
  for (final RegExpMatch brace in RegExp('[{}]').allMatches(sheet)) {
    depth += brace[0] == '{' ? 1 : -1;
    if (depth > 0) continue;
    rules.add(sheet.substring(start, brace.end).trim());
    start = brace.end;
  }
  expect(depth, 0);
  expect(sheet.substring(start).trim(), isEmpty);
  return rules;
}

/// The families that [rule] names, or none when it also matches without them.
Set<String> _named(String rule) {
  if (rule.startsWith('@')) return const {};
  final String selectors = rule
      .substring(0, rule.indexOf('{'))
      .replaceAll(RegExp(r':not\([^()]*(?:\([^()]*\)[^()]*)*\)'), '');
  final RegExp mark = RegExp('\\[[\\w-]+\\^?=($_families)\\]');
  final List<Set<String>> alternatives = [
    for (final String part in selectors.split(','))
      {for (final RegExpMatch match in mark.allMatches(part)) match[1]!},
  ];
  return alternatives.any((names) => names.isEmpty)
      ? const {}
      : alternatives.expand((names) => names).toSet();
}

void main() {
  testServer('a page with one theme carries the rules of its family', (
    tester,
  ) async {
    for (final Skin skin in skins) {
      final Document page = await _page(
        tester,
        a.Theme(data: skin.theme, child: const a.Text('Library')),
      );
      final List<String> rules = _sheets(page).expand(_rules).toList();
      for (final String rule in rules) {
        final Set<String> named = _named(rule);
        if (named.isNotEmpty)
          expect(named, contains(skin.family), reason: rule);
      }
      expect(rules.expand(_named), contains(skin.family), reason: skin.name);
      expect(rules, hasLength(rules.toSet().length), reason: skin.name);
    }
  });

  testServer('themes on one page share a sheet in a fixed order', (
    tester,
  ) async {
    final List<String> alone = [];
    for (final Skin skin in _light) {
      final Document page = await _page(
        tester,
        a.Theme(data: skin.theme, child: const a.Text('Library')),
      );
      alone.add(_sheets(page)[1]);
    }
    for (final a.Widget together in [
      a.Collection(
        children: [
          for (final Skin skin in [...skins, ...skins.reversed])
            a.Theme(data: skin.theme, child: const a.Text('Library')),
        ],
      ),
      _light.reversed.fold<a.Widget>(
        const a.Text('Library'),
        (child, skin) => a.Theme(data: skin.theme, child: child),
      ),
    ]) {
      final Document page = await _page(tester, together);
      final List<String> rules = _rules(_sheets(page)[1]);
      expect(rules, hasLength(rules.toSet().length));
      for (final (int index, Skin skin) in _light.indexed) {
        int at = 0;
        for (final String rule in _rules(alone[index])) {
          if (rule.startsWith('@media') || rule.startsWith('@supports')) {
            continue;
          }
          final int found = rules.indexOf(rule, at);
          expect(found, isNonNegative, reason: '${skin.name}: $rule');
          at = found + 1;
        }
      }
    }
  });

  testServer('the sheet comes before the content it styles', (tester) async {
    final Document page = await _page(
      tester,
      a.Theme(
        data: a.ArcaneTheme.shadcn,
        child: a.Theme(data: a.ArcaneTheme.win95, child: const a.Text('In')),
      ),
    );
    final String html = page.outerHtml;
    final int inner = html.indexOf('[data-panel-style=win95]>');
    expect(inner, isNonNegative);
    expect(inner, lessThan(html.indexOf('>In<')));
    expect(page.querySelectorAll('.arcane-ui > style'), hasLength(3));
    expect(page.querySelectorAll('.arcane-ui .arcane-ui > style'), isEmpty);
  });

  testServer('a sheet arrives as the browser app writes it', (tester) async {
    final Document page = await _page(
      tester,
      const a.Theme(data: a.ArcaneTheme.arcane, child: a.Text('Library')),
    );
    for (final Element sheet in page.querySelectorAll('style').take(2)) {
      expect(sheet.text, matches(RegExp(r'^\n[@.]')));
      expect(sheet.text, isNot(contains('\n      ')));
    }
  });

  testServer('an app without a theme sends no rules', (tester) async {
    final Document page = await _page(tester, const a.Text('Library'));
    expect(_sheets(page).join(), isEmpty);
  });

  testServer('a trail adds nothing to the page but itself', (tester) async {
    for (final Skin skin in _light) {
      final Document page = await _page(
        tester,
        a.Theme(
          data: skin.theme,
          child: const a.ArcaneBreadcrumbs(
            items: [
              a.BreadcrumbItem(label: 'Shelves', href: '/shelves'),
              a.BreadcrumbItem(label: 'Walden'),
            ],
          ),
        ),
      );
      expect(page.querySelectorAll('nav style'), isEmpty, reason: skin.name);
      expect(_sheets(page).join(), contains('[data-trail]'));
    }
  });
}
