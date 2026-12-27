@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/live_page.dart';

void main() {
  group('a split on a phone', () {
    Future<void> split(
      ClientTester tester, {
      required bool rows,
      bool sizesSecond = false,
      double? below = 4000,
    }) async {
      Widget part(String id) => WorkScroll(
        id: id,
        child: const StyledBox(
          styles: [BoxStyle(height: Length.px(500), shrink: 0)],
        ),
      );
      final Bench bench = Bench(
        tester,
        () => StyledBox(
          id: 'around',
          styles: const [
            BoxStyle(
              display: BoxDisplay.flex,
              direction: FlexDirection.column,
              height: Length.px(400),
            ),
          ],
          children: [
            WorkSplit(
              label: 'Map',
              rows: rows,
              sizesSecond: sizesSecond,
              size: 220,
              stacksBelow: below,
              first: part('first'),
              second: part('second'),
            ),
          ],
        ),
      );
      await bench.show();
      await frames(3);
    }

    double height(String id) => areaOf(one(id)).height;
    bool splits() => all('[role=separator]').single.checkVisibility();

    testClient('has its parts under each other, each with all of it', (
      tester,
    ) async {
      await split(tester, rows: false);
      expect(splits(), isFalse);
      expect((height('first'), height('second')), (500, 500));
      expect(areaOf(one('second')).top, areaOf(one('first')).bottom);
      expect(one('around').firstElementChild!.scrollHeight, 1000);
    });

    testClient('keeps the size of a part that is a row', (tester) async {
      await split(tester, rows: true);
      expect(splits(), isFalse);
      expect((height('first'), height('second')), (220, 500));
      expect(one('around').firstElementChild!.scrollHeight, 720);
    });

    testClient('keeps that of the second one', (tester) async {
      await split(tester, rows: true, sizesSecond: true);
      expect((height('first'), height('second')), (500, 220));
    });

    testClient('stays a split where nobody wants it stacked', (tester) async {
      await split(tester, rows: true, below: null);
      expect(splits(), isTrue);
      expect((height('first'), height('second')), (220, 179));
    });
  });

  testClient('a level line is as wide as its column', (tester) async {
    final Bench bench = Bench(
      tester,
      () => const StyledBox(
        id: 'column',
        styles: [
          BoxStyle(
            display: BoxDisplay.flex,
            direction: FlexDirection.column,
            align: BoxAlign.center,
            width: Length.px(300),
          ),
        ],
        children: [
          WorkDivider(rows: true),
          StyledBox(id: 'bar', children: [WorkDivider()]),
        ],
      ),
    );
    await bench.show();
    final web.DOMRect line = areaOf(one('column').firstElementChild!);
    expect((line.width, line.height), (300, 1));
    final web.DOMRect upright = areaOf(one('bar').firstElementChild!);
    expect((upright.width, upright.height), (1, 18));
  });
}
