part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Set every interaction property at the theme boundary. A preview can use
/// another family inside the reader without inheriting its press response.
Map<String, String> _interactionStyle(a.ArcaneTheme theme) {
  final p = theme.colors;
  final comic = theme.controls.buttonStyle == a.ButtonStyleId.neucomic;
  final terminal = _color(p.roles?.success ?? p.accent);
  final highlighted = _color(p.roles?.accentForeground ?? p.accent);
  final style = theme.surfaceStyle;
  if (p.roles != null && theme.controls.buttonStyle == a.ButtonStyleId.arcane) {
    return {
      '--face': _color(p.background),
      '--link-radius': '0',
      '--control-focus': '2px solid var(--ring)',
      '--control-focus-offset': '2px',
      '--control-rest': 'none',
      '--control-hover': 'inset 0 0 0 1px var(--ring)',
      '--control-pressed': 'inset 0 0 0 2px var(--ring)',
      '--control-pressed-opacity': '1',
      '--control-pressed-filter': 'none',
      '--control-lift': 'none',
      '--control-push': theme.reducedMotion ? 'none' : '0 1px',
      '--card-push': 'none',
    };
  }
  if (_isStudio(theme)) return _studioInteraction(theme);
  final bold = style == a.SurfaceStyle.bold;
  final move = bold && !theme.reducedMotion;
  final shadcn = theme.controls.buttonStyle == a.ButtonStyleId.shadcn;
  return {
    '--face': _color(p.background),
    '--link-radius': shadcn ? '4px' : '0',
    '--control-focus': switch (style) {
      a.SurfaceStyle.classic =>
        p.roles == null ? '2px dotted var(--ink)' : '1px dotted currentColor',
      a.SurfaceStyle.terminal => '2px dashed var(--ring)',
      a.SurfaceStyle.plain || a.SurfaceStyle.glow => '2px solid var(--ring)',
      _ => shadcn ? '2px solid var(--ring)' : '3px solid var(--ring)',
    },
    '--control-focus-offset': switch (style) {
      a.SurfaceStyle.classic => '-4px',
      a.SurfaceStyle.glow => '2px',
      _ => shadcn ? '2px' : '3px',
    },
    '--control-rest': switch (style) {
      a.SurfaceStyle.classic => _raised,
      _ => 'none',
    },
    '--control-hover': switch (style) {
      a.SurfaceStyle.classic => _raised,
      // Only the framed parts of Neubrutalism stand on a slab. They opt in.
      a.SurfaceStyle.bold =>
        comic ? 'inset 0 0 0 1px var(--comic-line)' : 'none',
      a.SurfaceStyle.terminal => 'inset 0 0 0 1px $highlighted',
      a.SurfaceStyle.glow => 'inset 0 0 0 1px var(--ring)',
      a.SurfaceStyle.plain => 'inset 0 0 0 1px var(--muted)',
      _ => shadcn ? _shadcnWash(5) : 'inset 0 0 0 1px var(--ring)',
    },
    '--control-pressed': switch (style) {
      a.SurfaceStyle.classic => _pressed,
      a.SurfaceStyle.bold || a.SurfaceStyle.plain => 'none',
      a.SurfaceStyle.glow =>
        'inset 0 0 0 1px var(--ring),'
            'inset 0 0 0 99rem color-mix(in srgb,var(--ring) 14%,transparent)',
      a.SurfaceStyle.terminal => 'inset 0 0 0 2px $terminal',
      a.SurfaceStyle.paper => 'inset 0 0 0 2px var(--accent)',
      a.SurfaceStyle.outlined =>
        shadcn ? _shadcnWash(9) : 'inset 0 0 0 1px var(--ring)',
    },
    '--control-pressed-opacity': switch (style) {
      a.SurfaceStyle.outlined => shadcn ? '1' : '.9',
      _ => '1',
    },
    '--control-pressed-filter': style == a.SurfaceStyle.plain
        ? 'brightness(.92)'
        : 'none',
    '--lit': highlighted,
    '--held': terminal,
    '--control-lift': 'none',
    '--control-push': move && comic ? '1px 1px' : 'none',
    '--card-push': move && comic ? '1px 1px' : 'none',
    '--slab-step': move ? '1px' : '0px',
  };
}

