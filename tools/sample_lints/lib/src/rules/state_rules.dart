import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../architecture/layer.dart';
import '../architecture/layer_import_rule.dart';

/// グループD（AST系）: State はロジックを持たない。

/// State クラスに許可されるメソッド名（データクラスの定石）。
const _allowedMethodNames = {'copyWith', 'toString'};

/// State（feature の `state/` 配下）は振る舞い（ロジックメソッド）を持ってはならない。
///
/// freezed 採用前提（§8.0）。生成物（`*.freezed.dart`）は解析除外。
/// 手書きの通常メソッド（getter/setter/operator/static、copyWith/toString を除く）を検出する。
/// 役割判定はディレクトリ（§2.2: `state/`）を一次根拠とする。
class StateHasNoLogic extends AnalysisRule {
  StateHasNoLogic()
    : super(
        name: 'state_has_no_logic',
        description: 'State はロジック（メソッド）を持てません。データ保持に徹してください。',
      );

  static const LintCode code = LintCode(
    'state_has_no_logic',
    'State はロジックを持てません（メソッド {0}）。変換や判定は Notifier で行ってください。',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final self = selfLocation(context);
    if (self?.layer != Layer.feature || self?.role != FeatureRole.state) {
      return;
    }
    registry.addMethodDeclaration(this, _MethodVisitor(this));
  }
}

class _MethodVisitor extends SimpleAstVisitor<void> {
  _MethodVisitor(this.rule);

  final StateHasNoLogic rule;

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    // getter / setter / operator / static は許可（派生値・演算子など）。
    if (node.isGetter || node.isSetter || node.isOperator || node.isStatic) {
      return;
    }
    if (_allowedMethodNames.contains(node.name.lexeme)) return;

    rule.reportAtToken(node.name, arguments: [node.name.lexeme]);
  }
}
