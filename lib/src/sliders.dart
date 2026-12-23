part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// The drawing of a slider. Transparent native range inputs above it keep the
/// keyboard, dragging, form and assistive behavior of the browser.
final class _Rail {
  final String family, focus;
  final double height, track, thumbWidth, thumbHeight;
  final double focusOffset;
  final Map<String, String> css, trackCss, fillCss, thumbCss;

  /// Repeated characters in place of a filled rail and bar.
  final ({String rail, String bar})? glyphs;
  final int mark;

  /// Ink of the marks inside the chosen part. Null keeps [mark].
  final int? passed;
  final int Function(a.ArcaneSlider) marks;
  final bool filled;

  /// The fill of a single thumb breaks into pixels just past it.
  final bool pixels;
  const _Rail({
    required this.family,
    required this.focus,
    required this.focusOffset,
    required this.height,
    required this.track,
    required this.thumbWidth,
    required this.thumbHeight,
    required this.mark,
    this.passed,
    required this.marks,
    required this.trackCss,
    required this.fillCss,
    required this.thumbCss,
    this.css = const {},
    this.glyphs,
    this.filled = true,
    this.pixels = false,
  });
}

_Rail _plainRail(a.ArcaneTheme theme, a.ArcaneSlider slider) {
  final a.Palette p = theme.colors;
  final String ink = _color(p.progressInk(slider.color(p)));
  final double step = switch (slider.size) {
    a.ComponentSize.sm => -4,
    a.ComponentSize.md => 0,
    a.ComponentSize.lg => 4,
  };
  return _Rail(
    family: 'plain',
    focus: 'var(--control-focus)',
    focusOffset: 2,
    height: 28 + step,
    track: 6 + step / 2,
    thumbWidth: 20 + step,
    thumbHeight: 20 + step,
    mark: p.muted,
    marks: (s) => s.showSteps && (s.divisions ?? 101) <= 100 ? s.divisions! : 0,
    trackCss: {'background': _color(p.progressTrack), 'border-radius': '999px'},
    fillCss: {'background': ink},
    thumbCss: {
      'background': _color(p.surface),
      'border': '2px solid $ink',
      'border-radius': '50%',
    },
    css: {'--meter-hover': 'color-mix(in srgb,$ink 24%,transparent)'},
  );
}

