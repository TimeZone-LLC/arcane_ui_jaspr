import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/styled.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

web.HTMLElement one(String id) =>
    web.document.getElementById(id)! as web.HTMLElement;

/// Waits until the browser has drawn [count] frames.
Future<void> frames([int count = 2]) async {
  for (int i = 0; i < count; i++) {
    final Completer<void> drawn = Completer<void>();
    web.window.requestAnimationFrame(((JSNumber _) => drawn.complete()).toJS);
    await drawn.future;
  }
}

/// Polls each frame until [holds] is true.
Future<void> until(bool Function() holds, {String? reason}) async {
  final Stopwatch time = Stopwatch()..start();
  while (!holds()) {
    if (time.elapsed > const Duration(seconds: 5)) {
      fail(reason ?? 'It never came true');
    }
    await frames(1);
  }
}

/// Clicks and returns whether the browser was kept from what it does then.
bool click(String id, [web.MouseEventInit? init]) {
  // A click that is stopped on its way does not reach the window.
  bool taken = true;
  final JSFunction guard = ((web.Event event) {
    taken = event.defaultPrevented;
    event.preventDefault();
  }).toJS;
  web.window.addEventListener('click', guard);
  one(id).dispatchEvent(
    web.MouseEvent(
      'click',
      init ?? web.MouseEventInit(bubbles: true, cancelable: true, detail: 1),
    ),
  );
  web.window.removeEventListener('click', guard);
  return taken;
}

/// Gives the window a size for one test.
///
/// The browser may be smaller than that, and what reaches out of it or is
/// scrolled away with the page around it is not in sight. So the window lies
/// still at the corner and is drawn as small as it takes.
void windowSize(int width, int height) {
  final web.HTMLElement frame = web.window.frameElement! as web.HTMLElement;
  final web.Window around = web.window.parent!;
  final double scale = [
    1.0,
    around.innerWidth / width,
    around.innerHeight / height,
  ].reduce(math.min);
  final String before = frame.getAttribute('style') ?? '';
  addTearDown(() => frame.setAttribute('style', before));
  frame.style
    ..setProperty('width', '${width}px', 'important')
    ..setProperty('height', '${height}px', 'important')
    ..setProperty('border', '0')
    ..setProperty('position', 'fixed')
    ..setProperty('inset', '0 auto auto 0')
    ..setProperty('transform-origin', '0 0')
    ..setProperty('transform', 'scale($scale)');
}

/// Shows [children] on a page and hands out its window.
PageWindow showPage(
  ClientTester tester,
  List<Widget> children, {
  double scrollInset = 0,
  PageRoutes? routes,
}) {
  late PageWindow window;
  tester.pumpComponent(
    StyledApp(
      child: StyledPage(
        style: const BoxStyle(),
        scrollInset: scrollInset,
        routes: routes,
        child: Builder(
          builder: (context) {
            window = PageWindow.of(context);
            return StyledBox(children: children);
          },
        ),
      ),
    ),
  );
  return window;
}

StyledBox block(
  String id, {
  double height = 100,
  List<Widget> children = const [],
  List<BoxStyle> styles = const [],
  Key? key,
}) => StyledBox(
  key: key,
  id: id,
  styles: [
    BoxStyle(height: Length.px(height)),
    ...styles,
  ],
  children: children,
);

/// Builds anew after each call of the function that it hands out.
class Live extends StatefulWidget {
  final Widget Function() build;
  final void Function(void Function(VoidCallback change) set) hand;
  const Live(this.build, this.hand, {super.key});
  @override
  State<Live> createState() => _LiveState();
}

class _LiveState extends State<Live> {
  @override
  void initState() {
    super.initState();
    widget.hand(setState);
  }

  @override
  Widget build(BuildContext context) => widget.build();
}

/// Whether a rule of the page takes the clear mark of the browser off [input].
bool markless(web.Element input) {
  const String mark = '::-webkit-search-cancel-button';
  final web.StyleSheetList sheets = web.document.styleSheets;
  bool hidden = false;
  for (int i = 0; i < sheets.length; i++) {
    final web.CSSRuleList rules = sheets.item(i)!.cssRules;
    for (int j = 0; j < rules.length; j++) {
      final web.CSSRule rule = rules.item(j)!;
      if (!rule.isA<web.CSSStyleRule>()) continue;
      final web.CSSStyleRule style = rule as web.CSSStyleRule;
      if ((style.style as web.CSSStyleDeclaration).getPropertyValue(
            'display',
          ) !=
          'none')
        continue;
      if (!style.selectorText.contains(mark)) continue;
      hidden |= input.matches(style.selectorText.replaceAll(mark, ''));
    }
  }
  return hidden;
}
