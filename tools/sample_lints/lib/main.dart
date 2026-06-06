import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/fixes/replace_print_with_debug_print.dart';
import 'src/rules/avoid_empty_set_state.dart';
import 'src/rules/dependency_boundaries.dart';
import 'src/rules/feature_view_import_rules.dart';
import 'src/rules/naming_convention.dart';
import 'src/rules/placement_rules.dart';
import 'src/rules/prefer_debug_print.dart';
import 'src/rules/sibling_isolation.dart';
import 'src/rules/state_rules.dart';

/// 解析サーバが読み込むプラグインのエントリポイント。
/// トップレベル変数 `plugin` が必須。
final plugin = _SampleLintsPlugin();

class _SampleLintsPlugin extends Plugin {
  @override
  String get name => 'sample_lints';

  @override
  void register(PluginRegistry registry) {
    // 警告ルールを登録（diagnostics で有効/無効を切り替え可能）。
    registry.registerWarningRule(AvoidEmptySetState());
    registry.registerWarningRule(PreferDebugPrint());

    // グループA: パッケージ間の依存方向。
    registry.registerWarningRule(DomainDependsOnCoreOnly());
    registry.registerWarningRule(RepositoryDependencyBoundary());
    registry.registerWarningRule(UsecaseDependencyBoundary());
    registry.registerWarningRule(FeatureDependencyBoundary());
    registry.registerWarningRule(DesignSystemDependencyBoundary());

    // グループB: 同一層内の兄弟参照禁止。
    registry.registerWarningRule(NoSiblingRepositoryImport());
    registry.registerWarningRule(NoSiblingUsecaseImport());
    registry.registerWarningRule(NoNotifierToNotifierImport());

    // グループC: 配置・構造。
    registry.registerWarningRule(DomainOnlyContainsDomain());
    registry.registerWarningRule(FeatureOnlyViewNotifierState());
    registry.registerWarningRule(LayerNamingConvention());

    // グループD: 意味的ルール。
    registry.registerWarningRule(ViewImportScope());
    registry.registerWarningRule(NoEntityReferenceInViewState());
    registry.registerWarningRule(StateHasNoLogic());

    // prefer_debug_print に対するQuickFixを登録。
    registry.registerFixForRule(
      PreferDebugPrint.code,
      ReplacePrintWithDebugPrint.new,
    );
  }
}
