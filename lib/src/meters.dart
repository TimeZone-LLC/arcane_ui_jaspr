part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// No [amount] means that the end is not known.
Map<String, String> _meterAttrs(String label, double? amount) => {
  'role': 'progressbar',
  'aria-label': label,
  'aria-valuemin': '0',
  'aria-valuemax': '100',
  if (amount == null)
    'aria-busy': 'true'
  else
    'aria-valuenow': '${(amount * 100).round()}',
};

/// A baseline with a stroke every 8px, for the part that is still open.
String _ruler(String ink, String paper) =>
    'linear-gradient($ink,$ink) 0 100%/100% 1px no-repeat,'
    'repeating-linear-gradient(var(--ruler-from,90deg),$ink 0 1px,transparent 1px 8px) '
    '0 100%/100% 60% no-repeat,$paper';

/// The dial of a ring: one block for each finished tick and a thin stroke for
/// each open one.
String _dial(a.ArcaneCircularProgress w, MeterFace f) {
  final double size = w.size, stroke = f.ringStroke(w);
  final int ticks = f.ringTicks(w);
  String ring(double depth, int ink, String dashes) =>
      '<circle cx="${size / 2}" cy="${size / 2}" r="${(size - depth) / 2}" '
      'stroke="${_color(ink)}" stroke-width="$depth" pathLength="$ticks" '
      'stroke-dasharray="$dashes"/>';
  final double done = w.amount * ticks;
  final int whole = done.floor();
  final double rest = math.min(done - whole, MeterFace.block);
  final String blocks = [
    for (int i = 0; i < whole; i++) '${MeterFace.block} ${1 - MeterFace.block}',
    if (rest > 0) '$rest ${1 - rest}',
    '0 $ticks',
  ].join(' ');
  return _image(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $size $size" fill="none">'
    '<g transform="rotate(-90 ${size / 2} ${size / 2})">'
    '${ring(stroke * .6, f.ringTrack, '.18 .82')}'
    '${done > 0 ? ring(stroke, f.ink, blocks) : ''}</g></svg>',
  );
}

String _meterFont(MeterFace f) => _family(f.font);

/// Dark gaps laid over a run of light, so it reads as single segments.
Map<String, String> _segments(MeterFace f) => {
  '--segment-gaps':
      'repeating-linear-gradient(var(--segment-way,90deg),transparent 0 ${_px(MeterFace.tick)},'
      '${_color(f.barTrack)} ${_px(MeterFace.tick)} ${_px(MeterFace.tick + MeterFace.tickGap)})',
};

/// Cells of block characters across the column. The run and the rest are laid
/// over one line of characters, so the meter always ends on a whole cell.
h.Component _asciiMeter(MeterBar bar) {
  final f = bar.face;
  final bool busy = bar.indeterminate;
  final double share = bar.value;
  h.Component text(String value) => _el(
    'span',
    attrs: {'aria-hidden': 'true'},
    children: [h.Component.text(value)],
  );
  return _el(
    'div',
    attrs: {
      ..._meterAttrs(bar.label, busy ? null : share),
      'data-meter-cells': '',
    },
    css: {
      'font-size': _rem(f.textSize),
      'line-height': '${f.line}',
      'color': _color(f.ink),
      '--meter-paper': _color(f.p.background),
    },
    children: [
      text('['),
      _el(
        'span',
        attrs: {'aria-hidden': 'true', 'data-meter-track': ''},
        children: [
          h.Component.text('░' * 256),
          if (busy)
            _motionElement(
              'span',
              animation: f.paused ? null : 'meter-cells',
              css: {'inset-inline-start': '0'},
              children: [h.Component.text('▒██████▒')],
            )
          else ...[
            if (share > 0 && share < 1)
              _el(
                'span',
                css: {
                  'inset-inline-start': 'round(down,${100 * share}%,1ch)',
                  'width': '1ch',
                },
                children: [h.Component.text('▒')],
              ),
            _el(
              'span',
              css: {
                'inset-inline-start': '0',
                'width': share == 1
                    ? '100%'
                    : 'round(down,${100 * share}%,1ch)',
              },
              children: [h.Component.text('█' * 256)],
            ),
          ],
        ],
      ),
      text(']'),
      if (bar.showValue && !busy) text(bar.percentage.padLeft(5)),
    ],
  );
}

