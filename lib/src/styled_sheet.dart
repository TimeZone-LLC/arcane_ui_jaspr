part of 'package:arcane_ui_jaspr/src/host.dart';

/// Every class name of a look starts with this, and so finds the bare rules.
const String _boxClass = 'ab-';

/// Stands in the rules of a look for the name that their text gives it.
const String _nameless = '\u0000';

/// The ids in these selectors match nothing. They only rank a bare box over
/// the sheet of a theme, its look over the bare box, the focus look of the
/// page over that, and what follows the focus look of the box over them all.
const String _bareRank = ':not(#_)';
const String _lookRank = ':not(#_#_)';
const String _pageFocusRank = ':not(#_#_#_)';

/// What shows the focus in another way in a theme: a field on the frame around
/// it, and a row by its ground.
const String _themeFocus =
    ':where([data-frame]>input,[data-combo-search]>input,[data-command-search] input,'
    '[role=option],[data-menu-index],[data-command-item])';
const String _focusRank = ':not(#_#_#_#_)';

const String _bareBox = '[class^=$_boxClass]$_bareRank';

/// Takes away what a browser gives a tag. All but the outline of a box in
/// focus, which shows a reader the place of the keyboard.
const List<String> _bareRules = [
  // Boxes without a page show the first of two colors, see [_duoRule].
  ':where(html){--ab-night: ;}',
  '$_bareBox{box-sizing:border-box;margin:0;padding:0;border:0 solid;'
      'border-radius:0;border-spacing:0;background:none;color:inherit;'
      'font:inherit;letter-spacing:inherit;word-spacing:inherit;'
      'text-align:inherit;text-indent:inherit;text-shadow:inherit;'
      'text-transform:inherit;text-rendering:inherit;text-decoration:none;'
      'white-space:inherit;vertical-align:baseline;list-style:none;'
      'cursor:inherit;appearance:none;align-items:normal}',
  ':where(summary,button)$_bareBox{display:block}',
  // The names come from the box with the marker, which may be the list.
  ':where(li)$_bareBox{display:list-item;'
      'list-style:var(--ab-mark,none) outside}',
  ':where(li)$_bareBox::marker{color:var(--ab-mark-ink,inherit)}',
  ':where(a[href])$_bareBox{cursor:pointer}',
  ':where(hr)$_bareBox{overflow:visible}',
  ':where(img)$_bareBox{height:auto}',
  ':where(summary)$_bareBox::-webkit-details-marker{display:none}',
];

/// The same for text fields, on the pages that have one.
const String _bareHint = '$_bareBox::placeholder{color:inherit;opacity:1}';
const List<String> _bareFieldRules = [
  ':where(input)$_bareBox{cursor:text;opacity:1;box-shadow:none}',
  _bareHint,
  // Takes the arrows off a number in Firefox.
  ':where(input[type=number])$_bareBox{appearance:textfield}',
  '$_bareBox::-webkit-inner-spin-button{display:none}',
  '$_bareBox::-webkit-search-decoration{display:none}',
  '$_bareBox:not([data-clears])::-webkit-search-cancel-button{display:none}',
];

/// How much shows at the lower end of a box that fades there.
const String _fadeEnd = '${_boxClass}end';

/// What a property holds until a rule sets it.
const Map<String, String> _untouched = {
  'background-position': '0 0',
  'background-size': 'auto',
  'background-repeat': 'repeat',
  'background-attachment': 'scroll',
  'mask-position': '0 0',
  'mask-size': 'auto',
  'mask-repeat': 'repeat',
  'mask-composite': 'add',
};

/// One way in which a condition holds: the queries around a rule and the
/// states in its selector.
typedef _Case = ({List<String> queries, String states});