_Rail _faceRail(MeterFace f, a.ArcaneSlider slider, {required bool off}) {
  final int ink = f.ascii && off ? f.p.mutedForeground : f.ink;
  final String lift = _slab(f.edge, f.shadow);
  final String frame = _color(f.sliderFrame);
  final double focusWidth = f.brutal
      ? 3
      : f.classic
      ? 1
      : 2;
  return _Rail(
    family: f.style.name,
    focus:
        '${_px(focusWidth)} ${f.classic ? 'dotted' : 'solid'} ${_color(f.focus)}',
    focusOffset: f.focusInset,
    height: f.sliderHeight,
    track: f.trackHeight,
    thumbWidth: f.thumbWidth,
    thumbHeight: f.thumbHeight,
    mark: f.minimal
        ? f.sliderTrack
        : f.brutal
        ? f.edge
        : f.classic
        ? f.p.foreground
        : f.p.mutedForeground,
    passed: f.minimal ? f.sliderFill : null,
    marks: f.minimal ? f.scale : f.marks,
    filled: f.filled(slider),
    pixels: f.arcane,
    glyphs: f.ascii ? (rail: '┄', bar: '▮') : null,
    css: {
      if (f.ascii) ...{
        'margin-inline': '1.5ch',
        'width': 'calc(100% - 3ch)',
        'font-family': _artFont,
        '--meter-paper': _color(f.p.background),
      } else if (f.classic)
        'margin-inline': _px(f.sliderInset),
      'font-size': _rem(f.textSize),
      '--meter-hover': f.brutal
          ? _slab(f.edge, f.shadow + 2)
          : f.arcane
          ? _color(f.p.accentHover)
          : _color(
              f.ascii ? f.p.success : a.Color(f.focus).withAlpha(128).value,
            ),
      if (f.minimal) ...{
        '--meter-mark': _px(f.trackHeight),
        '--meter-ink': _color(f.sliderFill),
      },
      if (f.neon) ...{
        '--meter-lit': _color(f.thumbMark),
        '--meter-halo': _neonHalo(_color(f.thumbMark)),
      },
      if (f.studio) '--meter-glide': '0s',
      if (f.shadcn)
        '--meter-shadows': '0 1px 3px rgba(0,0,0,.1),0 1px 2px rgba(0,0,0,.06)',
    },
    trackCss: {
      if (f.ascii)
        'color': _color(off ? f.p.mutedForeground : f.asciiRule)
      else if (f.minimal) ...{
        // One line carries the scale. The chosen part of it is heavier.
        'background':
            'linear-gradient(${_color(f.sliderTrack)},${_color(f.sliderTrack)}) center/100% 1px no-repeat',
      } else
        'background': _color(f.sliderTrack),
      if (f.comic) ...{
        ..._comicLine(frame, f.trackStroke),
        'border-radius': '2px',
      },
      if (f.brutal) 'border': '${_px(f.trackStroke)} solid $frame',
      if (f.book)
        'border-block': '${_px(f.trackStroke)} solid ${_color(f.p.input)}',
      if (f.neon) ...{
        'border': '${_px(f.trackStroke)} solid ${_color(f.glass.border)}',
        'border-radius': _px(f.barRadius),
        // The run of segments keeps clear of its frame.
        'background':
            'linear-gradient(${_color(f.unlit)},${_color(f.unlit)}) center/100% calc(100% - 4px) no-repeat ${_color(f.sliderTrack)}',
        ..._segments(f),
      },
      if (f.shadcn) 'border-radius': '999px',
      if (f.arcane || f.studio) 'border-radius': _px(f.trackRadius),
      if (f.brutal) 'box-shadow': lift,
      // The groove runs through the slab, above the point of the grip.
      if (f.classic) 'top': _px(-(f.thumbWidth ~/ 4)),
    },
    fillCss: {
      'background': f.minimal
          ? 'linear-gradient(${_color(f.sliderFill)},${_color(f.sliderFill)}) center/100% 3px no-repeat'
          : f.comic
          ? '${_halftone(a.ComicPrint.overprint, radius: 1)},${_color(f.sliderFill)}'
          : _color(f.ascii ? f.p.background : f.sliderFill),
      if (f.ascii) 'color': _color(ink),
      if (f.neon) ...{'top': '2px', 'height': 'calc(100% - 4px)'},
      if (f.seam > 0) '--meter-seam': '${_px(f.seam)} solid ${_color(f.edge)}',
    },
    thumbCss: {
      if (f.ascii)
        'color': _color(off ? f.p.mutedForeground : f.p.secondaryForeground)
      else
        'background': switch (f.style) {
          a.ButtonStyleId.win95 => _pixelImage(
            f.thumbWidth.toInt(),
            f.thumbHeight.toInt(),
            _pixelPaths(f.grip),
          ),
          a.ButtonStyleId.arcane =>
            '${_pixelArt(PixelArt.grip, color: f.gripInk)} center/6px 10px no-repeat ${_color(f.thumbFill)}',
          a.ButtonStyleId.neucomic => _comicBurst(
            f.thumbFill,
            f.sliderFrame,
            size: f.thumbWidth,
            weight: f.thumbStroke,
            inner: .74,
          ),
          a.ButtonStyleId.neon =>
            'linear-gradient(${_color(f.thumbMark)},${_color(f.thumbMark)}) center/2px 50% no-repeat ${_color(f.thumbFill)}',
          a.ButtonStyleId.neubrutalism =>
            '${_grooves(f.edge)} ${_color(f.thumbFill)}',
          a.ButtonStyleId.knowledgeBase => _pointerThumb(f),
          _ => _color(f.thumbFill),
        },
      if (f.arcane) ...{
        'border-radius': _px(math.min(f.cornerSm, f.thumbWidth / 4)),
        'background-clip': 'padding-box',
      },
      if (f.neon) 'border-radius': _px(f.barRadius),
      if (f.shadcn || f.comic || f.studio) 'border-radius': '50%',
      if (f.thumbStroke > 0 && !f.comic && !f.book)
        'border':
            '${_px(f.thumbStroke)} solid ${f.neon ? 'var(--meter-rim,$frame)' : frame}',
      if (f.brutal) 'box-shadow': lift,
      if (f.shadcn) 'box-shadow': 'var(--meter-shadows)',
    },
  );
}

