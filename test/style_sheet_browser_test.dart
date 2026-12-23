@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr/client.dart' show ClientAppBinding;
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/skins.dart';

final List<Skin> _light = [
  for (final Skin skin in skins)
    if (skin.name.endsWith('light')) skin,
];

/// High contrast takes the plain look and keeps the metrics of the family.
final List<Skin> _plain = [
  for (final Skin skin in _light)
    (
      name: '${skin.name} in high contrast',
      family: skin.family,
      theme: skin.theme.preferences(highContrast: true),
    ),
];

void _nothing([Object? _, Object? _]) {}

/// Puts a widget on the screen in place of the last one.
late void Function(a.Widget) _show;

Future<void> _open(ClientTester tester) async {
  tester.pumpComponent(const ArcaneApp(child: _Screen()));
  await pumpEventQueue();
}

List<web.HTMLElement> _all(String selector) {
  final web.NodeList found = web.document.querySelectorAll(selector);
  return [
    for (int i = 0; i < found.length; i++) found.item(i)! as web.HTMLElement,
  ];
}

/// The faces and the rules, which come first in the outermost theme.
List<web.HTMLStyleElement> _shared() => [
  for (final web.HTMLElement style in _all('.arcane-ui > style').take(2))
    style as web.HTMLStyleElement,
];

/// The rules of a sheet by their text, with the selectors of each. The rules
/// in a condition stand on their own.
Map<String, String?> _rules(web.CSSRuleList list, [String condition = '']) {
  final Map<String, String?> rules = {};
  for (int i = 0; i < list.length; i++) {
    final web.CSSRule rule = list.item(i)!;
    if (rule.isA<web.CSSStyleRule>()) {
      rules['$condition${rule.cssText}'] =
          (rule as web.CSSStyleRule).selectorText;
    } else if (rule.isA<web.CSSConditionRule>()) {
      final web.CSSConditionRule group = rule as web.CSSConditionRule;
      rules.addAll(_rules(group.cssRules, '$condition${group.conditionText} '));
    } else {
      rules['$condition${rule.cssText}'] = null;
    }
  }
  return rules;
}

Map<String, String?> _sheet() => _rules(_shared().last.sheet!.cssRules);

final RegExp _excluded = RegExp(
  r':not\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\)',
);

final RegExp _named = RegExp(
  r'="(' + _light.map((skin) => skin.family).join('|') + r')"\]',
);

/// The families that a rule in the sheet holds to.
Set<String> _families() => {
  for (final String selectors in _sheet().values.nonNulls)
    if (!selectors.contains(','))
      ?_named.firstMatch(selectors.replaceAll(_excluded, ''))?[1],
};

/// [selectors] without what depends on a pointer, a focus or a state, so that
/// they find every element the rule could ever match.
String _anyState(String selectors) => selectors
    .replaceAll(_excluded, '')
    .replaceAll(RegExp(r'::[\w-]+(?:\([^()]*\))?'), '')
    .replaceAll(
      RegExp(
        r':(?:hover|active|focus(?:-visible|-within)?|autofill|disabled|enabled'
        r'|checked|indeterminate|placeholder-shown|read-only|open|modal'
        r'|popover-open|horizontal|vertical|decrement|increment|start|end'
        r'|dir\(\w+\))(?![\w-])',
      ),
      ':where(*)',
    )
    .replaceAllMapped(
      RegExp(r'(^|[>+~(,]\s*)(?=$|[,)])'),
      (match) => '${match[1]}*',
    );

