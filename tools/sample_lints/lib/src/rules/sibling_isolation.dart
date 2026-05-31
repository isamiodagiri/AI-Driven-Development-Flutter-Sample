import 'package:analyzer/error/error.dart';

import '../architecture/layer.dart';
import '../architecture/layer_import_rule.dart';

/// グループB: 同一層内の兄弟参照禁止ルール。

/// 他の Repository（別項目ディレクトリ）を参照してはならない。
class NoSiblingRepositoryImport extends LayerImportRule {
  NoSiblingRepositoryImport()
    : super(
        name: 'no_sibling_repository_import',
        description: '他の Repository（別項目）を参照できません。',
      );

  static const LintCode code = LintCode(
    'no_sibling_repository_import',
    '他の Repository（{0}）を参照できません。Repository同士は独立させてください。',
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
  ) =>
      target.layer == Layer.repository &&
      self.item != null &&
      target.item != null &&
      self.item != target.item;
}

/// 他の UseCase（別項目ディレクトリ）を参照してはならない。
class NoSiblingUsecaseImport extends LayerImportRule {
  NoSiblingUsecaseImport()
    : super(
        name: 'no_sibling_usecase_import',
        description: '他の UseCase（別項目）を参照できません。',
      );

  static const LintCode code = LintCode(
    'no_sibling_usecase_import',
    '他の UseCase（{0}）を参照できません。UseCase同士は独立させてください。',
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
  ) =>
      target.layer == Layer.usecase &&
      self.item != null &&
      target.item != null &&
      self.item != target.item;
}

/// Notifier は他の Notifier を参照してはならない（同一feature内含む・クラス単位）。
/// 役割ディレクトリ（§2.2）を根拠に、`notifier/` 配下から `notifier/` 配下への
/// import を一律禁止する（自ファイルは除く）。
class NoNotifierToNotifierImport extends LayerImportRule {
  NoNotifierToNotifierImport()
    : super(
        name: 'no_notifier_to_notifier_import',
        description: 'Notifier は他の Notifier を参照できません。',
      );

  static const LintCode code = LintCode(
    'no_notifier_to_notifier_import',
    'Notifier は他の Notifier（{0}）を参照できません。',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  bool appliesToSelf(LayerLocation self) =>
      self.layer == Layer.feature && self.role == FeatureRole.notifier;

  @override
  bool isForbidden(
    LayerLocation self,
    Uri selfUri,
    LayerLocation target,
    Uri targetUri,
  ) =>
      target.layer == Layer.feature &&
      target.role == FeatureRole.notifier &&
      targetUri != selfUri;
}