/// Two thumbs on one spot come apart the way they are pulled, whichever of
/// them took the press.
class _ThumbPull {
  bool together = false;
  bool? upper;
  void reset({bool together = false}) {
    this.together = together;
    upper = null;
  }
}

class _SliderTrack extends h.StatefulComponent {
  final a.SliderTrack track;
  final a.BuildContext place;
  const _SliderTrack(this.track, this.place);
  @override
  h.State<_SliderTrack> createState() => _SliderTrackState();
}

class _SliderTrackState extends h.State<_SliderTrack> {
  final _ThumbPull pull = _ThumbPull();
  @override
  h.Component build(h.BuildContext context) =>
      _drawTrack(component.track, component.place, pull);
}

h.Component _drawTrack(
  a.SliderTrack widget,
  a.BuildContext c,
  _ThumbPull pull,
) {
  final a.ArcaneSlider s = widget.slider;
  final a.ArcaneTheme theme = c.theme;
  final a.ArcaneFieldScope? scope = a.ArcaneFieldScope.forControl(c, widget);
  final String? id = s.id ?? scope?.controlId;
  final String label = s.ariaLabel ?? scope?.label?.text ?? s.name;
  final bool off =
      scope?.disabled == true ||
      s.disabled ||
      (s.isRange ? s.onRangeChanged == null : s.onChanged == null);
  final double span = s.max - s.min;
  double at(double value) => (value - s.min) / span;
  final double from = s.isRange ? at(s.effectiveMin) : 0;
  final double to = at(s.isRange ? s.effectiveMax : s.effectiveValue);

  h.Component input({required bool upper}) {
    final double value = !s.isRange
        ? s.effectiveValue
        : upper
        ? s.effectiveMax
        : s.effectiveMin;
    return _Editable(
      '$value',
      _el(
        'input',
        attrs: {
          'type': 'range',
          'data-end': upper ? 'max' : 'min',
          if (s.isRange) ...{
            if (id != null) 'id': '$id-${upper ? 'max' : 'min'}',
            'aria-describedby': ?scope?.describedBy,
            if (scope?.invalid == true) 'aria-invalid': 'true',
          } else
            ..._fieldAttributes(scope, id),
          'aria-label': s.isRange
              ? '$label ${upper ? 'maximum' : 'minimum'}'
              : label,
          'aria-valuetext': s.isRange
              ? s.format(value)
              : s.ariaValueText ?? s.format(value),
          'min': '${s.min}',
          'max': '${s.max}',
          'step': s.step?.toString() ?? 'any',
          'value': '$value',
          if (off) 'disabled': '',
        },
        css: {
          // Two thumbs pushed against one end must still come apart.
          if (s.isRange) 'z-index': upper == (from > .5) ? '1' : '2',
        },
        events: {
          'input': (event) {
            final web.HTMLInputElement input =
                event.target as web.HTMLInputElement;
            final double next = input.valueAsNumber.toDouble();
            // Restore the parent value even if the callback declines the edit
            // without scheduling a rebuild. _Editable applies accepted updates.
            input.value = '$value';
            if (input.matches(':disabled') || !input.isConnected) return;
            if (!s.isRange) {
              s.change(next);
              return;
            }
            if (pull.together && next != value) pull.upper ??= next > value;
            if (pull.upper ?? upper) {
              s.changeRange(s.effectiveMin, next);
            } else {
              s.changeRange(next, s.effectiveMax);
            }
          },
          if (s.isRange) ...{
            'pointerdown': (_) => pull.reset(together: from == to),
            'pointerup': (event) {
              final bool? moved = pull.upper;
              pull.reset();
              if (moved == null || moved == upper) return;
              _focusThumb(
                (event.target as web.Element).parentElement!,
                upper: moved,
              );
            },
            'pointercancel': (_) => pull.reset(),
          },
        },
      ),
      controlled: true,
    );
  }

  void jump(web.Event event) {
    final web.HTMLElement box = event.currentTarget as web.HTMLElement;
    if ((event.target as web.Element).matches('input')) return;
    event.preventDefault();
    final web.DOMRect rect = box.getBoundingClientRect();
    final double across =
        ((event as web.MouseEvent).clientX - rect.left) / rect.width;
    final bool rtl = web.window.getComputedStyle(box).direction == 'rtl';
    final double next = s.min + (rtl ? 1 - across : across) * span;
    final double low = (next - s.effectiveMin).abs();
    final double high = (next - s.effectiveMax).abs();
    final bool upper = low == high ? next > s.effectiveMax : high < low;
    _focusThumb(box, upper: upper);
    s.changeRange(upper ? s.effectiveMin : next, upper ? next : s.effectiveMax);
  }

  final MeterFace? face = MeterFace.slider(theme, s);
  final _Rail rail = face == null
      ? _plainRail(theme, s)
      : _faceRail(face, s, off: off);
  final double width = rail.thumbWidth, height = rail.thumbHeight;
  // An odd bitmap sits on whole pixels.
  double half(double side) =>
      face?.classic == true ? (side / 2).floorToDouble() : side / 2;
  h.Component thumb({required bool upper}) => _el(
    'span',
    classes: 'meter-thumb',
    attrs: {'aria-hidden': 'true', 'data-end': upper ? 'max' : 'min'},
    css: {
      'inset-inline-start': '${100 * (upper ? to : from)}%',
      'width': _px(width),
      'height': _px(height),
      'margin-top': _px(-half(height)),
      'margin-inline-start': _px(-half(width)),
      ...rail.thumbCss,
    },
  );

  return _el(
    'div',
    attrs: {
      'data-meter': rail.family,
      if (s.isRange) ...{
        'data-range': '',
        'role': 'group',
        ..._fieldAttributes(scope, id),
        if (scope?.groupLabelId == null) 'aria-label': label,
      },
    },
    css: {
      '--meter-height': _px(rail.height),
      '--meter-grip': _px(width),
      '--meter-focus': rail.focus,
      '--meter-offset': _px(rail.focusOffset),
      if (theme.reducedMotion) '--meter-glide': '0s',
      ...rail.css,
    },
    events: {if (s.isRange && !off) 'mousedown': jump},
    children: [
      if (s.isRange) input(upper: false),
      input(upper: true),
      _el(
        'span',
        classes: 'meter-rail',
        attrs: {'aria-hidden': 'true'},
        css: {
          'height': _px(rail.track),
          // The repeated track glyphs must never set the grid's minimum width.
          if (rail.glyphs != null) 'contain': 'inline-size',
          ...rail.trackCss,
        },
        children: [
          if (rail.glyphs case final glyphs?)
            h.Component.text(glyphs.rail * 256),
          if (rail.filled)
            _el(
              'span',
              attrs: {if (rail.pixels && !s.isRange) 'data-pixels': 'end'},
              css: {
                if (rail.glyphs != null) ...{
                  // The rail passes under both grips, one and a half cells
                  // beyond the travel of their centers.
                  '--from': s.isRange
                      ? 'calc(3ch + ${from.toStringAsFixed(4)}*(100% - 3ch))'
                      : '0px',
                  'inset-inline-start': 'var(--from)',
                  'width':
                      'calc(${to.toStringAsFixed(4)}*(100% - 3ch) - var(--from))',
                } else if (face?.classic == true && from == 0) ...{
                  // A lone fill starts at the end of the groove, half a grip
                  // before the first tick.
                  'inset-inline-start': _px(2 - half(width)),
                  'width': 'calc(${100 * to}% + ${_px(half(width) - 2)})',
                } else ...{
                  'inset-inline-start': '${100 * from}%',
                  'width': rail.pixels && !s.isRange
                      ? 'calc(${100 * to}% + min(${100 * to}%,${_px(width / 2 + rail.track)}))'
                      : '${100 * (to - from)}%',
                },
                if (rail.pixels) '--grain': _px(rail.track),
                if (from > 0) 'border-inline-start': 'var(--meter-seam,0)',
                if (to > 0) 'border-inline-end': 'var(--meter-seam,0)',
                ...rail.fillCss,
              },
              children: [
                if (rail.glyphs case final glyphs?)
                  _el('span', children: [h.Component.text(glyphs.bar * 256)]),
              ],
            ),
        ],
      ),
      for (int i = 0, n = rail.marks(s); n > 0 && i <= n; i++)
        _el(
          'span',
          classes: 'meter-mark',
          attrs: {'aria-hidden': 'true'},
          css: {
            'inset-inline-start': '${100 * i / n}%',
            'background': _color(
              i / n >= from && i / n <= to
                  ? rail.passed ?? rail.mark
                  : rail.mark,
            ),
          },
        ),
      if (s.isRange) thumb(upper: false),
      thumb(upper: true),
    ],
  );
}

