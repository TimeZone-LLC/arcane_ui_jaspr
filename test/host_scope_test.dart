@TestOn('vm')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/src/host.dart';
import 'package:jaspr_test/jaspr_test.dart'
    show ComponentTester, testComponents;
import 'package:test/test.dart';

class _Size extends InheritedWidget {
  final int value;
  const _Size(this.value, {required super.child});

  @override
  bool updateShouldNotify(_Size oldWidget) => value != oldWidget.value;
}

class _Name extends InheritedWidget {
  final String value;
  const _Name(this.value, {required super.child});

  @override
  bool updateShouldNotify(_Name oldWidget) => value != oldWidget.value;
}

/// Adds a line to [log] each time it is built.
class _Reader extends StatelessWidget {
  final List<String> log;
  final String Function(BuildContext context) read;
  const _Reader(this.log, this.read);

  @override
  Widget build(BuildContext context) {
    log.add(read(context));
    return const TextRun('');
  }
}

class _Values extends StatefulWidget {
  final Widget child;
  const _Values(this.child);

  @override
  State<_Values> createState() => _ValuesState();
}

class _ValuesState extends State<_Values> {
  static late _ValuesState shown;
  String name = 'a';
  int outer = 1, inner = 10;

  @override
  void initState() {
    super.initState();
    shown = this;
  }

  @override
  Widget build(BuildContext context) => _Size(
    outer,
    child: _Name(name, child: _Size(inner, child: widget.child)),
  );
}

String _sizeAt(BuildContext context) =>
    '${context.dependOnInheritedWidgetOfExactType<_Size>()?.value}';
String _nameAt(BuildContext context) =>
    '${context.dependOnInheritedWidgetOfExactType<_Name>()?.value}';
String _themeAt(BuildContext context) =>
    '${context.dependOnInheritedWidgetOfExactType<Theme>()?.data}';

Future<List<String>> _after(
  ComponentTester tester,
  String Function(BuildContext context) read,
  void Function(_ValuesState values) change,
) async {
  final List<String> log = [];
  tester.pumpComponent(
    Host(
      PlatformServices(),
      null,
      BoxSheet(),
    ).render(_Values(_Reader(log, read))),
  );
  final _ValuesState values = _ValuesState.shown;
  values.setState(() => change(values));
  await tester.pump();
  return log;
}

void main() {
  testComponents('a widget is built again with the nearest value of a type', (
    tester,
  ) async {
    expect(await _after(tester, _sizeAt, (values) => values.inner = 11), [
      '10',
      '11',
    ]);
  });

  testComponents('it finds a value beyond those of other types', (
    tester,
  ) async {
    expect(await _after(tester, _nameAt, (values) => values.name = 'b'), [
      'a',
      'b',
    ]);
  });

  testComponents('other values leave it alone', (tester) async {
    expect(await _after(tester, _sizeAt, (values) => values.name = 'b'), [
      '10',
    ]);
  });

  testComponents('so does one that a nearer value hides', (tester) async {
    expect(await _after(tester, _sizeAt, (values) => values.outer = 2), ['10']);
  });

  testComponents('a type that nobody hands down has no value', (tester) async {
    expect(await _after(tester, _themeAt, (values) => values.inner = 11), [
      'null',
    ]);
  });
}
