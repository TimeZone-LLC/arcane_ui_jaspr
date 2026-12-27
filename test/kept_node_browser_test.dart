@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/styled.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/live_page.dart';

/// A picture with this many names over it.
const Slot<int> _map = Slot<int>('map');

void main() {
  testClient('a canvas keeps its size, its picture and its place', (
    tester,
  ) async {
    int made = 0, names = 0;
    final List<double> shown = [];
    late void Function(VoidCallback) set;
    tester.pumpComponent(
      StyledApp(
        slots: webSlots()
          ..registerLayout<int>(
            _map,
            (count, render) => dom.div(
              id: 'map',
              styles: const dom.Styles(raw: {'width': '120px'}),
              [
                KeptNode(
                  () {
                    made++;
                    return web.HTMLCanvasElement()
                      ..id = 'canvas'
                      ..setAttribute('style', 'display:block;width:100%');
                  },
                  onShown: (node) {
                    shown.add(node.getBoundingClientRect().width);
                    final canvas = node as web.HTMLCanvasElement
                      ..width = 40
                      ..height = 30;
                    (canvas.getContext('2d')! as web.CanvasRenderingContext2D)
                        .fillRect(0, 0, 40, 30);
                  },
                ),
                for (int i = 0; i < count; i++) render(TextRun('Name $i')),
              ],
            ),
          ),
        child: Live(
          () => PlatformSlot(_map, names, fallback: const TextRun('No map')),
          (change) => set = change,
        ),
      ),
    );
    await frames(3);
    final web.HTMLCanvasElement canvas = one('canvas') as web.HTMLCanvasElement;
    for (final int next in [2, 3, 1]) {
      set(() => names = next);
      await frames(3);
      expect(one('canvas'), same(canvas));
      expect(one('map').firstElementChild!.contains(canvas), isTrue);
      expect(
        one('map').textContent,
        [for (int i = 0; i < next; i++) 'Name $i'].join(),
      );
      expect((canvas.width, canvas.height), (40, 30));
      final web.CanvasRenderingContext2D drawing =
          canvas.getContext('2d')! as web.CanvasRenderingContext2D;
      expect(drawing.getImageData(5, 5, 1, 1).data.toDart[3], 255);
    }
    expect(made, 1);
    expect(shown, [120]);
  });
}
