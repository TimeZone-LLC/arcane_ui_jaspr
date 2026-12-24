@TestOn('vm')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/styled.dart';
import 'package:html/dom.dart' as html;
import 'package:jaspr_test/server_test.dart';

Future<html.Document> _page(
  ServerTester tester,
  Widget child, {
  String path = '/',
}) async {
  tester.pumpComponent(
    StyledApp(
      child: StyledPage(style: const BoxStyle(), child: child),
    ),
  );
  return (await tester.request(path)).document!;
}

String _rules(html.Document page) => [
  for (final html.Element sheet in page.querySelectorAll('style')) sheet.text,
].join();

void main() {
  testServer('the window of a server is empty', (tester) async {
    final List<String> calls = [];
    late PageWindow window;
    Widget build(BuildContext context) {
      window = PageWindow.of(context);
      window
        ..reveal('box')
        ..focus('box')
        ..moveFocus(const ['box'], 1)
        ..holdScroll(true)
        ..open('/elsewhere')
        ..rename('/elsewhere')
        ..remember('name', 'value')
        ..afterBuild(() => calls.add('built'));
      for (final VoidCallback stop in [
        window.watch('box', (_) => calls.add('sight')),
        window.everyFrame((_) => calls.add('frame')),
        window.onResize(() => calls.add('size')),
        window.scroll.follow(() => calls.add('scroll')),
      ]) {
        stop();
      }
      return const StyledBox(id: 'box');
    }

    await _page(tester, Builder(builder: build), path: '/games?sort=new');
    expect(window.address, Uri.parse('/games?sort=new'));
    expect((window.width, window.height), (0, 0));
    expect(window.hovers, isFalse);
    expect(window.hasFocus, isFalse);
    expect(window.showsFocus, isFalse);
    expect(window.scrollOf('box'), isNull);
    expect(window.areaOf('box'), isNull);
    expect(window.recall('name'), isNull);
    expect(await window.copy('text'), isFalse);
    final PageScroll scroll = window.scroll..moveTo(y: 100);
    expect([
      scroll.x,
      scroll.y,
      scroll.maxX,
      scroll.maxY,
      scroll.width,
      scroll.height,
    ], everyElement(0));
    expect(calls, isEmpty);
  });

  testServer('a page with routes is still plain markup', (tester) async {
    final html.Document page = await _page(
      tester,
      StyledBox(
        tag: BoxTag.a,
        href: '/games',
        draggable: false,
        onTapOutside: () {},
        onHover: (_) {},
        drag: const BoxDrag(),
        children: const [TextRun('Games')],
      ),
    );
    final html.Element link = page.querySelector('a')!;
    expect(link.attributes.keys.toSet(), {'href', 'draggable', 'class'});
    expect(link.attributes['draggable'], 'false');
  });

  testServer('a list item brings its number and its marker', (tester) async {
    final html.Document page = await _page(
      tester,
      const StyledBox(
        tag: BoxTag.ol,
        styles: [
          BoxStyle(marker: BoxMarker.number, markerColor: Color(0xff9d9d9d)),
        ],
        children: [
          StyledBox(tag: BoxTag.li, number: 4, children: [TextRun('Fourth')]),
        ],
      ),
    );
    expect(page.querySelector('li')!.attributes['value'], '4');
    final String name = page.querySelector('ol')!.className;
    final String css = _rules(page);
    expect(
      css,
      matches(
        RegExp('\\.$name[^{]*\\{--ab-mark:decimal;--ab-mark-ink:#9d9d9d\\}'),
      ),
    );
    expect(css, contains('list-style:var(--ab-mark,none) outside'));
  });
}
