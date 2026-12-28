import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:js_interop_unsafe';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/src/heading_fit.dart';
import 'package:arcane_ui_jaspr/src/page_files.dart';
import 'package:arcane_ui_jaspr/src/tab_rows.dart';
import 'package:jaspr/client.dart' as h;
import 'package:web/web.dart' as web;

export 'package:arcane_ui_jaspr/src/dom_tools.dart' show isApple;

// Pointer coordinates can be fractional under zoom and on scaled displays.
extension type _Pointer(JSObject _) implements JSObject {
  external double get clientX;
  external double get clientY;
}

class BrowserHistory implements RouteHistory {
  bool ready = false;
  @override
  Uri get location {
    final hash = web.window.location.hash;
    return !ready || hash.length < 2
        ? Uri(path: '/')
        : Uri.tryParse(hash.substring(1)) ?? Uri(path: '/');
  }

  @override
  Stream<Uri> get changes async* {
    // Match the static document first. Apply a deep link after initial hydration.
    await Future<void>.delayed(Duration.zero);
    ready = true;
    if (location.path != '/') yield location;
    yield* web.window.onPopState.map((_) => location);
  }

  @override
  void write(Uri location, {required bool replace}) {
    if (replace) {
      web.window.history.replaceState(null, '', '#$location');
    } else {
      web.window.history.pushState(null, '', '#$location');
    }
  }

  @override
  void back() => web.window.history.back();
}

RouteHistory history() => BrowserHistory();
Future<bool> confirm(String title, String message) async =>
    web.window.confirm('$title\n$message');
void notify(String message) {
  final el = web.HTMLDivElement()
    ..textContent = message
    ..setAttribute('role', 'status');
  el.style.cssText = 'position:fixed;bottom:16px;left:16px;right:16px;background:black;color:white;padding:16px;z-index:999;';
  web.document.body?.append(el);
  Timer(const Duration(seconds: 3), () => el.remove());
}

Future<Result<SharedFile>> _pick({
  bool photo = false,
  bool camera = false,
}) async {
  final input = web.HTMLInputElement()..type = 'file';
  if (photo) input.accept = 'image/*';
  if (camera) input.setAttribute('capture', 'environment');
  final Result<List<PageFile>> picked = await askFiles(input);
  return picked.ok
      ? Result.success(picked.value!.first)
      : Result.problem(picked.status, picked.error);
}

Future<Result<T>> _attempt<T>(FutureOr<T> Function() action) async {
  try {
    return Result.success(await action());
  } catch (e) {
    final message = e.toString();
    if (message.contains('AbortError')) {
      return Result.problem(ServiceStatus.cancelled, e);
    }
    if (message.contains('NotAllowedError') ||
        message.contains('SecurityError')) {
      return Result.problem(ServiceStatus.permissionDenied, e);
    }
    return Result.problem(ServiceStatus.failure, e);
  }
}

extension type _Editable(web.Element _) implements web.Element {
  external String get value;
  external set value(String text);
  external String get defaultValue;
  external int? get selectionEnd;
  external void setSelectionRange(int start, int end);
}

void writeValue(
  h.BuildContext context,
  String value, {
  bool onlyIfEmpty = false,
}) {
  final root = _element(context);
  final target = root != null && root.matches('input,textarea')
      ? root
      : root?.querySelector('input,textarea');
  if (target == null) return;
  final field = _Editable(target);
  // Avoid resetting selection or an in-progress IME composition.
  if (onlyIfEmpty && field.value.isNotEmpty) return;
  if (field.value != value) field.value = value;
}

/// What the field with this key shows, or null before it is there.
String? shownText(h.GlobalKey field) => switch (field.currentContext) {
  h.RenderObjectElement(renderObject: final h.DomRenderElement render) =>
    _Editable(render.node).value,
  _ => null,
};

String fieldText(h.BuildContext context) => _Editable(_element(context)!).value;

/// What the field that hears [event] holds.
String textOf(web.Event event) =>
    _Editable(event.currentTarget! as web.Element).value;

/// What the reader has typed into a field of the server before the app starts,
/// or null.
String? sentText(h.BuildContext context, String tag) {
  final web.Element? sent = sentElement(context, tag);
  if (sent == null) return null;
  final _Editable field = _Editable(sent);
  return field.value == field.defaultValue ? null : field.value;
}

/// The same for a list of choices.
String? sentChoice(h.BuildContext context) {
  final web.Element? sent = sentElement(context, 'select');
  if (sent == null) return null;
  final String value = _Editable(sent).value;
  final web.Element? first = sent.querySelector('option[selected]');
  return first?.getAttribute('value') == value ? null : value;
}

/// Whether the reader has unfolded the box of the server that the next element
/// takes over, or null without one.
bool? sentOpen(h.BuildContext context) =>
    sentElement(context, 'details')?.hasAttribute('open');

bool hasFocus(h.BuildContext context) =>
    _element(context) == web.document.activeElement;

/// Changes the text of a field. The caret keeps its distance from the end, so
/// it stays behind what the reader has just typed.
void replaceText(h.BuildContext context, String text) {
  final _Editable field = _Editable(_element(context)!);
  final String before = field.value;
  if (before == text) return;
  // Null in a field for an address or a number.
  final int? caret = field == web.document.activeElement
      ? field.selectionEnd
      : null;
  field.value = text;
  if (caret == null) return;
  final int place = math.max(0, text.length - before.length + caret);
  field.setSelectionRange(place, place);
}

/// Shows the option at [index] in a list of choices.
void writeChoice(h.BuildContext context, int index) {
  final web.HTMLSelectElement list =
      _element(context)! as web.HTMLSelectElement;
  if (list.selectedIndex != index) list.selectedIndex = index;
}

/// Lays a dialog over the page. Returns what gives the focus back to where it
/// was, as a browser does it only for a dialog that is still there. What an
/// earlier call returned comes in as [before] and stays in use.
VoidCallback openOver(h.BuildContext context, {VoidCallback? before}) {
  final web.HTMLDialogElement dialog =
      _element(context)! as web.HTMLDialogElement;
  final web.Element? from = web.document.activeElement;
  if (!dialog.open) dialog.showModal();
  return before ??
      () {
        final web.Element? now = web.document.activeElement;
        if (now != null && now != web.document.body) return;
        if (from == null || !from.isConnected) return;
        (from as web.HTMLElement).focus(web.FocusOptions(preventScroll: true));
      };
}

/// Focuses an editor that has just appeared, unless the reader is typing
/// somewhere else.
void focusEditor(h.BuildContext context) {
  final root = _element(context);
  final target = root != null && root.matches('input,textarea')
      ? root
      : root?.querySelector('input,textarea');
  final active = web.document.activeElement;
  if (target == null || active != null && active.matches('input,textarea')) {
    return;
  }
  (target as web.HTMLElement).focus();
}

/// Gives the focus to a control that asks for it, but takes it from no field.
void focusFirst(h.BuildContext context) {
  if (web.document.activeElement?.matches('input,textarea') ?? false) return;
  (_element(context) as web.HTMLElement?)?.focus();
}

/// What a server has sent and the next elements of [context] take over.
List<web.Node> _sentNodes(h.BuildContext context) {
  h.RenderObject? parent;
  context.visitAncestorElements((ancestor) {
    if (ancestor case final h.RenderObjectElement element) {
      parent = element.renderObject;
    }
    return parent == null;
  });
  return switch (parent) {
    final h.HydratableDomRenderObject region => region.toHydrate,
    _ => const [],
  };
}

/// The element of a server that the next one in this place takes over, if it
/// has the same tag.
web.Element? sentElement(h.BuildContext context, String tag) {
  for (final web.Node node in _sentNodes(context)) {
    if (node.isA<web.Element>() && (node as web.Element).localName == tag) {
      return node;
    }
  }
  return null;
}

/// A sheet in the head of the page, marked with [name].
class RuleSheet {
  final String name;
  web.HTMLStyleElement? _element;
  RuleSheet(this.name);

  web.CSSStyleSheet get _sheet {
    final web.HTMLStyleElement element = _element ??= web.HTMLStyleElement()
      ..setAttribute(name, '');
    if (!element.isConnected) web.document.head!.append(element);
    return element.sheet!;
  }

