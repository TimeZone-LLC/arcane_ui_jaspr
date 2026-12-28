import 'dart:js_interop';
import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/src/dom_tools.dart' as dom show isApple;
import 'package:arcane_ui_jaspr/src/dom_tools.dart' hide isApple;
import 'package:arcane_ui_jaspr/src/page_files.dart';
import 'package:arcane_ui_jaspr/src/page_routes.dart';
import 'package:arcane_ui_jaspr/src/tab_stops.dart';
import 'package:jaspr/jaspr.dart' as h;
import 'package:web/web.dart' as web;

export 'package:arcane_ui_jaspr/src/box_drag.dart' show pointerEvents;
export 'package:arcane_ui_jaspr/src/menu_ask.dart' show askByKey, menuEvents;
export 'package:arcane_ui_jaspr/src/dom_tools.dart'
    show isApple, isCovered, keepSpaceDown, placeOf, takesText;

/// The browser window around a [StyledPage].
class HostWindow implements PageWindow {
  final h.AppBinding _binding;
  final VoidCallback _endTabs = leadTabs();
  HostWindow(this._binding);

  PageSteps? _steps;
  bool _held = false;

  /// Hands the links of the page to [routes], or back to the browser.
  void route(PageRoutes? routes) {
    if (routes == null) {
      _steps?.dispose();
      _steps = null;
    } else {
      (_steps ??= PageSteps(routes, afterBuild)).routes = routes;
    }
  }

  void dispose() {
    _endTabs();
    route(null);
    holdScroll(false);
  }

  static web.HTMLElement? _find(String id) {
    final web.Element? box = web.document.getElementById(id);
    return box != null && box.isA<web.HTMLElement>()
        ? box as web.HTMLElement
        : null;
  }

  static web.HTMLElement? _laidOut(String id) {
    final web.HTMLElement? box = _find(id);
    return box != null && box.checkVisibility() ? box : null;
  }

  @override
  Uri get address => _steps?.address ?? addressOf(web.window.location);

  @override
  double get width => web.window.innerWidth.toDouble();
  @override
  double get height => web.window.innerHeight.toDouble();

  @override
  bool get hovers => web.window.matchMedia('(hover:hover)').matches;

  @override
  bool get isApple => dom.isApple;

  @override
  late final PageScroll scroll = _Scroll(
    web.document.scrollingElement ?? web.document.documentElement!,
    web.window,
  );

  @override
  PageScroll? scrollOf(String id) {
    final web.HTMLElement? box = _laidOut(id);
    return box == null ? null : _Scroll(box, box);
  }

  @override
  PageScroll scrollAround(String id) {
    web.Element? box = _find(id)?.parentElement;
    while (box != null && box != web.document.body) {
      if (box.scrollHeight > box.clientHeight &&
          const {
            'auto',
            'scroll',
          }.contains(web.window.getComputedStyle(box).overflowY)) {
        return _Scroll(box, box);
      }
      box = box.parentElement;
    }
    return scroll;
  }

  @override
  BoxArea? areaOf(String id) {
    final web.DOMRect? area = _laidOut(id)?.getBoundingClientRect();
    return area == null
        ? null
        : BoxArea(area.left, area.top, area.width, area.height);
  }

  @override
  void reveal(String id, {bool smooth = false, bool nearest = false}) =>
      _find(id)?.scrollIntoView(
        web.ScrollIntoViewOptions(
          behavior: scrollBehavior(smooth),
          block: nearest ? 'nearest' : 'start',
          inline: 'nearest',
        ),
      );

  @override
  VoidCallback watch(String id, ValueChanged<bool> onSight) =>
      _Following(id, (box) {
        final web.IntersectionObserver observer = web.IntersectionObserver(
          ((JSArray<web.IntersectionObserverEntry> entries, JSAny _) => onSight(
            entries.toDart.last.isIntersecting,
          )).toJS,
        )..observe(box);
        return () => observer.disconnect();
      }).end;

  /// Those who hear the keys of the page, in the order in which they came.
  final List<KeyHandler> keys = [];

  @override
  VoidCallback onKey(KeyHandler handler) {
    keys.add(handler);
    return () => keys.remove(handler);
  }

