part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Old-style figures are too small to count with in a badge.
Map<String, String> _figures(a.ArcaneTheme theme) => {
  if (theme.controls.buttonStyle == a.ButtonStyleId.knowledgeBase)
    'font-variant-numeric': 'lining-nums',
};

h.Component _avatarBadge(
  a.ArcaneAvatarBadge badge,
  a.ArcaneTheme theme, {
  double? inset,
}) {
  final bool attached = inset != null;
  final position = badge.position;
  final content = badge.content;
  final bool classic = _grouped(theme);
  final int size = !classic
      ? badge.size
      : content == null
      ? 8
      : 16;
  final ({int fill, int ink, int edge, double stroke}) look = badge.look(theme);
  return _motionElement(
    'span',
    animation: badge.pulse && !theme.reducedMotion ? 'arcane-pulse' : null,
    attrs: {
      'data-avatar-badge': position.name,
      if (attached)
        'aria-hidden': 'true'
      else ...{
        'role': 'img',
        'aria-label': badge.semantics,
      },
    },
    css: {
      if (attached) ...{
        'position': 'absolute',
        position.top ? 'top' : 'bottom': _px(inset),
        // Ascii initials fill the width of their square, not its height.
        position.left ? 'left' : 'right': _px(
          theme.controls.buttonStyle == a.ButtonStyleId.ascii ? -2 : inset,
        ),
      },
      'display': 'inline-flex',
      'align-self': 'center',
      'align-items': 'center',
      'justify-content': 'center',
      'min-width': _px(size),
      'height': _px(size),
      'font-size': _px(classic ? 14 : math.max(1, size - 6)),
      'font-weight': '700',
      ..._figures(theme),
      'line-height': '1',
      'white-space': 'nowrap',
      if (content != null) 'padding': '0 3px',
      'color': _color(look.ink),
      'background': _color(look.fill),
      if (classic)
        'outline': '1px solid ${_color(look.edge)}'
      else ...{
        'border': '${_px(look.stroke)} solid ${_color(look.edge)}',
        'border-radius': _px(size / 2),
      },
    },
    children: [if (content != null) h.Component.text(content)],
  );
}

h.Component _avatar(a.ArcaneAvatar avatar, a.ArcaneTheme theme) {
  final action = avatar.onTap;
  final badge = avatar.status;
  final bytes = avatar.imageBytes;
  final image = bytes == null
      ? avatar.imageUrl?.trim()
      : 'data:image/png;base64,${base64Encode(bytes)}';
  final style = a.AvatarFace(avatar, theme);
  // A single painted edge keeps the ink and paper on the same curve.
  // Photos and status badges still need the overlaid frame.
  final framedInitials =
      style.bold && badge == null && (image == null || image.isEmpty);
  final dimension = _px(style.diameter);
  final radius = _px(avatar.radius(theme));
  final target = action == null
      ? dimension
      : _px(math.max(48, theme.targetSize));
  return _el(
    action == null ? 'span' : 'button',
    attrs: {
      'data-avatar': avatar.shape.name,
      if (action == null) 'role': 'img' else 'type': 'button',
      'aria-label': avatar.semantics,
    },
    css: {
      'display': 'grid',
      'place-items': 'center',
      'padding': '0',
      'border': '0',
      'background': 'transparent',
      'border-radius': radius,
      'flex': 'none',
      'width': target,
      'height': target,
      'align-self': 'center',
    },
    events: {if (action != null) 'click': (_) => action()},
    children: [
      _el(
        'span',
        attrs: {'aria-hidden': 'true'},
        css: {
          'width': dimension,
          'height': dimension,
          'position': 'relative',
          'display': 'flex',
          'align-items': 'center',
          'justify-content': 'center',
          if (framedInitials) ...{
            'overflow': 'hidden',
            'box-sizing': 'border-box',
            'border': '${_px(style.borderWidth)} solid ${_color(style.border)}',
          },
          if (style.comic) 'font-family': 'var(--font-control)',
          'background': _color(style.fill),
          'color': _color(style.ink),
          'border-radius': radius,
          'font-size': _px(style.fontSize),
          'font-weight': '${style.weight}',
          ..._figures(theme),
          if (style.bold && !style.comic) ...{
            'letter-spacing': '.04em',
            'font-family': _family(theme.typefaces.controlOrSans),
          },
          if (style.shadow > 0)
            'box-shadow': _slab(style.shadowInk, style.shadow),
          if (style.ascii)
            'font-family': _artFont
          else if (style.minimal)
            'font-family': _family(style.font),
          'line-height': '${style.lineHeight}',
        },
        children: [
          _el(
            'span',
            css: {
              'overflow': framedInitials ? 'clip' : 'hidden',
              'white-space': 'nowrap',
              // Clip at the face edge so overhanging initial strokes survive.
              'width': '100%',
              'text-align': 'center',
              if (style.ascii)
                'color': _color(style.palette?.primary ?? theme.colors.accent),
            },
            children: [
              if (style.ascii) const h.Component.text('('),
              if (style.ascii)
                _el(
                  'span',
                  css: {'color': _color(style.ink)},
                  children: [h.Component.text(avatar.fallback)],
                )
              else
                h.Component.text(avatar.fallback),
              if (style.ascii) const h.Component.text(')'),
            ],
          ),
          if (image != null && image.isNotEmpty) _AvatarPicture(image),
          if (!framedInitials)
            _el(
              'span',
              css: {
                'position': 'absolute',
                'inset': '0',
                'border-radius': 'inherit',
                if (style.classic && avatar.borderColor == null)
                  'box-shadow': _pane
                else if (style.borderWidth > 0)
                  'border':
                      '${_px(style.borderWidth)} solid ${_color(style.border)}',
              },
            ),
          if (badge != null)
            _avatarBadge(badge, theme, inset: style.badgeInset(badge)),
        ],
      ),
    ],
  );
}

/// Key by source so a late error from a previous URL cannot hide a new photo.
class _AvatarPicture extends h.StatefulComponent {
  final String source;
  _AvatarPicture(this.source) : super(key: h.ValueKey(source));
  @override
  h.State<_AvatarPicture> createState() => _AvatarPictureState();
}

class _AvatarPictureState extends h.State<_AvatarPicture> {
  bool failed = false;
  void fail() {
    if (mounted && !failed) setState(() => failed = true);
  }

  @override
  void initState() {
    super.initState();
    // An SSR image may already have failed before listeners were mounted.
    context.binding.addPostFrameCallback(() {
      if (mounted && browser.brokenAvatar(context)) fail();
    });
  }

  @override
  h.Component build(h.BuildContext context) => failed
      ? _el('span', attrs: {'hidden': ''})
      : _el(
          'img',
          attrs: {'alt': '', 'src': component.source},
          css: {
            'position': 'absolute',
            'inset': '0',
            'width': '100%',
            'height': '100%',
            'border-radius': 'inherit',
            'object-fit': 'cover',
            'background': 'inherit',
          },
          events: {'error': (_) => fail()},
        );
}
