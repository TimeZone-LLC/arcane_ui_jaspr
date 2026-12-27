part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Every rule of the adapter, in the order the cascade reads them.
final List<_SheetRule> _sheetRules = _parseRules(
  [
    _css,
    _nativeCss,
    _asciiFrameCss,
    _asciiStateCss,
    _interactionCss,
    _pixelCss,
    _choiceCss,
    _commandCss,
    _meterCss,
    _sliderCss,
    _calendarCss,
    _sidebarCss,
    _cardCss,
    _cardCarouselCss,
    _paginationCss,
    _disclosureCss,
    _menubarCss,
    _innerFocusCss,
    _dialogCss,
    _floatingCss,
    _menuSkinCss,
    _arcaneCss,
    _classicMenuCss,
    _printMenuCss,
    _toggleCss,
    _tabCss,
    _fieldCss,
    _selectPopupCss,
    _comboboxCss,
    _datePopupCss,
    _screenCss,
    _dataTableCss,
    _studioCss,
    _neubrutalismCss,
    _minimalismCss,
    _knowledgeBaseCss,
    _neonCss,
    _comicCss,
    _comicFieldCss,
    _comicStateCss,
    _trailCss,
  ].join('\n').replaceAll(RegExp(r'/\*[^]*?\*/'), ''),
);

/// A set of families has one bit for each.
int _familyBit(a.ButtonStyleId family) => 1 << family.index;

final int _anyFamily = (1 << a.ButtonStyleId.values.length) - 1;

final Map<String, a.ButtonStyleId> _familyNames = a.ButtonStyleId.values
    .asNameMap();

/// Attributes and classes that only one family draws.
const Map<String, a.ButtonStyleId> _familyParts = {
  'au-terminal-field': a.ButtonStyleId.ascii,
  'data-ascii-frame': a.ButtonStyleId.ascii,
  'data-ascii-label': a.ButtonStyleId.ascii,
  'data-opens': a.ButtonStyleId.ascii,
  'data-win95-arrow': a.ButtonStyleId.win95,
  'data-win95-more': a.ButtonStyleId.win95,
  'data-well-clear': a.ButtonStyleId.win95,
  'data-pen-mark': a.ButtonStyleId.knowledgeBase,
  'data-minimal-indicator': a.ButtonStyleId.minimalism,
  'data-switch': a.ButtonStyleId.studio,
};

final class _SheetRule {
  final String css;

  /// The rules inside a condition such as `@media`, whose head is [css].
  final List<_SheetRule>? body;

  /// The families whose themes can hold an element that this rule matches.
  final int families;
  const _SheetRule(this.css, this.families, [this.body]);

  void write(StringSink sheet, int wanted) {
    if (families & wanted == 0) return;
    final List<_SheetRule>? body = this.body;
    if (body == null) {
      sheet.writeln(css);
      return;
    }
    sheet.writeln('$css{');
    for (final _SheetRule rule in body) {
      rule.write(sheet, wanted);
    }
    sheet.writeln('}');
  }
}

List<_SheetRule> _parseRules(String css) {
  final List<_SheetRule> rules = [];
  int start = 0;
  int open = css.indexOf('{');
  while (open >= 0) {
    int end = css.indexOf('}', open);
    int next = css.indexOf('{', open + 1);
    while (next >= 0 && next < end) {
      end = css.indexOf('}', end + 1);
      next = css.indexOf('{', next + 1);
    }
    final String head = css.substring(start, open).trim();
    if (head.startsWith('@') && head.startsWith(_condition)) {
      final List<_SheetRule> body = _parseRules(css.substring(open + 1, end));
      rules.add(
        _SheetRule(
          head,
          body.fold(0, (all, rule) => all | rule.families),
          body,
        ),
      );
    } else {
      rules.add(
        _SheetRule(
          css.substring(start, end + 1).trim(),
          head.startsWith('@') ? _anyFamily : _familiesOf(head),
        ),
      );
    }
    start = end + 1;
    open = next;
  }
  return rules;
}

final RegExp _condition = RegExp('@(?:media|supports|container)');

final RegExp _anyMark = RegExp(
  '["=](?:${_familyNames.keys.join('|')})|${_familyParts.keys.join('|')}',
);

final RegExp _selectorParts = RegExp(
  r'''\[([\w-]+)(?:\^?=["']?([\w-]+))?[^\]]*\]|\.([\w-]+)|:([\w-]+)\(|[(),]''',
);

/// The families in which a selector list can match. `[data-field=neon]` holds
/// it to one, and what `:not()` excludes does not count.
int _familiesOf(String selectors) {
  if (!selectors.contains(_anyMark)) return _anyFamily;
  // One entry for each open parenthesis: its name, the families of the
  // alternatives read so far, and those of the one being read.
  final List<(String, int, int)> open = [('', 0, _anyFamily)];
  for (final RegExpMatch part in _selectorParts.allMatches(selectors)) {
    final (String name, int read, int here) = open.removeLast();
    if (part[4] case final String pseudo?) {
      open.addAll([(name, read, here), (pseudo, 0, _anyFamily)]);
    } else if (part[0] == '(') {
      open.addAll([(name, read, here), ('', 0, _anyFamily)]);
    } else if (part[0] == ',') {
      open.add((name, read | here, _anyFamily));
    } else if (part[0] == ')') {
      final (String outer, int before, int around) = open.removeLast();
      final bool holds = name == 'is' || name == 'where' || name == 'has';
      open.add((outer, before, holds ? around & (read | here) : around));
    } else {
      final a.ButtonStyleId? family =
          _familyNames[part[2]] ?? _familyParts[part[1] ?? part[3]];
      open.add((name, read, family == null ? here : here & _familyBit(family)));
    }
  }
  final (_, int read, int here) = open.single;
  return read | here;
}