/// Free space on each side of a [size] pixel face, so its tap area stays clear
/// of a neighbor that is at least twice [gap] away.
String _tapRoom(double size, [double gap = 0]) =>
    'max(0px,calc((var(--touch,0px) - ${_px(size)})/2 - ${_px(gap)}))';

Map<String, String> _buttonFace(a.ButtonFace f, a.ArcaneTheme theme) {
  String shadow(double offset) {
    if (f.link) return 'none';
    if (f.classic) return f.ghost ? _band : _raised;
    if (f.shadcn && !f.ghost) return '0 1px 2px rgb(0 0 0 / 5%)';
    if (offset == 0) return 'none';
    if (f.arcane) return '0 ${_px(offset)} ${_color(f.shadowColor)}';
    return '${offset}px ${offset}px ${_color(f.shadowColor)}';
  }

  return {
    'display': 'inline-flex',
    'position': 'relative',
    'align-items': 'center',
    'justify-content': 'center',
    if (f.classic) ...{
      'margin-block': _tapRoom(f.height, 4),
      if (f.minWidth == f.height) 'margin-inline': _tapRoom(f.height),
    },
    if (f.minWidth > 0)
      'min-width': f.classic || f.shadcn
          ? _px(f.minWidth)
          : 'max(${_px(f.minWidth)},var(--touch,0px))',
    // Icon buttons grow for touch. Labeled ones keep their face and reach past it.
    'min-height':
        !f.classic &&
            (f.style == a.ButtonStyleId.minimalism ||
                f.studio && !f.link ||
                f.minWidth > 0 && !f.shadcn)
        ? 'max(${_px(f.height)},var(--touch,0px))'
        : _px(f.height),
    'padding': f.classic ? _sink(0, f.paddingX) : '0 ${_px(f.paddingX)}',
    'gap': f.terminal ? '${f.gapCh}ch' : _px(f.gap),
    'font-family': _family(f.font),
    'font-size': _rem(f.size),
    'font-weight': f.weight.toString(),
    'line-height': '${f.lineHeight / f.size}',
    'letter-spacing': f.tracking == 0 ? 'normal' : _px(f.tracking),
    'text-transform': 'none',
    'overflow-wrap': 'anywhere',
    'background': _color(f.fill),
    'color': _color(f.ink),
    'border-radius': _px(f.radius),
    'border': f.borderWidth == 0
        ? 'none'
        : '${_px(f.borderWidth)} solid ${_color(f.border)}',
    if (f.comic && f.borderWidth > 0)
      'border-width': _comicWidths(f.borderWidth),
    'text-decoration': f.underline ? 'underline' : 'none',
    'text-underline-offset': f.shadcn ? '4px' : '.2em',
    if (f.link && f.brutal) 'text-decoration-thickness': '2px',
    '--button-hover-line': f.hoverUnderline ? 'underline' : 'none',
    '--button-hover-fill': _color(f.hoverFill),
    '--button-hover-edge': _color(f.hoverBorder),
    '--button-held-fill': _color(f.heldFill),
    '--button-hover-ink': _color(f.hoverInk),
    '--button-held-ink': _color(f.heldInk),
    '--control-rest': f.slip > 0
        // The color plate sits out of register with the line plate.
        ? '${_px(f.slip)} ${_px(f.slip)} ${_color(f.fill)},'
              'inset ${_px(f.slip - 1)} ${_px(f.slip - 1)} var(--comic-paper)'
        : shadow(f.shadowOffset),
    '--control-hover': shadow(f.hoverShadowOffset),
    '--control-pressed': f.classic && !f.link
        ? (f.ghost ? _pane : _pressed)
        : f.book && !f.link
        ? _deboss
        // The plates close and the frame gains weight.
        : f.comic && f.borderWidth > 0 && !f.link
        ? 'inset 0 0 0 1px var(--comic-line)'
        : shadow(0),
    // The face lands on its lip.
    if (f.arcane && !theme.reducedMotion)
      '--control-push': '0 ${_px(f.shadowOffset)}',
    if (f.inlay != 0) '--inlay': _color(f.inlay),
    if (f.shadcn) '--control-pressed-opacity': '1',
    if (f.quiet) ...{
      '--control-lift': 'none',
      '--control-push': 'none',
    } else if (f.style == a.ButtonStyleId.neubrutalism)
      ..._slabTravel(
        theme,
        f.shadowOffset,
        f.hoverShadowOffset - f.shadowOffset,
      ),
    if (f.terminal) ...{
      '--ascii-secondary': _color(f.hoverInk),
      '--ascii-held': _color(f.heldInk),
    },
  };
}

