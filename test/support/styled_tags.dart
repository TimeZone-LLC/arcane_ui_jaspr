import 'package:arcane_ui/arcane_ui.dart';

const List<BoxSemantics> _states = [
  BoxSemantics(pressed: true),
  BoxSemantics(selected: true, role: BoxRole.tab),
  BoxSemantics(checked: true, role: BoxRole.option),
  BoxSemantics(current: BoxCurrent.page),
  BoxSemantics(expanded: true, role: BoxRole.button),
  BoxSemantics(invalid: true, role: BoxRole.combobox),
  BoxSemantics(disabled: true, role: BoxRole.menuItem),
];

/// Every kind of styled element, once bare and once in each state.
List<Widget> styledTags() => [
  for (final BoxTag tag in BoxTag.values)
    StyledBox(tag: tag, children: const [TextRun('Text')]),
  for (final BoxSemantics state in _states) ...[
    StyledBox(tag: BoxTag.button, semantics: state),
    StyledBox(tag: BoxTag.a, href: '#x', semantics: state),
    StyledBox(tabIndex: 0, semantics: state),
    StyledField(semantics: state),
  ],
  const StyledBox(tag: BoxTag.button, disabled: true, title: 'Off'),
  for (final TextInputType type in TextInputType.values)
    StyledField(type: type, placeholder: 'Hint'),
  const StyledField(disabled: true),
  const StyledDrawing(['M4 4h16']),
  const StyledImage('data:,', alt: 'Picture', width: 12, height: 8),
];