String _state(a.BoxState state) => switch (state) {
  a.BoxState.hovered => ':hover',
  a.BoxState.focused => ':focus-visible',
  a.BoxState.focusWithin => ':focus-within',
  a.BoxState.pressed => ':active',
  a.BoxState.disabled => ':is(:disabled,[aria-disabled=true])',
  a.BoxState.open => ':is([open],[aria-expanded=true])',
  a.BoxState.current => '[aria-current]:not([aria-current=false])',
  a.BoxState.selected => '[aria-selected=true]',
  a.BoxState.checked => '[aria-checked=true]',
  a.BoxState.invalid => '[aria-invalid=true]',
};

/// The selector of a condition that only looks at boxes, or null.
String? _states(a.BoxWhen when) {
  switch (when) {
    case a.BoxIs(:final a.BoxState state):
      return _state(state);
    case a.GroupIs(:final String group, :final a.BoxState state):
      return ':is([data-group~=${_quoted(group)}]${_state(state)} *)';
    case a.PartIs(
      :final String group,
      :final a.BoxState state,
      :final String? of,
    ):
      final String part =
          ':has([data-group~=${_quoted(group)}]${_state(state)})';
      return of == null ? part : ':is([data-group~=${_quoted(of)}]$part *)';
    case a.WhenNot(:final a.BoxWhen of):
      final String? states = _states(of);
      return states == null ? null : ':not($states)';
    case a.WhenAll(:final List<a.BoxWhen> of) ||
        a.WhenAny(:final List<a.BoxWhen> of):
      final List<String> parts = of.map(_states).nonNulls.toList();
      if (parts.isEmpty || parts.length < of.length) return null;
      return when is a.WhenAll ? parts.join() : ':is(${parts.join(',')})';
    default:
      return null;
  }
}

/// The media query of a condition that only looks at the window and the
/// device, or null.
String? _media(a.BoxWhen when) {
  switch (when) {
    case a.WindowAtLeast(:final double width):
      return '(min-width:${_dist(width)})';
    case a.WindowAtMost(:final double width):
      return '(max-width:${_dist(width)})';
    case a.DeviceIs(:final a.BoxDevice device):
      return switch (device) {
        a.BoxDevice.reducedMotion => '(prefers-reduced-motion:reduce)',
        a.BoxDevice.reducedTransparency =>
          '(prefers-reduced-transparency:reduce)',
        a.BoxDevice.coarsePointer => '(pointer:coarse)',
        a.BoxDevice.forcedColors => '(forced-colors:active)',
        a.BoxDevice.dark => '(prefers-color-scheme:dark)',
        a.BoxDevice.scriptless => '(scripting:none)',
        a.BoxDevice.print => null,
      };
    case a.WhenNot(:final a.BoxWhen of):
      final String? query = _media(of);
      return query == null ? null : '(not $query)';
    case a.WhenAll(:final List<a.BoxWhen> of) ||
        a.WhenAny(:final List<a.BoxWhen> of):
      final List<String> parts = of.map(_media).nonNulls.toList();
      if (parts.isEmpty || parts.length < of.length) return null;
      if (parts.length == 1) return parts.single;
      return '(${parts.join(when is a.WhenAll ? ' and ' : ' or ')})';
    default:
      return null;
  }
}

String _containerQuery(String name, String query, bool holds) => [
  '@container',
  if (name.isNotEmpty) _word(name),
  if (!holds) 'not',
  query,
].join(' ');

