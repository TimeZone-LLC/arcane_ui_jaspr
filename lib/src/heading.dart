part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// A heading in the size its column has room for.
class _Heading extends h.StatefulComponent {
  const _Heading({
    required this.tag,
    required this.words,
    required this.align,
    required this.size,
    required this.font,
    required this.fixed,
    required this.oneLine,
    required this.attributes,
    required this.css,
  });

  final String tag, words;
  final a.TextAlign? align;
  final double size;
  final String font;

  /// The app chose the size, so only a word that would break changes it.
  final bool fixed;

  /// Its end is cut off instead of moving to another line.
  final bool oneLine;
  final Map<String, String> attributes, css;

  @override
  h.State<_Heading> createState() => _HeadingState();
}

class _HeadingState extends h.State<_Heading> {
  double? step;
  a.VoidCallback? stop;

  void watch() => context.binding.addPostFrameCallback(() {
    if (!mounted) return;
    stop?.call();
    stop = browser.fitHeading(
      context,
      size: component.size,
      font: component.font,
      fixed: component.fixed,
      oneLine: component.oneLine,
      report: (double next) {
        if (mounted && next != step) setState(() => step = next);
      },
    );
  });

  @override
  void initState() {
    super.initState();
    watch();
  }

  @override
  void didUpdateComponent(_Heading oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.tag == component.tag &&
        oldComponent.words == component.words &&
        oldComponent.align == component.align &&
        oldComponent.size == component.size &&
        oldComponent.font == component.font &&
        oldComponent.fixed == component.fixed &&
        '${oldComponent.css}' == '${component.css}') {
      return;
    }
    step = null;
    watch();
  }

  @override
  void dispose() {
    stop?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final double size = component.size;
    final double least = component.fixed
        ? size
        : displaySize(size, column: 0, word: 0, font: component.font);
    final String fluid =
        'clamp(${least / 16}rem,${size / 6}vw,${size / 16}rem)';
    return _el(
      component.tag,
      attrs: component.attributes,
      css: {
        ...component.css,
        // Until the column is known the window has to do.
        'font-size': step == null && least < size
            ? a.isBitmapFace(component.font)
                  ? 'round($fluid,${_rem(a.crispSize(component.font, 1))})'
                  : fluid
            : _rem(step ?? size),
      },
      children: [_words(component.words, component.font, component.align)],
    );
  }
}
