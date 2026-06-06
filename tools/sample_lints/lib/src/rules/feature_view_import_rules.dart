import 'package:analyzer/error/error.dart';

import '../architecture/layer.dart';
import '../architecture/layer_import_rule.dart';

/// グループD（import系）: View の参照範囲と View/State の Entity 参照禁止。

/// View は自機能ディレクトリ内の State/Notifier・design_system・フレームワークだけ参照する。
class ViewImportScope extends LayerImportRule {
  ViewImportScope()
    : super(
        name: 'view_import_scope',
        description: 'View は自機能の State/Notifier と design_system だけを参照できます。',
      );

  static const LintCode code = LintCode(
    'view_import_scope',
    'View からの参照が許可範囲外です（{0}）。自機能のState/Notifierとdesign_systemのみ参照できます。',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  bool appliesToSelf(LayerLocation self) =>
      self.layer == Layer.feature && self.role == FeatureRole.view;

  @override
  bool isForbidden(
    LayerLocation self,
    Uri selfUri,
    LayerLocation target,
    Uri targetUri,
  ) {
    // 業務ロジック層・domain の直接参照は不可。
    if (const {
      Layer.usecase,
      Layer.repository,
      Layer.domain,
      Layer.app,
    }.contains(target.layer)) {
      return true;
    }
    // 他 feature（項目キー不一致）の参照は不可。
    if (target.layer == Layer.feature && target.item != self.item) {
      return true;
    }
    // core / design_system / 外部フレームワーク / 同一feature は許可。
    return false;
  }
}

/// View / State は domain の Entity を参照してはならない（変換は Notifier が行う）。
class NoEntityReferenceInViewState extends LayerImportRule {
  NoEntityReferenceInViewState()
    : super(
        name: 'no_entity_reference_in_view_state',
        description:
            'View / State は domain の Entity を参照できません（Entity→State変換はNotifierが行う）。',
      );

  static const LintCode code = LintCode(
    'no_entity_reference_in_view_state',
    'View / State から domain（{0}）を参照しています。Entity→State変換はNotifierで行ってください。',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  bool appliesToSelf(LayerLocation self) =>
      self.layer == Layer.feature &&
      (self.role == FeatureRole.view || self.role == FeatureRole.state);

  @override
  bool isForbidden(
    LayerLocation self,
    Uri selfUri,
    LayerLocation target,
    Uri targetUri,
  ) => target.layer == Layer.domain;
}