  @override
  bool get hasFocus {
    final web.Element? active = web.document.activeElement;
    return active != null &&
        active != web.document.body &&
        active != web.document.documentElement;
  }

  @override
  bool holdsFocus(String id) =>
      _find(id)?.contains(web.document.activeElement) ?? false;

  @override
  bool get showsFocus =>
      web.document.activeElement?.matches(':focus-visible') ?? false;

  @override
  void focus(String id, {bool scrolls = true, bool selects = true}) {
    final web.HTMLElement? box = _find(id);
    if (box != null) focusBox(box, scrolls: scrolls, selects: selects);
  }

  static const String _controls =
      ':is(a[href],button,input,select,textarea,summary,'
      '[tabindex]:not([tabindex^="-"])):not(:disabled,[inert],[inert] *)';

  @override
  void moveFocus(List<String> ids, int step, {bool wraps = false}) {
    final List<web.HTMLElement> boxes = ids.map(_find).nonNulls.toList();
    final web.NodeList found = web.document.querySelectorAll(_controls);
    final List<web.HTMLElement> controls = [];
    int at = -1;
    for (int i = 0; i < found.length; i++) {
      final web.HTMLElement control = found.item(i)! as web.HTMLElement;
      if (!boxes.any((box) => box.contains(control)) ||
          !control.checkVisibility(
            web.CheckVisibilityOptions(visibilityProperty: true),
          )) {
        continue;
      }
      if (control == web.document.activeElement) at = controls.length;
      controls.add(control);
    }
    if (controls.isEmpty) return;
    final int last = controls.length - 1;
    final int to = at < 0
        ? (step < 0 ? last : 0)
        : wraps
        ? (at + step) % controls.length
        : (at + step).clamp(0, last);
    focusBox(controls[to]);
  }

  @override
  void holdScroll(bool held) {
    if (held == _held) return;
    _held = held;
    final web.HTMLElement root =
        web.document.documentElement! as web.HTMLElement;
    final web.HTMLElement body = web.document.body!;
    if (!held) {
      root.style.removeProperty('overflow');
      body.style.removeProperty('padding-right');
      return;
    }
    final int before = root.clientWidth;
    root.style.setProperty('overflow', 'hidden');
    final int freed = root.clientWidth - before;
    if (freed == 0) return;
    final String own = web.window.getComputedStyle(body).paddingRight;
    body.style.setProperty('padding-right', 'calc($own + ${freed}px)');
  }

  @override
  void open(String href) {
    final web.HTMLAnchorElement link = web.HTMLAnchorElement()..href = href;
    if (_steps?.follow(link) != true) web.window.location.assign(link.href);
  }

  @override
  void rename(String href) {
    final web.History history = web.window.history;
    history.replaceState(history.state, '', href);
    _steps?.address = addressOf(web.window.location);
  }

  @override
  void afterBuild(VoidCallback callback) =>
      // An empty build of its own, as there may be nothing else to build. It
      // comes after the builds that already wait.
      _binding.scheduleBuild(() => _binding.addPostFrameCallback(callback));

  @override
  VoidCallback everyFrame(ValueChanged<Duration> onFrame) {
    late int next;
    late final JSFunction run;
    run = ((double now) {
      // Comes first, so an error in one frame does not end the others.
      next = web.window.requestAnimationFrame(run);
      onFrame(sinceStart(now));
    }).toJS;
    next = web.window.requestAnimationFrame(run);
    return () => web.window.cancelAnimationFrame(next);
  }

  @override
  VoidCallback onResize(VoidCallback callback) =>
      listen(web.window, 'resize', (_) => callback());

  @override
  VoidCallback onSize(String id, VoidCallback callback) =>
      _Following(id, (box) {
        final web.ResizeObserver observer = web.ResizeObserver(
          ((JSAny _, JSAny _) => callback()).toJS,
        )..observe(box);
        return () => observer.disconnect();
      }).end;

  @override
  late final PageFullScreen fullScreen = web.document.fullscreenEnabled
      ? const _FullScreen()
      : const NoFullScreen();

  @override
  bool get takesFiles => hovers;

  @override
  VoidCallback onFiles({
    required ValueChanged<bool> onHover,
    required ValueChanged<List<PageFile>> onDrop,
  }) => followFiles(onHover: onHover, onDrop: onDrop);

