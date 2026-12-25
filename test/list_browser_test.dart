@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

/// Shows the list until [close] takes it away.
class _Shelf extends a.StatefulWidget {
  final a.ValueChanged<double> onScroll;
  const _Shelf(this.onScroll);

  @override
  a.State<_Shelf> createState() => _ShelfState();
}

class _ShelfState extends a.State<_Shelf> {
  static late _ShelfState latest;
  bool open = true;

  void close() => setState(() => open = false);

  @override
  void initState() {
    super.initState();
    latest = this;
  }

  @override
  a.Widget build(a.BuildContext context) => open
      ? a.ListView.builder(
          itemBuilder: (_, int index) => a.Text('Book $index'),
          itemCount: 500,
          itemExtent: 20,
          height: 200,
          onScroll: widget.onScroll,
        )
      : const a.Text('Closed');
}

Future<void> _settled() async {
  final Completer<void> drawn = Completer<void>();
  web.window.requestAnimationFrame(((JSNumber _) => drawn.complete()).toJS);
  await drawn.future;
  await pumpEventQueue();
}

void main() {
  testClient('a list ignores the scroll that arrives after it closes', (
    tester,
  ) async {
    final List<double> places = [];
    final List<Object> errors = [];
    late web.Element list;
    await runZonedGuarded(() async {
      tester.pumpComponent(ArcaneApp(child: _Shelf(places.add)));
      await _settled();
      list = web.document.querySelector('[role=list]')!;
      list.scrollTop = 4000;
      await _settled();
      await _settled();
      expect(places, [4000]);
      expect(list.textContent, contains('Book 200'));

      _ShelfState.latest.close();
      await _settled();
      expect(list.isConnected, isFalse);
      list.dispatchEvent(web.Event('scroll'));
      await _settled();
    }, (Object error, StackTrace _) => errors.add(error));
    expect(errors, isEmpty);
    expect(places, [4000]);
  });
}