  /// Takes over the sheet that a server has put in front of the app, and
  /// returns its rules. Nothing may stand there when the app starts, or every
  /// element would leave the page and come back without its focus.
  String? take(h.BuildContext context) {
    final List<web.Node> sent = _sentNodes(context);
    for (final web.Node node in sent) {
      if (!node.isA<web.HTMLStyleElement>()) continue;
      final web.HTMLStyleElement style = node as web.HTMLStyleElement;
      if (!style.hasAttribute(name)) continue;
      final web.Node? lead = style.previousSibling;
      if (lead.isA<web.Text>() && lead!.textContent!.trim().isEmpty) {
        if (sent.remove(lead)) lead.parentNode!.removeChild(lead);
      }
      sent.remove(style);
      web.document.head!.append(style);
      _element = style;
      return style.textContent;
    }
    return null;
  }

  /// Adds a rule without a new reading of the others.
  void add(String rule) {
    final web.CSSStyleSheet sheet = _sheet;
    sheet.insertRule(rule, sheet.cssRules.length);
  }

  /// Makes [css] the whole sheet.
  void write(String css) {
    _sheet;
    if (_element!.textContent != css) _element!.textContent = css;
  }

  void dispose() => _element?.remove();
}

bool isOpen(h.BuildContext context) =>
    _element(context)?.hasAttribute('open') ?? false;

/// Hears a key after everything on the page, open popups included.
VoidCallback watchKeys(void Function(web.Event event) onKey) {
  final StreamSubscription<web.KeyboardEvent> keys = web
      .EventStreamProviders
      .keyDownEvent
      .forTarget(web.window)
      .listen(onKey);
  return keys.cancel;
}

void preserveInputs(h.BuildContext c) {
  final pending = <_Editable, String>{};
  final types = TextInputType.values.map(
    (type) => '.arcane-ui input[type=${type.name}]',
  );
  final inputs = web.document.querySelectorAll(
    [...types, '.arcane-ui textarea'].join(','),
  );
  for (var i = 0; i < inputs.length; i++) {
    final input = _Editable(inputs.item(i)! as web.Element);
    if (input.value != input.defaultValue) pending[input] = input.value;
  }
  if (pending.isEmpty) return;
  c.binding.addPostFrameCallback(() {
    for (final entry in pending.entries) {
      if (!entry.key.isConnected) continue;
      entry.key.value = entry.value;
      entry.key.dispatchEvent(web.InputEvent('input'));
    }
  });
}

PlatformServices services() {
  final nav = web.window.navigator;
  final s = PlatformServices(
    lifecycle: web.document.onVisibilityChange.map(
      (_) => web.document.hidden ? AppLifecycle.hidden : AppLifecycle.active,
    ),
  );
  if (const bool.fromEnvironment('ARCANE_SNAPSHOT')) {
    s.register(
      Operation.restoreSnapshot,
      (key) =>
          _attempt(() => web.window.sessionStorage.getItem('arcane.dev.$key')),
    );
    s.register(
      Operation.writeSnapshot,
      (entry) => _attempt<void>(
        () => web.window.sessionStorage.setItem(
          'arcane.dev.${entry.key}',
          entry.value,
        ),
      ),
    );
  }
  s.register(Operation.photo, (_) => _pick(photo: true));
  s.register(
    Operation.validateImage,
    (bytes) => _attempt<void>(() async {
      // Use the same source as Image.memory, including its CSP requirements.
      final image = web.HTMLImageElement()
        ..src = 'data:image/png;base64,${base64Encode(bytes)}';
      await image.decode().toDart;
    }),
  );
  s.register(Operation.pick, (_) => _pick());
  if (web.window.isSecureContext && web.HTMLInputElement().has('capture')) {
    s.register(Operation.camera, (_) => _pick(photo: true, camera: true));
  }
  s.register(Operation.save, (file) => _attempt<void>(() => download(file)));
  s.register(Files.saving, (file) => _attempt<void>(() => download(file)));
  s.register(Files.choosing, chooseFiles);
  if (choosesFolders) {
    s.register(Files.choosingFolder, (_) => chooseFolder());
  }
  if (web.window.isSecureContext && web.window.has('caches')) {
    JSString key(String name) =>
        '/__arcane_files__/${Uri.encodeComponent(safeName(name))}'.toJS;
    s.register(
      Operation.store,
      (file) => _attempt<void>(() async {
        final cache = await web.window.caches.open('arcane.files').toDart;
        final response = web.Response((await file.bytes()).toJS);
        await cache.put(key(file.name), response).toDart;
      }),
    );
    s.register(
      Operation.load,
      (name) => _attempt(() async {
        final cache = await web.window.caches.open('arcane.files').toDart;
        final response = await cache.match(key(name)).toDart;
        if (response == null) throw StateError('No saved file named $name');
        final bytes = (await response.arrayBuffer().toDart).toDart
            .asUint8List();
        return SharedFile.memory(name, bytes);
      }),
    );
  }
  s.register(
    Operation.read,
    (key) => _attempt(() => web.window.localStorage.getItem('arcane.$key')),
  );
  s.register(
    Operation.write,
    (entry) => _attempt<void>(
      () => web.window.localStorage.setItem('arcane.${entry.key}', entry.value),
    ),
  );
  if (web.window.isSecureContext && nav.has('clipboard')) {
    s.register(
      Operation.copy,
      (text) => _attempt<void>(() async {
        await nav.clipboard.writeText(text).toDart;
      }),
    );
    s.register(
      Operation.paste,
      (_) => _attempt<String>(
        () async => (await nav.clipboard.readText().toDart).toDart,
      ),
    );
  }
  if (nav.has('share')) {
    s.register(
      Operation.share,
      (text) => _attempt<void>(() async {
        await nav.share(web.ShareData(text: text)).toDart;
      }),
    );
  }
  s.register(
    Operation.open,
    (url) => _attempt<void>(() {
      if (!['https', 'http', 'mailto'].contains(url.scheme)) {
        throw ArgumentError.value(url);
      }
      web.window.open(url.toString(), '_blank', 'noopener,noreferrer');
    }),
  );
  s.register(Operation.online, (_) => Result.success(nav.onLine));
  s.register(Operation.device, (_) => Result.success(nav.userAgent));
  return s;
}

web.Element? _element(h.BuildContext c) {
  web.Element? found;
  void find(h.Element element) {
    if (found != null) return;
    if (element case h.RenderObjectElement(
      renderObject: final h.DomRenderElement render,
    )) {
      found = render.node;
    } else {
      element.visitChildElements(find);
    }
  }

  c.visitChildElements(find);
  return found;
}

// During pinch zoom the visual viewport shrinks without a keyboard.
// Keep the layout at its original scale so users can pan across it.
({double top, double bottom}) _occlusion() {
  final view = web.window.visualViewport;
  final height = web.window.innerHeight.toDouble();
  if (view == null || view.scale != 1 || view.height <= 0) {
    return (top: 0, bottom: 0);
  }
  final hidden = (height - view.height).clamp(0.0, height).toDouble();
  final top = view.offsetTop.clamp(0.0, hidden).toDouble();
  return (top: top, bottom: hidden - top);
}

VoidCallback watchAppearance(ValueChanged<SystemAppearance> onChange) {
  final dark = web.window.matchMedia('(prefers-color-scheme: dark)');
  final contrast = web.window.matchMedia('(prefers-contrast: more)');
  final forced = web.window.matchMedia('(forced-colors: active)');
  final motion = web.window.matchMedia('(prefers-reduced-motion: reduce)');
  final queries = [dark, contrast, forced, motion];
  void read() => onChange((
    brightness: dark.matches ? Brightness.dark : Brightness.light,
    highContrast: contrast.matches || forced.matches,
    reduceMotion: motion.matches,
  ));
  final listener = read.toJS;
  for (final query in queries) {
    query.addEventListener('change', listener);
  }
  read();
  return () {
    for (final query in queries) {
      query.removeEventListener('change', listener);
    }
  };
}

VoidCallback watchViewport(void Function(double top, double bottom) onChange) {
  void update() {
    final area = _occlusion();
    onChange(area.top, area.bottom);
  }

  final view = web.window.visualViewport;
  final callback = update.toJS;
  web.window.addEventListener('resize', callback);
  view?.addEventListener('resize', callback);
  view?.addEventListener('scroll', callback);
  update();
  return () {
    web.window.removeEventListener('resize', callback);
    view?.removeEventListener('resize', callback);
    view?.removeEventListener('scroll', callback);
  };
}

/// The stylesheet sets the smallest target of a finger on every theme root.
bool _touch(web.Element node) => !const {'', '0', '0px'}.contains(
  web.window.getComputedStyle(node).getPropertyValue('--touch').trim(),
);

