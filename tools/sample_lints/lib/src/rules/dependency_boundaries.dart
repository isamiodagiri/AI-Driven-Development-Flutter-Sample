import 'package:analyzer/error/error.dart';

import '../architecture/layer.dart';
import '../architecture/layer_import_rule.dart';

/// グループA: パッケージ間の依存方向ルール。

/// domain は core にしか依存しない。
class DomainDependsOnCoreOnly extends LayerImportRule {
  DomainDependsOnCoreOnly()
    : super(
        name: 'domain_depends_on_core_only',
        description: 'domain パッケージは core 以外の自社層に依存できません。',
      );

  static const LintCode code = LintCode(
    'domain_depends_on_core_only',
    'domain は core にしか依存できません（{0} への依存は禁止）。',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  bool appliesToSelf(LayerLocation self) => self.layer == Layer.domain;

  @override
  bool isForbidden(
    LayerLocation self,
    Uri selfUri,
    LayerLocation target,
    Uri targetUri,
  ) => const {
    Layer.repository,
    Layer.usecase,
    Layer.feature,
    Layer.designSystem,
    Layer.app,
  }.contains(target.layer);
}

/// repository は domain と core にしか依存しない。
class RepositoryDependencyBoundary extends LayerImportRule {
  RepositoryDependencyBoundary()
    : super(
        name: 'repository_dependency_boundary',
        description: 'repository パッケージは domain と core にしか依存できません。',
      );

  static const LintCode code = LintCode(
    'repository_dependency_boundary',
    'repository は domain と core にしか依存できません（{0} への依存は禁止）。',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  bool appliesToSelf(LayerLocation self) => self.layer == Layer.repository;

  @override
  bool isForbidden(
    LayerLocation self,
    Uri selfUri,
    LayerLocation target,
    Uri targetUri,
  ) => const {
    Layer.usecase,
    Layer.feature,
    Layer.designSystem,
    Layer.app,
  }.contains(target.layer);
}

/// usecase は repository（+domain Entity）と core にしか依存しない。
class UsecaseDependencyBoundary extends LayerImportRule {
  UsecaseDependencyBoundary()
    : super(
        name: 'usecase_dependency_boundary',
        description: 'usecase パッケージは repository と domain と core にしか依存できません。',
      );

  static const LintCode code = LintCode(
    'usecase_dependency_boundary',
    'usecase は repository / domain / core にしか依存できません（{0} への依存は禁止）。',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  bool appliesToSelf(LayerLocation self) => self.layer == Layer.usecase;

  @override
  bool isForbidden(
    LayerLocation self,
    Uri selfUri,
    LayerLocation target,
    Uri targetUri,
  ) => const {
    Layer.feature,
    Layer.designSystem,
    Layer.app,
  }.contains(target.layer);
}

/// feature は usecase / domain(Entity) / core / design_system に依存する。
/// repository の直接依存と、他 feature への依存は禁止。
class FeatureDependencyBoundary extends LayerImportRule {
  FeatureDependencyBoundary()
    : super(
        name: 'feature_dependency_boundary',
        description:
            'feature は repository を直接参照できず（usecase経由）、他 feature にも依存できません。',
      );

  static const LintCode code = LintCode(
    'feature_dependency_boundary',
    'feature からの依存が不正です（{0}）。repository直接参照・他feature参照は禁止です。',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  bool appliesToSelf(LayerLocation self) => self.layer == Layer.feature;

  @override
  bool isForbidden(
    LayerLocation self,
    Uri selfUri,
    LayerLocation target,
    Uri targetUri,
  ) {
    // repository を直接参照してはならない（usecase経由を強制）。
    if (target.layer == Layer.repository) return true;
    if (target.layer == Layer.app) return true;
    // 他 feature（項目キーが異なる）への依存は禁止。
    if (target.layer == Layer.feature && target.item != self.item) {
      return true;
    }
    return false;
  }
}

/// design_system は core にしか依存しない（業務ロジック層に依存しない）。
class DesignSystemDependencyBoundary extends LayerImportRule {
  DesignSystemDependencyBoundary()
    : super(
        name: 'design_system_dependency_boundary',
        description:
            'design_system は業務ロジック層（domain/repository/usecase/feature）に依存できません。',
      );

  static const LintCode code = LintCode(
    'design_system_dependency_boundary',
    'design_system は core 以外の自社業務層に依存できません（{0} への依存は禁止）。',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  bool appliesToSelf(LayerLocation self) => self.layer == Layer.designSystem;

  @override
  bool isForbidden(
    LayerLocation self,
    Uri selfUri,
    LayerLocation target,
    Uri targetUri,
  ) => const {
    Layer.domain,
    Layer.repository,
    Layer.usecase,
    Layer.feature,
    Layer.app,
  }.contains(target.layer);
}
