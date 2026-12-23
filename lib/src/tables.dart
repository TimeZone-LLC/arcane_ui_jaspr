part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _proseTable(a.ProseTable table, _Host host, a.ArcaneTheme theme) {
  final style = theme.controls.buttonStyle;
  final classic = style == a.ButtonStyleId.win95;
  final records = style == a.ButtonStyleId.ascii && table.fixedColumns;
  final labels = [
    if (records && table.rows.isNotEmpty)
      for (final header in table.rows.first)
        switch (header.child) {
          final a.Text text => text.displayed,
          final a.RichText rich =>
            rich.children.whereType<a.Text>().map((t) => t.displayed).join(),
          _ => '',
        },
  ];

  String border(double width) =>
      width == 0 ? 'none' : '${_px(width)} solid ${_color(table.line.value)}';

  h.Component row(int index) {
    final heading = index == 0;
    final divider = heading
        ? table.headingDivider
        : index == table.rows.length - 1 && !table.collapseBorders && !classic
        ? 0.0
        : table.rowDivider;
    return _el(
      'tr',
      children: [
        for (final (column, cell) in table.rows[index].indexed)
          _el(
            heading ? 'th' : 'td',
            attrs: {
              if (heading) 'scope': 'col',
              if (!heading && column < labels.length)
                'data-label': labels[column],
            },
            css: {
              'padding': _insets(cell.padding!),
              'text-align': 'start',
              'vertical-align': 'middle',
              'border': border(table.cellBorder),
              'border-bottom': border(divider),
              if (classic && !heading) 'border-right': border(table.rowDivider),
              if (heading && table.headingBackground != null)
                'background': _color(table.headingBackground!.value),
            },
            children: [host.render(cell.child!)],
          ),
      ],
    );
  }

  return _el(
    'div',
    classes: 'au-scroll-x',
    css: {'overflow-x': 'auto', 'max-width': '100%'},
    children: [
      _el(
        'table',
        classes: 'au-prose-table',
        attrs: {
          if (table.wrapCode) 'data-wrap-code': 'true',
          if (records) 'data-records': 'ascii',
        },
        css: {
          ..._textStyle(table.textStyle),
          if (records)
            '--record-mark': _color(
              theme.colors.roles?.warning ?? theme.colors.accent,
            ),
          if (!table.shrinkWrap) 'width': '100%',
          'table-layout': table.fixedColumns ? 'fixed' : 'auto',
          'overflow-wrap': table.breakWords ? 'anywhere' : 'normal',
          'border-collapse': table.collapseBorders ? 'collapse' : 'separate',
          'border-spacing': '0',
          if (table.frameWidth > 0) 'border': border(table.frameWidth),
        },
        children: [
          if (table.rows.isNotEmpty) _el('thead', children: [row(0)]),
          _el(
            'tbody',
            children: [for (int i = 1; i < table.rows.length; i++) row(i)],
          ),
        ],
      ),
    ],
  );
}

/// The paper, rules and row states of a table. Metrics come from [a.TableFace].
final class _TableLook {
  final String frame, frameImage, radius, well, shadow, paper;

  /// Bottom rule of a table without sides. [frame] is then its top rule.
  final String? foot;
  final String head, headInk, headCase, headFont, headLine, headShadow;
  final String headTracking;

  /// Outline of a sortable name under the pointer, or null for the shared one.
  final String? headHover;

  /// Capitals of the headings and figures of the rows.
  final String headCaps, figures;
  final String line, stripe;

  /// Fill of the row under the pointer, or null when it keeps its own.
  final String? hover;

  /// Text size of the cells. Null takes the size of the page.
  final String? size;
  final _Paint picked;

  /// Type of the keys in a list of values.
  final Map<String, String> keys;

  /// Whether a list of values is a grid with the frame of the tables.
  final bool grid;