/// A rectangle would include the scale of a panel that is still opening.
double _layoutWidth(web.Element node) =>
    double.tryParse(
      web.window.getComputedStyle(node).width.replaceAll('px', ''),
    ) ??
    node.getBoundingClientRect().width;

/// The width that a builder gets.
///
/// Content can need a scrollbar at one width and none at the width that the bar
/// leaves it. It would change between the two in every frame, so it keeps the
/// narrower one until a third width comes.
class _SteadyWidth {
  double? _last, _before, _wide, _narrow;
  JSAny? _drawn;
  bool _answer = false;

  static JSAny? get _now => web.document.timeline.currentTime;

  /// A size that changes in the frame of a report follows from that report.
  void changed() =>
      _answer = _drawn != null && _now.strictEquals(_drawn).toDart;

  double of(double next) {
    if (next != _last) {
      if (_answer && next == _before) {
        _wide = math.max(next, _last!);
        _narrow = math.min(next, _last!);
      } else if (next != _wide && next != _narrow) {
        _wide = _narrow = null;
      }
      _before = _answer ? _last : null;
      _last = next;
      _drawn = _now;
    }
    _answer = false;
    return _narrow ?? next;
  }
}

final Set<VoidCallback> _textSized = <VoidCallback>{};
VoidCallback? _stopText;

/// Calls [changed] with every new size of the root text. A page that keeps its
/// width reports nothing itself, so one hidden box is as wide as the text.
VoidCallback _watchText(VoidCallback changed) {
  if (_textSized.isEmpty) {
    final web.HTMLElement
    box = web.document.createElement('div') as web.HTMLElement
      ..setAttribute('aria-hidden', 'true')
      ..style.cssText =
          'position:fixed;top:0;left:0;width:1rem;height:0;visibility:hidden';
    web.document.body!.append(box);
    final web.ResizeObserver observer = web.ResizeObserver(
      (() {
        for (final VoidCallback listener in _textSized.toList()) {
          listener();
        }
      }).toJS,
    )..observe(box);
    _stopText = () {
      observer.disconnect();
      box.remove();
    };
  }
  _textSized.add(changed);
  return () {
    _textSized.remove(changed);
    if (_textSized.isEmpty) _stopText!();
  };
}

VoidCallback observe(h.BuildContext c, ValueChanged<BoxConstraints> resize) {
  final node = _element(c);
  if (node == null) return () {};
  // An expanded item of a bounded column takes what its siblings leave,
  // whatever the builder draws.
  final web.Element? parent = node.parentElement;
  final web.Element? slot =
      parent != null &&
          parent.matches('.arcane-bounded-column > * > .arcane-expanded')
      ? parent
      : null;
  final _SteadyWidth width = _SteadyWidth();
  // A live subtree can move into a same-origin tool window after mount.
  var owner = web.window;
  late final JSFunction callback;
  void listen(web.Window next) {
    owner.removeEventListener('resize', callback);
    owner.visualViewport?.removeEventListener('resize', callback);
    owner = next;
    owner.addEventListener('resize', callback);
    owner.visualViewport?.addEventListener('resize', callback);
  }

  void update() {
    final next = node.ownerDocument?.defaultView ?? web.window;
    if (next != owner) listen(next);
    final area = _occlusion();
    final double height =
        slot?.getBoundingClientRect().height ?? owner.innerHeight.toDouble();
    final size =
        double.tryParse(
          web.window
              .getComputedStyle(web.document.documentElement!)
              .fontSize
              .replaceAll('px', ''),
        ) ??
        16;
    resize(
      BoxConstraints(
        touch: _touch(node),
        viewportWidth: owner.innerWidth.toDouble(),
        maxWidth: width.of(_layoutWidth(node)),
        maxHeight: height,
        keyboardInset: area.top + area.bottom,
        textScale: size / 16,
      ),
    );
  }

  // A responsive rebuild can change this node's height. Run it outside
  // ResizeObserver delivery so WebKit can finish the current layout pass.
  int? frame;
  void schedule() {
    frame ??= web.window.requestAnimationFrame(
      ((num _) {
        frame = null;
        update();
      }).toJS,
    );
  }

  final web.ResizeObserver observer = web.ResizeObserver(
    (() {
      width.changed();
      schedule();
    }).toJS,
  )..observe(node);
  if (slot != null) observer.observe(slot);
  final VoidCallback stopText = _watchText(schedule);
  callback = update.toJS;
  listen(node.ownerDocument?.defaultView ?? web.window);
  // The observer reports a frame late, after content of a guessed width.
  if (node.getBoundingClientRect().width > 0) update();
  return () {
    observer.disconnect();
    stopText();
    if (frame != null) web.window.cancelAnimationFrame(frame!);
    owner.removeEventListener('resize', callback);
    owner.visualViewport?.removeEventListener('resize', callback);
  };
}

VoidCallback fitHeading(
  h.BuildContext c, {
  required double size,
  required String font,
  required bool fixed,
  required bool oneLine,
  required ValueChanged<double> report,
}) => watchHeading(
  _element(c)! as web.HTMLElement,
  size: size,
  font: font,
  fixed: fixed,
  oneLine: oneLine,
  report: report,
);

// Edge contact counts as intersecting in the DOM, even when the entire
// element is clipped. Request another notification at the first visible area.
web.IntersectionObserver _watchArea(
  web.Element node,
  ValueChanged<bool> update,
) => web.IntersectionObserver(
  ((
        JSArray<web.IntersectionObserverEntry> entries,
        web.IntersectionObserver _,
      ) {
        final entry = entries.toDart.last;
        final rect = entry.intersectionRect;
        update(entry.isIntersecting && rect.width > 0 && rect.height > 0);
      })
      .toJS,
  web.IntersectionObserverInit(threshold: 0.000001.toJS),
)..observe(node);

VoidCallback watchCssAnimation(
  h.BuildContext context,
  ValueChanged<bool> update,
) {
  final node = _element(context);
  if (node == null) return () {};
  // The moving part of a progress bar can leave its clipped track, and the
  // blocks of a classic bar start outside of it. Watch the stationary track.
  final bool runs =
      node.classList.contains('busy-bar') ||
      node.classList.contains('meter-march');
  final web.Element target = runs ? node.parentElement ?? node : node;
  final stop = _observeMotion(target, update);
  return () {
    stop();
    // Detached elements receive no further render pass. Clear the marker
    // on the animated node even when its parent was the observed track.
    node.removeAttribute('data-motion-visible');
  };
}

VoidCallback _observeMotion(web.Element node, ValueChanged<bool> update) {
  var visible = false, disposed = false;
  void sync() {
    if (!disposed) update(visible && !web.document.hidden);
  }

  final observer = _watchArea(node, (value) {
    visible = value;
    sync();
  });
  final listener = sync.toJS;
  web.document.addEventListener('visibilitychange', listener);
  return () {
    disposed = true;
    observer.disconnect();
    web.document.removeEventListener('visibilitychange', listener);
  };
}

VoidCallback watchMotionVisibility(
  h.BuildContext context,
  ValueChanged<bool> update, {
  VoidCallback? onReduced,
}) {
  final node = _element(context);
  if (node == null) return () {};
  final stop = _observeMotion(node, update);
  if (onReduced == null) return stop;
  final preference = web.window.matchMedia('(prefers-reduced-motion: reduce)');
  void check() {
    if (preference.matches) onReduced();
  }

  check();
  final listener = check.toJS;
  preference.addEventListener('change', listener);
  return () {
    stop();
    preference.removeEventListener('change', listener);
  };
}

