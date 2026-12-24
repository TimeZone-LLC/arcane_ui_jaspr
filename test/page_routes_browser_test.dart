@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/styled.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' as h;
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/live_page.dart';

typedef _Answer = FutureOr<bool> Function(Uri address, VoidCallback show);

const Slot<Null> _raw = Slot<Null>('raw');

const Map<String, String> _links = {
  'home': '/',
  'games': '/games',
  'sorted': '/games?sort=new',
  'spot': '/games#spot',
  'low': '#low',
  'start': '#',
  'plain': '/plain',
  'other': 'https://example.com/games',
};

StyledBox _link(String id, String href, {bool newTab = false}) => StyledBox(
  tag: BoxTag.a,
  id: 'to $id',
  href: href,
  newTab: newTab,
  children: [TextRun(id)],
);

/// Two long pages and a set of links on both.
class _Site extends StatefulWidget {
  final _Answer answer;
  final bool smooth;

  /// Whether each page names a box of its own for the focus.
  final bool titles;
  final void Function(PageWindow window)? onBuild;
  const _Site(
    this.answer, {
    this.smooth = false,
    this.titles = false,
    this.onBuild,
  });
  @override
  State<_Site> createState() => _SiteState();
}

class _SiteState extends State<_Site> {
  String _path = web.window.location.pathname;

  void _show(Uri address) => setState(() => _path = address.path);