h.Component _meterBar(MeterBar bar) {
  final MeterFace f = bar.face;
  if (f.ascii) return _asciiMeter(bar);
  final bool busy = bar.indeterminate;
  return _el(
    'div',
    attrs: _meterAttrs(bar.label, busy ? null : bar.value),
    css: {
      'width': '100%',
      'font-family': _meterFont(f),
      'line-height': '${f.line}',
      'font-size': '1rem',
      'color': _color(f.p.foreground),
    },
    children: [
      _el(
        'div',
        attrs: const {'data-gauge': ''},
        css: {
          '--gauge': _color(f.ink),
          '--gauge-rest': _color(f.barTrack),
          'width': '100%',
          'height': _px(f.barHeight),
          'background': f.minimal
              ? _ruler('var(--gauge-rest)', 'transparent')
              : f.comic
              ? '${_halftone(f.inks.grain, radius: .8)},var(--gauge-rest)'
              : 'var(--gauge-rest)',
          'overflow': 'hidden',
          'border-radius': _px(f.barRadius),
          if (f.comic) ...{
            '--gauge-line': _color(f.edge),
            ..._comicLine(_color(f.edge), f.barStroke),
          },
          if (f.brutal) ...{
            'border': '${_px(f.barStroke)} solid ${_color(f.edge)}',
            'box-shadow': _slab(f.edge, f.shadow),
          },
          if (f.neon) ...{
            'border': '${_px(f.barStroke)} solid ${_color(f.glass.border)}',
            'padding': '2px',
          },
          if (f.book) ...{
            'padding': '1px 0',
            'border-block': '1px solid ${_color(f.p.input)}',
          },
          if (f.classic) ...{'padding': '2px', 'box-shadow': _pane},
        },
        children: [
          f.classic
              ? _meterBlocks(bar)
              : f.neon
              ? _segmentRun(bar)
              : _meterRun(bar),
        ],
      ),
      if (bar.showValue && !busy)
        _el(
          'div',
          css: {
            'text-align': 'end',
            'font-family': _family(f.valueFont),
            'font-size': f.brutal || f.classic
                ? '.875rem'
                : f.book || f.comic
                ? '.8125rem'
                : '.75rem',
            'font-variant-numeric': 'tabular-nums',
            'margin-top': f.classic || f.studio ? '4px' : '8px',
            if (f.bold || f.neon) 'font-weight': '700',
            if (f.simple || f.neon || f.book || f.arcane || f.studio)
              'color': _color(f.p.mutedForeground),
          },
          children: [h.Component.text(bar.percentage)],
        ),
    ],
  );
}

String _meterGlide(MeterFace f) => f.paused
    ? 'none'
    : 'width var(--transition),transform var(--transition-slow)';