  /// Drawn between columns, in place of the line between rows.
  final String? column;
  const _TableLook({
    required this.frame,
    required this.radius,
    required this.paper,
    required this.head,
    required this.headInk,
    required this.headLine,
    required this.line,
    required this.hover,
    required this.stripe,
    required this.picked,
    this.foot,
    this.column,
    this.well = '0',
    this.frameImage = 'none',
    this.shadow = 'none',
    this.headCase = 'none',
    this.headFont = 'inherit',
    this.headShadow = 'none',
    this.headTracking = 'normal',
    this.headHover,
    this.headCaps = 'normal',
    this.figures = 'inherit',
    this.size,
    this.keys = const {},
    this.grid = false,
  });

  static _TableLook of(a.ArcaneTheme theme) {
    final a.ThemePalette? p = theme.colors.roles;
    if (p == null) return _plainTable(theme);
    return switch (theme.controls.buttonStyle) {
      a.ButtonStyleId.arcane => _arcaneTable(theme),
      a.ButtonStyleId.shadcn => _shadcnTable(p),
      a.ButtonStyleId.ascii => _asciiTable(p),
      a.ButtonStyleId.minimalism => _minimalismTable(p),
      a.ButtonStyleId.neon => _neonTable(p),
      a.ButtonStyleId.neubrutalism => _neubrutalismTable(p),
      a.ButtonStyleId.neucomic => _neucomicTable(p),
      a.ButtonStyleId.win95 => _win95Table(p),
      a.ButtonStyleId.knowledgeBase => _knowledgeBaseTable(p),
      a.ButtonStyleId.studio => _studioTable(theme),
    };
  }

  /// The scrolling region around the table.
  Map<String, String> region({double? maxHeight}) => {
    'overflow': 'auto',
    'max-width': '100%',
    if (maxHeight != null) 'max-height': _px(maxHeight),
    if (foot == null) ...{
      'border': frame,
      'border-image': frameImage,
    } else ...{
      'border-top': frame,
      'border-bottom': foot!,
    },
    'border-radius': radius,
    'padding': well,
    'background': paper,
    if (frameImage != 'none') 'background-clip': 'padding-box',
    'box-shadow': shadow,
    'font-variant-numeric': figures,
    'font-size': ?size,
    '--t-head-ink': headInk,
    '--t-hover': ?hover,
    '--t-stripe': stripe,
    '--t-pick': picked.fill,
    '--t-pick-ink': picked.ink,
  };

  /// Assistive tech reads capitals set by the look letter by letter.
  Map<String, String> headName(String title) => {
    if (headCase != 'none' && title.isNotEmpty) 'aria-label': title,
  };

  Map<String, String> heading(a.TableFace? face, {required bool sticky}) => {
    'font-family': headFont,
    'font-size': face == null ? '1em' : _rem(face.headerSize),
    'font-weight': '${face?.headerWeight ?? 600}',
    'color': headInk,
    'text-transform': headCase,
    'letter-spacing': headTracking,
    'font-variant-caps': headCaps,
    // Rows must not show through a heading that stays in place.
    'background': sticky && head == 'transparent' ? 'var(--face)' : head,
    'border-bottom': headLine,
    'box-shadow': headShadow,
    '--control-hover': ?headHover,
    if (sticky) ...{'position': 'sticky', 'top': '0', 'z-index': '1'},
  };

  /// The lines around a cell of the body or, for its columns, of the header.
  Map<String, String> lines({
    required bool first,
    required bool last,
    required bool dividers,
  }) => {
    if (column != null && !first) 'border-inline-start': column!,
    if (column == null && dividers && !last) 'border-bottom': line,
  };
}