VoidCallback animate(
  h.BuildContext c,
  AsciiField Function() field,
  AsciiMotionSettings Function() motionSettings,
) {
  final node = _element(c);
  if (node == null) return () {};
  final prefers = web.window.matchMedia('(prefers-reduced-motion: reduce)');
  var visible = false, disposed = false;
  double? x, y;
  (double, double)? pendingPointer;
  var tick = 0.0, sample = 0.0;
  var effect = field().effect;
  double? last, pointerExit;
  var nextSample = 0.0;
  var invalidated = true;
  final sampling = AsciiSampling();
  final cost = Stopwatch();
  int? previousWorkUs;
  int? frame;
  Timer? timer;
  late final JSFunction onFrame;
  void requestFrame() {
    timer = null;
    if (frame == null && visible && !disposed && !web.document.hidden) {
      frame = web.window.requestAnimationFrame(onFrame);
    }
  }

  void scheduleSample() {
    // Request the display frame shortly before the next 50 ms deadline.
    // Input and configuration changes can interrupt this sleep.
    final wait = (nextSample - web.window.performance.now() - 6).floor();
    if (wait > 0) {
      timer = Timer(Duration(milliseconds: wait), requestFrame);
    } else {
      requestFrame();
    }
  }

  void suspend() {
    timer?.cancel();
    if (frame != null) web.window.cancelAnimationFrame(frame!);
    frame = null;
    last = null;
    previousWorkUs = null;
    node.removeAttribute('data-animating');
  }

  final controller = field().controller;
  var transition = AsciiTransition();
  AsciiGrid? grid;
  final canvas = web.HTMLCanvasElement();
  final measure = canvas.context2D
    ..font = '12px ${web.window.getComputedStyle(node).fontFamily}';
  var cell = measure.measureText('M').width;
  web.DOMRect? backdrop;
  void draw(num time) {
    frame = null;
    if (disposed || !visible || web.document.hidden) return;
    final w = field();
    final settings = motionSettings();
    final moving = w.speed > 0 && settings.enabled && !prefers.matches;
    if (effect != w.effect) {
      // Every scene has its own origin. Keep the previous grid for the
      // reveal, but don't carry elapsed time across a scene change.
      effect = w.effect;
      tick = sample = 0;
      last = null;
    }
    final due = last == null || time >= nextSample - 1;
    if (moving && !invalidated && !due) {
      scheduleSample();
      return;
    }
    // A standalone field remains an interactive canvas when its clock
    // stops. A decorative backdrop must stay still behind its controls.
    if ((!moving && pointerExit != null) ||
        ((!settings.enabled || prefers.matches) && w.child != null)) {
      pointerExit = null;
      pendingPointer = null;
      x = y = null;
    }
    // Multiple pointer events can arrive in one display frame. Measure the
    // scene once, using the newest coordinates and the current layout.
    if (pendingPointer case (final clientX, final clientY)) {
      pendingPointer = null;
      final box = node.getBoundingClientRect();
      if (box.width > 0 && box.height > 0) {
        x = (clientX - box.left) / box.width;
        y = (clientY - box.top) / box.height;
      }
    }
    // Decay a moving brush over 270 ms, as in the original field. The
    // event and frame clocks have the same origin but can differ by a frame.
    final fade = pointerExit == null
        ? 1.0
        : (1 - (time - pointerExit!) / 270).clamp(0.0, 1.0);
    if (fade == 0) {
      x = y = pointerExit = null;
    }
    node.toggleAttribute('data-animating', moving);
    final interval = time - (last ?? time);
    final delta = interval.clamp(0, 100).toDouble();
    // Measure lateness against the deadline, excluding intentional sleep.
    final work = previousWorkUs;
    previousWorkUs = null;
    if (!moving) {
      sampling.reset();
    } else if (last != null && work != null) {
      final late = time - nextSample > 25;
      sampling.record(slow: work > 5000 || late, fast: work < 2000 && !late);
    }
    final speed = w.speed * settings.intensity;
    if (moving) tick += delta * speed / 100;
    // Local brushes can redraw at display cadence. Keep their underlying
    // geometry on the original 50 ms steps, even on a late display frame.
    final local =
        w.effect == AsciiEffect.nebula ||
        w.interaction != AsciiInteraction.scene;
    final step = speed * .5;
    if (due) {
      sample = local && step > 0 ? ((tick / step) + .02).floor() * step : tick;
      // Match the original ambient clock. On a 30 Hz display a 50 ms
      // interval spans two frames. Reusing the old deadline would alternate
      // two frames and one, causing the scene to judder after a late draw.
      nextSample = time.toDouble() + 50;
    }
    last = moving ? time.toDouble() : null;
    invalidated = false;
    cost
      ..reset()
      ..start();
    if (sampling.compact && node.getAttribute('data-sampling') != 'compact') {
      node.setAttribute('data-sampling', 'compact');
    } else if (!sampling.compact && node.hasAttribute('data-sampling')) {
      node.removeAttribute('data-sampling');
    }
    final scale = sampling.compact ? 1.4 : 1.0;
    final int cols, rows;
    if (w.usesFittedGrid) {
      final box = backdrop ??= node.getBoundingClientRect();
      (cols, rows) = AsciiField.backdropGrid(
        box.width.toDouble(),
        box.height.toDouble(),
        sampling.compact ? .7 : 1,
      );
      // A parent rebuild may replace the inline style without resizing the
      // field. Restore only missing or changed values, including when paused.
      final style = (node as web.HTMLElement).style;
      if (style.getPropertyValue('--scene-cols') != '$cols') {
        style.setProperty('--scene-cols', '$cols');
      }
      if (style.getPropertyValue('--scene-rows') != '$rows') {
        style.setProperty('--scene-rows', '$rows');
      }
    } else {
      cols = (node.clientWidth / (cell * scale)).floor().clamp(8, 160);
      rows = (node.clientHeight / (12 * scale)).floor().clamp(4, 56);
    }
    if (grid?.width != cols || grid?.height != rows || grid?.seed != w.seed) {
      grid = AsciiGrid(cols, rows, seed: w.seed);
      transition = AsciiTransition();
    }
    transition.update(grid!, w.effect, delta, moving: moving);
    controller?.attach(grid!);
    final planes = grid!.layers(
      w.effect,
      sample,
      motionPhase: tick,
      glyphs: w.glyphs,
      interaction: w.interaction,
      density: w.density,
      pointerStrength: fade * w.strength * settings.intensity,
      previous: transition.previous,
      progress: transition.progress,
      protectCenter: w.child != null,
      pointerX: x,
      pointerY: y,
    );
    for (final (index, layer) in planes.indexed) {
      final plane = node.children.item(index);
      if (plane == null) continue;
      final text = layer.isEmpty ? ' ' : layer;
      if (plane.textContent != text) plane.textContent = text;
    }
    cost.stop();
    if (moving) {
      previousWorkUs = cost.elapsedMicroseconds;
      scheduleSample();
    }
  }

  onFrame = draw.toJS;
  void wake() {
    invalidated = true;
    timer?.cancel();
    requestFrame();
  }

  // A font swap can change the column count without resizing the scene.
  unawaited(
    web.document.fonts.ready.toDart.then((_) {
      if (disposed) return;
      final width = measure.measureText('M').width;
      if (width == cell) return;
      cell = width;
      wake();
    }),
  );
  final observe = _watchArea(node, (value) {
    visible = value;
    if (visible) {
      wake();
    } else {
      suspend();
    }
  });
  final resize = web.ResizeObserver(
    (() {
      backdrop = null;
      wake();
    }).toJS,
  )..observe(node);
  final motion = (() {
    suspend();
    wake();
  }).toJS;
  web.document.addEventListener('visibilitychange', motion);
  prefers.addEventListener('change', motion);
  // Overlay controls are siblings of the glyph planes. Listen on their
  // common parent so pointer movement over the title reaches the field.
  final target = field().child == null ? node : node.parentElement ?? node;
  final moves = ((_Pointer e) {
    if (field().strength <= 0) return;
    if (field().child != null &&
        (!motionSettings().enabled || prefers.matches)) {
      return;
    }
    pointerExit = null;
    pendingPointer = (e.clientX, e.clientY);
    wake();
  }).toJS;
  target.addEventListener('pointermove', moves);
  target.addEventListener('pointerdown', moves);
  void clearPointer() {
    if ((pendingPointer == null && x == null) || pointerExit != null) return;
    pendingPointer = null;
    pointerExit = web.window.performance.now();
    wake();
  }

  final exits = clearPointer.toJS;
  // A mouse can still hover after release. Touch capture can end without
  // a move or leave, so discard the pending position on lift as well.
  final release = ((web.PointerEvent event) {
    if (event.pointerType != 'mouse') clearPointer();
  }).toJS;
  target.addEventListener('pointerup', release);
  target.addEventListener('pointerleave', exits);
  target.addEventListener('pointercancel', exits);
  // A paused scene still redraws when the host changes its effect.
  final config =
      web.MutationObserver(
        (() {
          wake();
        }).toJS,
      )..observe(
        node,
        web.MutationObserverInit(
          attributes: true,
          attributeFilter: [
            'data-scene'.toJS,
            if (field().usesFittedGrid) 'style'.toJS,
          ].toJS,
        ),
      );
  return () {
    suspend();
    controller?.detach(grid);
    disposed = true;
    observe.disconnect();
    resize.disconnect();
    config.disconnect();
    target.removeEventListener('pointermove', moves);
    target.removeEventListener('pointerdown', moves);
    target.removeEventListener('pointerup', release);
    target.removeEventListener('pointerleave', exits);
    target.removeEventListener('pointercancel', exits);
    prefers.removeEventListener('change', motion);
    web.document.removeEventListener('visibilitychange', motion);
  };
}