/// The run of a bar that ends anywhere.
h.Component _meterRun(MeterBar bar) {
  final MeterFace f = bar.face;
  final bool busy = bar.indeterminate;
  return _motionElement(
    'div',
    animation: busy && !f.paused && !f.studio ? 'busy-bar' : null,
    attrs: {
      'data-meter-run': f.book ? (busy ? 'ribbon' : 'marker') : '',
      if (f.book && bar.value >= 1) 'data-meter-full': '',
      if (busy && f.minimal) 'data-ruler-busy': '',
      if (f.arcane && busy)
        'data-pixels': 'both'
      else if (f.arcane && bar.value < 1)
        'data-pixels': 'end',
    },
    css: {
      if (busy && f.minimal && f.paused) ..._restingRuler,
      if (f.arcane) '--grain': _px(f.barHeight),
      'height': '100%',
      'width': busy
          ? f.minimal
                ? 'var(--busy-width,40%)'
                : f.studio
                ? '100%'
                : '40%'
          : f.shadcn
          ? '100%'
          : '${bar.value * 100}%',
      if (f.shadcn) ...{
        'border-radius': 'inherit',
        if (!busy)
          'transform':
              'translateX(calc(${(bar.value - 1) * 100}% * var(--flow,1)))',
      },
      if (!busy) 'transition': _meterGlide(f),
      'background': f.minimal
          ? 'repeating-linear-gradient(var(--ruler-from,90deg),var(--gauge) 0 6px,transparent 6px var(--busy-step,8px))'
          : f.comic
          ? [
              if (busy || bar.value < 1) _comicLeadingEdge,
              _halftone(a.ComicPrint.overprint),
              'var(--gauge)',
            ].join(',')
          // Blocks across the whole track have no end that reads as a value.
          : f.studio && busy
          ? 'repeating-linear-gradient(90deg,var(--gauge) 0 12px,transparent 0 24px)'
          : 'var(--gauge)',
      if (f.seam > 0 && (busy || bar.value > 0 && bar.value < 1))
        'border-inline-end': '${_px(f.seam)} solid ${_color(f.edge)}',
      if (f.seam > 0 && busy)
        'border-inline-start': '${_px(f.seam)} solid ${_color(f.edge)}',
    },
  );
}

/// The lit part of a Neon bar. It always ends on a whole segment.
h.Component _segmentRun(MeterBar bar) {
  final MeterFace f = bar.face;
  final bool busy = bar.indeterminate;
  return _el(
    'div',
    attrs: {'data-segments': ''},
    css: {'background': _color(f.unlit), ..._segments(f)},
    children: [
      _motionElement(
        'div',
        animation: busy && !f.paused ? 'busy-bar' : null,
        attrs: {'data-meter-run': ''},
        css: {
          '--segment-run': busy ? '40%' : '${bar.value * 100}%',
          if (!busy) 'transition': _meterGlide(f),
          'background': 'var(--gauge)',
        },
      ),
    ],
  );
}

/// Whole blocks only: the bar grows by one block at a time, and the run of a
/// busy bar steps from block to block.
h.Component _meterBlocks(MeterBar bar) {
  final MeterFace f = bar.face;
  final bool busy = bar.indeterminate;
  return _el(
    'div',
    css: {
      'height': '100%',
      'overflow': 'hidden',
      if (busy) 'container-type': 'inline-size',
    },
    children: [
      _motionElement(
        'div',
        animation: busy && !f.paused ? 'meter-march' : null,
        attrs: {'data-meter-blocks': '', 'data-meter-run': ''},
        css: {
          'height': _px(f.blockHeight),
          '--blocks': busy
              ? 'calc(6*var(--pitch))'
              : '${bar.value.clamp(0, 1) * 100}%',
          '--pitch': _px(f.blockPitch),
          'background':
              'repeating-linear-gradient(90deg,var(--gauge) 0 ${_px(f.blockWidth)},transparent 0 ${_px(f.blockPitch)})',
        },
      ),
    ],
  );
}

h.Component _meterPie(a.ArcaneCircularProgress w, MeterFace f) {
  final PixelPie pie = f.pie(w);
  return _el(
    'div',
    attrs: _meterAttrs(w.label ?? 'Progress', w.amount),
    css: {
      'display': 'inline-flex',
      'flex-direction': 'column',
      'align-items': 'center',
      'gap': '4px',
      'min-width': _px(pie.width),
      'font-family': _meterFont(f),
      'font-size': _rem(f.percentSize),
      'line-height': '${f.percentHeight}',
      'text-align': 'center',
      'color': _color(f.p.foreground),
    },
    children: [
      _el(
        'span',
        attrs: {'aria-hidden': 'true'},
        css: {
          'width': _px(pie.width),
          'height': _px(pie.height),
          'background':
              '${_pixelImage(pie.width, pie.height, _pixelPaths(pie.runs))} 0 0/100% 100%',
        },
      ),
      if (w.showPercentage)
        _el('span', children: [h.Component.text(w.percentage)]),
      if (w.label != null) _el('span', children: [h.Component.text(w.label!)]),
    ],
  );
}