  Widget _content(BuildContext context) {
    widget.onBuild?.call(PageWindow.of(context));
    return StyledBox(
      children: [
        StyledBox(
          styles: const [
            BoxStyle(position: BoxPosition.fixed, top: Length.px(0)),
          ],
          children: [
            for (final MapEntry(key: String id, value: String href)
                in _links.entries)
              _link(id, href),
            _link('tab', '/games', newTab: true),
          ],
        ),
        StyledBox(
          id: 'main',
          key: ValueKey(_path),
          children: [
            TextRun('Page $_path'),
            StyledBox(id: 'title $_path'),
            block('space', height: 1500),
            const StyledBox(id: 'über'),
            block(_path == '/' ? 'low' : 'spot'),
            block('rest', height: 2000),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => StyledPage(
    style: const BoxStyle(),
    scrollInset: 60,
    routes: PageRoutes(
      open: (address) => widget.answer(address, () => _show(address)),
      focus: widget.titles ? 'title $_path' : 'main',
      smooth: widget.smooth,
    ),
    child: Builder(builder: _content),
  );
}

bool _atOnce(Uri address, VoidCallback show) {
  if (address.path == '/plain') return false;
  show();
  return true;
}

Future<void> _pump(ClientTester tester, _Site site) async {
  tester.pumpComponent(StyledApp(child: site));
  await pumpEventQueue();
}

bool _click(String link, [web.MouseEventInit? init]) => click('to $link', init);

String get _page => one('main').firstChild!.textContent!;
String get _path => web.window.location.pathname;
double get _y => web.window.scrollY;
double _top(String id) => one(id).getBoundingClientRect().top;

Future<void> _back() async {
  final Completer<void> stepped = Completer<void>();
  web.window.addEventListener(
    'popstate',
    ((web.Event _) => stepped.complete()).toJS,
    web.AddEventListenerOptions(once: true),
  );
  web.window.history.back();
  await stepped.future;
  await pumpEventQueue();
}

extension type _Departure(JSObject _) implements web.Event {
  external String get navigationType;
  external _Destination get destination;
}

extension type _Destination(JSObject _) implements JSObject {
  external String get url;
  external bool get sameDocument;
}

/// Records where the browser wants to go and keeps it here.
List<String> _departures() {
  final List<String> found = [];
  final web.EventTarget navigation =
      (web.window as JSObject)['navigation']! as web.EventTarget;
  final JSFunction listener = ((_Departure event) {
    if (event.destination.sameDocument) return;
    found.add('${event.navigationType} ${event.destination.url}');
    event.preventDefault();
  }).toJS;
  navigation.addEventListener('navigate', listener);
  addTearDown(() => navigation.removeEventListener('navigate', listener));
  return found;
}

void main() {
  setUp(() {
    windowSize(900, 600);
    web.window.sessionStorage.clear();
    web.window.history.replaceState(null, '', '/');
    web.window.scrollTo(0.toJS, 0);
  });

  testClient('a link shows the page without loading it', (tester) async {
    final List<Uri> asked = [];
    late PageWindow window;
    await _pump(
      tester,
      _Site((address, show) {
        asked.add(address);
        expect(_path, '/');
        return _atOnce(address, show);
      }, onBuild: (value) => window = value),
    );
    expect(web.window.history.scrollRestoration, 'manual');
    expect(asked, isEmpty);
    web.window.scrollTo(0.toJS, 700);
    final int steps = web.window.history.length;
    expect(_click('spot'), isTrue);
    await pumpEventQueue();
    expect(asked, [Uri.parse('${web.window.location.origin}/games#spot')]);
    expect(_page, 'Page /games');
    expect(web.window.location.hash, '#spot');
    expect(window.address, asked.single);
    expect(web.window.history.length, greaterThanOrEqualTo(steps));
    expect(_top('spot'), 60);
    expect(web.document.activeElement, one('spot'));
  });

  testClient('a new page starts at its top with the focus on its box', (
    tester,
  ) async {
    await _pump(tester, const _Site(_atOnce));
    web.window.scrollTo(0.toJS, 700);
    one('to games').focus();
    _click('games');
    await pumpEventQueue();
    expect(_y, 0);
    expect(web.document.activeElement, one('main'));
    one('to games').focus();
    expect(one('main').hasAttribute('tabindex'), isFalse);
  });

  testClient('the page that has come names the box for the focus', (
    tester,
  ) async {
    await _pump(tester, const _Site(_atOnce, titles: true));
    _click('games');
    await pumpEventQueue();
    expect(web.document.activeElement, one('title /games'));
    await _back();
    expect(web.document.activeElement, one('title /'));
    _click('spot');
    await pumpEventQueue();
    expect(web.document.activeElement, one('spot'));
  });

  testClient('the browser keeps the clicks that are not plain', (tester) async {
    await _pump(tester, _Site((_, _) => fail('The browser has this one')));
    web.MouseEventInit press({
      bool ctrl = false,
      bool shift = false,
      bool alt = false,
      bool meta = false,
      int button = 0,
    }) => web.MouseEventInit(
      bubbles: true,
      cancelable: true,
      ctrlKey: ctrl,
      shiftKey: shift,
      altKey: alt,
      metaKey: meta,
      button: button,
    );
    expect(_click('games', press(ctrl: true)), isFalse);
    expect(_click('games', press(shift: true)), isFalse);
    expect(_click('games', press(alt: true)), isFalse);
    expect(_click('games', press(meta: true)), isFalse);
    expect(_click('games', press(button: 1)), isFalse);
    expect(_click('tab'), isFalse);
    expect(_click('other'), isFalse);
    one('to games').setAttribute('download', '');
    expect(_click('games'), isFalse);
  });

  testClient('a handler that has used the click wins', (tester) async {
    tester.pumpComponent(
      StyledApp(
        slots: webSlots()
          ..register(
            _raw,
            (_) => dom.a(
              const [h.Component.text('Raw')],
              href: '/games',
              id: 'raw',
              events: {'click': (event) => event.preventDefault()},
            ),
          ),
        child: StyledPage(
          style: const BoxStyle(),
          routes: PageRoutes(open: (_) => fail('The click is used')),
          child: const PlatformSlot(_raw, null, fallback: TextRun('')),
        ),
      ),
    );
    await pumpEventQueue();
    expect(click('raw'), isTrue);
    expect(_path, '/');
  });

  testClient('a no at once leaves the click to the browser', (tester) async {
    await _pump(tester, const _Site(_atOnce));
    expect(_click('plain'), isFalse);
    expect(_path, '/');
  });

  testClient('a late yes changes the address with it', (tester) async {
    final Completer<bool> answer = Completer<bool>();
    late VoidCallback show;
    late PageWindow window;
    await _pump(
      tester,
      _Site((_, shows) {
        show = shows;
        return answer.future;
      }, onBuild: (value) => window = value),
    );
    web.window.scrollTo(0.toJS, 700);
    expect(_click('games'), isTrue);
    await frames();
    expect((_path, _page, _y), ('/', 'Page /', 700));
    expect(window.address.path, '/');
    show();
    answer.complete(true);
    await pumpEventQueue();
    expect((_path, _page, _y), ('/games', 'Page /games', 0));
    await frames();
    await _back();
    show();
    await pumpEventQueue();
    expect((_path, _page, _y), ('/', 'Page /', 700));
  });

  testClient('a late no loads the address', (tester) async {
    final List<String> departures = _departures();
    await _pump(tester, _Site((_, _) async => false));
    expect(_click('plain'), isTrue);
    await pumpEventQueue();
    expect(departures, ['push ${web.window.location.origin}/plain']);
  });

  testClient('the newer of two links wins', (tester) async {
    final Map<String, Completer<bool>> answers = {
      '/games': Completer<bool>(),
      '/about': Completer<bool>(),
    };
    final Map<String, VoidCallback> shows = {};
    late PageWindow window;
    await _pump(
      tester,
      _Site((address, show) {
        shows[address.path] = show;
        return answers[address.path]!.future;
      }, onBuild: (value) => window = value),
    );
    _click('games');
    window.open('/about');
    shows['/about']!();
    answers['/about']!.complete(true);
    await pumpEventQueue();
    expect(_path, '/about');
    answers['/games']!.complete(true);
    await pumpEventQueue();
    expect(_path, '/about');
    expect(_page, 'Page /about');
  });

  testClient('a page that waits still comes after a step on this page', (
    tester,
  ) async {
    late Completer<bool> answer;
    late VoidCallback show;
    await _pump(
      tester,
      _Site((_, shows) {
        show = shows;
        answer = Completer<bool>();
        return answer.future;
      }),
    );
    Future<void> arrive() async {
      show();
      answer.complete(true);
      await pumpEventQueue();
    }

    _click('games');
    _click('low');
    expect((_path, web.window.location.hash), ('/', '#low'));
    expect(_top('low'), 60);
    await arrive();
    expect((_path, web.window.location.hash), ('/games', ''));
    expect((_page, _y), ('Page /games', 0));

    await _back();
    await arrive();
    expect((_path, web.window.location.hash), ('/', '#low'));
    _click('games');
    await _back();
    expect((_path, web.window.location.hash), ('/', ''));
    await arrive();
    expect((_path, _page), ('/games', 'Page /games'));
  });

  testClient('a page that waits after a step back comes at its address', (
    tester,
  ) async {
    late Completer<bool> answer;
    late VoidCallback show;
    await _pump(
      tester,
      _Site((_, shows) {
        show = shows;
        answer = Completer<bool>();
        return answer.future;
      }),
    );
    _click('games');
    show();
    answer.complete(true);
    await pumpEventQueue();
    await _back();
    expect((_path, _page), ('/', 'Page /games'));
    _click('spot');
    expect((_path, web.window.location.hash), ('/games', '#spot'));
    show();
    answer.complete(true);
    await pumpEventQueue();
    expect((_path, web.window.location.hash), ('/', ''));
    expect(_page, 'Page /');
  });

  testClient('a place on this page asks for no page', (tester) async {
    await _pump(tester, _Site((_, _) => fail('It is on screen')));
    expect(_click('low'), isTrue);
    expect(web.window.location.hash, '#low');
    expect(_top('low'), 60);
    expect(web.document.activeElement, one('low'));
    expect(_click('home'), isTrue);
    expect(_y, 0);
    expect(web.document.activeElement, one('main'));
  });

  testClient('another query is another page', (tester) async {
    final List<Uri> asked = [];
    await _pump(
      tester,
      _Site((address, show) {
        asked.add(address);
        return _atOnce(address, show);
      }),
    );
    _click('games');
    await pumpEventQueue();
    _click('sorted');
    await pumpEventQueue();
    expect(asked.map((address) => address.query), ['', 'sort=new']);
    await _back();
    expect(asked.map((address) => address.query), ['', 'sort=new', '']);
  });

  testClient('a place is kept while late content moves it', (tester) async {
    // Not every browser holds the content in sight by itself.
    final web.HTMLElement root =
        web.document.documentElement! as web.HTMLElement;
    root.style.setProperty('overflow-anchor', 'none');
    addTearDown(() => root.style.removeProperty('overflow-anchor'));
    await _pump(tester, const _Site(_atOnce));
    _click('spot');
    await pumpEventQueue();
    one('space').style.height = '1900px';
    expect(_top('spot'), 460);
    await until(() => _top('spot') == 60);
    web.window.scrollTo(0.toJS, 300);
    one('space').style.height = '2000px';
    await frames(4);
    expect(_y, 300);
  });

  testClient('a smooth way ends at a place that late content moved', (
    tester,
  ) async {
    await _pump(tester, const _Site(_atOnce, smooth: true));
    _click('low');
    expect(_y, 0);
    await frames(4);
    one('space').style.height = '1900px';
    await until(() => _top('low') == 60);
    expect(_y, greaterThan(1800));
    _click('home');
    expect(_y, greaterThan(1800));
    await until(() => _y == 0);
  });

  testClient('a visitor who scrolls ends a smooth way', (tester) async {
    await _pump(tester, const _Site(_atOnce, smooth: true));
    _click('low');
    await frames(4);
    web.window.scrollTo(0.toJS, 100);
    await frames(30);
    expect(_y, 100);
  });

  testClient('a step back finds the place it left', (tester) async {
    await _pump(tester, const _Site(_atOnce));
    web.window.scrollTo(0.toJS, 900);
    await frames();
    _click('games');
    await pumpEventQueue();
    web.window.scrollTo(0.toJS, 1200);
    await frames();
    await _back();
    expect((_page, _y), ('Page /', 900));
    expect(web.document.activeElement, one('main'));
    final Completer<void> stepped = Completer<void>();
    web.window.addEventListener(
      'popstate',
      ((web.Event _) => stepped.complete()).toJS,
      web.AddEventListenerOptions(once: true),
    );
    web.window.history.forward();
    await stepped.future;
    await pumpEventQueue();
    expect((_page, _y), ('Page /games', 1200));
  });

  testClient('a place comes back once the page is long enough', (tester) async {
    await _pump(tester, const _Site(_atOnce));
    web.window.scrollTo(0.toJS, 2500);
    await frames();
    _click('games');
    await pumpEventQueue();
    final web.HTMLStyleElement later = web.HTMLStyleElement()
      ..textContent = '#rest{height:0!important}';
    web.document.head!.append(later);
    addTearDown(() => later.remove());
    await _back();
    expect(_y, lessThan(1500));
    await frames(3);
    later.remove();
    await until(() => _y == 2500);
  });

  testClient('a step back waits for its page as well', (tester) async {
    final List<String> departures = _departures();
    Completer<bool> answer = Completer<bool>()..complete(true);
    late VoidCallback show;
    late PageWindow window;
    await _pump(
      tester,
      _Site((_, shows) {
        show = shows;
        return answer.future;
      }, onBuild: (value) => window = value),
    );
    _click('games');
    show();
    await pumpEventQueue();
    web.window.scrollTo(0.toJS, 300);
    await frames();
    answer = Completer<bool>();
    await _back();
    expect((window.address.path, _page, _y), ('/games', 'Page /games', 300));
    answer.complete(false);
    await pumpEventQueue();
    expect(departures, ['reload ${web.window.location.origin}/']);
  });

  testClient('a reload keeps the place', (tester) async {
    await _pump(tester, const _Site(_atOnce));
    web.window.scrollTo(0.toJS, 1100);
    web.window.dispatchEvent(web.Event('pagehide'));
    tester.binding.detachRootComponent();
    web.window.scrollTo(0.toJS, 0);
    tester.pumpComponent(const StyledApp(child: _Site(_atOnce)));
    await pumpEventQueue();
    expect(_y, 1100);
  });

  testClient('the newest 50 places are kept', (tester) async {
    await _pump(tester, const _Site(_atOnce));
    for (int i = 0; i < 60; i++) {
      _click(i.isEven ? 'low' : 'start');
    }
    web.window.dispatchEvent(web.Event('pagehide'));
    final String kept = web.window.sessionStorage.getItem('arcane:places')!;
    expect(kept.split('\n'), hasLength(50));
    expect(kept, contains((web.window.history.state! as JSString).toDart));
  });

  testClient('a page starts at the place in its address', (tester) async {
    web.window.history.replaceState(null, '', '/#low');
    await _pump(tester, _Site((_, _) => fail('It is on screen')));
    expect(_top('low'), 60);
    expect(web.document.activeElement, web.document.body);
  });

  testClient('a place can have any name', (tester) async {
    web.window.history.replaceState(null, '', '/?a=%20b#%C3%BCber');
    late PageWindow window;
    await _pump(
      tester,
      _Site(
        (_, _) => fail('It is on screen'),
        onBuild: (value) => window = value,
      ),
    );
    expect(_top('über'), 60);
    expect(window.address, Uri.parse(web.window.location.href));
    window.open('#100%');
    await frames();
    expect(web.window.location.hash, '#100%');
  });

  testClient('an address typed with another place leads there', (tester) async {
    await _pump(tester, _Site((_, _) => fail('It is on screen')));
    web.window.location.hash = '#low';
    await until(() => _y > 0);
    await pumpEventQueue();
    expect(_top('low'), 60);
    expect(web.window.history.state, isNotNull);
  });

  testClient('a page without routes leaves its links alone', (tester) async {
    showPage(tester, [_link('games', '/games')]);
    await pumpEventQueue();
    expect(_click('games'), isFalse);
  });

  testClient('routes that go away take their listeners along', (tester) async {
    await _pump(tester, _Site((_, _) => fail('The app is gone')));
    tester.binding.detachRootComponent();
    final web.HTMLAnchorElement link = web.HTMLAnchorElement()
      ..id = 'to games'
      ..href = '/games';
    web.document.body!.append(link);
    expect(_click('games'), isFalse);
  });

  testClient('a page that fails to come is loaded, and the error is told', (
    tester,
  ) async {
    final List<String> departures = _departures();
    final List<Object> errors = [];
    await runZonedGuarded(() async {
      await _pump(tester, _Site((_, _) async => throw StateError('offline')));
      _click('games');
      await pumpEventQueue();
    }, (error, _) => errors.add(error));
    expect(departures, ['push ${web.window.location.origin}/games']);
    expect(errors, [isStateError]);
  });
}
