// test_reflective_loader はテストメソッド名に snake_case を用いる。
// ignore_for_file: non_constant_identifier_names
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'package:sample_lints/src/rules/avoid_empty_set_state.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidEmptySetStateTest);
  });
}

@reflectiveTest
class AvoidEmptySetStateTest extends AnalysisRuleTest {
  @override
  bool get addFlutterPackageDep => true;

  @override
  void setUp() {
    rule = AvoidEmptySetState();
    super.setUp();
  }

  Future<void> test_emptySetState_reportsLint() async {
    await assertDiagnostics(
      r'''
import 'package:flutter/widgets.dart';

class MyWidget extends StatefulWidget {
  const MyWidget({super.key});
  @override
  State<MyWidget> createState() => _MyWidgetState();
}

class _MyWidgetState extends State<MyWidget> {
  void onTap() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}
''',
      [lint(247, 15)],
    );
  }

  Future<void> test_nonEmptySetState_noLint() async {
    await assertNoDiagnostics(r'''
import 'package:flutter/widgets.dart';

class MyWidget extends StatefulWidget {
  const MyWidget({super.key});
  @override
  State<MyWidget> createState() => _MyWidgetState();
}

class _MyWidgetState extends State<MyWidget> {
  int count = 0;
  void onTap() {
    setState(() {
      count++;
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}
''');
  }
}