/// A round mask that leaves [count] segments of a ring [breadth] wide.
Map<String, String> _dialMask(int count, String breadth) {
  final double step = 360 / count;
  return {
    'mask':
        'repeating-conic-gradient(#000 0 ${step * .6}deg,transparent ${step * .6}deg ${step}deg),'
        'radial-gradient(farthest-side,transparent calc(100% - $breadth),#000 0)',
    'mask-composite': 'intersect',
  };
}

/// A track and an arc with round ends. A gradient cannot draw those.
String _roundRing(a.ArcaneCircularProgress w, MeterFace f) {
  final double stroke = f.ringStroke(w), size = w.size;
  final double radius = (size - stroke) / 2;
  final double around = 2 * math.pi * radius;
  String ring(int color, String extra) =>
      '<circle cx="${size / 2}" cy="${size / 2}" r="$radius" fill="none" '
      'stroke="${_color(color)}" stroke-width="$stroke" $extra/>';
  return _image(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $size $size">'
    '${ring(f.ringTrack, '')}'
    '${w.amount <= 0 ? '' : ring(f.ink, 'stroke-linecap="round" '
          'stroke-dasharray="${around * w.amount} $around" '
          'transform="rotate(-90 ${size / 2} ${size / 2})"')}</svg>',
  );
}

