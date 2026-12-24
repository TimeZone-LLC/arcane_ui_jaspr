@TestOn('chrome')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:arcane_ui_jaspr/styled.dart';
import 'package:arcane_ui_test/arcane_ui_test.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:web/web.dart' as web;

/// Runs next to the browser. With `STYLED_MEASURES=write` in the environment
/// it takes the new file, and else it asks the browser to compare.
const String _keeper = r'''
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:stream_channel/stream_channel.dart';

Future<void> hybridMain(StreamChannel<Object?> channel) async {
  final bool writes = Platform.environment['STYLED_MEASURES'] == 'write';
  channel.sink.add(writes);
  if (writes) {
    final Uri? library = await Isolate.resolvePackageUri(
      Uri.parse('package:arcane_ui_test/src/styled_measures.dart'),
    );
    final String text = await channel.stream.first as String;
    File.fromUri(library!).writeAsStringSync(text);
    Process.runSync('dart', ['format', library.toFilePath()]);
  }
  await channel.sink.close();
}
''';

typedef Measures = Map<String, List<double>>;

Future<void> _loadFonts() async {
  for (final (String family, String file, String weight) in const [
    ('Inter', 'Inter-400-700', '400 700'),
    ('Hack', 'Hack-Regular', '400'),
  ]) {
    final web.FontFace face = web.FontFace(
      family,
      'url(packages/arcane_ui_jaspr/fonts/$file.woff2)'.toJS,
      web.FontFaceDescriptors(weight: weight),
    );
    await face.load().toDart;
    web.document.fonts.add(face);
  }
}

void _window(num width, num height) {
  final web.HTMLElement frame = web.window.frameElement! as web.HTMLElement;
  frame.style
    ..setProperty('width', '${width}px', 'important')
    ..setProperty('height', '${height}px', 'important')
    ..setProperty('border', '0');
}

Future<void> _painted() async {
  final Completer<void> painted = Completer<void>();
  web.window.requestAnimationFrame(((JSNumber _) => painted.complete()).toJS);
  await painted.future;
}

Measures _measure() {
  final web.NodeList parts = web.document.querySelectorAll('body [id]');
  final Measures measures = {};
  for (int i = 0; i < parts.length; i++) {
    final web.Element part = parts.item(i)! as web.Element;
    final web.DOMRect box = part.getBoundingClientRect();
    expect(measures, isNot(contains(part.id)));
    measures[part.id] = [
      for (final double value in [box.left, box.top, box.width, box.height])
        (value * 100).round() / 100,
    ];
  }
  return measures;
}

String _write(Map<String, Map<int, Measures>> all) {
  final StringBuffer text = StringBuffer(
    '/// The place of every named box of a case as Chromium draws it: from the\n'
    '/// name of the case and the width of the window to the left and top edge,\n'
    '/// the width and the height. A turned box has the frame around it.\n'
    '///\n'
    '/// `STYLED_MEASURES=write dart test -p chrome\n'
    '/// test/styled_measures_browser_test.dart` in arcane_ui_jaspr writes it.\n'
    'const Map<String, Map<int, Map<String, List<double>>>> styledMeasures = {\n',
  );
  for (final MapEntry(key: String name, value: Map<int, Measures> widths)
      in all.entries) {
    text.writeln("'$name': {");
    for (final MapEntry(key: int width, value: Measures boxes)
        in widths.entries) {
      text.writeln('$width: {');
      for (final MapEntry(key: String id, value: List<double> box)
          in boxes.entries) {
        text.writeln(
          "'$id': [${box.map((v) => v == v.roundToDouble() ? '${v.round()}' : '$v').join(', ')}],",
        );
      }
      text.writeln('},');
    }
    text.writeln('},');
  }
  text.writeln('};');
  return '$text';
}

void main() {
  // The tester gives the page another address, and the server knows this one.
  setUpAll(_loadFonts);

  testClient('every case has the places that the shared file holds', (
    tester,
  ) async {
    final StreamChannel<Object?> keeper = spawnHybridCode(_keeper);
    final bool writes = await keeper.stream.first as bool;
    final web.HTMLElement frame = web.window.frameElement! as web.HTMLElement;
    final String before = frame.getAttribute('style') ?? '';
    addTearDown(() => frame.setAttribute('style', before));
    final Map<String, Map<int, Measures>> all = {};
    for (final StyledCase one in styledCases) {
      expect(all, isNot(contains(one.name)));
      final Map<int, Measures> widths = all[one.name] = {};
      tester.pumpComponent(StyledApp(child: one.page));
      await pumpEventQueue();
      for (final int width in one.widths) {
        _window(width, styledCaseHeight);
        await _painted();
        expect(web.window.innerWidth, width);
        expect(
          web.document.documentElement!.clientWidth,
          width,
          reason: '${one.name} is too high for the window',
        );
        widths[width] = _measure();
      }
      tester.binding.detachRootComponent();
    }
    if (writes) {
      keeper.sink.add(_write(all));
      return;
    }
    expect(all.keys, styledMeasures.keys);
    for (final MapEntry(key: String name, value: Map<int, Measures> widths)
        in all.entries) {
      for (final MapEntry(key: int width, value: Measures boxes)
          in widths.entries) {
        final Measures kept = styledMeasures[name]![width]!;
        expect(boxes.keys, kept.keys, reason: '$name at $width');
        for (final MapEntry(key: String id, value: List<double> box)
            in boxes.entries) {
          for (int i = 0; i < 4; i++) {
            expect(
              box[i],
              // One layout step is 1/64 px, and both values are rounded.
              closeTo(kept[id]![i], .03),
              reason: '$name at $width: $id $box',
            );
          }
        }
      }
    }
  });
}
