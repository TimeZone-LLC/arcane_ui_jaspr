part of 'package:arcane_ui_jaspr/src/host.dart';

const List<String> _layerRules = [
  '.ab-layer$_bareRank{position:fixed;inset:auto;visibility:hidden;'
      'overflow:visible;text-align:start;white-space:normal;cursor:auto}',
  // A child with more than there is room for scrolls.
  '.ab-layer:popover-open$_bareRank{display:grid;'
      'grid-template:minmax(0,max-content)/minmax(0,1fr)}',
  '.ab-layer[data-through]$_bareRank{pointer-events:none}',
];

class _AreaLayer extends h.StatefulComponent {
  final a.AreaLayer layer;
  final Host host;
  const _AreaLayer(this.layer, this.host);

  @override
  h.State<_AreaLayer> createState() => _AreaLayerState();
}

class _AreaLayerState extends h.State<_AreaLayer> {
  final place.LayerPlace _place = place.LayerPlace();

  @override
  void initState() {
    super.initState();
    if (!h.kIsWeb) return;
    context.binding.addPostFrameCallback(() {
      if (mounted) _place.attach(context, component.layer);
    });
  }

  @override
  void didUpdateComponent(_AreaLayer oldComponent) {
    super.didUpdateComponent(oldComponent);
    context.binding.addPostFrameCallback(() {
      if (mounted) _place.update(component.layer);
    });
  }

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final a.AreaLayer layer = component.layer;
    component.host.boxes.useRules(_layerRules);
    return h.Component.element(
      tag: 'div',
      classes: 'ab-layer',
      attributes: {
        'popover': 'manual',
        if (layer.passThrough) 'data-through': '',
      },
      children: [component.host.render(layer.child)],
    );
  }
}