void _focusThumb(web.Element track, {required bool upper}) =>
    (track.querySelector('input[data-end=${upper ? 'max' : 'min'}]')!
            as web.HTMLElement)
        .focus();

/// Two grooves across a grip.
String _grooves(int ink) =>
    'linear-gradient(90deg,${_color(ink)} 0 3px,transparent 0 6px,${_color(ink)} 0) '
    'center/9px 10px no-repeat';

/// The brass pointer of a rule, which ends in a point over its scale.
String _pointerThumb(MeterFace f) {
  final double w = f.thumbWidth, h = f.thumbHeight, tip = h - w / 2;
  final int line = a.PaletteGenerator.blendColors(f.p.card, f.thumbFill, .55);
  return _image(
    '<svg xmlns="http://www.w3.org/2000/svg" width="$w" height="$h">'
    '<path fill="${_color(f.thumbFill)}" stroke="${_color(f.p.card)}" d="M.5.5h${w - 1}V${tip}L${w / 2} ${h - .7}.5 ${tip}z"/>'
    '<path stroke="${_color(line)}" d="M${w / 2} 4V${tip - 1}"/></svg>',
  );
}

const String _range = '.arcane-ui [data-meter] input[type=range]';

/// [declarations] for the drawn thumb of an input in [state].
String _thumbRule(
  String family,
  String state,
  String declarations, [
  String part = '',
]) =>
    [
      for (final String end in ['min', 'max'])
        '.arcane-ui [data-meter$family] input[data-end=$end]$state~.meter-thumb[data-end=$end]$part',
    ].join(',') +
    '{$declarations}\n';