/// Every way in which [when] holds, or in which it does not.
List<_Case> _cases(a.BoxWhen? when, {bool holds = true}) {
  if (when == null) return const [(queries: [], states: '')];
  if (_states(when) case final String states?) {
    return [(queries: const [], states: holds ? states : ':not($states)')];
  }
  if (_media(when) case final String query?) {
    return [
      (queries: ['@media ${holds ? query : '(not $query)'}'], states: ''),
    ];
  }
  switch (when) {
    case a.BoxAtLeast(:final a.Length width, :final String container):
      final String query = '(min-width:${width.css})';
      return [
        (queries: [_containerQuery(container, query, holds)], states: ''),
      ];
    case a.BoxAtMost(:final a.Length width, :final String container):
      final String query = '(max-width:${width.css})';
      return [
        (queries: [_containerQuery(container, query, holds)], states: ''),
      ];
    case a.DeviceIs():
      return [
        (queries: [holds ? '@media print' : '@media not print'], states: ''),
      ];
    case a.WhenNot(:final a.BoxWhen of):
      return _cases(of, holds: !holds);
    case a.WhenAll(:final List<a.BoxWhen> of) ||
        a.WhenAny(:final List<a.BoxWhen> of):
      final Iterable<List<_Case>> parts = of.map(
        (part) => _cases(part, holds: holds),
      );
      if ((when is a.WhenAny) == holds) {
        return parts.expand((cases) => cases).toList();
      }
      return parts.fold(
        _cases(null),
        (all, cases) => [
          for (final _Case one in all)
            for (final _Case other in cases)
              (
                queries: {...one.queries, ...other.queries}.toList(),
                states: one.states + other.states,
              ),
        ],
      );
    default:
      throw StateError('Unknown condition $when');
  }
}

/// Whether a layer is the look of the box for the keyboard focus.
bool _followsFocus(a.BoxWhen? when, {bool holds = true}) => switch (when) {
  a.BoxIs(state: a.BoxState.focused) => holds,
  a.WhenNot(:final a.BoxWhen of) => _followsFocus(of, holds: !holds),
  a.WhenAll(:final List<a.BoxWhen> of) ||
  a.WhenAny(
    :final List<a.BoxWhen> of,
  ) => of.any((part) => _followsFocus(part, holds: holds)),
  _ => false,
};

String _block(Map<String, String> declarations) =>
    '{${[for (final MapEntry(:String key, :String value) in declarations.entries) '$key:$value'].join(';')}}';

/// A short name that a server and a browser both work out of [text].
String _nameOf(String text) {
  int high = 0x811c9d, low = 0x4b9ace;
  // Each product stays below 2^53, where numbers in a browser are exact.
  for (final int unit in text.codeUnits) {
    high = ((high ^ unit) * 0x1000193) & 0xffffff;
    low = ((low ^ unit) * 0x5bd1e95) & 0xffffff;
  }
  return '$_boxClass${(high * 0x1000000 + low).toRadixString(36)}';
}

/// Collects the rules of one look in the order of its layers.
final class _RuleWriter {
  /// The selector of the box, before and after its own look for the focus.
  final String Function(bool focused) selector;

  /// The part of the box that the rules are for, such as `::placeholder`.
  final String part;

  /// The properties that belong to [selector]. Null for all.
  final bool Function(String name)? keeps;

  /// The keyframes in the rules by their name.
  final Map<String, String> frames = {};

  /// Neighbors in the same queries share a block.
  final List<(List<String> queries, List<String> rules)> _blocks = [];
  final Set<String> _set = {};
  bool _focused = false, _fades = false;
  _RuleWriter(this.selector, {this.part = '', this.keeps});

  void add(List<String> queries, String rule) {
    if (_blocks.isEmpty || '${_blocks.last.$1}' != '$queries') {
      _blocks.add((queries, []));
    }
    _blocks.last.$2.add(rule);
  }

  void addLayers(List<a.BoxLayer> layers) {
    for (final (int at, a.BoxLayer layer) in layers.indexed) {
      _addLayer(layer);
      if (layer.style.container == null || layer.style.containsHeight != null) {
        continue;
      }
      // A name brings a type along, so what stood there about the height
      // follows it.
      for (final a.BoxLayer earlier in layers.take(at)) {
        if (earlier.style.containsHeight case final bool tall) {
          _addLayer((
            when: earlier.when,
            style: a.BoxStyle(containsHeight: tall),
          ));
        }
      }
    }
  }

