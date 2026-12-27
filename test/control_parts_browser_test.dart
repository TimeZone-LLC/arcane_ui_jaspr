@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/finger.dart';
import 'support/live_page.dart';

void _nothing([Object? _]) {}

Bench _bench(ClientTester tester, List<Widget> children) =>
    Bench(tester, () => StyledBox(children: children));

web.HTMLElement _first(String selector) => all(selector).first;

String _style(web.Element element, String property) =>
    web.window.getComputedStyle(element).getPropertyValue(property);

ArcaneDialog _files({
  bool nearTop = false,
  bool fillsPhone = false,
  double height = 40,
}) => ArcaneDialog(
  isOpen: true,
  title: 'Files',
  nearTop: nearTop,
  fillsPhone: fillsPhone,
  animate: false,
  onClose: _nothing,
  children: <Widget>[SizedBox(height: height)],
);

void main() {
  group('a button', () {
    testClient('should say its own word while it is busy', (
      ClientTester tester,
    ) async {
      await _bench(tester, const <Widget>[
        Button(id: 'save', label: 'Save', loading: true, loadingLabel: 'Warte'),
      ]).show();
      expect(one('save').textContent, 'Warte');
    });

    testClient('should tell why it is off', (ClientTester tester) async {
      await _bench(tester, const <Widget>[
        Button(
          id: 'start',
          label: 'Start',
          disabled: true,
          tooltip: 'No world',
        ),
      ]).show();
      expect(all('[role=tooltip]'), isEmpty);
      final web.Element around = one('start').parentElement!;
      expect(around.getAttribute('aria-description'), isNull);
      expect(one('start').getAttribute('aria-description'), 'No world');
      around.dispatchEvent(
        web.PointerEvent(
          'pointerenter',
          web.PointerEventInit(pointerType: 'mouse'),
        ),
      );
      await until(() => all('[role=tooltip]').isNotEmpty);
      expect(_first('[role=tooltip]').textContent, 'No world');
    });

    testClient('should keep its least width', (ClientTester tester) async {
      await _bench(tester, const <Widget>[
        Button(id: 'ok', label: 'OK', minWidth: 120),
        Button(id: 'long', label: 'A label with many words', minWidth: 40),
      ]).show();
      expect(areaOf(one('ok')).width, 120);
      expect(areaOf(one('long')).width, greaterThan(120));
    });

    testClient('should take the first focus, also when it comes later', (
      ClientTester tester,
    ) async {
      bool open = false;
      final Bench bench = Bench(
        tester,
        () => StyledBox(
          children: <Widget>[
            const Button(id: 'before', label: 'Before', onPressed: _nothing),
            if (open)
              const Button(
                id: 'first',
                label: 'First',
                autofocus: true,
                onPressed: _nothing,
              ),
          ],
        ),
      );
      await bench.show();
      expect(focused, isNot('first'));
      await bench.change(() => open = true);
      expect(focused, 'first');
    });

    testClient('should give a finger 44 pixels in every size', (
      ClientTester tester,
    ) async {
      useFinger();
      await _bench(tester, <Widget>[
        for (final ButtonSize size in ButtonSize.values) ...<Widget>[
          Button.link(
            id: 'link-${size.name}',
            label: 'Go to the setting',
            size: size,
            onPressed: _nothing,
          ),
          Button.ghost(
            id: 'ghost-${size.name}',
            label: 'Go',
            size: size,
            onPressed: _nothing,
          ),
        ],
      ]).show();
      for (final ButtonSize size in ButtonSize.values) {
        for (final String kind in <String>['link', 'ghost']) {
          expect(
            areaOf(one('$kind-${size.name}')).height,
            greaterThanOrEqualTo(44),
            reason: '$kind ${size.name}',
          );
        }
      }
    });

    testClient('should show that it is pressed in every variant', (
      ClientTester tester,
    ) async {
      await _bench(tester, const <Widget>[
        Button.ghost(
          id: 'up',
          label: 'Raw',
          pressed: false,
          onPressed: _nothing,
        ),
        Button.ghost(
          id: 'down',
          label: 'Raw',
          pressed: true,
          onPressed: _nothing,
        ),
      ]).show();
      expect(one('down').getAttribute('aria-pressed'), 'true');
      expect(
        _style(one('down'), 'background-color'),
        isNot(_style(one('up'), 'background-color')),
      );
    });

    testClient('should keep the name and state of an icon button', (
      ClientTester tester,
    ) async {
      await _bench(tester, <Widget>[
        IconButton(
          id: 'grid',
          icon: ArcaneIcon.grid2x2(),
          semanticLabel: 'Grid',
          pressed: true,
          onPressed: _nothing,
        ),
      ]).show();
      expect(one('grid').getAttribute('aria-pressed'), 'true');
      expect(one('grid').getAttribute('aria-label'), 'Grid');
    });
  });

  testClient('a box and a switch should be off when they say so', (
    ClientTester tester,
  ) async {
    final List<bool> heard = <bool>[];
    await _bench(tester, <Widget>[
      Checkbox(
        value: false,
        label: 'Box',
        disabled: true,
        onChanged: heard.add,
      ),
      ToggleSwitch(
        value: false,
        label: 'Switch',
        disabled: true,
        onChanged: heard.add,
      ),
    ]).show();
    final List<web.HTMLElement> inputs = all('input');
    expect(inputs, hasLength(2));
    for (final web.HTMLElement input in inputs) {
      expect((input as web.HTMLInputElement).disabled, isTrue);
      input.click();
    }
    await frames();
    expect(heard, isEmpty);
  });

  group('a dialog', () {
    testClient('should keep its upper edge near the top', (
      ClientTester tester,
    ) async {
      windowSize(900, 700);
      double height = 40;
      final Bench bench = Bench(
        tester,
        () => _files(nearTop: true, height: height),
      );
      await bench.show();
      final web.HTMLElement paper = _first('dialog');
      expect(areaOf(paper).top, closeTo(84, .5));
      final double low = areaOf(paper).height;
      await bench.change(() => height = 300);
      expect(areaOf(paper).top, closeTo(84, .5));
      expect(areaOf(paper).height, closeTo(low + 260, .5));
      await bench.change(() => height = 3000);
      expect(areaOf(paper).bottom, lessThanOrEqualTo(700 - 15.5));
    });

    testClient('should fill a phone and no other window', (
      ClientTester tester,
    ) async {
      windowSize(390, 700);
      await Bench(tester, () => _files(fillsPhone: true)).show();
      final web.HTMLElement paper = _first('dialog');
      expect(areaOf(paper).left, 0);
      expect(areaOf(paper).top, 0);
      expect(areaOf(paper).width, 390);
      expect(areaOf(paper).height, 700);
      expect(_style(paper, 'border-top-left-radius'), '0px');
      windowSize(900, 700);
      await frames(3);
      expect(areaOf(paper).width, lessThan(700));
      expect(areaOf(paper).height, lessThan(400));
    });
  });

  testClient('a searched list should have one ring around its field', (
    ClientTester tester,
  ) async {
    await _bench(tester, <Widget>[
      ArcaneCombobox<int>(
        id: 'tongue',
        onChanged: _nothing,
        options: const <ComboboxOption<int>>[
          ComboboxOption<int>(value: 0, label: 'English'),
          ComboboxOption<int>(value: 1, label: 'Deutsch'),
        ],
      ),
    ]).show();
    one('tongue-trigger').click();
    await until(() => web.document.activeElement?.localName == 'input');
    final web.Element field = web.document.activeElement!;
    expect(_style(field, 'outline-style'), 'none');
    expect(
      _style(field.parentElement!, 'border-bottom-color'),
      'rgb(154, 115, 240)',
    );
    await key('ArrowDown');
    final web.Element row = web.document.activeElement!;
    expect(row.getAttribute('role'), 'option');
    expect(_style(row, 'outline-style'), 'none');
  });

  testClient('the words of a toast, a notice, a sheet and the commands', (
    ClientTester tester,
  ) async {
    await _bench(tester, <Widget>[
      const ArcaneToast(message: 'Saved', dismissLabel: 'Meldung ausblenden'),
      const ArcaneAlert.info(
        title: 'Offline',
        dismissible: true,
        dismissLabel: 'Hinweis ausblenden',
        onDismiss: _nothing,
      ),
      const ArcaneSheet(
        isOpen: true,
        title: 'Filter',
        closeLabel: 'Schließen',
        onClose: _nothing,
        child: Text('Inside'),
      ),
      const ArcaneCommand(
        isOpen: true,
        groups: <CommandGroup>[
          CommandGroup(items: <CommandItem>[CommandItem(label: 'Open')]),
        ],
        searchLabel: 'Befehle suchen',
        closeLabel: 'Fenster schließen',
        hints: ('↑ ↓ Bewegen', 'Enter Wählen', 'Esc Zu'),
        onClose: _nothing,
      ),
    ]).show();
    final Set<String?> names = <String?>{
      for (final web.HTMLElement named in all('[aria-label]'))
        named.getAttribute('aria-label'),
    };
    expect(
      names,
      containsAll(<String>[
        'Meldung ausblenden',
        'Hinweis ausblenden',
        'Schließen',
      ]),
    );
    final String words = web.document.body!.textContent!;
    expect(words, contains('Befehle suchen'));
    expect(words, contains('Bewegen'));
    for (final String english in <String>['Dismiss', 'Close', 'Move']) {
      expect(names.join(' '), isNot(contains(english)));
      expect(words, isNot(contains(english)));
    }
  });
}