  @override
  Future<bool> copy(String text) async {
    try {
      await web.window.navigator.clipboard.writeText(text).toDart;
      return true;
    } on Object {
      return false;
    }
  }

  @override
  void remember(String name, String? value) {
    try {
      final web.Storage storage = web.window.localStorage;
      value == null ? storage.removeItem(name) : storage.setItem(name, value);
    } on Object {
      // A browser can refuse to keep anything.
    }
  }

  @override
  String? recall(String name) {
    try {
      return web.window.localStorage.getItem(name);
    } on Object {
      return null;
    }
  }
}

/// Follows a box by its id: one that is still to come, and the next one of the
/// same id after that.
class _Following {
  static final Set<_Following> _all = {};

  /// Hears for all of them which boxes come and go. An observer of a box says
  /// nothing when one leaves that was hidden or out of sight.
  static web.MutationObserver? _changes;

  final String id;

  /// Observes a box. The result ends that.
  final VoidCallback Function(web.HTMLElement box) observe;
  web.HTMLElement? _box;
  VoidCallback? _stop;
  _Following(this.id, this.observe) {
    _all.add(this);
    _changes ??= _hear();
    _look();
  }

  static web.MutationObserver _hear() =>
      web.MutationObserver(
        ((JSAny _, JSAny _) {
          for (final _Following one in _all) {
            one._look();
          }
        }).toJS,
      )..observe(
        web.document,
        web.MutationObserverInit(
          childList: true,
          subtree: true,
          attributes: true,
          attributeFilter: ['id'.toJS].toJS,
        ),
      );

  void end() {
    _stop?.call();
    _stop = _box = null;
    _all.remove(this);
    if (_all.isNotEmpty) return;
    _changes?.disconnect();
    _changes = null;
  }

  void _look() {
    if (_box case final web.HTMLElement box
        when box.isConnected && box.id == id) {
      return;
    }
    // One that has left is observed until the next one comes, as its observer
    // still has to report that.
    final web.HTMLElement? next = HostWindow._find(id);
    if (next == null) return;
    _stop?.call();
    _box = next;
    _stop = observe(next);
  }
}

class _FullScreen implements PageFullScreen {
  const _FullScreen();

  @override
  bool get isSupported => true;

  @override
  String? get box => web.document.fullscreenElement?.id;

  @override
  Future<bool> enter(String id) async {
    final web.HTMLElement? box = HostWindow._find(id);
    if (box == null) return false;
    try {
      await box.requestFullscreen().toDart;
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> leave() async {
    if (web.document.fullscreenElement == null) return;
    await web.document.exitFullscreen().toDart;
  }

  @override
  VoidCallback follow(VoidCallback onChange) =>
      listen(web.document, 'fullscreenchange', (_) => onChange());
}

class _Scroll implements PageScroll {
  final web.Element _box;

  /// Where the browser reports the scrolls of [_box].
  final web.EventTarget _source;
  const _Scroll(this._box, this._source);

  @override
  double get x => _box.scrollLeft;
  @override
  double get y => _box.scrollTop;
  @override
  double get maxX => math.max(0, _box.scrollWidth - _box.clientWidth) * 1.0;
  @override
  double get maxY => math.max(0, _box.scrollHeight - _box.clientHeight) * 1.0;
  @override
  double get width => _box.clientWidth.toDouble();
  @override
  double get height => _box.clientHeight.toDouble();

  @override
  BoxArea get area {
    if (_source == web.window) return BoxArea(0, 0, width, height);
    final web.DOMRect box = _box.getBoundingClientRect();
    return BoxArea(
      box.left + _box.clientLeft,
      box.top + _box.clientTop,
      width,
      height,
    );
  }

  @override
  void moveTo({double? x, double? y, bool smooth = false}) {
    final web.ScrollToOptions to = web.ScrollToOptions(
      behavior: scrollBehavior(smooth),
    );
    if (x != null) to.left = x;
    if (y != null) to.top = y;
    _box.scrollTo(to);
  }

  @override
  VoidCallback follow(VoidCallback onScroll) =>
      listen(_source, 'scroll', (_) => onScroll());
}
