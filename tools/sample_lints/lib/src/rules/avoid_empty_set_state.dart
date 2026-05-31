import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

/// 空の `setState(() {})` 呼び出しを検出するルール。
///
/// 状態を変更しない `setState` は不要な再描画を引き起こすアンチパターンのため、
/// 警告する。
class AvoidEmptySetState extends AnalysisRule {
  AvoidEmptySetState()
    : super(
        name: 'avoid_empty_set_state',
        description: '空の setState((){}) は不要な再描画を招くため避けてください。',
      );

  static const LintCode code = LintCode(
    'avoid_empty_set_state',
    'setState() の本体が空です。状態を変更しない setState は不要です。',
    correctionMessage: '不要な setState を削除するか、状態の更新処理を追加してください。',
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
    if (node.methodName.name != 'setState') return;

    final arguments = node.argumentList.arguments;
    if (arguments.length != 1) return;

    final callback = arguments.first;
    if (callback is! FunctionExpression) return;

    final body = callback.body;
    if (body is BlockFunctionBody && body.block.statements.isEmpty) {
      rule.reportAtNode(node);
    }
  }
}