  /// Adds what the layers of a box say about its piece in [part].
  void addPieces(
    List<a.BoxLayer> layers,
    a.BoxPiece? Function(a.BoxStyle style) pieceOf,
  ) {
    final List<(a.BoxWhen?, a.BoxPiece)> pieces = [
      for (final a.BoxLayer layer in layers)
        if (pieceOf(layer.style) case final a.BoxPiece piece)
          (layer.when, piece),
    ];
    final int always = pieces.indexWhere((said) => said.$1 == null);
    bool canBeAlone(int at) => always < 0 || at <= always;
    // Without a content there would be no piece. Where only a condition without
    // a text brings one it is empty, which any other text covers.
    for (final (int at, (a.BoxWhen? asked, a.BoxPiece piece))
        in pieces.indexed) {
      if (at > 0 && piece.text == null && canBeAlone(at)) {
        _addLayer(
          (when: asked, style: const a.BoxStyle()),
          first: const {'content': '""', 'box-sizing': 'border-box'},
        );
      }
    }
    for (final (int at, (a.BoxWhen? asked, a.BoxPiece piece))
        in pieces.indexed) {
      final String? text = piece.text ?? (at == 0 ? '' : null);
      for (final (int inner, a.BoxLayer own) in a.layersOf([
        piece.style,
      ]).indexed) {
        _addLayer(
          (when: _both(asked, own.when), style: own.style),
          first: {
            if (inner == 0 && text != null) ...{
              'content': _sign(text),
              if (canBeAlone(at)) 'box-sizing': 'border-box',
            },
          },
        );
      }
    }
  }

  static a.BoxWhen? _both(a.BoxWhen? one, a.BoxWhen? other) =>
      one != null && other != null ? a.BoxWhen.all([one, other]) : one ?? other;

  void _addLayer(a.BoxLayer layer, {Map<String, String> first = const {}}) {
    _focused = _focused || _followsFocus(layer.when);
    final Map<String, String> declarations = {
      ...first,
      ..._declare(layer.style),
    };
    declarations.removeWhere(
      (name, value) =>
          keeps?.call(name) == false ||
          _untouched[name] == value && !_set.contains(name),
    );
    _set.addAll(declarations.keys);
    for (final _Case one in _cases(layer.when)) {
      _write(
        one.queries,
        selector(_focused) +
            (one.states.isEmpty ? '' : ':where(${one.states})') +
            part,
        declarations,
        layer.style,
      );
    }
  }

  void _write(
    List<String> queries,
    String box,
    Map<String, String> declarations,
    a.BoxStyle style,
  ) {
    final a.BoxAnimation? animation = style.animation;
    final a.EntryRange? entry = animation?.entry;
    final Map<String, String> plain = {
      ...declarations,
      if (_fades && style.scrollFade == null) ..._endFade(style),
      if (animation != null && entry == null)
        'animation': _play(animation)
      else if (entry != null && _set.contains('animation'))
        'animation': 'none',
    };
    if (animation != null) _set.add('animation');
    if (plain.isNotEmpty) add(queries, '$box${_block(plain)}');
    if (animation != null && entry != null) {
      final Map<String, String> along = {
        'animation': _play(animation),
        'animation-timeline': 'view()',
        'animation-range':
            'entry ${_count(entry.start * 100)}% entry ${_count(entry.end * 100)}%',
      };
      add([
        ...queries,
        '@supports (animation-timeline:view())',
      ], '$box${_block(along)}');
    }
    if (style.scrollFade case final a.ScrollFade fade) {
      add(queries, '$box${_block(_fading(fade))}');
      _set.addAll(const ['animation', 'mask-image']);
      _fades = true;
    }
    if (style.scrollbars case final bool shown) {
      add([
        ...queries,
        '@supports not (scrollbar-width:none)',
      ], '$box::-webkit-scrollbar{display:${shown ? 'block' : 'none'}}');
    }
    if (style.fold case final a.BoxFold fold) {
      final String time = _time(fold.duration);
      final String curve = fold.curve.css;
      add(
        [...queries, '@supports (interpolate-size:allow-keywords)'],
        '$box{interpolate-size:allow-keywords}'
        '$box::details-content{block-size:0;overflow:clip;'
        'transition:block-size $time $curve,'
        'content-visibility $time allow-discrete}'
        '$box:where([open])::details-content{block-size:auto}',
      );
    }
  }

