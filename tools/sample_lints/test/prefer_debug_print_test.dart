// test_reflective_loader はテストメソッド名に snake_case を用いる。
// ignore_for_file: non_constant_identifier_names
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'package:sample_lints/src/rules/prefer_debug_print.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferDebugPrintTest);
  });
}

@reflectiveTest
class PreferDebugPrintTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = PreferDebugPrint();
    super.setUp();
  }

  Future<void> test_topLevelPrint_reportsLint() async {
    await assertDiagnostics(
      r'''
void main() {
  print('hello');
}
''',
      [lint(16, 5)],
    );
  }

  Future<void> test_methodNamedPrint_noLint() async {
    await assertNoDiagnostics(r'''
class Printer {
  void print(String s) {}
}

void main() {
  Printer().print('hello');
}
''');
  }
}
