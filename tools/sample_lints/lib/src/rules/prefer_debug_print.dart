import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

/// トップレベルの `print(...)` 呼び出しを検出するルール。
///
/// Flutterではリリースビルドでも出力が残る `print` よりも、デバッグ時のみ出力され
/// 出力過多も抑制される `debugPrint` の使用が推奨される。Quick Fixで置換できる。
class PreferDebugPrint extends AnalysisRule {
  PreferDebugPrint()
    : super(
        name: 'prefer_debug_print',
        description: 'print() ではなく debugPrint() を使用してください。',
      );

  static const LintCode code = LintCode(
    'prefer_debug_print',
    'print() の代わりに debugPrint() を使用してください。',
    correctionMessage: 'print を debugPrint に置き換えてください。',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final visitor = _Visitor(this);
    registry.addMethodInvocation(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    // `foo.print()` のようなメソッド呼び出しは対象外。トップレベル関数のみ。
    if (node.realTarget != null) return;
    if (node.methodName.name != 'print') return;

    rule.reportAtNode(node.methodName);
  }
}