const String _controls =
    'a[href],button:enabled,input:enabled,select:enabled,textarea:enabled,'
    'summary,[tabindex]:not([tabindex="-1"])';

/// The control pressed last, until something takes the focus. Safari leaves
/// the focus on the page when a button is clicked.
web.HTMLElement? _pressed;

VoidCallback watchPresses() {
  final JSFunction press = ((web.Event event) {
    final web.EventTarget? target = event.target;
    _pressed = target.isA<web.Element>()
        ? (target as web.Element).closest(_controls) as web.HTMLElement?
        : null;
  }).toJS;
  final JSFunction focus = ((web.Event _) => _pressed = null).toJS;
  web.document.addEventListener('pointerdown', press, true.toJS);
  web.document.addEventListener('focusin', focus, true.toJS);
  return () {
    web.document.removeEventListener('pointerdown', press, true.toJS);
    web.document.removeEventListener('focusin', focus, true.toJS);
  };
}

/// Notes the focus before a theme rebuilds the page. The result returns it to
/// the same control, or to the one that took its place.
VoidCallback holdFocus() {
  final web.Element? active = web.document.activeElement;
  if (active == null || !active.isA<web.HTMLElement>()) return () {};
  final web.Element? layer = active.closest('dialog,[popover]');
  final web.Element scope = layer ?? web.document.body!;
  List<web.HTMLElement> within(String selector) {
    final web.NodeList nodes = scope.querySelectorAll(selector);
    return <web.HTMLElement>[
      for (int i = 0; i < nodes.length; i++) nodes.item(i)! as web.HTMLElement,
    ];
  }

  String name(web.Element node) =>
      node.getAttribute('data-day') ??
      node.getAttribute('aria-label') ??
      node.textContent!.trim();
  final int place = within(active.tagName).indexOf(active as web.HTMLElement);
  void give(web.HTMLElement? control) =>
      control?.focus(web.FocusOptions(preventScroll: true));
  // A dialog is shown again after the callbacks of the frame.
  return () => scheduleMicrotask(() {
    if (web.document.activeElement != web.document.body) return;
    if (active.isConnected) return give(active);
    final String label = name(active);
    final List<web.HTMLElement> peers = within(active.tagName);
    final Iterable<web.HTMLElement> twins = peers.where(
      (web.HTMLElement node) => label.isNotEmpty && name(node) == label,
    );
    if (layer == null) return give(twins.singleOrNull);
    give(
      twins.firstOrNull ??
          (label.isEmpty ? peers.elementAtOrNull(place) : null) ??
          within(_controls).firstOrNull,
    );
  });
}

class PanelController {
  web.HTMLDialogElement? _dialog;
  web.HTMLElement? _trigger;
  Panel? _panel;

  /// Whether the browser shows the dialog.
  bool get shows => _dialog != null;
  late final _outside = ((web.Event event) {
    final panel = _panel;
    final target = event.target;
    if (panel != null &&
        !panel.focusTrap &&
        panel.barrierDismissible &&
        target.isA<web.Node>() &&
        !_dialog!.contains(target as web.Node)) {
      panel.onClose?.call();
    }
  }).toJS;

  void sync(h.BuildContext context, Panel panel) {
    final dialog = _element(context) as web.HTMLDialogElement?;
    if (dialog == null) return;
    if (!panel.isOpen) {
      close(panel);
      return;
    }
    final previous = _panel;
    _panel = panel;
    if (previous == null) {
      _dialog = dialog;
      final active = web.document.activeElement;
      _trigger = active == web.document.body ? _pressed : null;
      if (_trigger == null && active.isA<web.HTMLElement>()) {
        _trigger = active as web.HTMLElement;
        // Own restoration even if restoreFocus changes while open.
        _trigger!.blur();
      }
    } else if (previous.focusTrap == panel.focusTrap) {
      return;
    } else {
      dialog.close();
      web.document.removeEventListener('click', _outside, true.toJS);
    }
    if (panel.focusTrap) {
      dialog.showModal();
    } else {
      dialog.show();
      web.document.addEventListener('click', _outside, true.toJS);
    }
    _enter(dialog);
  }

  /// A title bar puts its close button first, but a reader starts in the
  /// contents, and at the chosen one of several tabs. A control out of sight
  /// would scroll the first lines away.
  void _enter(web.HTMLDialogElement dialog) {
    const String passed = '[data-panel-close],[tabindex="-1"]:not([autofocus])';
    if (web.document.activeElement?.matches(passed) != true) return;
    final web.HTMLElement? first = dialog.querySelector(
      ':is($_controls):not($passed)',
    ) as web.HTMLElement?;
    if (first != null &&
        first.getBoundingClientRect().bottom <=
            dialog.getBoundingClientRect().bottom) {
      first.focus();
    }
  }

  void close(Panel panel) {
    final dialog = _dialog;
    if (dialog == null) return;
    web.document.removeEventListener('click', _outside, true.toJS);
    final active = web.document.activeElement;
    final restore =
        panel.restoreFocus &&
        (active == web.document.body || dialog.contains(active));
    dialog.close();
    if (restore && _trigger?.isConnected == true) _trigger!.focus();
    _dialog = null;
    _trigger = null;
    _panel = null;
  }
}

VoidCallback sampleSignal(
  h.BuildContext context,
  ValueChanged<double> advance, {
  int minIntervalMs = 100,
  VoidCallback? onReduced,
}) {
  final node = _element(context);
  if (node == null) return () {};
  final reduced = web.window.matchMedia('(prefers-reduced-motion: reduce)');
  var visible = false, disposed = false;
  int? frame;
  num? last;
  void tick(num timestamp) {
    frame = null;
    if (disposed || !visible || web.document.hidden || reduced.matches) return;
    last ??= timestamp;
    final delta = timestamp - last!;
    if (delta >= minIntervalMs) {
      last = timestamp;
      advance(delta.clamp(0, 250) / 1000);
    }
    if (!disposed) frame = web.window.requestAnimationFrame(tick.toJS);
  }

  void sync() {
    if (disposed || !visible || web.document.hidden || reduced.matches) {
      if (frame != null) web.window.cancelAnimationFrame(frame!);
      last = null;
      frame = null;
      if (!disposed && reduced.matches) onReduced?.call();
    } else {
      frame ??= web.window.requestAnimationFrame(tick.toJS);
    }
  }

  final observer = _watchArea(node, (value) {
    visible = value;
    sync();
  });
  final listener = sync.toJS;
  reduced.addEventListener('change', listener);
  web.document.addEventListener('visibilitychange', listener);
  return () {
    disposed = true;
    sync();
    reduced.removeEventListener('change', listener);
    web.document.removeEventListener('visibilitychange', listener);
    observer.disconnect();
  };
}

h.Component multilineText(String value) => h.Component.text(value);

/// Whether the main pointer can rest over a control, as a mouse does.
bool get hovers => web.window.matchMedia('(hover:hover)').matches;

/// Whether a submenu opens beside its row: a mouse, and room for two panels.
bool cascadesMenus() =>
    web.window.innerWidth >= 640 &&
    web.window.matchMedia('(hover:hover) and (pointer:fine)').matches;

/// Puts a submenu beside the row that opened it, on the side with room.
void _placeFlyout(web.HTMLElement panel, ({double top, double bottom}) area) {
  final owner = panel.parentElement!;
  final row = owner.querySelector(':scope>[aria-expanded=true]');
  if (row == null) return;
  if (!panel.matches(':popover-open')) panel.showPopover();
  final height = web.window.innerHeight - area.top - area.bottom;
  panel.style.maxHeight = '${math.max(48, height - 16)}px';
  final from = owner.getBoundingClientRect();
  final room = web.window.innerWidth - 8.0;
  final gap = panel.getAttribute('data-menu-style') == 'win95' ? -3 : 4;
  final right = from.right + gap;
  final left = from.left - gap - panel.offsetWidth;
  final fitsRight = right + panel.offsetWidth <= room;
  final after = panel.matches(':dir(rtl)')
      ? left < 8 && fitsRight
      : fitsRight || left < 8;
  final first =
      panel.querySelector(':scope>[data-menu-index]') as web.HTMLElement?;
  final top = row.getBoundingClientRect().top - (first?.offsetTop ?? 0);
  final lowest = web.window.innerHeight - area.bottom - panel.offsetHeight - 8;
  panel.style.left =
      '${(after ? right : left).clamp(8, math.max(8, room - panel.offsetWidth))}px';
  panel.style.top =
      '${top.clamp(area.top + 8, math.max(area.top + 8, lowest))}px';
}

