import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' show PageRoutes, VoidCallback;
import 'package:arcane_ui_jaspr/src/dom_tools.dart';
import 'package:web/web.dart' as web;

/// Leads from page to page in one document: the links, the steps of the
/// history and the place on the page that belongs to each step.
class PageSteps {
  PageRoutes routes;
  final void Function(VoidCallback callback) afterBuild;

  static const String _store = 'arcane:places';
  static const int _kept = 50;

  // Content below the fold can come a few frames after its page.
  static const int _scrollFrames = 30;
  static const int _settleFrames = 90;

  // A browser takes a few frames until a smooth scroll moves.
  static const int _restFrames = 10;

  /// The place on the page by the key of a step.
  final Map<String, double> _places = {};
  late String _step;

  /// The address of the page on screen. A step back changes the one in the
  /// browser at once, before its page is there.
  Uri address = addressOf(web.window.location);

  int _keys = 0, _asked = 0, _scrolls = 0;
  late final List<VoidCallback> _stops;

  PageSteps(this.routes, this.afterBuild) {
    final web.Window window = web.window;
    window.history.scrollRestoration = 'manual';
    _load();
    final String? known = _keyOf(window.history.state);
    _step = known ?? _newStep();
    _stops = [
      listen(web.document, 'click', _click),
      listen(window, 'popstate', _stepped),
      listen(window, 'scroll', (_) => _places[_step] = window.scrollY),
      listen(window, 'pagehide', (_) => _save()),
    ];
    // After a reload the page is where it was, and a new one at its name.
    final double place = known == null ? 0 : _places[known] ?? 0;
    final int run = _scrolls;
    afterBuild(() {
      if (run != _scrolls) return;
      if (place > 0) {
        _scrollTo(place);
      } else if (address.fragment.isNotEmpty) {
        _scrollToName(address);
      }
    });
  }

  void dispose() {
    _asked++;
    _scrolls++;
    for (final VoidCallback stop in _stops) {
      stop();
    }
  }

  void _click(web.Event event) {
    final web.MouseEvent click = event as web.MouseEvent;
    if (click.defaultPrevented ||
        click.button != 0 ||
        click.metaKey ||
        click.ctrlKey ||
        click.shiftKey ||
        click.altKey) {
      return;
    }
    final web.EventTarget? target = click.target;
    if (target == null || !target.isA<web.Element>()) return;
    final web.Element? found = (target as web.Element).closest('a[href]');
    if (found == null || !found.isA<web.HTMLAnchorElement>()) return;
    final web.HTMLAnchorElement link = found as web.HTMLAnchorElement;
    if (link.target.isNotEmpty && link.target != '_self' ||
        link.hasAttribute('download')) {
      return;
    }
    if (follow(link)) click.preventDefault();
  }

  /// Leads to the address of [link], or returns false to leave it to the
  /// browser.
  bool follow(web.HTMLAnchorElement link) {
    if (link.origin != web.window.location.origin) return false;
    final String href = link.href;
    final Uri next = addressOf(link);
    _places[_step] = web.window.scrollY;
    if (_samePage(next)) {
      _enter(href);
      _arrive(smooth: routes.smooth);
      return true;
    }
    return _ask(next, () {
      _enter(href);
      afterBuild(_arrive);
    }, () => web.window.location.assign(href));
  }

  bool _samePage(Uri other) =>
      other.path == address.path && other.query == address.query;

  /// Has the app draw the page at [next]. Of several pages that take a while
  /// only the last one still counts. A step on the page before it does not stop
  /// it, for the app draws it all the same. Returns false for a no at once.
  bool _ask(Uri next, VoidCallback onDrawn, VoidCallback onRefused) {
    final int run = ++_asked;
    final FutureOr<bool> answer = routes.open(next);
    if (answer is bool) {
      if (run != _asked) return true;
      if (answer) onDrawn();
      return answer;
    }
    answer.then(
      (drawn) {
        if (run == _asked) drawn ? onDrawn() : onRefused();
      },
      onError: (Object error, StackTrace trace) {
        if (run == _asked) onRefused();
        Error.throwWithStackTrace(error, trace);
      },
    );
    return true;
  }

  /// Adds a step to the history, unless the browser is there already.
  void _enter(String href) {
    final web.Window window = web.window;
    if (href == window.location.href) {
      _step = _keyOf(window.history.state) ?? _newStep();
    } else {
      _step = _newKey();
      window.history.pushState(_step.toJS, '', href);
    }
    address = addressOf(window.location);
  }

  void _arrive({bool smooth = false}) {
    if (address.fragment.isNotEmpty) {
      _scrollToName(address, focuses: true, smooth: smooth);
    } else {
      _scrollTo(0, smooth: smooth);
      _focusPage();
    }
  }