final String _sliderCss =
    '''
.arcane-ui [data-meter]{
  position:relative;display:flex;align-items:center;line-height:1;
  --reach:max(var(--meter-height),var(--touch,0px));height:var(--reach)
}
.arcane-ui [data-meter][data-range]:not(:has(:disabled)){cursor:pointer}
.arcane-ui [data-meter] .meter-rail{position:relative;width:100%;overflow:hidden;white-space:nowrap}
.arcane-ui [data-meter] .meter-rail>span{
  position:absolute;top:0;height:100%;overflow:hidden;transition:width var(--meter-glide,100ms) ease-out
}
.arcane-ui [data-meter] .meter-mark{position:absolute;bottom:0;width:1px;height:5px}
.arcane-ui [data-meter] .meter-thumb{
  display:grid;place-items:center;position:absolute;top:50%;white-space:nowrap;
  transition:inset-inline-start var(--meter-glide,100ms) ease-out
}
.arcane-ui [data-meter=neubrutalism] .meter-mark{width:3px;margin-inline-start:-1.5px}
.arcane-ui [data-meter=ascii]>.meter-rail>span,.arcane-ui [data-meter=ascii]>.meter-thumb,
.arcane-ui [data-meter=win95]>.meter-thumb,
.arcane-ui [data-meter=win95]>.meter-rail>span{transition:none}
/* The filled part of a groove stays clear of its two pixel edges. */
.arcane-ui [data-meter=win95]>.meter-rail>span{top:2px;height:calc(100% - 4px)}
/* The groove reaches past the outer ticks by half a grip. */
.arcane-ui [data-meter=win95]>.meter-rail{overflow:visible}
.arcane-ui [data-meter=win95]>.meter-rail::before{
  content:"";position:absolute;inset:0 calc(var(--meter-grip)/-2);background:inherit;box-shadow:var(--bevel-well)
}
.arcane-ui [data-meter=win95]>.meter-mark{height:4px}
$_range{
  position:absolute;inset:0;z-index:1;width:100%;height:100%;min-height:0;margin:0;padding:0;
  opacity:0;cursor:pointer;appearance:none;touch-action:pan-y
}
$_range:disabled{cursor:not-allowed}
$_range::-webkit-slider-thumb{appearance:none;width:1px;height:var(--reach)}
$_range::-moz-range-thumb{width:1px;height:var(--reach);border:0}
/* Half a grip hangs over each end. A press beside it still moves the nearest thumb. */
.arcane-ui [data-meter][data-range]{--grip:max(var(--meter-grip),min(var(--touch,0px),32px),20px)}
.arcane-ui [data-meter][data-range] input[type=range]{
  inset-inline:calc(var(--grip) / -2);width:calc(100% + var(--grip));max-width:none;pointer-events:none
}
.arcane-ui [data-meter][data-range] input[type=range]::-webkit-slider-thumb{width:var(--grip);pointer-events:auto}
.arcane-ui [data-meter][data-range] input[type=range]::-moz-range-thumb{width:var(--grip);pointer-events:auto}
.arcane-ui [data-meter]:not([data-meter=ascii]):has(:disabled){opacity:.5}
.arcane-ui [data-meter]:not([data-meter=ascii]):has([aria-invalid=true])>.meter-rail{outline:2px solid var(--danger);outline-offset:2px}
.arcane-ui [data-meter=neon] .meter-rail::after{
  content:"";position:absolute;inset:2px 0;background:var(--segment-gaps)
}
.arcane-ui [data-meter=neon] .meter-thumb{transition:inset-inline-start var(--meter-glide,100ms) ease-out,box-shadow .15s}
.arcane-ui [data-meter=ascii]>.meter-rail{margin-inline:-1.5ch;width:calc(100% + 3ch);flex:none}
.arcane-ui [data-meter=ascii]>.meter-rail>span>span{display:block;width:round(down,100%,1ch);overflow:hidden}
.arcane-ui [data-meter=ascii] .meter-thumb{line-height:1.6;place-content:center;align-items:normal}
.arcane-ui [data-meter=ascii] .meter-thumb::before{content:"[◆]";background:var(--meter-paper)}
.arcane-ui [data-meter=ascii]:has(:disabled) .meter-thumb::before{content:"[×]"}
.arcane-ui [data-meter=ascii]:has([aria-invalid=true]) .meter-thumb::before{content:"[!]";color:var(--danger)}
${_thumbRule('', ':focus-visible', 'outline:var(--meter-focus);outline-offset:var(--meter-offset)')}
${_thumbRule('=ascii', ':enabled:hover', 'content:"<◆>";color:var(--meter-hover)', '::before')}
${_thumbRule('=neubrutalism', ':enabled:hover', 'transform:translate(-2px,-2px);box-shadow:var(--meter-hover)!important')}
${_thumbRule('=neubrutalism', ':enabled:active', 'transform:translate(3px,3px);box-shadow:none!important')}
.arcane-ui [data-meter=minimalism]>.meter-mark{height:var(--meter-mark);bottom:calc(50% - var(--meter-mark)/2)}
.arcane-ui [data-meter=minimalism]:has(:disabled)>.meter-thumb{background:var(--surface)!important;box-shadow:inset 0 0 0 1px var(--meter-ink)}
${_thumbRule('=minimalism', ':enabled:hover', 'box-shadow:0 0 0 1px var(--meter-ink)')}
${_thumbRule('=arcane', ':enabled:hover', 'box-shadow:0 0 0 3px var(--meter-hover)')}
${_thumbRule('=neucomic', ':enabled:hover', 'rotate:15deg')}
${_thumbRule('=plain', ':enabled:hover', 'box-shadow:0 0 0 6px var(--meter-hover)')}
${_thumbRule('=neon', ':enabled:is(:hover,:active,:focus-visible)', '--meter-rim:var(--meter-lit)')}
${_thumbRule('=neon', ':enabled:is(:active,:focus-visible)', 'box-shadow:var(--meter-halo)')}
${_thumbRule('=shadcn', ':enabled:hover:not(:focus-visible)', 'box-shadow:var(--meter-shadows),0 0 0 4px var(--meter-hover)!important')}
@media (forced-colors:active){
  $_range{opacity:1;appearance:auto}
  .arcane-ui [data-meter]>span{display:none}
}
''';
