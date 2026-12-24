@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/styled.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/live_page.dart';

String _picture(String color) =>
    'data:image/svg+xml,<svg xmlns="http://www.w3.org/2000/svg" width="4" '
    'height="4"><rect width="4" height="4" fill="$color"/></svg>';

web.HTMLImageElement get _image =>
    web.document.querySelector('img')! as web.HTMLImageElement;

String _marker(String id, String property) =>
    web.window.getComputedStyle(one(id), '::marker').getPropertyValue(property);

StyledBox _item(String id, {List<BoxStyle> styles = const [], int? number}) =>
    StyledBox(
      tag: BoxTag.li,
      id: id,
      styles: styles,
      number: number,
      children: [TextRun(id)],
    );

void main() {
  testClient('a picture is told of once it is there', (tester) async {
    final List<String> notes = [];
    late void Function(VoidCallback) change;
    String color = 'red';
    bool told = false;
    tester.pumpComponent(
      StyledApp(
        child: Live(
          () => StyledImage(
            _picture(color),
            alt: '',
            width: 4,
            height: 4,
            onLoaded: told ? null : () => notes.add(color),
          ),
          (set) => change = set,
        ),
      ),
    );
    expect(notes, isEmpty);
    await until(() => notes.isNotEmpty);
    final web.HTMLImageElement image = _image;
    change(() {});
    await frames(4);
    expect(notes, ['red']);
    change(() => color = 'blue');
    await until(() => notes.length == 2);
    await frames(4);
    expect(notes, ['red', 'blue']);
    change(() => told = true);
    await pumpEventQueue();
    change(() => color = 'green');
    await frames(8);
    change(() => told = false);
    await pumpEventQueue();
    expect(notes, ['red', 'blue', 'green']);
    expect(_image, image);
  });

  testClient('a picture that the server page has loaded is told of', (
    tester,
  ) async {
    final web.HTMLImageElement sent = web.HTMLImageElement()
      ..src = _picture('red');
    web.document.body!.append(sent);
    await sent.decode().toDart;
    int calls = 0;
    tester.pumpComponent(
      StyledApp(
        child: StyledImage(
          _picture('red'),
          alt: '',
          width: 4,
          height: 4,
          onLoaded: () => calls++,
        ),
      ),
    );
    await pumpEventQueue();
    expect(_image, sent);
    expect(calls, 1);
    await frames(4);
    expect(calls, 1);
  });

  testClient('a picture that does not come is not told of', (tester) async {
    int calls = 0;
    tester.pumpComponent(
      StyledApp(
        child: StyledImage(
          'data:image/png,none',
          alt: '',
          width: 4,
          height: 4,
          onLoaded: () => calls++,
        ),
      ),
    );
    await until(() => _image.complete);
    await frames(4);
    expect(calls, 0);
  });

  testClient('an item takes its marker from the box around it', (tester) async {
    tester.pumpComponent(
      StyledApp(
        child: StyledBox(
          tag: BoxTag.ul,
          id: 'list',
          styles: const [
            BoxStyle(
              marker: BoxMarker.square,
              markerColor: Color(0xff9d9d9d),
              color: Color(0xff102030),
            ),
          ],
          children: [
            _item('plain'),
            _item(
              'own',
              styles: const [
                BoxStyle(
                  marker: BoxMarker.number,
                  markerColor: Color(0xff00ff00),
                ),
              ],
              number: 7,
            ),
            _item('none', styles: const [BoxStyle(marker: BoxMarker.none)]),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    String style(String id, String name) =>
        web.window.getComputedStyle(one(id)).getPropertyValue(name);
    expect(style('plain', 'display'), 'list-item');
    expect(style('plain', 'list-style-type'), 'square');
    expect(style('plain', 'list-style-position'), 'outside');
    expect(_marker('plain', 'color'), 'rgb(157, 157, 157)');
    expect(style('own', 'list-style-type'), 'decimal');
    expect(_marker('own', 'color'), 'rgb(0, 255, 0)');
    expect((one('own') as web.HTMLLIElement).value, 7);
    expect(style('none', 'list-style-type'), 'none');
    expect(style('list', 'display'), 'block');
  });

  testClient('an item without a marker has none, and its letters color one', (
    tester,
  ) async {
    tester.pumpComponent(
      StyledApp(
        child: StyledBox(
          children: [
            _item('bare'),
            _item(
              'dot',
              styles: const [
                BoxStyle(marker: BoxMarker.disc, color: Color(0xffff0000)),
              ],
            ),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    expect(web.window.getComputedStyle(one('bare')).listStyleType, 'none');
    expect(web.window.getComputedStyle(one('dot')).listStyleType, 'disc');
    expect(_marker('dot', 'color'), 'rgb(255, 0, 0)');
  });
}
