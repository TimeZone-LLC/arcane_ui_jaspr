import 'package:web/web.dart' as web;

bool _selected(web.HTMLElement tab) => tab.ariaSelected == 'true';

/// Moves the row of the selected Win95 tab down to its page and stacks the
/// other rows behind it. Every row then fills the strip.
///
/// The tabs keep their places in the layout, so they wrap the same way
/// whichever one is selected.
void stackTabRows(web.HTMLElement strip) {
  final List<web.HTMLElement> tabs = <web.HTMLElement>[
    for (int i = 0; i < strip.children.length; i++)
      strip.children.item(i)! as web.HTMLElement,
  ];
  for (final web.HTMLElement tab in tabs) {
    tab.style
      ..top = ''
      ..width = ''
      ..zIndex = _selected(tab) ? '1' : '0';
  }
  final List<int> tops = <int>[for (final tab in tabs) tab.offsetTop];
  final List<int> widths = <int>[for (final tab in tabs) tab.offsetWidth];
  final List<List<int>> rows = <List<int>>[];
  for (int i = 0; i < tabs.length; i++) {
    // The selected tab starts a few pixels above its neighbors.
    if (i == 0 || tops[i] - tops[i - 1] > tabs[i].offsetHeight / 2) {
      rows.add(<int>[]);
    }
    rows.last.add(i);
  }
  if (rows.length < 2) return;
  final int chosen = tabs.indexWhere(_selected);
  final int front = chosen < 0
      ? rows.length - 1
      : rows.indexWhere((List<int> row) => row.contains(chosen));
  final int height = tabs[chosen == 0 ? 1 : 0].offsetHeight;
  final int bottom = strip.clientHeight;
  final int lead = chosen < 0 ? 0 : tabs[chosen].offsetHeight;
  // The strip keeps two pixels free at both ends.
  final int room = strip.getBoundingClientRect().width.floor() - 4;

  void place(int row, int depth) {
    int spare = room;
    for (final int i in rows[row]) {
      spare -= widths[i] - (i == chosen ? 4 : 0);
    }
    // Steps of two pixels keep the captions centered on whole pixels.
    int steps = spare < 0 ? 0 : spare ~/ 2;
    for (final (int at, int i) in rows[row].indexed) {
      final int share = (steps / (rows[row].length - at)).ceil();
      steps -= share;
      final int top = i == chosen
          ? bottom - lead
          : bottom - 2 - height * (depth + 1);
      tabs[i].style
        ..top = '${top - tops[i]}px'
        ..width = '${widths[i] + share * 2}px';
      if (depth > 0) tabs[i].style.zIndex = '${-depth}';
    }
  }

  place(front, 0);
  int depth = 0;
  for (int row = rows.length - 1; row >= 0; row--) {
    if (row != front) place(row, ++depth);
  }
}
