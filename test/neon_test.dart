@TestOn('vm')
library;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/server_test.dart';

import 'support/skins.dart';

void main() {
  final a.ArcaneTheme neon = skins
      .singleWhere((Skin skin) => skin.name == 'Neon dark')
      .theme;

  Future<String> page(ServerTester tester, a.Widget child) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.Theme(data: neon, child: child),
      ),
    );
    return (await tester.request('/')).body;
  }

  Iterable<String> tags(String html, String attribute) =>
      RegExp('<[a-z]+\\b[^>]*\\s$attribute\\b[^>]*>')
          .allMatches(html)
          .map((RegExpMatch match) => match[0]!);

  testServer('a divider names its theme and draws its rail', (
    ServerTester tester,
  ) async {
    final String html = await page(
      tester,
      const a.SizedBox(
        height: 160,
        child: a.ArcaneResizable(
          panels: <a.ResizablePanelData>[
            a.ResizablePanelData(child: a.Text('One')),
            a.ResizablePanelData(child: a.Text('Two')),
          ],
        ),
      ),
    );
    final String divider = tags(html, 'data-splitter').single;
    expect(divider, contains('data-splitter="neon"'));
    expect(html, contains('linear-gradient(var(--split-edge,'));
  });
}