  /// What is left of an earlier fade once [style] takes its place.
  static Map<String, String> _endFade(a.BoxStyle style) => {
    if (style.mask == null && style.animation != null) 'mask-image': 'none',
    if (style.mask != null && style.animation == null) 'animation': 'none',
  };

  /// The mask of a box whose lower end fades. How much of it shows there follows
  /// the scroll position of the box, and is all of it where a browser cannot.
  Map<String, String> _fading(a.ScrollFade fade) {
    if (fade.length == 0) {
      return const {'mask-image': 'none', 'animation': 'none'};
    }
    final String body =
        '0%,${_count(fade.until * 100)}%{--$_fadeEnd:0}to{--$_fadeEnd:1}';
    final String name = _nameOf(body);
    frames[_fadeEnd] =
        '@supports (animation-timeline:scroll(self)){@property --$_fadeEnd'
        '{syntax:"<number>";inherits:false;initial-value:1}}';
    frames[name] = '@keyframes $name{$body}';
    return {
      for (final MapEntry(:String key, :String value) in _untouched.entries)
        if (key.startsWith('mask') && _set.contains(key)) key: value,
      'mask-image':
          'linear-gradient(#000 calc(100% - ${_dist(fade.length)}),'
          'rgb(0 0 0/var(--$_fadeEnd,1)))',
      'animation': '$name linear',
      'animation-timeline': 'scroll(self)',
    };
  }

  String _play(a.BoxAnimation animation) {
    if (animation.frames.isEmpty) return 'none';
    final String body = [
      for (final a.BoxFrame frame in animation.frames)
        '${_count(frame.at * 100)}%${_block(_declare(frame.style))}',
    ].join();
    final String name = _nameOf(body);
    frames[name] = '@keyframes $name{$body}';
    return _animation(animation, name);
  }

  /// The rules at the top of a sheet, which a browser takes one by one.
  List<String> get rules => [
    for (final (List<String> queries, List<String> rules) in _blocks)
      if (queries.isEmpty)
        ...rules
      else
        [...queries, rules.join()].join('{') + '}' * queries.length,
  ];
}

/// The rules that a list of styles comes down to, with the class that has them.
final class _Look {
  final String name;
  final List<String> rules;
  final Map<String, String> frames;
  const _Look(this.name, this.rules, this.frames);

  factory _Look.of(List<a.BoxStyle> styles, a.BoxStyle? placeholder) {
    String selector(bool focused) =>
        '.$_nameless${focused ? _focusRank : _lookRank}';
    final List<a.BoxLayer> layers = a.layersOf(styles);
    final List<_RuleWriter> parts = [
      _RuleWriter(selector)..addLayers(layers),
      _RuleWriter(selector, part: '::before')
        ..addPieces(layers, (style) => style.before),
      _RuleWriter(selector, part: '::after')
        ..addPieces(layers, (style) => style.after),
      if (placeholder != null)
        _RuleWriter(selector, part: '::placeholder')
          ..addLayers(a.layersOf([placeholder])),
    ];
    final List<String> rules = [
      for (final _RuleWriter part in parts) ...part.rules,
    ];
    final String name = _nameOf(rules.join());
    return _Look(
      name,
      [for (final String rule in rules) rule.replaceAll(_nameless, name)],
      {for (final _RuleWriter part in parts) ...part.frames},
    );
  }
}

/// The looks by the styles that lead to them. The styles of an app are mostly
/// constants, so each list is worked out once.
final class _LookTree {
  static final _LookTree _root = _LookTree();

  final Expando<_LookTree> _next = Expando<_LookTree>();
  final Expando<_LookTree> _hints = Expando<_LookTree>();
  _Look? _look;