String _slab(int ink, double depth) =>
    depth == 0 ? 'none' : '${_px(depth)} ${_px(depth)} ${_color(ink)}';

/// The slab stays on the ground. Its face rises by [lift] under the pointer
/// and lands on the page when pressed.
Map<String, String> _slabTravel(
  a.ArcaneTheme theme,
  double depth, [
  double lift = 2,
]) => theme.reducedMotion
    ? const {'--control-lift': 'none', '--control-push': 'none'}
    : {
        '--control-lift': '${_px(-lift)} ${_px(-lift)}',
        '--control-push': '${_px(depth)} ${_px(depth)}',
      };

// On mobile Chromium :active can start after touch release. Mirror only the
// physical hold, leaving activation and scrolling under the browser's control.
// Touch implicitly captures the pointer, including when a child icon is hit.
final _touchEvents = <String, h.EventCallback>{
  for (final type in [
    'pointerdown',
    'pointerup',
    'pointercancel',
    'lostpointercapture',
  ])
    type: (event) {
      final pointer = event as web.PointerEvent;
      if (pointer.pointerType != 'touch' || !pointer.isPrimary) return;
      final target = pointer.target as web.Element;
      if (target.closest('.arcane-ui') != pointer.currentTarget) return;
      final control = target.closest(_actions);
      if (control == null) return;
      if (type == 'pointerdown') {
        if (control.matches(_enabled)) {
          control.setAttribute('data-arcane-held', '');
        }
      } else {
        control.removeAttribute('data-arcane-held');
      }
    },
};

// Keep the anchor or button mounted so presses, pointer capture and focus
// survive a change of face. Touch has no persistent hover after release.
class _FeedbackCard extends h.StatefulComponent {
  final h.Component Function(bool, Map<String, h.EventCallback>) builder;
  const _FeedbackCard(this.builder);

  @override
  h.State<_FeedbackCard> createState() => _FeedbackCardState();
}

class _FeedbackCardState extends h.State<_FeedbackCard> {
  bool showing = false;

  void show(bool value) {
    if (mounted && showing != value) setState(() => showing = value);
  }

  @override
  h.Component build(h.BuildContext context) => component.builder(showing, {
    'pointerenter': (e) {
      if ((e as web.PointerEvent).pointerType != 'touch') show(true);
    },
    'pointerleave': (_) => show(false),
    'pointerdown': (e) {
      if ((e as web.PointerEvent).isPrimary) show(true);
    },
    'pointerup': (e) {
      if ((e as web.PointerEvent).pointerType == 'touch') show(false);
    },
    'pointercancel': (_) => show(false),
  });
}

const _actions =
    '.arcane-ui :is(button,[role=button],summary,[data-arcane-control])';
const _enabled =
    '$_actions:not(:disabled,[aria-disabled=true],[aria-busy=true],[data-select-trigger])';