h.Component _meterCircle(a.ArcaneCircularProgress w, MeterFace f) {
  if (f.classic) return _meterPie(w, f);
  final int ticks = f.ringTicks(w);
  final double size = w.size, stroke = f.ringStroke(w);
  // A ring grows with the words inside it.
  final String Function(double) side =
      w.showPercentage || w.label != null && !f.minimal ? _rem : _px;
  // A Neon dial never shows part of a segment.
  final double angle =
      360 * (f.neon ? (w.amount * ticks).ceil() / ticks : w.amount);
  final String cut = 'calc(100% - ${side(stroke - (f.book ? 4 : 0))}';
  final double opening =
      size - 2 * (stroke + (f.neon ? MeterFace.dialInset + 2 : 0));
  // The widest preset face sets a figure in .66em and the sign in .99em.
  final double fit =
      (opening * (f.arcane ? .84 : 1) - 2) / (.66 * w.percentage.length + .33);
  return _el(
    'div',
    attrs: _meterAttrs(w.label ?? 'Progress', w.amount),
    css: {
      'font-family': _meterFont(f),
      'font-size': '1rem',
      'line-height': '${f.line}',
      'color': _color(f.ascii ? f.ink : f.p.foreground),
      if (f.ascii) ...{
        'display': 'inline-flex',
        'align-items': 'center',
        'gap': '1ch',
      } else ...{
        'display': 'flex',
        'flex-direction': 'column',
        'align-items': 'center',
        'justify-content': 'center',
        'position': 'relative',
        'width': side(size),
        'height': side(size),
      },
      if (f.minimal) ...{'height': 'auto', 'gap': '8px'},
      if (f.brutal) ...{
        'border-radius': '50%',
        'box-shadow': _slab(f.edge, f.shadow),
      },
      if (f.neon) ...{
        'box-sizing': 'border-box',
        'border': '1px solid ${_color(f.glass.border)}',
        'border-radius': '50%',
        'background': _color(f.barTrack),
        'color': _color(f.glass.foreground),
      },
    },
    children: [
      if (f.ascii) ...[
        _el(
          'span',
          attrs: {'aria-hidden': 'true'},
          css: {
            'font-size': '2em',
            'margin-top': '-.095em',
            'line-height': '1',
          },
          children: [h.Component.text('○◔◑◕●'[(4 * w.amount).round()])],
        ),
        h.Component.text(
          [if (w.showPercentage) w.percentage, ?w.label].join(' '),
        ),
      ] else ...[
        if (f.minimal)
          _el(
            'span',
            css: {'height': side(size), 'width': '100%'},
            children: [],
          ),
        _el(
          'div',
          attrs: {if (!f.simple) 'data-gauge': ''},
          css: {
            'position': 'absolute',
            'inset': f.book
                ? '2px'
                : f.neon
                ? side(MeterFace.dialInset - 1)
                : '0',
            if (f.minimal) ...{
              'height': side(size),
              'background': '${_dial(w, f)} center/contain no-repeat',
            } else if (f.shadcn) ...{
              'border-radius': '50%',
              'background': '${_roundRing(w, f)} center/100% 100%',
            } else ...{
              '--gauge': _color(f.ink),
              '--gauge-rest': _color(f.ringTrack),
              if (f.bold) '--gauge-line': _color(f.edge),
              'border-radius': '50%',
              'background': f.brutal
                  ? _outlinedRing(w, f, side)
                  : f.comic
                  ? _comicRing(angle, side(stroke))
                  : 'conic-gradient(var(--gauge) ${angle}deg,var(--gauge-rest) 0)',
              if (f.neon)
                ..._dialMask(ticks, side(stroke))
              else
                'mask':
                    'radial-gradient(farthest-side, transparent $cut - .5px), white $cut))',
            },
          },
        ),
        if (w.showPercentage)
          _el(
            'span',
            css: {
              'font-size': _rem(math.min(f.percentSize, fit)),
              'line-height': '${f.percentHeight}',
              if (f.minimal || f.bold || f.arcane)
                'font-variant-numeric': 'tabular-nums',
              'font-weight': f.shadcn || f.book || f.studio ? '600' : '700',
              if (f.neon || f.studio) 'font-family': _family(f.valueFont),
              if (f.minimal) ...{
                'position': 'absolute',
                'top': side(size / 2),
                'transform': 'translateY(-50%)',
              },
            },
            children: [h.Component.text(w.percentage)],
          ),
        if (w.label != null)
          _el(
            'span',
            css: {
              'font-size': _rem(f.labelSize),
              'line-height': '${f.labelHeight}',
              'font-weight': f.bold ? '700' : '400',
              if (f.simple || f.studio) 'color': _color(f.p.mutedForeground),
              if (f.neon) 'color': _color(f.glass.mutedForeground),
              if (f.bold) 'margin-top': '2px',
            },
            children: [h.Component.text(w.label!)],
          ),
        // Hairlines on both sides of the arc.
        if (f.book)
          for (final double inset in [0, stroke - 1])
            _el(
              'div',
              css: {
                'position': 'absolute',
                'inset': side(inset),
                'border': '1px solid ${_color(f.p.input)}',
                'border-radius': '50%',
              },
            ),
      ],
    ],
  );
}

/// The run of the ring between ink lines, with a hard seam at each end.
String _outlinedRing(
  a.ArcaneCircularProgress w,
  MeterFace f,
  String Function(double) side,
) {
  final double angle = w.amount * 360;
  final double stroke = f.ringStroke(w);
  const String line = 'var(--gauge-line)';
  // The seam is as wide as the outline halfway across the ring.
  final double seam = f.seam * 360 / (math.pi * math.max(1, w.size - stroke));
  final String rim = 'calc(100% - ${side(f.ringLine)})';
  final bool open = w.amount > 0 && w.amount < 1;
  return 'radial-gradient(farthest-side,$line calc(100% - ${side(stroke - f.ringLine)}),'
      'transparent 0 $rim,$line 0),'
      'conic-gradient(${open ? '$line ${seam / 2}deg,' : ''}'
      'var(--gauge) 0 ${open ? angle - seam / 2 : angle}deg,'
      '${open ? '$line 0 ${angle + seam / 2}deg,' : ''}'
      'var(--gauge-rest) 0${open ? ' ${360 - seam / 2}deg,$line 0' : ''})';
}

