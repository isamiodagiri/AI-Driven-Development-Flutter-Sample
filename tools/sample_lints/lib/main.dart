import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/fixes/replace_print_with_debug_print.dart';
import 'src/rules/avoid_empty_set_state.dart';
import 'src/rules/prefer_debug_print.dart';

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

    // prefer_debug_print に対するQuickFixを登録。
    registry.registerFixForRule(
      PreferDebugPrint.code,
      ReplacePrintWithDebugPrint.new,
    );
  }
}
