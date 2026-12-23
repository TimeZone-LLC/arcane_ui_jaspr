part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Each preset face is registered as `Arcane <family>`, behind the plain name
/// in every stack, so a family the host registers itself is always used first.
typedef _FontFile = ({String file, String weight, bool italic});

const String _latin =
    'U+20-7E,U+A0-FF,U+131,U+152-153,U+2BB-2BC,U+2C6,U+2DA,U+2DC,U+300-304,'
    'U+308-309,U+323,U+2009,U+2013-2026,U+2032-2033,U+2039-203A,U+2044,U+20AC,'
    'U+2122,U+2191,U+2193,U+2212,U+2215';

const String _pixels =
    'U+20-7E,U+A0-17F,U+192,U+2C6-2C7,U+2D8-2DD,U+384-3CE,U+401-45F,'
    'U+490-491,U+2010-2026,U+2030-2033,U+2039-203A,U+2044,U+20AC,U+2116,'
    'U+2122,U+2190-2195,U+2202-2206,U+220F-221E,U+222B,U+2248,U+2260-2265,'
    'U+25A0-25CF';

// The ranges keep a browser from fetching a face for a glyph it lacks.
const Map<String, ({String range, String generic, List<_FontFile> files})>
_bundledFonts = {
  'Inter': (
    range: _latin,
    generic: 'sans-serif',
    files: [(file: 'Inter-400-700', weight: '400 700', italic: false)],
  ),
  // Arrows up and down and the rarer marks come from Inter.
  'Hanken Grotesk': (
    range:
        'U+20-7E,U+A0-FF,U+131,U+152-153,U+2013-2015,U+2018-201A,'
        'U+201C-201E,U+2020-2022,U+2026,U+2030,U+2039-203A,U+20AC,U+2122,'
        'U+2190,U+2192,U+2212,U+2215,U+2248,U+2260,U+2264-2265',
    generic: 'Inter, "Arcane Inter", sans-serif',
    files: [(file: 'HankenGrotesk-400-700', weight: '400 700', italic: false)],
  ),
  'Space Grotesk': (
    range: _latin,
    generic: 'sans-serif',
    files: [(file: 'SpaceGrotesk-400-700', weight: '400 700', italic: false)],
  ),
  'Space Mono': (
    range: _latin,
    generic: 'monospace',
    files: [
      (file: 'SpaceMono-400', weight: '400', italic: false),
      (file: 'SpaceMono-700', weight: '700', italic: false),
    ],
  ),
  'Syne': (
    range: _latin,
    generic: 'sans-serif',
    files: [(file: 'Syne-700-800', weight: '700 800', italic: false)],
  ),
  'Bangers': (
    range: _latin,
    generic: 'sans-serif',
    files: [(file: 'Bangers-400', weight: '400', italic: false)],
  ),
  // Comic Neue with heavier strokes. Its small letters draw capitals.
  'ArcaneComic': (
    range: _latin,
    generic: 'sans-serif',
    files: [(file: 'ArcaneComic-700', weight: '700', italic: false)],
  ),
  'Source Serif 4': (
    range: 'U+20-3CE,U+400-4F3,U+1D43-1EF9,U+2002-22F0,U+25A0-25FF',
    generic: 'serif',
    files: [
      (file: 'SourceSerif4-Regular', weight: '400', italic: false),
      (file: 'SourceSerif4-It', weight: '400', italic: true),
      (file: 'SourceSerif4-Semibold', weight: '600', italic: false),
      (file: 'SourceSerif4-Bold', weight: '700', italic: false),
    ],
  ),
  'Source Serif 4 Display': (
    range: 'U+20-3CE,U+400-4F3,U+1D43-1EF9,U+2002-22F0,U+25A0-25FF',
    generic: 'serif',
    files: [
      (file: 'SourceSerif4Display-Regular', weight: '400', italic: false),
    ],
  ),
  'ArcanePixel': (
    range: _pixels,
    generic: 'Tahoma, sans-serif',
    files: [
      (file: 'ArcanePixel-400', weight: '400', italic: false),
      (file: 'ArcanePixel-400Italic', weight: '400', italic: true),
      (file: 'ArcanePixel-700', weight: '700', italic: false),
    ],
  ),
  'ArcanePixelMono': (
    range: _pixels,
    generic: 'monospace',
    files: [
      (file: 'ArcanePixelMono-400', weight: '400', italic: false),
      (file: 'ArcanePixelMono-700', weight: '700', italic: false),
    ],
  ),
  'ArcanePixelTitle': (
    range: _pixels,
    generic: 'Tahoma, sans-serif',
    files: [(file: 'ArcanePixelTitle-700', weight: '700', italic: false)],
  ),
  // The display face draws only capitals and digits.
  'ArcaneCells': (
    range: 'U+30-39,U+41-5A',
    generic: 'ArcaneMono, "Arcane ArcaneMono", monospace',
    files: [(file: 'ArcaneCells-400', weight: '400', italic: false)],
  ),
  'ArcaneMono': (
    range:
        'U+20-7E,U+A0-FF,U+394,U+3BB,U+2000-22EF,U+2304-2321,U+239B-23AE,'
        'U+2500-25FF,U+266A,U+2726-2727,U+2756-27F7,U+2800-28FF',
    generic: 'monospace',
    files: [(file: 'ArcaneMono-400', weight: '400', italic: false)],
  ),
  'Hack': (
    range:
        'U+20-2DD,U+384-58A,U+10D0-10FC,U+1E80-1EF9,U+2000-22EF,U+2304-2321,'
        'U+239B-23AE,U+2500-25FF,U+2768-27F7',
    generic: 'monospace',
    files: [
      (file: 'Hack-Regular', weight: '400', italic: false),
      (file: 'Hack-Italic', weight: '400', italic: true),
      (file: 'Hack-Bold', weight: '700', italic: false),
      (file: 'Hack-BoldItalic', weight: '700', italic: true),
    ],
  ),
};

final String _fontCss = [
  '@font-face{font-family:ArcaneLucide;'
      'src:url(packages/arcane_ui_jaspr/fonts/lucide.woff2) format("woff2");'
      'font-display:block}',
  for (final MapEntry(key: name, value: font) in _bundledFonts.entries)
    for (final _FontFile face in font.files)
      '@font-face{font-family:"Arcane $name";'
          'src:url(packages/arcane_ui_jaspr/fonts/${face.file}.woff2) format("woff2");'
          'font-weight:${face.weight};'
          '${face.italic ? 'font-style:italic;' : ''}'
          'font-display:swap;unicode-range:${font.range}}',
].join('\n');

String _family(String name) => _families([name]);

/// A CSS stack for [names] in order, ending in the generic kind of the first.
String _families(Iterable<String> names) {
  final List<String> stack = [];
  String? generic;
  for (final String name in names) {
    if (name == 'sans-serif') {
      return [...stack, generic ?? 'system-ui, sans-serif'].join(', ');
    }
    if (name == 'monospace' || name == 'serif') {
      return [...stack, generic ?? name].join(', ');
    }
    final String safe = name.replaceAll(
      RegExp(r'''[,;{}"'()\\\x00-\x1f]'''),
      '',
    );
    final String? own = _bundledFonts[safe]?.generic;
    stack.add('"$safe"');
    if (own != null) stack.add('"Arcane $safe"');
    generic ??= own;
  }
  return [...stack, generic ?? 'sans-serif'].join(', ');
}
