import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../architecture/layer.dart';
import '../architecture/layer_import_rule.dart';

/// グループC（配置・構造）: 層/役割ごとのファイル名・クラス名サフィックス規約。

/// 層/役割ごとに期待されるファイル名・クラス名のサフィックス。
class NamingExpectation {
  const NamingExpectation(this.fileSuffix, this.classSuffix);

  /// 期待するファイル名の末尾（例 `_repository.dart`）。
  final String fileSuffix;

  /// 期待するクラス名の末尾（例 `Repository`）。
  final String classSuffix;
}

/// [self] の層/役割に対する命名規約。規約が無い層は null。
NamingExpectation? namingExpectationFor(LayerLocation self) {
  switch (self.layer) {
    case Layer.repository:
      return const NamingExpectation('_repository.dart', 'Repository');
    case Layer.usecase:
      return const NamingExpectation('_usecase.dart', 'Usecase');
    case Layer.feature:
      switch (self.role) {
        case FeatureRole.view:
          return const NamingExpectation('_view.dart', 'View');
        case FeatureRole.notifier:
          return const NamingExpectation('_notifier.dart', 'Notifier');
        case FeatureRole.state:
          return const NamingExpectation('_state.dart', 'State');
        case FeatureRole.unknown:
        case null:
          return null;
      }
    case Layer.core:
    case Layer.domain:
    case Layer.designSystem:
    case Layer.app:
    case Layer.external:
    case Layer.unknown:
      return null;
  }
}

/// 層/役割に応じたファイル名・クラス名のサフィックスを強制する。
///
/// 例: repository 層は `*_repository.dart` / `class *Repository`。
/// 公開クラスのうち期待サフィックスを持つものが1つも無ければ違反とする
/// （private クラスや補助クラスは対象外）。
class LayerNamingConvention extends AnalysisRule {
  LayerNamingConvention()
    : super(
        name: 'layer_naming_convention',
        description: '層/役割に応じたファイル名・クラス名のサフィックスを付けてください。',
      );

  static const LintCode code = LintCode(
    'layer_naming_convention',
    '命名規約に反しています（{0}）。',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final self = selfLocation(context);
    if (self == null) return;
    final expectation = namingExpectationFor(self);
    if (expectation == null) return;
    final fileName = context.libraryElement?.uri.pathSegments.last;
    if (fileName == null) return;
    registry.addCompilationUnit(this, _Visitor(this, expectation, fileName));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.expectation, this.fileName);

  final LayerNamingConvention rule;
  final NamingExpectation expectation;
  final String fileName;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final publicClasses = <(Token, String)>[];
    for (final declaration in node.declarations) {
      if (declaration is! ClassDeclaration) continue;
      final namePart = declaration.namePart;
      final token = namePart is NameWithTypeParameters
          ? namePart.typeName
          : null;
      if (token == null) continue;
      if (token.lexeme.startsWith('_')) continue; // private は対象外
      publicClasses.add((token, token.lexeme));
    }

    if (publicClasses.isEmpty) return;
    final anchor = publicClasses.first.$1;

    // ファイル名のサフィックス検証。
    if (!fileName.endsWith(expectation.fileSuffix)) {
      rule.reportAtToken(
        anchor,
        arguments: ['ファイル名は *${expectation.fileSuffix} にしてください'],
      );
    }

    // 公開クラスのいずれかが期待サフィックスを持つこと。
    final hasExpectedClass = publicClasses.any(
      (entry) => entry.$2.endsWith(expectation.classSuffix),
    );
    if (!hasExpectedClass) {
      rule.reportAtToken(
        anchor,
        arguments: ['クラス名は *${expectation.classSuffix} にしてください'],
      );
    }
  }
}