/// Parts of every kind that carry a mark of their family.
a.Widget _parts() => a.Collection(
  children: [
    for (final a.ButtonVariant variant in a.ButtonVariant.values)
      a.Button(label: 'Open', variant: variant, onPressed: _nothing),
    a.ButtonGroup(
      children: [
        for (final String label in ['List', 'Grid'])
          a.Button(label: label, onPressed: _nothing),
      ],
    ),
    a.ArcaneToggleButton(value: true, label: 'Marked', onChanged: _nothing),
    const a.TextInput(label: 'Title', onChanged: _nothing),
    const a.TextInput(
      label: 'Search',
      type: a.TextInputType.search,
      error: 'Nothing found',
      onChanged: _nothing,
    ),
    const a.TextArea(label: 'Notes', onChanged: _nothing),
    const a.Checkbox(label: 'Read', value: true, onChanged: _nothing),
    const a.ArcaneToggleSwitch(
      label: 'Reminders',
      value: true,
      onChanged: _nothing,
    ),
    const a.ArcaneRadioGroup<String>(
      label: 'Format',
      value: 'print',
      options: [
        a.RadioOption(value: 'print', label: 'Print'),
        a.RadioOption(value: 'audio', label: 'Audio'),
      ],
      onChanged: _nothing,
    ),
    a.ArcaneSelect(
      label: 'Shelf',
      value: 'essays',
      options: const [
        a.ArcaneSelectOption(value: 'essays', label: 'Essays'),
        a.ArcaneSelectOption(value: 'poems', label: 'Poems'),
      ],
      onChanged: _nothing,
    ),
    const a.ArcaneSlider(
      label: 'Text size',
      value: 4,
      max: 10,
      onChanged: _nothing,
    ),
    a.ArcaneCalendar(
      month: DateTime(2026, 5),
      selected: DateTime(2026, 5, 12),
      onSelect: _nothing,
    ),
    const a.ArcaneTabBar(
      selectedIndex: 0,
      onChanged: _nothing,
      tabs: [
        a.ArcaneTabBarItem(label: 'Contents'),
        a.ArcaneTabBarItem(label: 'Notes'),
      ],
    ),
    const a.ArcaneBreadcrumbs(
      items: [
        a.BreadcrumbItem(label: 'Shelves', href: '/shelves'),
        a.BreadcrumbItem(label: 'Walden'),
      ],
    ),
    const a.ArcanePagination(
      currentPage: 2,
      totalPages: 9,
      onPageChange: _nothing,
    ),
    const a.ArcaneAlert.info(message: 'Chapter two is saved.'),
    const a.Card(child: a.Text('Walden')),
    const a.AsciiFrame(child: a.Text('Walden')),
    const a.ArcaneStatusBadge.info('New'),
    const a.ArcaneAvatar(initials: 'HT'),
    const a.ArcaneProgressBar(value: .4, label: 'Read'),
    const a.ArcaneSeparator.withLabel(label: 'Part two'),
    a.ArcanePopover(
      trigger: const a.Button(label: 'Page width', onPressed: _nothing),
      content: const a.Text('Narrow'),
      isOpen: true,
      onOpenChange: _nothing,
    ),
  ],
);

