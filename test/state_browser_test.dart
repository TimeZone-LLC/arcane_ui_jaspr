@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr/jaspr.dart' as h;
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/skins.dart';

void _nothing([Object? _, Object? _]) {}

web.HTMLElement _one(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

Future<void> _settled() async {
  for (int frame = 0; frame < 2; frame++) {
    final Completer<void> drawn = Completer<void>();
    web.window.requestAnimationFrame(((JSNumber _) => drawn.complete()).toJS);
    await drawn.future;
  }
  await pumpEventQueue();
}

/// Draws its child again when the test changes [step].
class _Steps extends a.StatefulWidget {
  final a.Widget Function(int step) child;
  const _Steps(this.child);

  @override
  a.State<_Steps> createState() => _StepsState();
}

class _StepsState extends a.State<_Steps> {
  static late _StepsState latest;
  int step = 0;

  Future<void> next() async {
    setState(() => step++);
    await _settled();
  }

  @override
  void initState() {
    super.initState();
    latest = this;
  }

  @override
  a.Widget build(a.BuildContext context) => widget.child(step);
}

/// Counts its builds and shows the brightness it reads.
class _Reader extends a.StatelessWidget {
  static int builds = 0;
  const _Reader();

  @override
  a.Widget build(a.BuildContext context) {
    builds++;
    return a.Text(context.brightnessClass);
  }
}

class _FullButton extends a.StatelessWidget {
  const _FullButton();

  @override
  a.Widget build(a.BuildContext context) =>
      const a.Button(label: 'Walden', fullWidth: true, onPressed: _nothing);
}

a.Widget _sidebar(bool folded) => a.ArcaneSidebar.controlled(
  isCollapsed: folded,
  onToggleCollapse: _nothing,
  children: const [
    a.ArcaneSidebarGroup(
      label: 'Fiction',
      children: [a.ArcaneSidebarItem(label: 'Emma', onTap: _nothing)],
    ),
    a.ArcaneSidebarSection(
      label: 'Essays',
      children: [
        a.ArcaneSidebarItem(label: 'Walden', href: '/walden'),
        a.ArcaneSidebarSubMenu(
          label: 'Letters',
          children: [a.ArcaneSidebarItem(label: 'Seneca', onTap: _nothing)],
        ),
      ],
    ),
  ],
);

Future<_StepsState> _steps(
  ClientTester tester,
  a.Widget Function(int step) child, {
  a.ArcaneTheme? theme,
}) async {
  tester.pumpComponent(
    ArcaneApp(
      child: a.Theme(data: theme ?? skins.first.theme, child: _Steps(child)),
    ),
  );
  await _settled();
  return _StepsState.latest;
}

void main() {
  const a.TextInput notes = a.TextInput(label: 'Notes', onChanged: _nothing);

  Future<void> holds(
    ClientTester tester,
    a.Widget Function(List<a.Widget> children) parent,
    List<a.Widget> more,
  ) async {
    final _StepsState steps = await _steps(
      tester,
      (int step) => parent([if (step == 1) ...more, notes]),
    );
    final web.HTMLInputElement field = _one('input') as web.HTMLInputElement;
    field.focus();
    field.value = 'Chapter two';
    field.setSelectionRange(7, 7);
    for (int step = 0; step < 2; step++) {
      await steps.next();
      expect(web.document.querySelector('input'), same(field));
      expect(field.value, 'Chapter two');
      expect(web.document.activeElement, same(field));
      expect(field.selectionStart, 7);
    }
  }

  for (final (String count, List<a.Widget> more) in [
    ('one widget', const [a.Text('Saved')]),
    ('two widgets', const [a.Text('Saved'), a.Button(label: 'Undo')]),
  ]) {
    testClient(
      'keeps typed text and focus with $count added before the field',
      (tester) async {
        await holds(
          tester,
          (List<a.Widget> children) => a.Collection(
            children: [const a.Text.pageTitle('Walden'), ...children],
          ),
          more,
        );
      },
    );
  }

  testClient('keeps typed text and focus with a layer added below the field', (
    tester,
  ) async {
    await holds(
      tester,
      (List<a.Widget> children) => a.Stack(children: children),
      const [a.Text('Saved')],
    );
  });

  for (final Skin skin in skins) {
    if (!skin.name.endsWith('light')) continue;
    for (final (String part, a.Widget Function(bool more) input) in [
      (
        'prefix',
        (bool more) => a.TextInput(
          label: 'Notes',
          prefix: more ? a.ArcaneIcon.search() : null,
          onChanged: _nothing,
        ),
      ),
      (
        'suffix',
        (bool more) => a.TextInput(
          label: 'Notes',
          suffix: more ? a.ArcaneIcon.check() : null,
          onChanged: _nothing,
        ),
      ),
      (
        'label',
        (bool more) =>
            a.TextInput(label: more ? 'Notes' : null, onChanged: _nothing),
      ),
      (
        'label over lines',
        (bool more) =>
            a.TextArea(label: more ? 'Notes' : null, onChanged: _nothing),
      ),
    ]) {
      testClient(
        '${skin.name} keeps the editor while its $part comes and goes',
        (tester) async {
          final _StepsState steps = await _steps(
            tester,
            (int step) => input(step == 1),
            theme: skin.theme,
          );
          final web.HTMLElement editor = _one('input,textarea')..focus();
          for (int step = 0; step < 2; step++) {
            await steps.next();
            expect(_one('input,textarea'), same(editor));
            expect(web.document.activeElement, same(editor));
          }
        },
      );
    }
  }

  testClient('a theme provider rebuilds its readers only for a new setting', (
    tester,
  ) async {
    _Reader.builds = 0;
    final _StepsState steps = await _steps(
      tester,
      (int step) => a.ArcaneThemeProvider(
        theme: a.ArcaneTheme.studio,
        brightness: step < 2 ? a.Brightness.dark : a.Brightness.light,
        child: const _Reader(),
      ),
    );
    final int first = _Reader.builds;
    await steps.next();
    expect(_Reader.builds, first);
    expect(web.document.body!.textContent, contains('dark'));
    await steps.next();
    expect(_Reader.builds, first + 1);
    expect(web.document.body!.textContent, contains('light'));
  });

  testClient('a hint leaves the width of its child alone', (tester) async {
    const a.Text title = a.Text('Walden');
    const a.Row row = a.Row(children: [a.Expanded(child: title)]);
    const Map<String, a.Widget> wide = {
      'row': row,
      'row in a box': a.Container(color: a.Color(0xffff0000), child: row),
      'band': a.Container(color: a.Color(0xffff0000), height: 18),
      'collection': a.Collection(children: [title]),
      'progress': a.ArcaneProgressBar(value: .4, label: 'Import'),
      'field': notes,
      'full card': a.Card(
        variant: a.CardVariant.ghost,
        fillWidth: true,
        onTap: _nothing,
        child: title,
      ),
      'full link': a.Card(fillWidth: true, href: '/walden', child: title),
      'full button of a widget': _FullButton(),
    };
    final Map<String, a.Widget> narrow = {
      'words': title,
      'short row': const a.Row(
        mainAxisSize: a.MainAxisSize.min,
        children: [title],
      ),
      'padded words': const a.Padding(
        padding: a.EdgeInsets.all(4),
        child: title,
      ),
      'fixed box': const a.SizedBox(width: 90, child: row),
      'badge': const a.ArcaneStatusBadge(label: 'New'),
      'avatar': const a.ArcaneAvatar(initials: 'HT'),
      'card': const a.Card(onTap: _nothing, child: title),
      'checkbox': const a.Checkbox(
        label: 'Read',
        value: false,
        onChanged: _nothing,
      ),
      'icon': a.IconButton(icon: a.ArcaneIcon.x(), onPressed: _nothing),
    };
    await _steps(
      tester,
      (int _) => a.SizedBox(
        width: 400,
        child: a.Collection(
          children: [
            for (final a.Widget child in [...wide.values, ...narrow.values])
              a.Tooltip(message: 'By Thoreau', child: child),
          ],
        ),
      ),
    );
    final web.HTMLCollection hints = _one('[aria-description]')
        .parentElement!
        .parentElement!
        .children;
    for (final (int index, String name) in [
      ...wide.keys,
      ...narrow.keys,
    ].indexed) {
      expect(
        hints.item(index)!.getBoundingClientRect().width,
        index < wide.length ? 400 : lessThan(120),
        reason: name,
      );
    }
  });

  testClient('describes a control before its hint opens', (tester) async {
    const String words = 'Eighteen chapters';
    final Map<String, a.Widget> children = {
      'button': const a.Button(label: 'Walden', onPressed: _nothing),
      'icon': a.IconButton(
        icon: a.ArcaneIcon.book(),
        semanticLabel: 'Walden',
        onPressed: _nothing,
      ),
      'words': const a.Text('Walden'),
    };
    await _steps(
      tester,
      (int step) => a.Collection(
        children: [
          for (final a.Widget child in children.values)
            a.Tooltip(message: words, child: child),
          a.NavigationAction(
            tooltip: step == 0 ? words : 'Walden',
            button: const a.Button(label: 'Walden', onPressed: _nothing),
          ),
        ],
      ),
    );
    expect(web.document.querySelector('[role=tooltip]'), isNull);
    final web.NodeList stops = web.document.querySelectorAll(
      'button,[tabindex="0"]',
    );
    expect(stops.length, children.length + 1);
    for (int i = 0; i < stops.length; i++) {
      final web.HTMLElement stop = stops.item(i)! as web.HTMLElement;
      expect(stop.getAttribute('aria-description'), words, reason: '$i');
      expect(stop.getAttribute('aria-describedby'), isNull, reason: '$i');
      stop.focus();
      await _settled();
      expect(
        stop.getAttribute('aria-describedby'),
        _one('[role=tooltip]').id,
        reason: '$i',
      );
    }
    // A hint that repeats the name of its control adds nothing to it.
    await _StepsState.latest.next();
    final web.Element last = web.document.activeElement!;
    expect(last.textContent, 'Walden');
    expect(_one('[role=tooltip]').textContent, 'Walden');
    expect(last.hasAttribute('aria-description'), isFalse);
    expect(last.hasAttribute('aria-describedby'), isFalse);
  });

  testClient('an expanded builder measures what its column leaves', (
    tester,
  ) async {
    double height = 0, text = 0;
    final _StepsState steps = await _steps(
      tester,
      (int step) => a.Container(
        height: 300,
        child: a.Column(
          children: [
            a.SizedBox(height: step == 0 ? 40 : 90, width: 10),
            a.Expanded(
              child: a.LayoutBuilder(
                builder: (a.BuildContext _, a.BoxConstraints bounds) {
                  height = bounds.maxHeight;
                  text = bounds.textScale;
                  return const a.SizedBox(height: 900, width: 10);
                },
              ),
            ),
          ],
        ),
      ),
    );
    expect(height, 260);
    await steps.next();
    expect(height, 210);

    final web.HTMLElement page =
        web.document.documentElement! as web.HTMLElement;
    addTearDown(() => page.style.fontSize = '');
    page.style.fontSize = '200%';
    await _settled();
    await _settled();
    expect((height, text), (210, 2));
  });

  testClient('a builder settles where a scrollbar would come and go', (
    tester,
  ) async {
    final web.Element bars = web.document.createElement('style')
      ..textContent = '[style*="height: 200px"]{overflow-y:auto!important}';
    web.document.head!.append(bars);
    addTearDown(() => bars.remove());
    double width = 0;
    int builds = 0;
    final _StepsState steps = await _steps(
      tester,
      (int step) => a.Container(
        width: step == 0 ? 320 : 200,
        height: 200,
        // The full width needs a scrollbar, the width beside one needs none.
        child: a.LayoutBuilder(
          builder: (a.BuildContext _, a.BoxConstraints bounds) {
            builds++;
            width = bounds.maxWidth;
            return a.SizedBox(height: width < 320 ? 100 : 400, width: 10);
          },
        ),
      ),
    );
    await _settled();
    await _settled();
    final int settled = builds;
    await _settled();
    await _settled();
    expect(builds, settled);
    expect(width, inExclusiveRange(300, 320));

    await steps.next();
    await _settled();
    expect(width, 200);
  });

  testClient('a row fills the height of its box', (tester) async {
    await _steps(
      tester,
      (int _) => const a.Container(
        height: 100,
        child: a.Row(children: [a.Text('Walden')]),
      ),
    );
    final web.DOMRect box = _one('[style*="height: 100px"]')
        .getBoundingClientRect();
    final web.DOMRect words = _one('[style*="height: 100px"] span')
        .getBoundingClientRect();
    expect(
      (words.top + words.bottom) / 2,
      closeTo((box.top + box.bottom) / 2, 1),
    );
  });

  const Map<String, a.Widget> unnamed = {
    'title': a.TextInput(name: 'title', onChanged: _nothing),
    'notes': a.TextArea(name: 'notes', onChanged: _nothing),
    'remind': a.ArcaneToggleSwitch(
      group: 'remind',
      value: true,
      onChanged: _nothing,
    ),
    'loan': a.Checkbox(
      label: '',
      group: 'loan',
      value: true,
      onChanged: _nothing,
    ),
  };

  testClient('a field without a label is read by its form name', (
    tester,
  ) async {
    await _steps(
      tester,
      (int _) => a.Collection(
        children: [
          ...unnamed.values,
          for (final a.Widget field in unnamed.values)
            a.ArcaneFormField(
              children: [const a.ArcaneFieldLabel('Borrower'), field],
            ),
          const a.TextInput(label: 'Title', name: 'title'),
          const a.Checkbox(label: 'Loan', group: 'loan', value: true),
        ],
      ),
    );
    final web.NodeList fields = web.document.querySelectorAll('input,textarea');
    expect(fields.length, unnamed.length * 2 + 2);
    for (int i = 0; i < fields.length; i++) {
      expect(
        (fields.item(i)! as web.Element).getAttribute('aria-label'),
        unnamed.keys.elementAtOrNull(i),
        reason: '$i',
      );
    }
  });

  for (final a.TextInputType type in const [
    a.TextInputType.text,
    a.TextInputType.password,
  ]) {
    testClient('a ${type.name} field follows its value', (tester) async {
      const List<String> values = ['', 'walden', 'walden', 'emma'];
      final _StepsState steps = await _steps(
        tester,
        (int step) =>
            a.TextInput(type: type, value: values[step], onChanged: _nothing),
      );
      final web.HTMLInputElement field = _one('input') as web.HTMLInputElement;
      for (final String value in values.skip(1)) {
        await steps.next();
        expect(field.isConnected, isTrue);
        expect(field.value, value);
        // An edit that the owner does not take is gone after the next build.
        field.value = '$value pond';
      }
    });
  }

  testClient('a field keeps its value while its words are hidden', (
    tester,
  ) async {
    final _StepsState steps = await _steps(
      tester,
      (int step) => a.TextInput(
        type: step.isEven ? a.TextInputType.password : a.TextInputType.text,
        value: 'walden',
        onChanged: _nothing,
      ),
    );
    final web.HTMLInputElement field = _one('input') as web.HTMLInputElement;
    for (final String kind in ['password', 'text', 'password']) {
      expect(field.type, kind);
      expect(field.value, 'walden');
      await steps.next();
    }
  });

  for (final Skin skin in skins) {
    testClient('sidebar rows keep the focus while it folds in ${skin.name}', (
      tester,
    ) async {
      for (final String name in ['Emma', 'Walden', 'Letters']) {
        tester.pumpComponent(
          ArcaneApp(
            key: h.ValueKey(name),
            child: a.Theme(
              data: skin.theme,
              child: _Steps((int step) => _sidebar(step == 1)),
            ),
          ),
        );
        await _settled();
        final web.Element row = web.document.querySelector(
          'nav [aria-label="$name"],aside [aria-label="$name"]',
        )!;
        (row as web.HTMLElement).focus();
        for (int step = 0; step < 2; step++) {
          await _StepsState.latest.next();
          expect(web.document.activeElement, same(row), reason: name);
        }
      }
    });
  }
}