Map<String, String> _hourglass(int multiple) => {
  for (final scale in [1, 2, 3])
    '--hourglass-${scale}x':
        'url("data:image/png;base64,${base64Encode(hourglassStripFor(scale.toDouble(), multiple: multiple))}")',
};

/// Work in progress without motion marks every other interval of the ruler. A
/// run that rests would read as a value.
const Map<String, String> _restingRuler = <String, String>{
  '--busy-width': '100%',
  '--busy-step': '16px',
};
final _meterCss =
    '''
.arcane-ui :is(.busy-bar,[data-meter-run]):dir(rtl){--flow:-1}
.arcane-ui [role=progressbar]:dir(rtl){--ruler-from:270deg}
.arcane-ui [data-segments]{position:relative;height:100%;overflow:hidden}
.arcane-ui [data-segments]>*{height:100%;width:var(--segment-run)}
@supports(width:round(up,1px,1px)){
.arcane-ui [data-segments]>*{width:round(up,var(--segment-run),${MeterFace.tick + MeterFace.tickGap}px)}
}
.arcane-ui [data-segments]::after{content:"";position:absolute;inset:0;background:var(--segment-gaps)}
.arcane-ui :is([data-segments],[data-meter=neon]):dir(rtl){--segment-way:270deg}
@media(prefers-reduced-motion:reduce){.arcane-ui [data-ruler-busy]{${[for (final MapEntry<String, String> step in _restingRuler.entries) '${step.key}:${step.value}'].join(';')}}}
.arcane-ui [data-meter-cells]{display:flex;width:round(down,100%,1ch);font-family:var(--font-art);white-space:pre}
/* The glyphs behind the run must never widen the column. */
.arcane-ui [data-meter-track]{position:relative;flex:1 1 0;min-width:0;contain:inline-size;overflow:hidden}
.arcane-ui [data-meter-track]>span{position:absolute;top:0;overflow:hidden;background:var(--meter-paper)}
@keyframes meter-cells{to{inset-inline-start:calc(100% - 8ch)}}
@media(prefers-reduced-motion:no-preference){
.arcane-ui .meter-cells{animation:meter-cells 1.4s steps(18,jump-none) infinite alternate;animation-play-state:paused}
.arcane-ui .meter-cells[data-motion-visible]{animation-play-state:running}
}
@property --march{syntax:"<number>";inherits:false;initial-value:0}
@keyframes meter-march{to{--march:1}}
.arcane-ui [data-meter-blocks]{width:var(--blocks)}
@supports (width:round(up,1px,1px)){
  .arcane-ui [data-meter-blocks]{
    width:round(up,var(--blocks),var(--pitch));
    translate:calc(var(--flow,1)*round(down,var(--march)*(100cqw + 100%) - 100%,var(--pitch)))
  }
  .arcane-ui [data-meter-blocks]:not(.meter-march){translate:none}
}
@keyframes meter-rotate{to{transform:rotate(360deg)}}
@keyframes meter-ascii{0%{content:"⠋"}10%{content:"⠙"}20%{content:"⠹"}30%{content:"⠸"}40%{content:"⠼"}50%{content:"⠴"}60%{content:"⠦"}70%{content:"⠧"}80%{content:"⠇"}90%{content:"⠏"}}
@keyframes meter-minimal{0%{content:"+"}25%{content:"x"}50%{content:":"}75%{content:"="}}
@keyframes meter-glass{0%{background-position:0px 0px}${[for (final (i, end) in hourglassEnds.indexed)
      if (i < hourglassEnds.length - 1) '${100 * end / hourglassEnds.last}%{background-position:calc(var(--glass)*${-(i + 1)}) 0px}'].join()}}
.arcane-ui [data-spinner=win95]{background-image:var(--hourglass-1x)}
@supports(background-image:image-set(url("") 1x)){
.arcane-ui [data-spinner=win95]{background-image:image-set(var(--hourglass-1x) 1x,var(--hourglass-2x) 2x,var(--hourglass-3x) 3x)}
}
.arcane-ui [data-spinner=ascii]::before{content:"⠋"}
.arcane-ui [data-spinner=minimalism]::before{content:"+"}
@media(prefers-reduced-motion:no-preference){
.arcane-ui .meter-rotate{animation:meter-rotate .75s linear infinite}
.arcane-ui [data-spinner=neubrutalism].meter-rotate{animation:meter-rotate 1s steps(4) infinite}
.arcane-ui .meter-march{animation:meter-march 1.8s linear infinite}
.arcane-ui .meter-march:not([data-motion-visible]){animation-play-state:paused}
.arcane-ui .meter-glass{animation:meter-glass ${hourglassEnds.last}ms steps(1) infinite}
.arcane-ui .meter-minimal::before{animation:meter-minimal .8s steps(1) infinite;animation-play-state:inherit}
.arcane-ui .meter-ascii::before{animation:meter-ascii 1s steps(1) infinite;animation-play-state:inherit}
.arcane-ui [data-spinner]:not([data-motion-visible]){animation-play-state:paused}
}
''';

