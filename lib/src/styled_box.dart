part of 'package:arcane_ui_jaspr/src/host.dart';

/// Renders a widget that is only an element, or returns null for any other. A
/// page has more of these than of all others, so nothing is put around them.
h.Component? _plainWidget(a.Widget w, h.Key? key, Host host) => switch (w) {
  a.StyledBox(tag: a.BoxTag.details || a.BoxTag.dialog) => null,
  a.StyledBox() => _styledBox(w, host, key: key),
  a.TextRun() => h.Component.text(w.text, key: key),
  a.StyledImage() => _Picture(w, host, key: key),
  a.StyledDrawing() => _styledDrawing(w, host, key),
  _ => null,
};

/// Renders any other widget that owns its look, or returns null.
h.Component? _styledWidget(a.Widget w, Host host) => switch (w) {
  a.StyledBox(tag: a.BoxTag.details) => _Folding(w, host),
  a.StyledBox(tag: a.BoxTag.dialog) => _Dialog(w, host),
  a.StyledField() => _StyledField(w, host),
  a.StyledSelect() => _StyledSelect(w, host),
  a.CaretField() => _CaretField(w, host),
  a.AreaLayer() => _AreaLayer(w, host),
  a.StyledPage() => _StyledPage(w, host),
  _ => null,
};

/// A text that brings its own direction stays on the side of the page.
const List<String> _readingRules = [
  '[dir=auto][class^=$_boxClass]$_bareRank{text-align:-webkit-match-parent;text-align:match-parent}',
];

String? _relation(a.StyledBox box) {
  final List<String> words = [
    ?box.relation,
    if (box.newTab) 'noopener noreferrer',
  ];
  return words.isEmpty ? null : words.join(' ');
}

h.Component _styledBox(
  a.StyledBox box,
  Host host, {
  h.Key? key,
  bool open = false,
  Map<String, h.EventCallback> more = const {},
  Map<String, String> attributes = const {},
}) {
  final a.BoxTag tag = box.tag;
  final bool button = tag == a.BoxTag.button;
  final bool link = box.href != null && !box.disabled;
  final a.VoidCallback? onTap = box.disabled ? null : box.onTap;
  final a.ValueChanged<a.HeldKeys>? onHeldTap = box.disabled
      ? null
      : box.onHeldTap;
  final a.ValueChanged<a.PointerSpot>? onMenu = box.disabled
      ? null
      : box.onMenu;
  final a.KeyHandler? onKey = box.onKey;
  if (box.reading == a.BoxReading.ofText) host.boxes.useRules(_readingRules);
  final Map<String, String> all = {
    if (link) ...{
      'href': box.href!,
      if (box.newTab) 'target': '_blank',
      'rel': ?_relation(box),
    },
    if (button) 'type': 'button',
    if (button && box.disabled) 'disabled': '',
    if (box.groups.isNotEmpty) 'data-group': box.groups.join(' '),
    if (box.tabIndex case final int index) 'tabindex': '$index',
    'dir': ?box.reading?.css,
    if (box.inert) 'inert': '',
    if (box.tabPasses) 'data-tab-passes': '',
    if (!box.draggable) 'draggable': 'false',
    if (h.kIsWeb && box.onTapOutside != null) 'data-outside': '',
    'title': ?box.title,
    if (open) 'open': '',
    'datetime': ?box.dateTime,
    'for': ?box.labelFor,
    if (box.number case final int number) 'value': '$number',
    if (box.columnSpan != 1) 'colspan': '${box.columnSpan}',
    if (box.rowSpan != 1) 'rowspan': '${box.rowSpan}',
    ..._spoken(box.semantics, disabled: box.disabled && !button),
    ...attributes,
  };
  final Map<String, h.EventCallback> events = {
    if (onTap != null || onHeldTap != null)
      'click': (event) {
        if (onHeldTap != null && _heldTap(event, onHeldTap)) return;
        if (onTap != null) _tap(event, onTap, link: link);
      },
    ..._pointerEvents(box, onMenu),
    if (box.onFocus case final a.ValueChanged<bool> onFocus)
      ..._focusEvents(onFocus),
    if (onKey != null || onMenu != null)
      'keydown': (event) {
        final bool used = onKey != null && _press(event, onKey);
        if (!used && onMenu != null) page.askByKey(event, onMenu);
      },
    if (box.onWheel case final a.WheelHandler onWheel when !box.disabled)
      'wheel': (event) => _turn(event, onWheel),
    ...more,
    // A box cannot say where a form goes, and the browser would load the page.
    if (tag == a.BoxTag.form) 'submit': (event) => event.preventDefault(),
  };
  final List<a.Widget> children = box.children;
  return h.Component.element(
    key: key,
    tag: tag.name,
    id: box.id,
    classes: host.boxes.use(box.styles),
    styles: onMenu == null && box.moving == null
        ? null
        : Styles(
            raw: {
              // A phone otherwise shows where a link leads after a long press.
              if (onMenu != null) '-webkit-touch-callout': 'none',
              if (box.moving case final a.BoxStyle style) ..._declare(style),
            },
          ),
    attributes: all.isEmpty ? null : all,
    events: events.isEmpty ? null : events,
    children: [
      // A browser drops the first line break of a preformatted text.
      if (!h.kIsWeb && tag == a.BoxTag.pre)
        if (children.firstOrNull case a.TextRun(:final String text)
            when text.startsWith('\n'))
          const h.Component.text('\n'),
      for (final a.Widget child in children) host.render(child),
    ],
  );
}

