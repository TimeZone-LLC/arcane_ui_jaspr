import 'package:jaspr/dom.dart' show Styles;
import 'package:jaspr/jaspr.dart' as h;
import 'package:universal_web/web.dart' as web;

/// Shows a DOM node that the app makes and draws on itself, such as a canvas.
///
/// Jaspr takes attributes away that a build does not name, such as the size of
/// a canvas, and moves nodes behind the ones that it builds. It leaves this
/// node, its attributes and its place alone.
class KeptNode extends h.StatefulComponent {
  /// Makes the node, once and only in a browser.
  final web.Element Function() make;

  /// Hears of the node when it is on the page, where it has a size.
  final void Function(web.Element node)? onShown;
  const KeptNode(this.make, {this.onShown, super.key});

  @override
  h.State<KeptNode> createState() => _KeptNodeState();
}

class _KeptNodeState extends h.State<KeptNode> {
  final h.GlobalNodeKey<web.Element> _place = h.GlobalNodeKey<web.Element>();

  /// The node is laid out as if it stood here by itself.
  late final h.Component _box = h.Component.element(
    key: _place,
    tag: 'div',
    styles: const Styles(raw: {'display': 'contents'}),
  );

  @override
  void initState() {
    super.initState();
    if (h.kIsWeb) context.binding.addPostFrameCallback(_show);
  }

  void _show() {
    final web.Element? place = _place.currentNode;
    if (!mounted || place == null) return;
    final web.Element node = component.make();
    place.append(node);
    component.onShown?.call(node);
  }

  @override
  h.Component build(h.BuildContext context) => _box;
}