final _interactionCss =
    '''
$_actions{
  -webkit-tap-highlight-color:transparent;
  -webkit-touch-callout:none;
  -webkit-user-select:none;
  user-select:none;
  touch-action:manipulation
}
.arcane-ui [data-button-style=win95][data-arcane-control=ghost],
.arcane-ui [data-arcane-control]:not([data-arcane-control=card],[data-arcane-control=link],[data-arcane-control=ghost]){
  box-shadow:var(--control-rest)
}
/* A child painted edge to edge covers inset shadows on the card itself.
   Repeat the ring above its content without intercepting pointer events. */
.arcane-ui [data-arcane-control=card]{position:relative;box-shadow:var(--card-shadow,none)}
/* Only the middle action fills the tile. The outer border shows its active
   state, while controls in the header and footer keep their own feedback. */
.arcane-ui [data-flexi-card] > div{flex:1 0 auto}
.arcane-ui [data-flexi-card] > div > [data-arcane-control=card]{
  display:flex!important;flex-direction:column;flex:1 0 auto;
  --control-hover:none;--control-pressed:none;--control-lift:none;--card-push:none
}
.arcane-ui [data-custom-feedback]{
  --control-hover:none;--control-pressed:none;--control-lift:none;--card-push:none;
  --control-pressed-opacity:1;--control-pressed-filter:none
}
.arcane-ui [data-custom-feedback]>:first-child{pointer-events:none}
@media (prefers-reduced-motion:no-preference){
  .arcane-ui [data-custom-feedback]>:first-child{
    translate:var(--feedback-offset,0) var(--feedback-offset,0)
  }
}
.arcane-ui [data-arcane-control=card]:is(:hover,:active,[data-arcane-held])::after{
  content:"";position:absolute;inset:0;pointer-events:none;
  border-radius:inherit;box-shadow:inherit
}
@media (hover:hover){
  $_enabled:hover{box-shadow:var(--control-hover)}
}
$_enabled:is(:active,[data-arcane-held]){
  box-shadow:var(--control-pressed);
  opacity:var(--control-pressed-opacity);
  filter:var(--control-pressed-filter)
}
@media (prefers-reduced-motion:no-preference){
  $_enabled{transition:background-color var(--transition),color var(--transition),filter var(--transition-fast),opacity var(--transition-fast),box-shadow var(--transition-fast)}
  @media (hover:hover){$_enabled:hover{translate:var(--control-lift)}}
  $_enabled:is(:active,[data-arcane-held]){translate:var(--control-push)}
  $_enabled[data-arcane-control=card]:is(:active,[data-arcane-held]){translate:var(--card-push)}
}
/* Keep the visual face compact. The transparent area remains tappable. */
.arcane-ui [data-button-style]:not([data-ascii-label])::before{
  content:"";position:absolute;left:0;right:0;top:50%;transform:translateY(-50%);
  height:max(100%,var(--target))
}
.arcane-ui :is([data-button-style=win95],[data-calendar=win95]:not([aria-pressed]))::before{
  content:"";position:absolute;left:50%;right:auto;top:50%;transform:translate(-50%,-50%);
  width:max(100%,var(--touch));height:max(100%,var(--touch))
}
.arcane-ui [data-button-style=shadcn]:not([data-ascii-label])::before{
  left:min(0px,50% - var(--touch,0px)/2);right:min(0px,50% - var(--touch,0px)/2)
}
@media (hover:hover){
  $_enabled[data-card-style=win95]:hover{background-color:var(--card-hover-fill)!important}
  $_enabled[data-button-style]:hover{
    background-color:var(--button-hover-fill)!important;
    border-color:var(--button-hover-edge)!important;
    color:var(--button-hover-ink)!important;
    text-decoration-line:var(--button-hover-line)!important
  }
}
$_enabled:is([data-button-style=win95]:not([data-arcane-control=link]),[data-toggle=win95],[data-calendar=win95],[data-page-style=win95]):is(:active,[data-arcane-held]),
.arcane-ui [data-toggle=win95][aria-pressed=true]{--sink:1px}
/* The button of an open menu or panel stays down. */
$_enabled[data-button-style=win95]:is([data-nav-trigger],[aria-haspopup])[aria-expanded=true]:not([data-arcane-control=link]){
  --sink:1px;box-shadow:var(--control-pressed)
}
.arcane-ui [data-button-style=shadcn][data-arcane-control=link]:not(:hover){
  text-decoration-color:color-mix(in srgb,currentColor 45%,transparent)
}
$_enabled[data-button-style]:is(:active,[data-arcane-held]){
  color:var(--button-held-ink)!important;
  background-color:var(--button-held-fill)!important;
  border-color:var(--button-hover-edge)!important
}
/* A button that stays pressed keeps the face of the pointer. */
$_enabled[data-button-style=minimalism][aria-pressed=true]:not([data-arcane-control=primary]){
  color:var(--button-hover-ink)!important;
  background-color:var(--button-hover-fill)!important;
  border-color:var(--button-hover-edge)!important
}
/* The trigger of an open panel turns over, like a name in the menu bar. */
$_enabled[data-button-style=minimalism][aria-expanded=true]{
  color:var(--surface)!important;
  background-color:var(--ink)!important;
  border-color:var(--ink)!important
}
/* A broken outline marks a button that is not available. */
.arcane-ui [data-button-style=minimalism]:not([data-arcane-control=ghost],[data-arcane-control=link]):disabled:not([aria-busy=true]){
  background:transparent!important;border:1px dashed currentColor!important;color:var(--ink)!important
}

/* The spark rides the right side of a dotted frame. */
.arcane-ui [data-ascii-dotted]>[data-ascii-frame]{
  --frame:${_cellMask(_cellFrame(rule: _Rule.dashed, mark: _Mark.spark))};
  color:color-mix(in srgb,var(--frame-primary) 56%,transparent)
}
.arcane-ui [data-ascii-dotted]:focus-within>:is([data-ascii-frame],[data-frame-edges]){color:var(--frame-secondary)}
.arcane-ui [data-ascii-dotted]::after{
  content:"✦" / "";position:absolute;top:28%;right:0;width:${_px(_cellWidth)};text-align:center;
  font:16px/1 var(--font-art);color:var(--frame-mark);pointer-events:none
}
@keyframes arcane-rail {to{top:calc(100% - 2rem)}}
@media (prefers-reduced-motion:no-preference){
  .arcane-ui .arcane-rail::after{
    animation:arcane-rail calc(16s / var(--rail-speed)) steps(16) infinite alternate paused
  }
  .arcane-ui .arcane-rail[data-motion-visible]::after{animation-play-state:running}
}
.arcane-ui [data-alert]>[data-ascii-frame]{--frame:var(--cells-square);color:var(--alert-tone)}
.arcane-ui [data-alert=accent]>[data-ascii-frame]{--frame:var(--cells-twin)}
.arcane-ui [data-alert=subtle]>[data-ascii-frame]{--frame:var(--cells)}
.arcane-ui [data-arcane-control=primary]>[data-ascii-frame]{--frame:var(--cells-plus)}
.arcane-ui [data-arcane-control=outline]>[data-ascii-frame]{color:var(--ascii-secondary)}
$_enabled:is(:hover,:active,[data-arcane-held],[aria-pressed=true])>[data-ascii-frame]{
  --frame:var(--cells-twin);color:inherit
}
.arcane-ui [data-ascii-label]:disabled>[data-ascii-frame]{--frame:var(--cells-dashed);color:var(--muted)}
.arcane-ui [data-ascii-label][data-arcane-control=primary]:disabled:not([data-icon])::after{content:"×" / ""}
.arcane-ui [data-ascii-label][data-arcane-control=primary][aria-busy=true]:not([data-icon])::after{content:none}
$_enabled[data-ascii-label][data-arcane-control=secondary]:is(:hover,:focus-visible,[aria-pressed=true])::before,
$_enabled[data-ascii-label][data-arcane-control=secondary]:is(:hover,:focus-visible,[aria-pressed=true])::after{color:var(--accent)}
.arcane-ui [data-ascii-label][data-arcane-control=ghost]::before{content:"‹" / "";color:var(--muted)}
.arcane-ui [data-ascii-label][data-arcane-control=ghost]::after{content:"›" / "";color:var(--muted)}
.arcane-ui [data-ascii-label][data-arcane-control=ghost][data-motion-paused=true]::before,
$_enabled[data-ascii-label][data-arcane-control=ghost]:is(:hover,:focus-visible,[aria-pressed=true])::before{content:"[" / "";color:var(--accent)}
.arcane-ui [data-ascii-label][data-arcane-control=ghost][data-motion-paused=true]::after,
$_enabled[data-ascii-label][data-arcane-control=ghost]:is(:hover,:focus-visible,[aria-pressed=true])::after{content:"]" / "";color:var(--accent)}
$_enabled[data-ascii-label][data-motion-paused=true],
$_enabled[data-ascii-label][data-arcane-control=ghost][aria-pressed=true]{color:var(--ascii-secondary)!important}
.arcane-ui [data-ascii-label][data-motion-paused=true]:disabled{color:var(--muted)!important}
/* Text ornaments mirror the Ascii stylesheet and stay out of the label. */
.arcane-ui [data-ascii-label][data-arcane-control=primary]:not([data-icon])::after{content:"→" / ""}
.arcane-ui [data-ascii-label][data-arcane-control=primary]:not([data-icon]):where(:dir(rtl))::after{content:"←" / ""}
.arcane-ui [data-ascii-label][data-arcane-control=secondary]::before{content:"[" / "";color:var(--ascii-secondary)}
.arcane-ui [data-ascii-label][data-arcane-control=secondary]::after{content:"]" / "";color:var(--ascii-secondary)}
@media (hover:hover){
  $_enabled[data-ascii-label]:hover{color:var(--ascii-secondary)!important}
  $_enabled[data-ascii-label][data-arcane-control=primary]:not([data-icon]):hover::after{content:"»" / ""}
}
$_enabled[data-ascii-label]:is(:active,[data-arcane-held]){color:var(--ascii-held)!important}
$_enabled[data-ascii-label][data-arcane-control=primary]:not([data-icon]):is(:active,[data-arcane-held])::after{content:"√" / ""}
@media (forced-colors:active){
  $_enabled:is(:active,[data-arcane-held]){outline:2px solid Highlight;outline-offset:-2px}
}
''';