h.Component _table(a.StaticTable table, _Host host, a.ArcaneTheme theme) {
  final text = a.TableLayout.resolve(table, theme);
  if (text != null) return _textTable(text);
  final face = a.TableFace.resolve(theme);
  final _TableLook look = _TableLook.of(theme);
  final columns = table.columnCount;
  if (columns == 0) return _el('div');
  final header = table.showHeader && table.headers.isNotEmpty;
  final bool striped = a.TableLayout.stripes(theme, asked: table.striped);
  h.Component row(int index) {
    final heading = index < 0;
    return _el(
      'tr',
      attrs: {if (striped && index.isOdd && !heading) 'data-stripe': ''},
      children: [
        for (int col = 0; col < columns; col++)
          _el(
            heading ? 'th' : 'td',
            attrs: {
              if (heading) ...{
                'scope': 'col',
                ...look.headName(table.header(col)),
              },
            },
            css: {
              'text-align': table.alignment(col).name,
              'vertical-align': face == null
                  ? 'top'
                  : 'var(--cell-align,middle)',
              'padding': face == null
                  ? '10px'
                  : 'var(--cell-pad,0) ${_px(face.inset)}',
              if (face != null)
                'height': _px(heading ? face.headerHeight : face.rowHeight),
              ...look.lines(
                first: col == 0,
                last: heading || index == table.rows.length - 1,
                dividers: table.showDividers,
              ),
              if (heading) ...look.heading(face, sticky: table.stickyHeader),
            },
            children: [
              heading
                  ? h.Component.text(table.header(col))
                  : host.render(compactCopy(table.cell(index, col), theme)),
            ],
          ),
      ],
    );
  }

  return _el(
    'div',
    attrs: {
      'tabindex': '0',
      'role': 'region',
      'aria-label': '${table.label} scroll area',
    },
    css: look.region(maxHeight: table.stickyHeader ? table.maxHeight : null),
    children: [
      _el(
        'table',
        classes: 'au-table',
        attrs: {
          'aria-label': table.label,
          'data-table-style': _familyName(theme),
          if (look.hover == null) 'data-still': '',
        },
        css: {
          'width': '100%',
          'table-layout': 'var(--table-layout,fixed)',
          'border-spacing': '0',
          'min-width': _rem(columns * (face?.columnWidth ?? 128)),
        },
        children: [
          if (header) _el('thead', children: [row(-1)]),
          _el(
            'tbody',
            children: [for (int i = 0; i < table.rows.length; i++) row(i)],
          ),
        ],
      ),
    ],
  );
}

h.Component _leaderRow(a.LeaderRow row, _Host host) => _el(
  'div',
  classes: 'au-leader',
  children: [host.render(row.label), _el('span'), host.render(row.value)],
);

h.Component _keyValues(a.KeyValueTable table, _Host host, a.ArcaneTheme theme) {
  final _TableLook look = _TableLook.of(theme);
  final width = table.keyWidth == null
      ? '35%'
      : 'min(50%, ${_px(table.keyWidth!)})';
  return _el(
    'dl',
    attrs: {if (look.grid) 'data-values': _familyName(theme)},
    css: {
      'margin': '0',
      'container-type': 'inline-size',
      'font-size': ?look.size,
      if (look.foot != null) ...{
        'border-top': look.frame,
        'border-bottom': look.foot!,
      } else if (look.grid) ...{
        'border': look.frame,
        'border-radius': look.radius,
        'background': look.paper,
        '--t-line': look.headLine,
        '--t-stripe': look.stripe,
      },
    },
    children: [
      for (final (index, entry) in table.rows.indexed)
        _el(
          'div',
          classes: 'definition-row',
          css: {
            '--key-width': width,
            'display': 'grid',
            if (!look.grid) ...{'gap': '8px', 'padding-block': '8px'},
            if (table.showDividers && index < table.rows.length - 1)
              'border-bottom': look.line,
          },
          children: [
            _el(
              'dt',
              css: {
                'font-weight': '600',
                'text-transform': look.headCase,
                ...look.keys,
              },
              children: [h.Component.text(entry.key)],
            ),
            _el(
              'dd',
              css: {'margin': '0'},
              children: [host.render(compactCopy(entry.value, theme))],
            ),
          ],
        ),
    ],
  );
}