/// Shows a level [fromTop] when it replaces another one in the same panel.
void focusMenu(
  h.BuildContext context,
  int? index, {
  int level = 0,
  bool fromTop = false,
}) {
  final selector = index == null
      ? '[aria-haspopup=menu],button[aria-expanded],[data-select-trigger],[data-combobox-trigger],[data-date-trigger]'
      : '[data-menu-level="$level"]>[data-menu-index="$index"]';
  final root = _element(context);
  final target = root?.querySelector(selector) as web.HTMLElement?;
  if (target == null) return;
  final submenu = target.closest('[data-menu-flyout]') as web.HTMLElement?;
  if (submenu != null) _placeFlyout(submenu, _occlusion());
  if (fromTop) target.parentElement!.scrollTop = 0;
  if (index != null) return focusRow(target);
  // Keep the document and any scrollable drawer at their existing offsets.
  target.focus(
    web.FocusOptions(
      preventScroll: root!.querySelector('[data-menu-fit-trigger]') != null,
    ),
  );
}

/// Focuses the trigger [step] places further in the menu bar around a menu,
/// and presses it to [open] its menu.
void turnMenubar(h.BuildContext context, int step, {required bool open}) {
  final web.Element menu = _element(context)!;
  final web.NodeList nodes = menu
      .closest('[data-menubar]')!
      .querySelectorAll('[data-menubar-trigger]:enabled');
  final List<web.HTMLElement> triggers = <web.HTMLElement>[
    for (int i = 0; i < nodes.length; i++) nodes.item(i)! as web.HTMLElement,
  ];
  final int from = triggers.indexWhere(
    (web.HTMLElement trigger) => menu.contains(trigger),
  );
  final web.HTMLElement next = triggers[(from + step) % triggers.length];
  next.focus();
  if (open) next.click();
}

/// Focuses a [row] of a popup or dialog and scrolls nothing around it, until
/// all of the row shows. Firefox otherwise stops short of its edge.
void focusRow(web.HTMLElement row) {
  final web.Element? popup = row.closest('[popover],dialog');
  if (popup == null) return row.focus();
  row.focus(web.FocusOptions(preventScroll: true));
  web.Element part = row;
  while (part != popup) {
    part = part.parentElement!;
    final web.HTMLElement view = part as web.HTMLElement;
    if (part != popup &&
        !const {
          'auto',
          'scroll',
        }.contains(web.window.getComputedStyle(view).overflowY)) {
      continue;
    }
    final web.DOMRect bounds = row.getBoundingClientRect();
    final double top = view.getBoundingClientRect().top + view.clientTop;
    final double bottom = top + view.clientHeight;
    // Safari scrolls by whole pixels.
    if (bounds.top < top) {
      view.scrollTop += (bounds.top - top).floor();
    } else if (bounds.bottom > bottom) {
      view.scrollTop += (bounds.bottom - bottom).ceil();
    }
  }
}

/// Focuses the field next to the button of [event], which can leave the page
/// with its own press.
void focusField(web.Event event) {
  web.Element? part = event.currentTarget as web.Element?;
  while ((part = part?.parentElement) != null) {
    final field = part!.querySelector(
      'input:enabled,[aria-haspopup=dialog]:enabled',
    );
    if (field != null) return (field as web.HTMLElement).focus();
  }
}

({double x, double y})? menuOrigin(web.MouseEvent event) {
  final pointer = _Pointer(event);
  if (pointer.clientX == 0 && pointer.clientY == 0 && event.button == 0) {
    return null;
  }
  final rect = (event.currentTarget as web.HTMLElement).getBoundingClientRect();
  return (x: pointer.clientX - rect.left, y: pointer.clientY - rect.top);
}

/// Where a [spot] of the window is from the trigger of a menu.
({double x, double y})? spotIn(h.BuildContext context, PointerSpot spot) {
  final web.DOMRect rect = _element(context)!.firstElementChild!
      .getBoundingClientRect();
  return (x: spot.x - rect.left, y: spot.y - rect.top);
}

/// Gives the focus back to what has it now, or null if nothing does.
VoidCallback? heldFocus() {
  final web.Element? held = web.document.activeElement;
  if (held == null || held == web.document.body) return null;
  return () =>
      (held as web.HTMLElement).focus(web.FocusOptions(preventScroll: true));
}

/// The size of the open popup [id]. A render writes the whole style attribute,
/// and a popup without its measured height loses its scroll offset.
Map<String, String> popupSize(String id, {bool fitted = false}) {
  final popup = web.document.getElementById(id) as web.HTMLElement?;
  if (popup == null) return const {};
  return {
    for (final name in [
      if (fitted) 'width',
      'max-height',
      '--date-width',
      '--menu-trigger-width',
      '--menu-span',
    ])
      if (popup.style.getPropertyValue(name) case final value
          when value.isNotEmpty)
        name: value,
  };
}

/// The open popups that Escape closes, the last one on top.
final List<Object> _popups = [];

