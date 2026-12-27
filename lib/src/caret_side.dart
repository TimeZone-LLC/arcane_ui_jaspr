/// The width of the numbers beside a text of so many lines.
String caretSideWidth(int lines) =>
    'calc(${lines < 100 ? 2 : '$lines'.length}ch + 28px)';