String _figure(double value) =>
    value == value.roundToDouble() ? '${value.toInt()}' : '$value';

Map<String, String> _spoken(a.BoxSemantics s, {bool disabled = false}) => {
  'role': ?s.role?.name,
  'aria-label': ?s.label,
  'aria-labelledby': ?s.labelledBy,
  'aria-describedby': ?s.describedBy,
  'aria-controls': ?s.controls,
  'aria-activedescendant': ?s.activeChild,
  'aria-roledescription': ?s.roleDescription,
  'aria-keyshortcuts': ?s.keys,
  if (s.expanded case final bool expanded) 'aria-expanded': '$expanded',
  if (s.selected case final bool selected) 'aria-selected': '$selected',
  if (s.pressed case final bool pressed) 'aria-pressed': '$pressed',
  if (s.mixed)
    'aria-checked': 'mixed'
  else if (s.checked case final bool checked)
    'aria-checked': '$checked',
  'aria-current': ?s.current?.name,
  'aria-live': ?s.live?.name,
  'aria-haspopup': ?s.popup?.name,
  'aria-orientation': ?s.axis?.name,
  'aria-sort': ?s.sort?.name,
  if (s.range case final a.BoxRange range) ...{
    'aria-valuenow': _figure(range.value),
    if (range.min case final double min) 'aria-valuemin': _figure(min),
    if (range.max case final double max) 'aria-valuemax': _figure(max),
    'aria-valuetext': ?range.text,
  },
  if (s.atomic) 'aria-atomic': 'true',
  if (s.busy) 'aria-busy': 'true',
  if (s.invalid) 'aria-invalid': 'true',
  if (s.modal) 'aria-modal': 'true',
  if (disabled || s.disabled) 'aria-disabled': 'true',
  if (s.hidden) 'aria-hidden': 'true',
};

/// Whether a box takes the focus itself, by the Tab key or only by code.
bool takesFocus(a.StyledBox box) => switch (box) {
  a.StyledBox(tabIndex: int()) => true,
  a.StyledBox(tag: a.BoxTag.button || a.BoxTag.summary) => true,
  _ => box.href != null,
};

/// A box with [attributes] of the surface that it opens.
h.Component triggerBox(
  a.StyledBox box,
  Host host,
  Map<String, String> attributes,
) => _styledBox(box, host, attributes: attributes);

/// The last click that a box has used. It goes on to the boxes further out,
/// which leave it alone.
web.Event? _usedClick;