/// Names in a bar and the cells of Ascii and Minimalism share their edges with
/// their neighbors, so the ring runs along the inside.
const String _innerFocusCss = '''
.arcane-ui button:is(
  [data-menubar-trigger=arcane],[data-menubar-trigger=studio],[data-menubar-trigger=ascii],
  [data-menubar-trigger=minimalism],[data-menubar-trigger=neon],[data-menubar-trigger=knowledgeBase],
  [data-nav-trigger=studio],[data-nav-trigger=ascii],[data-nav-trigger=neon],[data-nav-trigger=knowledgeBase],
  [data-page-style=ascii],[data-toggle=ascii],[data-tab=ascii],[data-calendar=ascii],
  [data-page-style=minimalism],[data-tab=minimalism],[data-calendar=minimalism]
),
.arcane-ui [data-button-style=ascii]:not([data-arcane-control=link]){--control-focus-offset:-2px}
.arcane-ui button:is([data-menubar-trigger=knowledgeBase],[data-nav-trigger=knowledgeBase]){--control-focus:2px solid var(--ring)}
/* On a filled cell the ring has the ink of the label. */
.arcane-ui :is([data-calendar=ascii],[data-calendar=minimalism])[aria-pressed=true],
.arcane-ui button[data-menubar-trigger=minimalism]:is(:hover,[aria-expanded=true]){--control-focus:2px solid currentColor;--control-focus-offset:-4px}
.arcane-ui [data-calendar=ascii][aria-pressed=true]{--control-focus:2px dashed currentColor}
''';