final _dataTableCss =
    '''
.arcane-ui .au-prose-table[data-wrap-code] code{overflow-wrap:anywhere}
/* A name in a cell stays whole on a phone. The region around the table scrolls. */
@media(max-width:38rem){.arcane-ui [data-table-style]{--table-layout:auto;overflow-wrap:break-word}}
@media(max-width:38rem){
  .arcane-ui .au-prose-table[data-records=ascii]{
    display:block;
    & thead{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
    & tbody,& tr,& td{display:block}
    & tr{padding-block:.8rem}
    & tr+tr::before{content:"${'┄' * 100}" / "";display:block;overflow:hidden;white-space:pre;color:var(--muted);margin-bottom:1rem}
    & td{padding:.25rem 0!important;font-size:.9rem;line-height:1.45}
    & td::before{content:attr(data-label) " › " / "";color:var(--accent);font-size:.78rem;white-space:pre-wrap}
    & td:first-child::before{content:"✦ " attr(data-label) " › " / "";color:var(--record-mark)}
    & td span{font-size:inherit!important;line-height:inherit!important}
    & td code{font-size:.875em!important}
  }
}
.arcane-ui [data-text-table=ascii] :is(th,td){position:relative}
.arcane-ui [data-text-table=ascii] :is(th,td)+:is(th,td)::before{content:"│ " / "";color:var(--rule);position:absolute;left:0}
.arcane-ui [data-text-table=ascii] th::after{content:var(--rule-line) / "";position:absolute;bottom:0;left:0;right:0;line-height:1;color:var(--rule);overflow:hidden;white-space:pre}
.arcane-ui [data-text-table=ascii] th+th::after{content:"┼" var(--rule-line) / ""}
.arcane-ui [data-text-table=ascii] tbody tr:hover{color:var(--table-active)}
.arcane-ui [data-text-table=ascii] tbody tr:hover td:first-child::before{content:"›" / "";position:absolute;left:0;color:var(--table-cursor)}
.arcane-ui .record-label{display:none}
.arcane-ui .au-leader{
  display:flex;flex-wrap:wrap;align-items:baseline;justify-content:flex-end;gap:.25rem .75rem;overflow-wrap:anywhere;
  &>:nth-child(2){flex:1 0 1rem;border-bottom:1px dotted var(--muted)}
  &>:last-child{text-align:end}
}
.arcane-ui .au-table tr[data-stripe]{background:var(--t-stripe)}
@media (hover:hover){.arcane-ui .au-table:not([data-still]) tbody tr:hover{background:var(--t-hover)}}
.arcane-ui .au-table tr[data-selected]{background:var(--t-pick);color:var(--t-pick-ink)}
.arcane-ui .au-table th :focus-visible{outline-color:var(--t-head-ink)}
.arcane-ui .au-table th>button{
  font:inherit;color:inherit;text-transform:inherit;background:none;border:0;border-radius:0;padding:0;
  min-width:var(--touch);min-height:max(1.5rem,var(--touch))
}
.arcane-ui .au-table th>button:is(:hover,:active){text-decoration:underline;text-underline-offset:.25em}
.arcane-ui .au-table th>button:where(:not([data-sort=ascii],[data-sort=win95])):active{text-decoration-thickness:3px}
/* The whole header of a Win95 column is the button that sorts it. */
.arcane-ui .au-table th>[data-sort=win95]{
  display:flex;align-items:center;gap:2px;width:100%;height:100%;min-height:max(20px,var(--touch));
  padding:0 6px;--control-hover:none;--control-pressed:none
}
.arcane-ui .au-table th:has(>[data-sort=win95]:active){--head-press:var(--bevel-pressed)}
@media (hover:hover){.arcane-ui .au-table tr[data-open=win95]:hover td:not([data-select]){text-decoration:underline}}
.arcane-ui .au-table th>[data-sort=shadcn]{
  display:inline-flex;align-items:center;gap:4px;border-radius:4px;
  --control-hover:none;--control-pressed:none;--control-pressed-opacity:.7
}
.arcane-ui .au-table th>[data-sort=shadcn]:is(:hover,:active){text-decoration:none;color:var(--ink)}
@container records (max-width:599px){
  .arcane-ui table[data-stack]{display:block;min-width:0!important}
  .arcane-ui table[data-stack] :is(thead,tbody,tr){display:block}
  .arcane-ui table[data-stack] th:not([data-select]){display:none}
  .arcane-ui table[data-stack] :is(th,td){display:block;width:auto!important;height:auto!important;border:0!important}
  .arcane-ui table[data-stack] .record-label{display:block;color:var(--muted)}
  .arcane-ui table[data-stack][data-dividers] tbody tr + tr{border-top:1px solid var(--muted)}
}
''';