  void _stepped(web.Event event) {
    // An address typed with another name is a step without a key.
    final String step =
        _keyOf((event as web.PopStateEvent).state) ?? _newStep();
    final Uri next = addressOf(web.window.location);
    void restore() {
      if (_places[step] case final double place) {
        _scrollTo(place);
      } else if (next.fragment.isNotEmpty) {
        _scrollToName(next);
      } else {
        _scrollTo(0);
      }
    }

    if (_samePage(next)) {
      _step = step;
      address = next;
      restore();
      return;
    }
    final web.Location location = web.window.location;
    final String href = location.href;
    void reload() =>
        href == location.href ? location.reload() : location.assign(href);
    final bool taken = _ask(next, () {
      _enter(href);
      afterBuild(() {
        restore();
        _focusPage();
      });
    }, reload);
    if (!taken) reload();
  }

  void _focusPage() {
    final String? id = routes.focus;
    if (id != null) _focus(web.document.getElementById(id));
  }

  void _focus(web.Element? box) {
    if (box != null && box.isA<web.HTMLElement>()) {
      focusBox(box as web.HTMLElement, scrolls: false);
    }
  }

  /// Scrolls to [y], again and again while the page is too short for it.
  void _scrollTo(double y, {bool smooth = false}) {
    final int run = ++_scrolls;
    final web.ScrollToOptions place = web.ScrollToOptions(
      left: 0,
      top: y,
      behavior: scrollBehavior(smooth),
    );
    int count = 0;
    void attempt() {
      if (run != _scrolls) return;
      web.window.scrollTo(place);
      if (!smooth &&
          (web.window.scrollY - y).abs() > 1 &&
          ++count < _scrollFrames) {
        _nextFrame(attempt);
      }
    }

    attempt();
  }

  void _scrollToName(Uri place, {bool focuses = false, bool smooth = false}) {
    final String id = nameIn(place);
    final int run = ++_scrolls;
    int count = 0;
    void attempt() {
      if (run != _scrolls) return;
      final web.Element? target = web.document.getElementById(id);
      if (target == null) {
        if (++count < _scrollFrames) _nextFrame(attempt);
        return;
      }
      final double start = web.window.scrollY;
      target.scrollIntoView();
      if (focuses) _focus(target);
      final double goal = web.window.scrollY;
      if (smooth && scrollBehavior(true) == 'smooth' && goal != start) {
        web.window
          ..scrollTo(web.ScrollToOptions(top: start, behavior: 'instant'))
          ..scrollTo(web.ScrollToOptions(top: goal, behavior: 'smooth'));
        _awaitPlace(run, target, goal);
      } else {
        _hold(run, target);
      }
    }

    attempt();
  }

  /// Waits for the end of a smooth scroll to [goal]. The visitor can end it
  /// anywhere else.
  void _awaitPlace(int run, web.Element target, double goal) {
    double last = web.window.scrollY;
    int rests = 0;
    void look() {
      if (run != _scrolls) return;
      final double y = web.window.scrollY;
      rests = y == last ? rests + 1 : 0;
      last = y;
      if ((y - goal).abs() <= 1) {
        target.scrollIntoView();
        _hold(run, target);
      } else if (rests < _restFrames) {
        _nextFrame(look);
      }
    }

    _nextFrame(look);
  }

  /// Keeps [target] in its place while pictures and fonts above it come late,
  /// until the visitor scrolls.
  void _hold(int run, web.Element target) {
    double placed = web.window.scrollY;
    int count = 0;
    void look() {
      if (run != _scrolls || web.window.scrollY != placed) return;
      target.scrollIntoView();
      placed = web.window.scrollY;
      if (++count < _settleFrames) _nextFrame(look);
    }

    _nextFrame(look);
  }

  void _nextFrame(VoidCallback callback) =>
      web.window.requestAnimationFrame(((double _) => callback()).toJS);

  String _newKey() =>
      '${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}-${_keys++}';

  /// Gives the step that the browser is at a key.
  String _newStep() {
    final String key = _newKey();
    web.window.history.replaceState(key.toJS, '');
    return key;
  }

  String? _keyOf(JSAny? state) => state != null && state.isA<JSString>()
      ? (state as JSString).toDart
      : null;

  void _load() {
    try {
      final String kept = web.window.sessionStorage.getItem(_store) ?? '';
      for (final String line in kept.split('\n')) {
        final int gap = line.indexOf(' ');
        if (gap < 0) continue;
        final double? place = double.tryParse(line.substring(gap + 1));
        if (place != null) _places[line.substring(0, gap)] = place;
      }
    } on Object {
      // A browser can refuse to keep anything. Then a reload starts at the top.
    }
  }

  void _save() {
    _places[_step] = web.window.scrollY;
    final int extra = math.max(0, _places.length - _kept);
    try {
      web.window.sessionStorage.setItem(
        _store,
        [
          for (final MapEntry(key: String key, value: double place)
              in _places.entries.skip(extra))
            '$key $place',
        ].join('\n'),
      );
    } on Object {
      // The same as in _load.
    }
  }
}