void _tap(web.Event event, a.VoidCallback onTap, {bool link = false}) {
  if (event == _usedClick) return;
  // The browser opens a tab or a window for any other click on a link.
  if (link) {
    if (!plainClick(event as web.MouseEvent)) return;
    event.preventDefault();
  }
  _usedClick = event;
  onTap();
}

/// Returns whether a click with keys held was one for [onHeldTap].
bool _heldTap(web.Event event, a.ValueChanged<a.HeldKeys> onHeldTap) {
  final web.MouseEvent click = event as web.MouseEvent;
  final bool held = click.shiftKey || click.ctrlKey || click.metaKey;
  // A click from the keyboard has no count.
  if (event == _usedClick || !held || click.detail == 0) return false;
  _usedClick = event;
  event.preventDefault();
  onHeldTap(
    a.HeldKeys(
      shift: click.shiftKey,
      control: click.ctrlKey,
      alt: click.altKey,
      meta: click.metaKey,
    ),
  );
  return true;
}

/// Firefox tells pixels to those who never ask for the unit.
void _turn(web.Event event, a.WheelHandler onWheel) {
  final web.WheelEvent turn = event as web.WheelEvent;
  if (turn.defaultPrevented) return;
  final bool used = onWheel(
    a.WheelTurn(
      x: turn.clientX.toDouble(),
      y: turn.clientY.toDouble(),
      across: turn.deltaX,
      down: turn.deltaY,
      keys: a.HeldKeys(
        shift: turn.shiftKey,
        control: turn.ctrlKey,
        alt: turn.altKey,
        meta: turn.metaKey,
      ),
    ),
  );
  if (used) turn.preventDefault();
}

/// The events of a pointer on a box, whose press can start a drag or a wait
/// for the menu.
Map<String, h.EventCallback> _pointerEvents(
  a.StyledBox box,
  a.ValueChanged<a.PointerSpot>? onMenu,
) {
  final Map<String, h.EventCallback> events = page.pointerEvents(box);
  if (onMenu == null) return events;
  final Map<String, h.EventCallback> menu = page.menuEvents(onMenu);
  return {
    ...events,
    ...menu,
    if ((events['pointerdown'], menu['pointerdown']) case (
      final h.EventCallback drag?,
      final h.EventCallback hold?,
    ))
      'pointerdown': (event) {
        drag(event);
        hold(event);
      },
  };
}

/// Reports the focus of a box and everything in it. A step from one part of
/// the box to another is no change.
Map<String, h.EventCallback> _focusEvents(a.ValueChanged<bool> onFocus) {
  void report(web.Event event, bool focused) {
    final web.HTMLElement? other = browser.relatedFocus(
      event as web.FocusEvent,
    );
    final web.Element box = event.currentTarget! as web.Element;
    if (other != null && box.contains(other)) return;
    // Chromium also takes the focus from an element that a build removes, in
    // the middle of that build.
    scheduleMicrotask(() {
      if (box.isConnected) onFocus(focused);
    });
  }

  return {
    'focusin': (event) => report(event, true),
    'focusout': (event) => report(event, false),
  };
}

/// Whether a key belongs to the text that an input method puts together. The
/// one that ends it comes after it in Safari, with the code 229.
bool _composes(web.KeyboardEvent press) =>
    press.isComposing || press.keyCode == 229;