  static _Look of(List<a.BoxStyle> styles, a.BoxStyle? placeholder) {
    _LookTree tree = _root;
    for (final a.BoxStyle style in styles) {
      tree = tree._next[style] ??= _LookTree();
    }
    if (placeholder != null) tree = tree._hints[placeholder] ??= _LookTree();
    return tree._look ??= _Look.of(styles, placeholder);
  }
}

/// The rules of the boxes in one app. A server sends them with the page, and
/// the browser app adds what it needs later to a sheet of its own.
final class BoxSheet {
  static final RegExp _sentNames = RegExp('$_boxClass[0-9a-z]+');

  final browser.RuleSheet _rules = browser.RuleSheet('data-boxes');
  browser.RuleSheet? _sentPage;
  final Set<String> _names = {};
  bool _bare = false, _bareFields = false;

  /// The rules beyond those of a look that are in the page, and all of them
  /// that a server has sent.
  final Set<List<String>> _more = Set.identity();
  String _sentRules = '';

  h.RenderText? _lead;
  h.RenderFragment? _sent;
  h.RenderObject? _last;

  /// The place in the page of a server where the rules go.
  void place({h.RenderText? lead, h.RenderFragment? sent}) {
    _lead ??= lead;
    _sent ??= sent;
  }

  /// Takes over the rules that a server has sent.
  void take(h.BuildContext context) {
    final browser.RuleSheet page = browser.RuleSheet('data-page');
    if (page.take(context) != null) _sentPage = page;
    final String? css = _rules.take(context);
    if (css == null) return;
    _bare = true;
    _bareFields = css.contains(_bareHint);
    _sentRules = css;
    for (final RegExpMatch name in _sentNames.allMatches(css)) {
      _names.add(name[0]!);
    }
  }

  /// The sheet of a page that starts in this app.
  browser.RuleSheet pageSheet() {
    final browser.RuleSheet sheet = _sentPage ?? browser.RuleSheet('data-page');
    _sentPage = null;
    return sheet;
  }

  /// Sends the rules of a page with those of its boxes.
  void sendPage(String css) {
    strict();
    _sent!.attach(_raw('<style data-page>$css</style>'));
  }

  /// The class of a box with these styles, whose rules are now in the page.
  String use(List<a.BoxStyle> styles) {
    _open();
    return _add(_LookTree.of(styles, null));
  }

  /// The class of a text field with these styles.
  String useField(List<a.BoxStyle> styles, a.BoxStyle? placeholder) {
    _open();
    if (!_bareFields) {
      _bareFields = true;
      _bareFieldRules.forEach(_write);
    }
    return _add(_LookTree.of(styles, placeholder));
  }

  /// Puts the [rules] of a box with parts of its own into the page.
  void useRules(List<String> rules) {
    _open();
    if (_more.add(rules) && !_sentRules.contains(rules.first)) {
      rules.forEach(_write);
    }
  }

  void _open() {
    if (_bare) return;
    _bare = true;
    strict();
    if (!h.kIsWeb) {
      _write('<style data-boxes>');
      final h.RenderObject? open = _last;
      _write('</style>');
      _last = open;
    }
    _bareRules.forEach(_write);
  }

  String _add(_Look look) {
    if (_names.add(look.name)) {
      for (final MapEntry(:String key, :String value) in look.frames.entries) {
        if (_names.add(key)) _write(value);
      }
      look.rules.forEach(_write);
    }
    return look.name;
  }

  /// Keeps the server from putting line breaks between the elements of the
  /// app. Between two words on one line they would show as a space.
  void strict() => _lead?.update('\n');

  void _write(String rule) {
    if (h.kIsWeb) {
      _rules.add(rule);
      return;
    }
    final h.RenderObject text = _raw(rule);
    _sent!.attach(text, after: _last);
    _last = text;
  }

  h.RenderObject _raw(String text) =>
      (_sent! as h.RawableRenderObject).createChildRenderText(text, true);

  void dispose() {
    _rules.dispose();
    _sentPage?.dispose();
  }
}