final Map<int, String> _sheets = {};

String _sheetFor(int families) => _sheets[families] ??= () {
  final StringBuffer sheet = StringBuffer();
  for (final _SheetRule rule in _sheetRules) {
    rule.write(sheet, families);
  }
  return sheet.toString();
}();

/// The families of the themes on a page. Its apps share the count, since the
/// rules of two sheets only keep their order when both hold the same ones.
final class _Families {
  static final _Families _browser = _Families();
  static final Expando<_Families> _requests = Expando<_Families>();

  static _Families of(h.BuildContext context) =>
      h.kIsWeb ? _browser : _requests[context.binding] ??= _Families();

  final List<a.ButtonStyleId> _themes = [];
  final Set<_Styles> _apps = {};
  int present = 0;

  void change(a.ButtonStyleId? from, a.ButtonStyleId? to) {
    if (to != null) _themes.add(to);
    _themes.remove(from);
    final int families = _themes.fold(
      0,
      (all, family) => all | _familyBit(family),
    );
    if (families == present) return;
    present = families;
    for (final _Styles app in _apps) {
      app.refresh();
    }
  }
}

/// The sheets of one app. They stand in its first outermost theme, and serve
/// every other theme on the page.
final class _Styles {
  final _Families families;

  /// Whether the first build of the app still counts its themes. Until then
  /// the page keeps the sheets that a server sent.
  bool _counting;

  final List<_ThemeRootState> _roots = [];
  final List<_StyleTextElement> _texts = [];

  _Styles(this.families, {bool counting = false}) : _counting = counting {
    families._apps.add(this);
  }

  void settle() {
    _counting = false;
    refresh();
  }

  /// Runs while a theme is built, so neither a paint nor a measurement falls
  /// between the new markup and its rules.
  void refresh() {
    if (_counting) return;
    for (final _StyleTextElement text in _texts) {
      text.refresh();
    }
  }

  void dispose() => families._apps.remove(this);
}

/// The server indents a style element unless it starts with a line of its own.
/// The browser app writes that line too, and so finds its own text in the page.
const String _lead = h.kIsWeb ? '\n' : '';

class _StyleText extends h.Component {
  final _ThemeRootState root;

  /// The faces stand apart, since a browser loads them again with their sheet.
  final bool faces;
  const _StyleText(this.root, {required this.faces});

  String get css {
    final _Styles styles = root.styles;
    if (styles._roots.first != root) return '';
    return '$_lead${faces ? _fontCss : _sheetFor(styles.families.present)}';
  }

  @override
  h.Element createElement() => _StyleTextElement(this);
}

class _StyleTextElement extends h.LeafRenderObjectElement {
  _StyleTextElement(_StyleText super.component);

  @override
  _StyleText get component => super.component as _StyleText;

  @override
  h.RenderObject createRenderObject() {
    final _Styles styles = component.root.styles;
    styles._texts.add(this);
    final h.RenderObject parent = parentRenderObjectElement!.renderObject;
    return parent is h.RawableRenderObject
        ? parent.createChildRenderText(component.css, true)
        : parent.createChildRenderText(
            styles._counting ? parent.node?.textContent ?? '' : component.css,
          );
  }

  void refresh() => updateRenderObject(renderObject);

  @override
  void unmount() {
    component.root.styles._texts.remove(this);
    super.unmount();
  }

  @override
  void updateRenderObject(h.RenderObject renderObject) {
    if (renderObject is h.RawableRenderText) {
      renderObject.update(component.css, true);
    } else {
      (renderObject as h.RenderText).update(component.css);
    }
  }
}

class _StyleScope extends h.InheritedComponent {
  final _Styles styles;
  const _StyleScope(this.styles, {required super.child});

  @override
  bool updateShouldNotify(_StyleScope oldComponent) =>
      styles != oldComponent.styles;
}

/// Builds the element of a theme around the sheets it brings. The outermost
/// theme also brings [page], which only a theme that fills the page can use.
class _ThemeRoot extends h.StatefulComponent {
  final a.ButtonStyleId family;
  final String page;
  final h.Component Function(List<h.Component> sheets, a.ArcaneTheme? around)
  element;
  const _ThemeRoot(this.family, this.page, this.element);

  @override
  h.State<_ThemeRoot> createState() => _ThemeRootState();
}

class _ThemeRootState extends h.State<_ThemeRoot> {
  /// The theme of the page, where this one is for a part of it.
  a.ArcaneTheme? get around => switch (h.InheritedModel.inheritFrom<HostScope>(
    context,
    aspect: a.Theme,
  )?.value) {
    a.Theme(:final a.ArcaneTheme data) => data,
    _ => null,
  };
  late final bool nested = around != null;
  late final _Styles? shared = context
      .dependOnInheritedComponentOfExactType<_StyleScope>()
      ?.styles;
  late final _Styles styles = shared ?? _Styles(_Families.of(context));

  @override
  void initState() {
    super.initState();
    if (!nested) styles._roots.add(this);
    styles.families.change(null, component.family);
  }

  @override
  void didUpdateComponent(_ThemeRoot oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (component.family == oldComponent.family) return;
    styles.families.change(oldComponent.family, component.family);
    final a.VoidCallback regain = browser.holdFocus();
    context.binding.addPostFrameCallback(regain);
  }

  @override
  void dispose() {
    if (styles._roots.remove(this)) styles.refresh();
    styles.families.change(component.family, null);
    if (shared == null) styles.dispose();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) => component.element([
    if (!nested) ...[
      for (final bool faces in const [true, false])
        _el(
          'style',
          children: [
            if (!h.kIsWeb) const h.Component.text('\n'),
            _StyleText(this, faces: faces),
          ],
        ),
      _styleSheet(component.page),
    ],
  ], around);
}