h.Component _meterSpinner(a.ArcaneLoadingSpinner w, MeterFace f) {
  final motion = f.ascii
      ? 'meter-ascii'
      : f.minimal
      ? 'meter-minimal'
      : f.classic
      ? 'meter-glass'
      : f.book
      ? 'meter-ink'
      : f.arcane
      ? 'meter-orbit'
      : 'meter-rotate';
  final size = _px(f.spinnerSize);
  return _motionElement(
    'span',
    attrs: {
      'role': 'status',
      'aria-label': w.label,
      'data-spinner': f.style.name,
    },
    animation: f.paused ? null : motion,
    css: {
      'display': f.ascii ? 'inline-block' : 'inline-grid',
      'place-items': 'center',
      'align-self': 'center',
      'flex': 'none',
      'color': _color(f.spinnerInk),
      // Let the actual glyph set its advance. Chromium rounds a 1ch box
      // differently, shifting both the label and the adjacent meter.
      if (!f.ascii) 'width': size,
      'height': f.ascii ? '1.6em' : size,
      if (f.ascii || f.minimal) ...{
        'font-family': _family(f.theme.typefaces.mono),
        'font-size': '${f.spinnerSize / 24}rem',
        'font-weight': f.ascii ? '400' : '600',
        'line-height': f.ascii ? '1.6' : '1',
      } else if (f.classic) ...{
        ..._hourglass(f.glasses),
        '--glass': size,
        'background-size': 'calc(var(--glass)*15) var(--glass)',
        'background-repeat': 'no-repeat',
        'image-rendering': 'pixelated',
      } else if (f.comic) ...{
        'background': _comicRays(f.edge, f.spinnerInk, size: f.spinnerSize),
        'animation-timing-function': 'steps(10)',
      } else if (f.neon) ...{
        'border-radius': '50%',
        'background':
            'conic-gradient(transparent 30deg,${_color(f.spinnerInk)})',
        ..._dialMask(12, _px(f.spinnerSize / 4)),
        'animation-duration': '${f.interval}ms',
        'animation-timing-function': 'steps(12)',
      } else if (f.brutal) ...{
        // One lit quarter jumps from corner to corner of a block.
        'border': '${_px(f.spinnerStroke)} solid ${_color(f.spinnerBase)}',
        'background':
            'conic-gradient(${_color(f.spinnerInk)} 25%,${_color(f.p.card)} 0)',
      } else if (f.book) ...{
        'grid-auto-flow': 'column',
        '--lozenge': _px(f.spinnerSize * .24),
      } else if (f.shadcn || f.studio) ...{
        'border-radius': '50%',
        'border': '${_px(f.spinnerStroke)} solid ${_color(f.spinnerBase)}',
        'border-top-color': _color(f.spinnerInk),
      },
    },
    children: f.book ? [for (int i = 0; i < 3; i++) _el('span')] : null,
  );
}
