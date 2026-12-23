part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// The anchor of [item]. A link [inline] with the words of a sentence flows
/// with them, and one of its own is a touch target.
h.Component _itemLink(
  a.ArcaneItem item,
  Uri uri,
  a.ArcaneTheme theme,
  h.Component Function(a.Widget) render, {
  bool inline = false,
}) {
  final a.Widget content = item.linkContent(theme);
  final bool styled = !identical(content, item.child);
  final bool local = !uri.hasScheme && item.onNavigate != null;
  final bool close =
      theme.controls.buttonStyle == a.ButtonStyleId.arcane || _isStudio(theme);
  final a.Widget child = item.child;
  return _el(
    'a',
    attrs: {
      'href': uri.toString(),
      if (styled ||
          const {
            a.ButtonStyleId.arcane,
            a.ButtonStyleId.neon,
            a.ButtonStyleId.ascii,
          }.contains(theme.controls.buttonStyle))
        'data-item-link': _familyName(theme),
      'aria-label': ?item.semanticLabel,
      if (item.external && !local) ...{
        'target': '_blank',
        'rel': 'noopener noreferrer',
      },
    },
    css: {
      'display': inline
          ? 'inline'
          : styled
          ? 'grid'
          : 'block',
      if (!inline) ...{
        'min-height': 'var(--touch,0px)',
        'align-content': 'center',
        // The focus ring follows the words, not the column.
        if (close && child is a.Text && child.textAlign == null)
          'width': 'fit-content',
      },
      'color': 'inherit',
      'text-decoration': 'none',
    },
    events: {if (local) 'click': _localNavigation(uri, item.onNavigate!)},
    children: [render(content)],
  );
}
