@TestOn('browser')
@Timeout(Duration(minutes: 2))
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:arcane_ui_jaspr/styled.dart';
import 'package:jaspr/client.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import 'support/styled_samples.dart';

final Map<String, String> _pages = {};

/// Takes the running app out of the page.
late void Function() _stop;

/// The markup that a server sends for a sample, in the page.
web.Element _sent(String sample) {
  final web.Element app = web.document.createElement('div')..id = 'app';
  web.document.body!.append(app);
  addTearDown(() => app.remove());
  app.innerHTML = _pages[sample]!.toJS;
  return app;
}

/// Starts the browser app on what the server has sent, and tells what it
/// changed on the way.
Future<List<String>> _start(web.Element app, String sample) async {
  final List<web.MutationRecord> records = [];
  final web.MutationObserver observer =
      web.MutationObserver(
        ((JSArray<web.MutationRecord> seen, web.MutationObserver _) {
          records.addAll(seen.toDart);
        }).toJS,
      )..observe(
        app,
        web.MutationObserverInit(
          subtree: true,
          childList: true,
          attributes: true,
          characterData: true,
        ),
      );
  final ClientAppBinding running = runApp(
    StyledApp(child: styledSamples[sample]!()),
    attachTo: '#app',
  );
  _stop = running.detachRootComponent;
  addTearDown(() => _stop());
  await _settle();
  observer.disconnect();
  final List<String> changes = [];
  for (final web.MutationRecord record in records) {
    for (final web.NodeList nodes in [record.addedNodes, record.removedNodes]) {
      for (int i = 0; i < nodes.length; i++) {
        final web.Node node = nodes.item(i)!;
        // The sheets move to the head of the page, and between the elements of
        // a page an empty text shows nothing.
        if (node.nodeName == 'STYLE' || node.textContent == '\n') continue;
        changes.add('${record.type} ${node.nodeName}');
      }
    }
    if (record.type != 'childList') {
      changes.add('${record.type} ${record.attributeName}');
    }
  }
  return changes;
}

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

List<web.HTMLStyleElement> _sheets() {
  final web.NodeList found = web.document.querySelectorAll('style[data-boxes]');
  return [
    for (int i = 0; i < found.length; i++)
      found.item(i)! as web.HTMLStyleElement,
  ];
}

web.HTMLElement _at(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

String _computed(String selector, String property) =>
    web.window.getComputedStyle(_at(selector)).getPropertyValue(property);

void main() {
  setUpAll(() async {
    final StreamChannel<Object?> server = spawnHybridUri(
      'support/styled_server.dart',
    );
    final StreamIterator<Object?> answers = StreamIterator<Object?>(
      server.stream,
    );
    for (final String sample in styledSamples.keys) {
      server.sink.add(sample);
      await answers.moveNext();
      _pages[sample] = answers.current! as String;
    }
  });
  setUp(() {
    for (final web.HTMLStyleElement sheet in _sheets()) {
      sheet.remove();
    }
  });

  for (final String sample in styledSamples.keys) {
    test(
      'the browser app leaves the page of a server alone: $sample',
      () async {
        final web.Element app = _sent(sample);
        expect(await _start(app, sample), [
          // Only the app can lay it over the page.
          if (sample == 'dialog') 'attributes open',
        ]);
        expect(_sheets(), hasLength(1));
      },
    );
  }

  test('a look that the page lacks joins its sheet', () async {
    final web.Element app = _sent('counter');
    await _start(app, 'counter');
    final web.CSSStyleSheet sheet = _sheets().single.sheet!;
    final int sent = sheet.cssRules.length;
    _at('#counter').click();
    await _settle();
    expect(_at('#counter').textContent, '1');
    expect(_computed('#counter', 'width'), '77px');
    expect(_sheets(), hasLength(1));
    expect(sheet.cssRules.length, greaterThan(sent));
    // The keyframes came with the page.
    for (int i = sent; i < sheet.cssRules.length; i++) {
      expect(
        sheet.cssRules.item(i)!.cssText,
        startsWith('.${_at('#counter').className}'),
      );
    }
  });

  test('an animation under way does not start again', () async {
    final web.Element app = _sent('boxes');
    final web.Animation moving = _at('#card').getAnimations().toDart.single;
    await _start(app, 'boxes');
    expect(_at('#card').getAnimations().toDart.single, same(moving));
    expect(moving.playState, 'running');
  });

  test('the page takes over its own sheet and takes it away', () async {
    final web.Element app = _sent('page');
    await _start(app, 'page');
    expect(web.document.querySelectorAll('style[data-page]').length, 1);
    expect(_computed('html', 'background-color'), 'rgb(250, 250, 250)');
    _stop();
    _stop = () {};
    expect(web.document.querySelectorAll('style[data-page]').length, 0);
    expect(_computed('html', 'background-color'), 'rgba(0, 0, 0, 0)');
  });

  test('what the reader did before the start stays', () async {
    final web.Element app = _sent('field');
    final web.HTMLInputElement field = _at('#field') as web.HTMLInputElement;
    field.focus();
    field.value = 'typed early';
    await _start(app, 'field');
    expect(_at('#field'), same(field));
    expect(field.value, 'typed early');
    expect(_at('#heard').textContent, 'true typed early');
  });

  test('a note and a choice from before the start reach the app', () async {
    final web.Element app = _sent('answers');
    final web.HTMLTextAreaElement note =
        _at('#note') as web.HTMLTextAreaElement;
    final web.HTMLSelectElement room = _at('#room') as web.HTMLSelectElement;
    note.value = 'typed early';
    room.value = '2';
    await _start(app, 'answers');
    expect(_at('#note'), same(note));
    expect(note.value, 'typed early');
    expect(room.value, '2');
    expect(_at('#heard').textContent, '2: typed early');
  });

  test(
    'a list shows what the app says and not what the reader picks',
    () async {
      final web.Element app = _sent('answers');
      await _start(app, 'answers');
      final web.HTMLSelectElement full = _at('#full') as web.HTMLSelectElement;
      full.value = '2';
      full.dispatchEvent(web.Event('change', web.EventInit(bubbles: true)));
      await _settle();
      expect(full.value, '1');
      expect(_at('#heard').textContent, 'null: asked for 2');
      expect((_at('#gone') as web.HTMLSelectElement).selectedIndex, 0);
      expect((_at('#gone') as web.HTMLSelectElement).value, isEmpty);
    },
  );

  test('a box that the reader unfolded before the start stays open', () async {
    final web.Element app = _sent('details');
    _at('#more').setAttribute('open', '');
    await _start(app, 'details');
    _at('#counter').click();
    await _settle();
    expect(_at('#more').hasAttribute('open'), isTrue);
    expect(_at('#counter').textContent, '1');
  });
}