/// The popover remains in the themed subtree while painting above clipping
/// ancestors. Track scroll containers as well as viewport and content changes.
VoidCallback anchorMenu(
  h.BuildContext context,
  DropdownAlignment alignment,
  VoidCallback dismiss, {
  ({double x, double y})? origin,
  ArcaneHoverCard? floating,
  VoidCallback? onEscape,
}) {
  final root = _element(context)!;
  final popup = root.lastElementChild as web.HTMLElement;
  final fitTrigger = popup.hasAttribute('data-menu-fit-trigger');
  final combo = popup.hasAttribute('data-combobox-popup');
  final date = popup.getAttribute('data-date-popup');
  final select = popup.hasAttribute('data-select-popup');
  final button =
      (date != null
              ? root.querySelector('[data-date-trigger]')
              : combo
              ? root.querySelector('[data-combobox-trigger]')
              // The hint of a trigger is drawn around it.
              : root.querySelector(
                  ':scope>:not([data-hinted]),:scope>[data-hinted]>*',
                ))
          as web.HTMLElement;
  // A hint may tell why its button is disabled.
  final String blocked =
      floating == null || floating.triggerType == FloatingTrigger.click
      ? ':disabled,fieldset:disabled *'
      : 'fieldset:disabled *';
  if (button.matches(blocked)) {
    dismiss();
    return () {};
  }
  bool disposed = false;
  late final web.MutationObserver restyle;
  void position() {
    if (disposed || !popup.isConnected) return;
    final rect = button.getBoundingClientRect();
    final width = web.window.innerWidth;
    final area = _occlusion();
    final height = web.window.innerHeight - area.top - area.bottom;
    final triggerTop = rect.top - area.top;
    final triggerBottom = rect.bottom - area.top;
    if (triggerBottom < 0 ||
        triggerTop > height ||
        rect.left > width ||
        rect.right < 0) {
      dismiss();
      return;
    }
    if (floating != null) {
      popup.style.maxHeight = '${(height - 16).clamp(0, height)}px';
      final point = placeFloating(
        anchor: (
          left: rect.left,
          top: triggerTop,
          width: rect.width,
          height: rect.height,
        ),
        viewportWidth: width.toDouble(),
        viewportHeight: height.toDouble(),
        width: popup.offsetWidth.toDouble(),
        height: popup.offsetHeight.toDouble(),
        position: floating.position,
        // The tail of a balloon needs room to reach its speaker.
        offset: popup.getAttribute('data-balloon') == 'tail'
            ? math.max(floating.offset.toDouble(), 18)
            : floating.offset.toDouble(),
        rtl: web.window.getComputedStyle(button).direction == 'rtl',
      );
      popup.setAttribute(
        'data-floating-edge',
        point.top + popup.offsetHeight <= triggerTop
            ? 'bottom'
            : point.top >= triggerBottom
            ? 'top'
            : point.left + popup.offsetWidth <= rect.left
            ? 'right'
            : 'left',
      );
      popup.style.setProperty(
        '--floating-aim-x',
        '${rect.left + rect.width / 2 - point.left}px',
      );
      popup.style.setProperty(
        '--floating-aim-y',
        '${triggerTop + rect.height / 2 - point.top}px',
      );
      popup.style.left = '${point.left}px';
      popup.style.top = '${area.top + point.top}px';
      return;
    }
    final style = popup.getAttribute('data-menu-style');
    // Keep a lifted print button's popover at its resting anchor.
    final resting =
        popup.hasAttribute('data-menu-anchor-width') &&
            (style == 'neubrutalism' || style == 'neucomic')
        ? root.getBoundingClientRect()
        : null;
    final anchorTop = resting != null
        ? resting.top - area.top
        : triggerTop + (origin?.y ?? 0);
    final anchorBottom = resting != null
        ? resting.bottom - area.top
        : origin == null
        ? triggerBottom
        : anchorTop;
    final bar = popup.hasAttribute('data-menubar-panel');
    if (date != null) {
      popup.style.setProperty(
        '--date-width',
        '${root.getBoundingClientRect().width}px',
      );
    }
    // Minimalism rows reach the panel's edge, so its context menu opens just
    // off the pointer.
    final nudge = origin != null && style == 'minimalism' ? 2 : 0;
    final gap = date != null
        ? switch (date) {
            'win95' => 2,
            'neucomic' || 'neubrutalism' => 16,
            'minimalism' => 0,
            _ => 8,
          }
        : popup.hasAttribute('data-context-panel')
        ? nudge
        : popup.getAttribute('data-floating-style') == 'neubrutalism'
        ? 8
        : switch ((style, bar)) {
            ('win95', true) => 1,
            ('ascii', false) ||
            ('win95', false) ||
            ('neucomic' || 'neubrutalism', true) => 0,
            // The panel hangs from the rule of its trigger.
            ('minimalism', _) => 0,
            ('ascii' || 'shadcn', true) ||
            ('neon' || 'neucomic' || 'neubrutalism', _) => 8,
            _ => 4,
          };
    final inset = bar && style == 'shadcn' ? 4 : 0;
    if (fitTrigger) {
      popup.style.setProperty('--menu-trigger-width', '${rect.width}px');
    } else if (select || combo) {
      final minimum = select ? 192 : 0;
      popup.style.width =
          '${rect.width.ceil().clamp(minimum, width < minimum + 16 ? minimum : width - 16)}px';
    } else if (popup.hasAttribute('data-menu-anchor-width')) {
      // A dropdown spans its enclosing control, rounding fractional columns
      // outwards, and grows past a narrow one until its labels fit.
      popup.style.setProperty('--menu-span', '0px');
      final span = math.max(
        root.getBoundingClientRect().width,
        _layoutWidth(popup),
      );
      popup.style.setProperty('--menu-span', '${span.ceil()}px');
    }
    final availableAbove = anchorTop - gap - 8;
    final availableBelow = height - anchorBottom - gap - 8;
    final above =
        availableBelow < popup.scrollHeight && availableAbove > availableBelow;
    // A month covers its field before it scrolls. The bar would take the width
    // of the days.
    final available = date != null
        ? height - 16
        : above
        ? availableAbove
        : availableBelow;
    // Height at which a list of choices scrolls in a taller window. The rows
    // of a select are taller than those of a combobox.
    final int? rows = switch (style) {
      _ when !combo && !select => null,
      'neubrutalism' => null,
      'knowledgeBase' => 400,
      _ when select => 400,
      _ => 320,
    };
    final limit = rows != null && height > rows + 16 ? rows : height - 16;
    popup.style.maxHeight = '${available.clamp(48, limit < 48 ? 48 : limit)}px';
    final bool mirrored = button.matches(':dir(rtl)');
    final left = origin != null
        ? rect.left +
              origin.x +
              (mirrored == (alignment == DropdownAlignment.right)
                  ? nudge
                  : -popup.offsetWidth - nudge)
        : switch (alignment) {
            DropdownAlignment.left when mirrored =>
              (resting?.right ?? rect.right) - popup.offsetWidth + inset,
            DropdownAlignment.left => (resting?.left ?? rect.left) - inset,
            DropdownAlignment.center =>
              rect.left + (rect.width - popup.offsetWidth) / 2,
            DropdownAlignment.right when mirrored => rect.left,
            DropdownAlignment.right => rect.right - popup.offsetWidth,
          };
    final top = above
        ? anchorTop - popup.offsetHeight - gap
        : anchorBottom + gap;
    final double side = ((width - popup.offsetWidth) / 2).clamp(0, 8);
    popup.style.left =
        '${left.clamp(side, math.max(side, width - popup.offsetWidth - side))}px';
    popup.style.top =
        '${area.top + top.clamp(8, (height - popup.offsetHeight - 8).clamp(8, double.infinity))}px';
  }

  void place() {
    final offset = popup.scrollTop;
    position();
    // The search for a width can lay the rows out shorter for a moment.
    if (popup.scrollTop != offset) popup.scrollTop = offset;
    final submenus = popup.querySelectorAll('[data-menu-flyout]');
    for (int i = 0; i < submenus.length; i++) {
      _placeFlyout(submenus.item(i)! as web.HTMLElement, _occlusion());
    }
    restyle.takeRecords();
  }

  // A render writes the whole style attribute, which drops the position.
  restyle = web.MutationObserver(place.toJS);
  restyle.observe(
    popup,
    web.MutationObserverInit(
      attributes: true,
      attributeFilter: ['style'.toJS].toJS,
      childList: popup.hasAttribute('data-menu-level'),
      subtree: popup.hasAttribute('data-menu-level'),
    ),
  );
  if (popup.hasProperty('showPopover'.toJS).toDart &&
      !popup.matches(':popover-open')) {
    popup.showPopover();
  }
  if (fitTrigger) place();
  if (date != null || combo) {
    place();
    final target = date == null
        ? popup.querySelector('input:enabled, [role=option]:enabled')
        : popup.querySelector('[data-day][tabindex="0"]:enabled');
    (target as web.HTMLElement? ?? popup).focus(
      web.FocusOptions(preventScroll: true),
    );
  }
  // A press beside the rows or on a disabled one focuses the popup itself,
  // where no key would reach a row.
  final keepRow = ((web.FocusEvent event) {
    final row = relatedFocus(event);
    if (row != null &&
        popup.contains(row) &&
        (event.target as web.Element).hasAttribute('popover')) {
      row.focus(web.FocusOptions(preventScroll: true));
    }
  }).toJS;
  if (floating == null) popup.addEventListener('focusin', keepRow);
  int? placementFrame;
  final observer = web.ResizeObserver(
    (JSArray<web.ResizeObserverEntry> _, web.ResizeObserver _) {
      // New rows or a filter can flip the popup and change its height. Avoid
      // resizing the observed element inside WebKit's current layout pass.
      placementFrame ??= web.window.requestAnimationFrame(
        ((num _) {
          placementFrame = null;
          place();
        }).toJS,
      );
    }.toJS,
  );
  observer.observe(button);
  observer.observe(popup);
  if (date != null || popup.hasAttribute('data-menu-anchor-width')) {
    observer.observe(root);
  }
  final fieldsets = web.MutationObserver(
    (() {
      if (!disposed && button.matches(blocked)) {
        dismiss();
      }
    }).toJS,
  );
  for (
    var group = button.closest('fieldset');
    group != null;
    group = group.parentElement?.closest('fieldset')
  ) {
    fieldsets.observe(
      group,
      web.MutationObserverInit(
        attributes: true,
        attributeFilter: ['disabled'.toJS].toJS,
      ),
    );
  }
  final move = ((web.Event event) {
    // An open submenu follows its row through a scrolled menu.
    if (event.target != popup ||
        popup.querySelector('[data-menu-flyout]') != null) {
      place();
    }
  }).toJS;
  final outside = ((web.Event event) {
    if ((floating?.closeOnOutsideClick ?? true) &&
        !root.contains(event.target as web.Node?)) {
      dismiss();
      if (fitTrigger && event.type == 'pointerdown') {
        // Give an outside control its ordinary focus. A click on blank
        // space would otherwise leave keyboard navigation at the body.
        web.window.requestAnimationFrame(
          ((num _) {
            if (button.isConnected &&
                web.document.activeElement == web.document.body) {
              button.focus(web.FocusOptions(preventScroll: true));
            }
          }).toJS,
        );
      }
    }
  }).toJS;
  final Object turn = Object();
  final bool hint = floating?.triggerType == FloatingTrigger.hover;
  final escape = ((web.KeyboardEvent event) {
    if (disposed || event.defaultPrevented || event.key != 'Escape') return;
    if (event.currentTarget != root) {
      // A hint under the pointer goes too, and the key goes on to the page.
      if (hint) return onEscape!();
      if (!identical(_popups.lastOrNull, turn)) return;
    }
    event.preventDefault();
    onEscape!();
  }).toJS;
  if (onEscape != null) {
    if (!hint) _popups.add(turn);
    // A dialog around the popup takes the key before the page hears it.
    root.addEventListener('keydown', escape);
    web.document.addEventListener('keydown', escape);
  }
  web.document.addEventListener('pointerdown', outside, true.toJS);
  web.document.addEventListener('focusin', outside, true.toJS);
  web.document.addEventListener('scroll', move, true.toJS);
  final stopViewport = watchViewport((_, _) => place());
  return () {
    disposed = true;
    observer.disconnect();
    restyle.disconnect();
    popup.removeEventListener('focusin', keepRow);
    if (placementFrame != null) {
      web.window.cancelAnimationFrame(placementFrame!);
    }
    fieldsets.disconnect();
    _popups.remove(turn);
    root.removeEventListener('keydown', escape);
    web.document.removeEventListener('keydown', escape);
    web.document.removeEventListener('pointerdown', outside, true.toJS);
    web.document.removeEventListener('focusin', outside, true.toJS);
    web.document.removeEventListener('scroll', move, true.toJS);
    stopViewport();
  };
}