/// Returns whether [onKey] used the key.
bool _press(web.Event event, a.KeyHandler onKey) {
  final web.KeyboardEvent press = event as web.KeyboardEvent;
  if (_composes(press)) return false;
  final String name = press.key;
  final a.BoxKey key = switch (name) {
    'ArrowUp' => a.BoxKey.arrowUp,
    'ArrowDown' => a.BoxKey.arrowDown,
    'ArrowLeft' => a.BoxKey.arrowLeft,
    'ArrowRight' => a.BoxKey.arrowRight,
    'Home' => a.BoxKey.home,
    'End' => a.BoxKey.end,
    'PageUp' => a.BoxKey.pageUp,
    'PageDown' => a.BoxKey.pageDown,
    'Enter' => a.BoxKey.enter,
    ' ' => a.BoxKey.space,
    'Escape' => a.BoxKey.escape,
    'Tab' => a.BoxKey.tab,
    'Delete' => a.BoxKey.delete,
    'Backspace' => a.BoxKey.backspace,
    'F2' => a.BoxKey.f2,
    'ContextMenu' => a.BoxKey.contextMenu,
    _ => a.BoxKey.other,
  };
  final bool used = onKey(
    a.KeyPress(
      key,
      character: name.runes.length == 1 ? name : null,
      place: page.placeOf(press),
      shift: press.shiftKey,
      control: press.ctrlKey,
      alt: press.altKey,
      meta: press.metaKey,
      apple: page.isApple,
      typing: page.takesText(press.target),
      covered: page.isCovered,
    ),
  );
  if (used) {
    press.preventDefault();
    press.stopPropagation();
    if (key == a.BoxKey.space) page.keepSpaceDown();
  }
  return used;
}

/// A box that the browser folds. Its `open` belongs to the reader, so a new
/// build repeats what the page shows.
class _Folding extends h.StatefulComponent {
  final a.StyledBox box;
  final Host host;
  const _Folding(this.box, this.host);

  @override
  h.State<_Folding> createState() => _FoldingState();
}

class _FoldingState extends h.State<_Folding> {
  late bool _told = component.box.open;
  late final bool? _sent = browser.sentOpen(context);
  bool _built = false;

  @override
  void initState() {
    super.initState();
    if (_sent case final bool open when open != _told) {
      context.binding.addPostFrameCallback(() {
        if (mounted) _tell(browser.isOpen(context));
      });
    }
  }

  void _toggle(web.Event event) =>
      _tell((event.currentTarget! as web.Element).hasAttribute('open'));

  void _tell(bool open) {
    if (open == _told) return;
    _told = open;
    component.box.onToggle?.call(open);
  }

  @override
  h.Component build(h.BuildContext context) {
    final bool open = _built
        ? browser.isOpen(context)
        : _sent ?? component.box.open;
    _built = h.kIsWeb;
    return _styledBox(
      component.box,
      component.host,
      open: open,
      more: {if (component.box.onToggle != null) 'toggle': _toggle},
    );
  }
}

class _Picture extends h.StatefulComponent {
  final a.StyledImage image;
  final Host host;
  const _Picture(this.image, this.host, {super.key});

  @override
  h.State<_Picture> createState() => _PictureState();
}

class _PictureState extends h.State<_Picture> {
  /// The picture that the app has heard of.
  String? _told;

  void _tell() {
    final a.StyledImage image = component.image;
    if (image.onLoaded == null || _told == image.source) return;
    _told = image.source;
    image.onLoaded!();
  }