void main() {
  testClient('leaves out only rules that no part can match', (tester) async {
    await _open(tester);
    _show(
      a.Collection(
        children: [
          for (final Skin skin in _light)
            a.Theme(data: skin.theme, child: const a.Text('Library')),
        ],
      ),
    );
    await pumpEventQueue();
    final Map<String, String?> whole = _sheet();
    for (final Skin skin in [..._light, ..._plain]) {
      _show(a.Theme(data: skin.theme, child: _parts()));
      await pumpEventQueue();
      final Map<String, String?> kept = _sheet();
      expect(whole.keys, containsAll(kept.keys), reason: skin.name);
      expect(kept.length, lessThan(whole.length * .6), reason: skin.name);
      for (final MapEntry(key: rule, value: selectors) in whole.entries) {
        if (kept.containsKey(rule)) continue;
        expect(selectors, isNotNull, reason: '${skin.name}: $rule');
        expect(
          web.document.querySelector(_anyState(selectors!))?.outerHTML,
          isNull,
          reason: '${skin.name}: $rule',
        );
      }
    }
  });

  testClient('changes the rules before the page paints', (tester) async {
    int frames = 0;
    void count(JSNumber _) => frames++;
    await _open(tester);
    _show(a.Theme(data: _light.last.theme, child: _parts()));
    for (final Skin skin in skins) {
      await pumpEventQueue();
      final web.Element root = web.document.querySelector('.arcane-ui')!;
      frames = 0;
      web.window.requestAnimationFrame(count.toJS);
      _show(a.Theme(data: skin.theme, child: _parts()));
      while (!root.getAttribute('data-page-bar')!.startsWith(skin.family)) {
        await Future<void>.microtask(() {});
      }
      expect(_families(), {skin.family}, reason: skin.name);
      expect(frames, 0, reason: skin.name);
    }
  });

  testClient('keeps the faces and the rules of a mode', (tester) async {
    await _open(tester);
    _show(a.Theme(data: skins.first.theme, child: _parts()));
    await pumpEventQueue();
    final [web.HTMLStyleElement faces, web.HTMLStyleElement rules] = _shared();
    final web.CSSStyleSheet loaded = faces.sheet!;
    final web.CSSStyleSheet read = rules.sheet!;
    expect(loaded.cssRules.item(0)!.isA<web.CSSFontFaceRule>(), isTrue);
    _show(a.Theme(data: skins[1].theme, child: _parts()));
    await pumpEventQueue();
    expect(_shared(), [faces, rules]);
    expect(rules.sheet, same(read));
    _show(a.Theme(data: _light.last.theme, child: _parts()));
    await pumpEventQueue();
    expect(_shared(), [faces, rules]);
    expect(rules.sheet, isNot(same(read)));
    expect(faces.sheet, same(loaded));
  });

  testClient('takes over the sheets of a server page', (tester) async {
    final a.Widget page = a.Theme(
      data: a.ArcaneTheme.neon,
      child: a.Collection(
        children: [
          _parts(),
          const a.Theme(data: a.ArcaneTheme.win95, child: a.Text('Preview')),
        ],
      ),
    );
    await _open(tester);
    _show(page);
    await pumpEventQueue();
    final String sent = web.document.body!.innerHTML.toString();
    tester.binding.detachRootComponent();
    web.document.body!.innerHTML = sent.toJS;
    final List<web.CSSStyleSheet> sheets = [
      for (final web.HTMLStyleElement style in _shared()) style.sheet!,
    ];
    final web.HTMLElement field = _all('input').first..focus();
    tester.pumpComponent(ArcaneApp(child: page));
    await pumpEventQueue();
    expect(web.document.activeElement, field);
    expect(_families(), {'neon', 'win95'});
    expect([for (final style in _shared()) style.sheet!], sheets);
  });

  testClient('apps on one page keep their rules in one order', (tester) async {
    web.document.body!.innerHTML = '<div id="a"></div><div id="b"></div>'.toJS;
    const a.Widget text = a.Text('Library');
    final ClientAppBinding other = ClientAppBinding()
      ..attachRootComponent(
        const ArcaneApp(
          child: a.Theme(data: a.ArcaneTheme.shadcn, child: text),
        ),
        attachTo: '#a',
      );
    addTearDown(other.detachRootComponent);
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Theme(data: a.ArcaneTheme.win95, child: text),
      ),
      attachTo: '#b',
    );
    await pumpEventQueue();
    final List<web.HTMLElement> sheets = _all('.arcane-ui > :nth-child(2)');
    expect(sheets, hasLength(2));
    expect(sheets.first.textContent, sheets.last.textContent);
    expect(_families(), {'shadcn', 'win95'});
  });

  testClient('drops the rules of a family with its last theme', (tester) async {
    Future<Set<String>> shown(List<a.ArcaneTheme> inside) async {
      _show(
        a.Theme(
          data: a.ArcaneTheme.shadcn,
          child: a.Collection(
            children: [
              for (final a.ArcaneTheme theme in inside)
                a.Theme(data: theme, child: const a.Text('Preview')),
            ],
          ),
        ),
      );
      await pumpEventQueue();
      return _families();
    }

    await _open(tester);
    const a.ArcaneTheme win95 = a.ArcaneTheme.win95;
    expect(await shown([win95, win95]), {'shadcn', 'win95'});
    expect(await shown([win95]), {'shadcn', 'win95'});
    expect(await shown([win95, a.ArcaneTheme.neon]), {
      'shadcn',
      'win95',
      'neon',
    });
    expect(await shown([]), {'shadcn'});
  });
}

class _Screen extends a.StatefulWidget {
  const _Screen();

  @override
  a.State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends a.State<_Screen> {
  a.Widget shown = const a.Text('Library');

  @override
  void initState() {
    super.initState();
    _show = (a.Widget next) => setState(() => shown = next);
  }

  @override
  a.Widget build(a.BuildContext context) => shown;
}