// The mixed state is a DOM property, not an HTML attribute. Also reset the
// browser's optimistic toggle when a parent declines a selection request.
class _TableCheckbox extends h.StatefulComponent {
  final String label;
  final bool? value;
  final a.VoidCallback? toggle;
  final a.ArcaneTheme theme;
  const _TableCheckbox(this.theme, this.label, this.value, this.toggle);
  @override
  h.State<_TableCheckbox> createState() => _TableCheckboxState();
}

class _TableCheckboxState extends h.State<_TableCheckbox> {
  @override
  h.Component build(h.BuildContext context) {
    final _TableCheckbox(:label, :value, :toggle) = component;
    if (h.kIsWeb) {
      context.binding.addPostFrameCallback(() {
        if (mounted) browser.syncTableCheckbox(context, component.value);
      });
    }
    final a.ArcaneTheme theme = component.theme;
    return _el(
      'label',
      classes: 'check',
      css: {
        ..._ChoiceLook.of(theme, _ChoiceKind.check).label,
        'justify-content': 'center',
        // The words of a row set its height, which grows for touch alone.
        '--c-row': switch (theme.controls.buttonStyle) {
          a.ButtonStyleId.win95 when _grouped(theme) => '20px',
          a.ButtonStyleId.shadcn => 'max(1.5rem,var(--touch))',
          a.ButtonStyleId.knowledgeBase || a.ButtonStyleId.studio => '28px',
          a.ButtonStyleId.minimalism ||
          a.ButtonStyleId.neon ||
          a.ButtonStyleId.neubrutalism ||
          a.ButtonStyleId.neucomic => '0px',
          _ => 'var(--target)',
        },
      },
      children: [
        _el(
          'input',
          attrs: {
            'type': 'checkbox',
            'data-choice': _familyName(theme),
            'aria-label': label,
            if (value == true) 'checked': '',
            if (toggle == null) 'disabled': '',
          },
          events: {
            'change': (event) {
              final input = event.target as web.HTMLInputElement;
              input.checked = value == true;
              input.indeterminate = value == null;
              toggle?.call();
            },
          },
        ),
      ],
    );
  }
}

/// Column titles take the header row's type, with or without a sort action.
h.Component _headingLabel(
  a.Widget heading,
  _Host host,
  a.ArcaneTheme theme,
  a.DataTableTextAlign align,
) => switch (heading) {
  a.Text(:final String data) => h.Component.text(data),
  final a.Button sort => _el(
    'button',
    attrs: {
      'type': 'button',
      'aria-label': ?sort.accessibleName,
      'data-sort': _familyName(theme),
    },
    css: {'justify-content': align.name},
    events: {'click': (_) => sort.onPressed?.call()},
    children: [
      h.Component.text(sort.label ?? ''),
      if (sort.icon case final a.ArcaneGlyph mark?) _glyph(mark, theme),
    ],
  ),
  _ => host.render(heading),
};