web.HTMLElement? relatedFocus(web.FocusEvent event) {
  final target = event.relatedTarget;
  return target != null && target.isA<web.HTMLElement>()
      ? target as web.HTMLElement
      : null;
}

bool imageComplete(h.BuildContext context) {
  final node = _element(context);
  if (node == null) return false;
  final image = node.isA<web.HTMLImageElement>()
      ? node
      : node.querySelector('img');
  return image != null && (image as web.HTMLImageElement).complete;
}

bool brokenAvatar(h.BuildContext context) {
  final node = _element(context);
  if (node == null || !node.isA<web.HTMLImageElement>()) return false;
  final image = node as web.HTMLImageElement;
  return image.complete && image.naturalWidth == 0;
}

double resizeCoordinate(web.PointerEvent event, bool horizontal) =>
    horizontal ? _Pointer(event).clientX : _Pointer(event).clientY;

double? setVirtualOffset(h.BuildContext context, double offset) {
  final node = _element(context);
  if (node == null) return null;
  node.scrollTop = offset;
  // The browser can round a fractional offset to a device pixel.
  return node.scrollTop.toDouble();
}

VoidCallback rememberScroll(h.BuildContext context, String id) {
  final node = _element(context);
  if (node == null) return () {};
  final key = 'arcane:scroll:$id';
  try {
    final storage = web.window.sessionStorage;
    void persist() {
      try {
        storage.setItem(key, node.scrollTop.toString());
      } on Object {
        // Storage can become unavailable while the view stays open.
      }
    }

    // The element can receive input before the first post-frame callback.
    // Do not rewind an already scrolled rail to the old session offset.
    if (node.scrollTop != 0) {
      persist();
    } else {
      final offset = double.tryParse(storage.getItem(key) ?? '');
      if (offset != null && offset.isFinite && offset >= 0) {
        node.scrollTop = offset;
      }
    }
    final save = ((web.Event _) => persist()).toJS;
    node.addEventListener('scroll', save);
    return () => node.removeEventListener('scroll', save);
  } on Object {
    // Private browsing can disallow session storage.
    return () {};
  }
}

void focusFloating(h.BuildContext context, bool popup) {
  final root = _element(context);
  final selector = popup ? ':scope>[popover]' : 'button,[tabindex]';
  (root?.querySelector(selector) as web.HTMLElement?)?.focus();
}

/// Gives the focus back to the trigger of a popup that goes away with it.
void leaveFloating(h.BuildContext context) {
  final web.Element? popup = _element(context)
      ?.querySelector(':scope > [popover]');
  if (popup?.contains(web.document.activeElement) ?? false) {
    focusFloating(context, false);
  }
}

void paintCarousel(h.BuildContext context, CarouselTrack track) {
  final node = _element(context);
  if (node == null || node.children.length != track.length) return;
  final direction = web.window.getComputedStyle(node).direction == 'rtl'
      ? -1
      : 1;
  for (var i = 0; i < track.length; i++) {
    final child = node.children.item(i)! as web.HTMLElement;
    final delta = direction * (track.slot(i) - i);
    child.style.transform =
        'translateX(calc((100% + ${track.config.gap}px) * $delta))';
    final inert = !track.interactive(i);
    if (child.inert != inert) child.inert = inert;
  }
}

web.HTMLElement? _tabStrip(h.BuildContext context) =>
    _element(context)?.querySelector(':scope > [role=tablist]')
        as web.HTMLElement?;

void stackTabs(h.BuildContext context) {
  if (_tabStrip(context) case final web.HTMLElement strip) stackTabRows(strip);
}

/// Stacks the tabs again whenever the strip or its font changes.
VoidCallback watchTabs(h.BuildContext context) {
  final web.HTMLElement? strip = _tabStrip(context);
  if (strip == null) return () {};
  int? frame;
  final JSFunction again = (() {
    frame ??= web.window.requestAnimationFrame(
      ((num _) {
        frame = null;
        stackTabRows(strip);
      }).toJS,
    );
  }).toJS;
  final web.ResizeObserver observer = web.ResizeObserver(again)..observe(strip);
  web.document.fonts.addEventListener('loadingdone', again);
  return () {
    observer.disconnect();
    web.document.fonts.removeEventListener('loadingdone', again);
    if (frame case final int id?) web.window.cancelAnimationFrame(id);
  };
}

/// Scrolls the strip, and nothing around it, until its selected tab shows.
/// A late font widens the tabs and a turned phone resizes the strip, so it
/// looks again until somebody scrolls the strip.
VoidCallback revealTab(h.BuildContext context) {
  final web.HTMLElement? strip = _tabStrip(context);
  if (strip == null) return () {};
  double? left;
  // A wider strip scrolls back as far as it must, which nobody asked for.
  bool scrolled(double from) {
    final int end = strip.scrollWidth - strip.clientWidth;
    return (strip.scrollLeft.abs() - math.min(from.abs(), end)).abs() > 1;
  }

  final JSFunction reveal = (() {
    final web.Element? tab = strip.querySelector(
      ':scope > [aria-selected=true]',
    );
    if (tab == null) return;
    if (left case final double from? when scrolled(from)) return;
    final web.DOMRect row = strip.getBoundingClientRect();
    final web.DOMRect box = tab.getBoundingClientRect();
    if (box.left < row.left || box.right > row.right) {
      strip.scrollLeft += (box.left + box.right - row.left - row.right) / 2;
    }
    left = strip.scrollLeft;
  }).toJS;
  reveal.callAsFunction();
  final web.ResizeObserver observer = web.ResizeObserver(reveal)
    ..observe(strip);
  for (int i = 0; i < strip.children.length; i++) {
    observer.observe(strip.children.item(i)!);
  }
  return () => observer.disconnect();
}

VoidCallback observeGallery(
  h.BuildContext context,
  void Function(List<double>, bool) resize,
) {
  final node = _element(context);
  if (node == null) return () {};
  final tiles = node.querySelectorAll(':scope > [data-gallery-tile]');
  void measure() {
    final heights = [
      for (var i = 0; i < tiles.length; i++)
        (tiles.item(i)! as web.Element)
            .getBoundingClientRect()
            .height
            .toDouble(),
    ];
    if (heights.every((h) => h > 0)) {
      resize(heights, web.window.getComputedStyle(node).direction == 'rtl');
    }
  }

  final observer = web.ResizeObserver(measure.toJS);
  for (var i = 0; i < tiles.length; i++) {
    observer.observe(tiles.item(i)! as web.Element);
  }
  final direction = web.MutationObserver(measure.toJS);
  for (web.Element? e = node; e != null; e = e.parentElement) {
    direction.observe(
      e,
      web.MutationObserverInit(
        attributes: true,
        attributeFilter: ['dir'.toJS].toJS,
      ),
    );
  }
  return () {
    observer.disconnect();
    direction.disconnect();
  };
}

void syncTableCheckbox(h.BuildContext context, bool? value) {
  final input =
      _element(context)?.querySelector('input') as web.HTMLInputElement?;
  if (input != null) {
    input.checked = value == true;
    input.indeterminate = value == null;
  }
}

void reveal(h.BuildContext context) => _element(context)?.scrollIntoView();
