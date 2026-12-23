import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' show ValueChanged, VoidCallback;
import 'package:arcane_ui/display_face.dart';
import 'package:web/web.dart' as web;

class _Heading {
  _Heading(
    this.node,
    this.size,
    this.font,
    this.fixed,
    this.oneLine,
    this.report,
  );
  final web.HTMLElement node;
  final double size;
  final String font;
  final bool fixed, oneLine;
  final ValueChanged<double> report;
}

final Set<_Heading> _waiting = {};

void _queue(_Heading heading) {
  if (_waiting.isEmpty) scheduleMicrotask(_measure);
  _waiting.add(heading);
}

/// Every probe changes all waiting headings before it reads the first one, so
/// a page of headings needs no more layouts than a single one.
void _measure() {
  final List<_Heading> headings = [
    for (final _Heading heading in _waiting)
      if (heading.node.offsetHeight > 0) heading,
  ];
  _waiting.clear();
  // Firefox has no styles to read while the frame around the page is hidden.
  final String root = web.window
      .getComputedStyle(web.document.documentElement!)
      .fontSize;
  if (root.isEmpty) return;
  final List<String> styles = [
    for (final _Heading heading in headings)
      heading.node.getAttribute('style') ?? '',
  ];
  // Keeping the height leaves the scroll position alone.
  final List<String> heights = [
    for (final _Heading heading in headings)
      web.window.getComputedStyle(heading.node).height,
  ];
  List<double> probe(String css) {
    for (final (int i, _Heading heading) in headings.indexed) {
      heading.node
        ..setAttribute('data-column-probe', '')
        ..setAttribute(
          'style',
          '${styles[i]};font-size:${heading.size / 16}rem!important;'
              'height:${heights[i]}!important;'
              '${heading.oneLine ? 'white-space:normal!important;' : ''}$css',
        );
    }
    return [
      for (final _Heading heading in headings)
        _pixels(web.window.getComputedStyle(heading.node).width),
    ];
  }

  // The probe attribute adds a line without end, so the heading takes all the
  // room its parent can give. A centered heading is never narrower than its
  // longest word unless that word may break.
  final List<double> columns = probe('overflow-wrap:anywhere!important');
  final List<double> words = probe(
    'overflow-wrap:normal!important;width:min-content!important',
  );
  for (final (int i, _Heading heading) in headings.indexed) {
    heading.node
      ..removeAttribute('data-column-probe')
      ..setAttribute('style', styles[i]);
  }
  final double rem = _pixels(root) / 16;
  for (final (int i, _Heading heading) in headings.indexed) {
    heading.report(
      displaySize(
        heading.size,
        column: math.min(columns[i], web.window.innerWidth) / rem,
        word: words[i] / rem,
        fixed: heading.fixed,
        font: heading.font,
      ),
    );
  }
}

double _pixels(String length) => double.parse(length.replaceAll('px', ''));

/// Reports the size of the heading [node] now, and again whenever its column
/// or its font changes.
VoidCallback watchHeading(
  web.HTMLElement node, {
  required double size,
  required String font,
  required bool fixed,
  required bool oneLine,
  required ValueChanged<double> report,
}) {
  final _Heading heading = _Heading(node, size, font, fixed, oneLine, report);
  double? width;
  int? frame;
  final web.ResizeObserver observer = web.ResizeObserver(
    ((JSArray<web.ResizeObserverEntry> entries, web.ResizeObserver _) {
      final double next = entries.toDart.last.contentRect.width;
      if (next == width) return;
      width = next;
      // Outside the delivery WebKit can finish the current layout first.
      frame ??= web.window.requestAnimationFrame(
        ((num _) {
          frame = null;
          _queue(heading);
        }).toJS,
      );
    }).toJS,
  )..observe(node.parentElement!);
  final JSFunction again = (() => _queue(heading)).toJS;
  web.window.addEventListener('resize', again);
  web.document.fonts.addEventListener('loadingdone', again);
  _queue(heading);
  return () {
    observer.disconnect();
    if (frame != null) web.window.cancelAnimationFrame(frame!);
    web.window.removeEventListener('resize', again);
    web.document.fonts.removeEventListener('loadingdone', again);
    _waiting.remove(heading);
  };
}
