import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../architecture/layer.dart';
import '../architecture/layer_import_rule.dart';

/// グループC: 配置・構造ルール。

/// UI / 状態管理の基底クラス（domain に置いてはならないもの）。
const _uiBaseClasses = {
  'StatelessWidget',
  'StatefulWidget',
  'State',
  'ConsumerWidget',
  'ConsumerStatefulWidget',
  'Widget',
  'Notifier',
  'AsyncNotifier',
  'StateNotifier',
};

/// domain にはドメイン層のもの（Entity・値オブジェクト・Repositoryインターフェース）だけ。
/// Widget や Notifier の宣言を禁止する。
class DomainOnlyContainsDomain extends AnalysisRule {
  DomainOnlyContainsDomain()
    : super(
        name: 'domain_only_contains_domain',
        description: 'domain には Widget や Notifier を配置できません。',
      );

  static const LintCode code = LintCode(
    'domain_only_contains_domain',
    'domain にドメイン層以外（{0}）を配置しています。Widget/Notifier等は配置できません。',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final self = selfLocation(context);
    if (self?.layer != Layer.domain) return;
    registry.addClassDeclaration(this, _DomainClassVisitor(this));
  }
}

class _DomainClassVisitor extends SimpleAstVisitor<void> {
  _DomainClassVisitor(this.rule);

  final DomainOnlyContainsDomain rule;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final superclass = node.extendsClause?.superclass;
    final superName = superclass?.name.lexeme;
    if (superName != null && _uiBaseClasses.contains(superName)) {
      rule.reportAtNode(superclass, arguments: [superName]);
    }
  }
}

/// feature の各機能ディレクトリには View / Notifier / State だけを配置する。
/// 役割ディレクトリ外のクラスや、ディレクトリと命名サフィックスの不一致を検出する。
class FeatureOnlyViewNotifierState extends AnalysisRule {
  FeatureOnlyViewNotifierState()
    : super(
        name: 'feature_only_view_notifier_state',
        description: 'feature には View / Notifier / State だけを配置できます。',
      );

  static const LintCode code = LintCode(
    'feature_only_view_notifier_state',
    'feature の配置規約に反しています（{0}）。view/notifier/state のいずれかに揃えてください。',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final self = selfLocation(context);
    if (self?.layer != Layer.feature) return;
    registry.addClassDeclaration(this, _FeatureClassVisitor(this, self!));
  }
}

/// クラス名のサフィックスから役割を推定する。
FeatureRole? _roleFromName(String name) {
  if (name.endsWith('View')) return FeatureRole.view;
  if (name.endsWith('Notifier')) return FeatureRole.notifier;
  if (name.endsWith('State')) return FeatureRole.state;
  return null;
}

class _FeatureClassVisitor extends SimpleAstVisitor<void> {
  _FeatureClassVisitor(this.rule, this.self);

  final FeatureOnlyViewNotifierState rule;
  final LayerLocation self;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final namePart = node.namePart;
    final nameToken = namePart is NameWithTypeParameters
        ? namePart.typeName
        : null;
    final role = self.role;

    // 役割ディレクトリ（view/notifier/state）外に置かれている。
    if (role == FeatureRole.unknown || role == null) {
      if (nameToken != null) {
        rule.reportAtToken(nameToken, arguments: ['役割ディレクトリ外']);
      } else {
        rule.reportAtNode(namePart, arguments: ['役割ディレクトリ外']);
      }
      return;
    }
    // ディレクトリと命名サフィックスの不一致。
    if (nameToken == null) return;
    final nameRole = _roleFromName(nameToken.lexeme);
    if (nameRole != null && nameRole != role) {
      rule.reportAtToken(nameToken, arguments: ['ディレクトリと命名の不一致']);
    }
  }
}