h.Component _dataTable(a.DataTableView view, _Host host, a.ArcaneTheme theme) {
  final text = a.TableLayout.resolve(view, theme);
  if (text != null) return _textTable(text);
  final face = a.TableFace.resolve(theme, data: true);
  final _TableLook look = _TableLook.of(theme);
  final fixed = view.headings.fold<double>(
    0,
    (total, col) => total + (col.width ?? 0),
  );
  final flexible = view.headings.where((col) => col.width == null).length;
  final a.ButtonStyleId style = theme.controls.buttonStyle;
  final bool dense =
      face != null &&
      theme.colors.roles != null &&
      style == a.ButtonStyleId.win95;
  final bool slim = face != null && style == a.ButtonStyleId.shadcn;
  final bool tight = face != null && style == a.ButtonStyleId.studio;
  // Its check box is a finger tall or takes the height of the words.
  final bool lean = const <a.ButtonStyleId>{
    a.ButtonStyleId.arcane,
    a.ButtonStyleId.minimalism,
    a.ButtonStyleId.neon,
    a.ButtonStyleId.neubrutalism,
    a.ButtonStyleId.neucomic,
  }.contains(style);
  final double selectWidth = dense || tight
      ? 32
      : slim
      ? 44
      : theme.targetSize + 16;
  final bool striped = a.TableLayout.stripes(theme);
  final extras =
      (view.selectable ? selectWidth : 0) + (view.hasAction ? 104 : 0);
  h.Component row(int index) {
    final header = index < 0;
    final record = header ? null : view.rows[index];
    final open = record?.open;
    h.Component cell(
      h.Component child, {
      double? width,
      String align = 'center',
      bool selection = false,
      bool first = false,
      bool sort = false,
      bool? ascending,
      String? title,
      String? caption,
    }) => _el(
      header ? 'th' : 'td',
      attrs: {
        if (header) ...{'scope': 'col', ...look.headName(title ?? '')},
        if (selection) 'data-select': '',
        if (ascending != null)
          'aria-sort': ascending ? 'ascending' : 'descending',
      },
      css: {
        if (width != null)
          'width': (dense || tight) && selection
              ? 'max(${_px(width)},calc(var(--touch,0px) + ${_px(face.inset * 2)}))'
              // The three characters of an Ascii box grow with the text.
              : selection && style == a.ButtonStyleId.ascii
              ? 'max(${_px(width)},calc(${_rem(3 * .602 * 16)} + 16px))'
              : _px(width),
        'text-align': align,
        // The target of a checkbox is as tall as a row without more padding.
        'padding': dense
            ? (sort
                  ? '0'
                  // The line under a row lifts its box by half a pixel. The
                  // head follows, or the two are less than 24px apart.
                  : '0 ${_px(face.inset)} ${header && selection ? 1 : 0}px')
            : slim
            ? (selection ? '0' : '4px ${_px(face.inset)}')
            : tight
            ? (selection ? '0 8px' : '${header ? 0 : '3px'} ${_px(face.inset)}')
            : selection && lean
            ? '0 8px'
            : face != null && style == a.ButtonStyleId.neon && !selection
            ? '8px ${_px(face.inset)}'
            : '8px',
        if (tight)
          'height': 'max(${_px(face.rowHeight)},var(--touch,0px))'
        else if (face != null)
          'height': _px(header ? face.headerHeight : face.rowHeight),
        'vertical-align': 'middle',
        ...look.lines(
          first: first,
          last: header || index == view.rows.length - 1,
          dividers: view.showDividers,
        ),
        if (header) ...look.heading(face, sticky: view.stickyHeader),
      },
      children: [
        if (caption != null && view.canStack && view.showHeader)
          _el(
            'span',
            classes: 'record-label',
            children: [h.Component.text(caption)],
          ),
        child,
      ],
    );
    return _el(
      'tr',
      key: record == null ? null : h.ValueKey(record.key),
      attrs: {
        if (striped && index.isOdd && !header) 'data-stripe': '',
        if (record?.selected == true) 'data-selected': '',
        if (open != null) 'data-open': _familyName(theme),
      },
      css: {if (open != null) 'cursor': 'pointer'},
      events: {
        if (open != null)
          'click': (event) {
            final target = event.target as web.Element;
            if (event.defaultPrevented ||
                target.closest(
                      'input,button,a,select,textarea,label,[data-select],[role=button],[contenteditable],fieldset:disabled',
                    ) !=
                    null) {
              return;
            }
            open();
          },
      },
      children: [
        if (view.selectable)
          cell(
            record == null
                ? _TableCheckbox(
                    theme,
                    'Select all',
                    view.allSelected,
                    view.toggleAll,
                  )
                : _TableCheckbox(
                    theme,
                    'Select ${record.label}',
                    record.selected,
                    record.toggle,
                  ),
            width: selectWidth,
            selection: true,
            first: true,
          ),
        for (final (i, col) in view.headings.indexed)
          cell(
            record == null
                ? _headingLabel(view.heading(i, theme), host, theme, col.align)
                : host.render(compactCopy(record.cells[i], theme)),
            width: col.width,
            align: col.align.name,
            first: i == 0 && !view.selectable,
            sort: header && col.sort != null,
            ascending: header ? col.ascending : null,
            title: header ? col.title : null,
            caption: header ? null : col.title,
          ),
        if (view.hasAction)
          cell(
            record == null
                ? const h.Component.text('Action')
                : host.render(view.openButton(record, theme)),
            width: 104,
          ),
      ],
    );
  }

  return _el(
    'div',
    css: {'container': 'records / inline-size', 'width': '100%'},
    children: [
      _el(
        'div',
        attrs: {
          'role': 'region',
          'aria-label': '${view.label} scroll area',
          if (!view.canStack || fixed > 0 || flexible > 3) 'tabindex': '0',
        },
        css: look.region(maxHeight: view.stickyHeader ? view.maxHeight : null),
        children: [
          _el(
            'table',
            classes: 'au-table',
            attrs: {
              'data-table-style': _familyName(theme),
              'aria-label': view.label,
              if (look.hover == null) 'data-still': '',
              if (view.canStack && view.rows.isNotEmpty) 'data-stack': '',
              if (view.showDividers) 'data-dividers': '',
            },
            css: {
              'width': '100%',
              if (view.rows.isNotEmpty)
                'min-width':
                    'calc(${_px(fixed + extras)} + ${flexible * 8}rem)',
              'table-layout': 'fixed',
              'border-spacing': '0',
            },
            children: [
              if (view.showHeader) _el('thead', children: [row(-1)]),
              _el(
                'tbody',
                children: [
                  if (view.rows.isEmpty)
                    _el(
                      'tr',
                      css: {'--t-hover': 'transparent'},
                      children: [
                        _el(
                          'td',
                          attrs: {'colspan': '${view.headings.length}'},
                          css: {'padding': '24px 12px', 'text-align': 'center'},
                          children: [h.Component.text(view.emptyMessage)],
                        ),
                      ],
                    ),
                  for (var i = 0; i < view.rows.length; i++) row(i),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

h.Component _textTable(a.TableLayout layout) {
  final edge = _color(layout.edge);
  final face = layout.face;
  final rule = '${_px(layout.headerRule)} solid ${_color(layout.headerEdge)}';
  final divider = '${_px(layout.rowRule)} solid $edge';

  h.Component row(int index) {
    final header = index < 0;
    return _el(
      'tr',
      css: {
        if (!header &&
            !layout.classic &&
            !layout.studio &&
            layout.rowRule > 0 &&
            (layout.comic || index < layout.rows.length - 1))
          'border-bottom': divider,
        if (!header && layout.fill(index) != 0)
          'background': _color(layout.fill(index)),
      },
      children: [
        for (var i = 0; i < layout.headers.length; i++)
          _el(
            header ? 'th' : 'td',
            attrs: {if (header) 'scope': 'col'},
            css: {
              'text-align': layout.alignments[i].name,
              'vertical-align': 'middle',
              if (layout.studio) 'height': _px(face.rowHeight),
              'padding':
                  '${_px(layout.top(header))} ${_px(layout.right(header))} ${_px(layout.bottom(header))} ${_px(layout.left(header, i))}',
              if (header) ...{
                'font-family': _family(layout.headerFont),
                'font-size': _rem(face.headerSize),
                'font-weight': '${face.headerWeight}',
                if (layout.tracking != 0)
                  'letter-spacing': _px(layout.tracking),
                if (layout.book) 'font-variant-caps': 'small-caps',
                if (layout.comic) 'line-height': '1.4',
                if (layout.expanded) 'height': '40px',
                if (layout.classic) ...{
                  'background': _color(layout.headerFill),
                  'box-shadow': _raised,
                },
              } else if (layout.classic) ...{
                'border-right': divider,
                'border-bottom': divider,
              },
            },
            children: [h.Component.text(layout.value(index, i))],
          ),
      ],
    );
  }

  return _el(
    'div',
    classes: 'au-scroll-x',
    attrs: {
      'role': 'region',
      'tabindex': '0',
      'aria-label': '${layout.label} scroll area',
    },
    css: {
      'overflow-x': 'auto',
      'max-width': '100%',
      if (layout.expanded) 'width': '100%',
      if (layout.background != 0) 'background': _color(layout.background),
      if (layout.comic)
        ..._comicFrame(layout.headerFill, layout.frame)
      else if (layout.ruled) ...{
        'border-top': '1px solid ${_color(layout.colors.foreground)}',
        'border-bottom': '1px solid $edge',
      } else if (layout.frame > 0)
        'border': '${_px(layout.frame)} solid $edge',
      if (layout.corner > 0) 'border-radius': _px(layout.corner),
      if (layout.shadow > 0)
        'box-shadow': '${_px(layout.shadow)} ${_px(layout.shadow)} $edge',
      if (layout.classic) ..._wellFrame,
    },
    children: [
      _el(
        'table',
        attrs: {
          'aria-label': layout.label,
          'data-text-table': layout.style.name,
        },
        css: {
          'width': '100%',
          'border-collapse': layout.classic ? 'separate' : 'collapse',
          'border-spacing': '0',
          'font-size': _rem(layout.typeSize),
          'font-family': _family(layout.theme.font),
          'line-height': '${layout.line}',
          'color': _color(layout.colors.foreground),
          'white-space': 'nowrap',
          if (layout.studio) 'font-variant-numeric': 'tabular-nums',
          if (layout.closingRule > 0) ...{
            'font-variant-numeric': 'lining-nums tabular-nums',
            'border-block':
                '${_px(layout.closingRule)} solid ${_color(layout.headerEdge)}',
          },
          if (layout.ascii) ...{
            '--rule-line': '"${'─' * 160}"',
            '--rule':
                'color-mix(in srgb, ${_color(layout.colors.primary)} 56%, ${_color(layout.colors.background)})',
            '--table-active': _color(layout.colors.primary),
            '--table-cursor': _color(layout.colors.warning),
          },
        },
        children: [
          _el(
            'thead',
            css: {
              'color': _color(layout.headerInk),
              if (layout.headerFill != 0)
                'background': _color(layout.headerFill),
              if (layout.headerRule > 0) 'border-bottom': rule,
            },
            children: [row(-1)],
          ),
          _el(
            'tbody',
            children: [for (var i = 0; i < layout.rows.length; i++) row(i)],
          ),
        ],
      ),
    ],
  );
}