  /// A picture that was there before this app brings no event.
  void _tellEarly() {
    if (!h.kIsWeb || component.image.onLoaded == null) return;
    context.binding.addPostFrameCallback(() {
      if (mounted &&
          browser.imageComplete(context) &&
          !browser.brokenAvatar(context)) {
        _tell();
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _tellEarly();
  }

  @override
  void didUpdateComponent(_Picture oldComponent) {
    super.didUpdateComponent(oldComponent);
    final a.StyledImage old = oldComponent.image;
    if (old.onLoaded == null && old.source == component.image.source) {
      _tellEarly();
    }
  }

  @override
  h.Component build(h.BuildContext context) => _styledImage(
    component.image,
    component.host,
    component.image.onLoaded == null ? null : (_) => _tell(),
  );
}

h.Component _styledImage(
  a.StyledImage image,
  Host host,
  h.EventCallback? onLoad,
) => h.Component.element(
  tag: 'img',
  id: image.id,
  classes: host.boxes.use(image.styles),
  styles: switch (image.moving) {
    final a.BoxStyle style => Styles(raw: _declare(style)),
    null => null,
  },
  events: onLoad == null ? null : {'load': onLoad},
  attributes: {
    if (image.groups.isNotEmpty) 'data-group': image.groups.join(' '),
    if (image.width case final double width) 'width': _count(width),
    if (image.height case final double height) 'height': _count(height),
    'alt': image.alt,
    if (image.lazy) 'loading': 'lazy',
    if (image.urgent) 'fetchpriority': 'high',
    if (image.lazy || image.densities.isNotEmpty) 'decoding': 'async',
    if (!image.draggable) 'draggable': 'false',
    if (image.densities.isNotEmpty)
      'srcset': [
        for (final a.ImageDensity file in [
          a.ImageDensity(1, image.source),
          ...image.densities,
        ])
          '${file.source.replaceAll(' ', '%20')} ${_count(file.density)}x',
      ].join(', '),
    // A browser starts to load once it reads the source, so it comes last.
    'src': image.source,
  },
);

h.Component _styledDrawing(a.StyledDrawing drawing, Host host, h.Key? key) {
  final String grid = _count(drawing.grid);
  final String gridHeight = _count(drawing.gridHeight ?? drawing.grid);
  return h.Component.element(
    key: key,
    tag: 'svg',
    classes: host.boxes.use(drawing.styles),
    attributes: {
      if (drawing.groups.isNotEmpty) 'data-group': drawing.groups.join(' '),
      'width': _count(drawing.width ?? drawing.size),
      'height': _count(drawing.height ?? drawing.size),
      'viewBox': '0 0 $grid $gridHeight',
      'fill': switch (drawing.fill) {
        final a.Color fill => _tone(fill),
        null => 'none',
      },
      if (drawing.stroke != 0) ...{
        'stroke': 'currentColor',
        'stroke-width': _count(drawing.stroke),
        'stroke-linecap': drawing.ends.css,
        'stroke-linejoin': drawing.corners.css,
      },
      'aria-hidden': 'true',
      'focusable': 'false',
    },
    children: [
      for (final a.DrawingCircle(:double x, :double y, :double radius)
          in drawing.circles)
        h.Component.element(
          tag: 'circle',
          attributes: {'cx': _count(x), 'cy': _count(y), 'r': _count(radius)},
        ),
      for (final String path in drawing.paths)
        h.Component.element(tag: 'path', attributes: {'d': path}),
    ],
  );
}

String _pageCss(a.StyledPage page) {
  const String smooth =
      '-webkit-font-smoothing:antialiased;-moz-osx-font-smoothing:grayscale';
  final a.PageScrollbar? bars = page.scrollbar;
  final a.BoxStyle? selection = page.selection, focus = page.focus;
  final List<a.BoxLayer> layers = a.layersOf([page.style]);
  // The root paints the whole window, and a page of any height in it. It is
  // also what scrolls.
  bool ofRoot(String name) =>
      name.startsWith('background') || name.startsWith('scroll-padding');
  final _RuleWriter root = _RuleWriter((_) => 'html', keeps: ofRoot)
    ..addLayers(layers);
  final _RuleWriter body = _RuleWriter(
    (_) => 'body',
    keeps: (name) => !ofRoot(name),
  )..addLayers(layers);
  final _RuleWriter others = _RuleWriter(
    (_) => ':focus-visible:not($_themeFocus)$_pageFocusRank',
  );
  if (focus != null) others.addLayers(a.layersOf([focus]));
  return [
    'html,::backdrop{${_duoRule(dark: page.dark)}}',
    'html{color-scheme:${page.dark ? 'dark' : 'light'};'
        'min-height:100%;'
        '-webkit-text-size-adjust:100%;text-size-adjust:100%;'
        '${page.scrollInset == 0 ? '' : 'scroll-padding-top:${_dist(page.scrollInset)};'}'
        '${bars != null && bars.keepsRoom ? 'scrollbar-gutter:stable;' : ''}'
        '$smooth}',
    ...root.rules,
    'body{margin:0;font-synthesis:style;$smooth}',
    ...body.rules,
    if (selection != null)
      '::selection${_block({if (selection.color case final a.Color color) 'color': _tone(color), if (selection.background case final a.Color color) 'background-color': _tone(color)})}',
    ...others.rules,
    if (bars != null) ..._barRules(bars),
    if (page.sparesMotion)
      '@media (prefers-reduced-motion:reduce)'
          '{*,::before,::after{transition:none!important}}',
    ...{...root.frames, ...body.frames, ...others.frames}.values,
  ].join();
}

/// The colored bars of every box that scrolls, in the rules of the standard
/// and in those of the engines that came before it.
List<String> _barRules(a.PageScrollbar bars) {
  final String thumb = _tone(bars.thumb), track = _tone(bars.track);
  return [
    '*{${bars.thin ? 'scrollbar-width:thin;' : ''}'
        'scrollbar-color:$thumb $track}',
    if (bars.thin) '::-webkit-scrollbar{width:8px;height:8px}',
    '::-webkit-scrollbar-track{background:$track}',
    '::-webkit-scrollbar-thumb{border:2px solid transparent;'
        'border-radius:6px;background:$thumb;background-clip:padding-box}',
    '::-webkit-scrollbar-thumb:hover{'
        'background-color:color-mix(in srgb,$thumb 80%,white)}',
    '::-webkit-scrollbar-corner{background:transparent}',
  ];
}

/// Whether two pages take the same rules.
bool _alike(a.StyledPage one, a.StyledPage other) =>
    one.style == other.style &&
    one.selection == other.selection &&
    one.focus == other.focus &&
    one.scrollbar == other.scrollbar &&
    one.dark == other.dark &&
    one.sparesMotion == other.sparesMotion &&
    one.scrollInset == other.scrollInset;

class _StyledPage extends h.StatefulComponent {
  final a.StyledPage page;
  final Host host;
  const _StyledPage(this.page, this.host);

  @override
  h.State<_StyledPage> createState() => _StyledPageState();
}

class _StyledPageState extends h.State<_StyledPage> {
  late final a.VoidCallback _stopKeys;
  late final page.HostWindow _window = page.HostWindow(context.binding);
  late final browser.RuleSheet _sheet = component.host.boxes.pageSheet();

  void _dress() {
    final String css = _pageCss(component.page);
    if (h.kIsWeb) {
      _sheet.write(css);
    } else {
      component.host.boxes.sendPage(css);
    }
  }

  void _onKey(web.Event event) {
    final List<a.KeyHandler> keys = [
      ?component.page.onKey,
      ..._window.keys,
    ].reversed.toList();
    if (keys.isEmpty || event.defaultPrevented) return;
    _press(event, (press) => keys.any((onKey) => onKey(press)));
  }

  @override
  void initState() {
    super.initState();
    _dress();
    _stopKeys = browser.watchKeys(_onKey);
    _window.route(component.page.routes);
  }

  @override
  void didUpdateComponent(_StyledPage oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!_alike(oldComponent.page, component.page)) _dress();
    _window.route(component.page.routes);
  }

  @override
  void dispose() {
    _sheet.dispose();
    _stopKeys();
    _window.dispose();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) => component.host.render(
    a.PageWindowScope(window: _window, child: component.page.child),
  );
}

/// The rules that a server sends for the boxes of an app, in front of them.
/// They take shape while the app is built.
class _SentSheet extends h.Component {
  final BoxSheet sheet;

  /// Marks the line break that keeps the rest of the page in its words.
  final bool lead;
  const _SentSheet(this.sheet, {this.lead = false});

  @override
  h.Element createElement() => _SentSheetElement(this);
}

class _SentSheetElement extends h.LeafRenderObjectElement {
  _SentSheetElement(_SentSheet super.component);

  @override
  _SentSheet get component => super.component as _SentSheet;

  @override
  bool shouldRerender(_SentSheet newComponent) => false;

  @override
  h.RenderObject createRenderObject() {
    final h.RenderObject parent = parentRenderObjectElement!.renderObject;
    if (component.lead) {
      final h.RenderText lead = parent.createChildRenderText('');
      component.sheet.place(lead: lead);
      return lead;
    }
    final h.RenderFragment sent = parent.createChildRenderFragment();
    component.sheet.place(sent: sent);
    return sent;
  }

  @override
  void updateRenderObject(h.RenderObject renderObject) {}
}
