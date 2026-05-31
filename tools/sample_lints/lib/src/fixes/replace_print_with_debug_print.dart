import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:analyzer_plugin/utilities/range_factory.dart';

/// `print(...)` を `debugPrint(...)` に置き換えるQuickFix。
/// [PreferDebugPrint] ルールに紐づく。
class ReplacePrintWithDebugPrint extends ResolvedCorrectionProducer {
  ReplacePrintWithDebugPrint({required super.context});

  static const _fixKind = FixKind(
    'sample_lints.fix.replacePrintWithDebugPrint',
    DartFixKindPriority.standard,
    'print を debugPrint に置き換える',
  );

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.automatically;

  @override
  FixKind get fixKind => _fixKind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    // 報告対象は print の SimpleIdentifier（methodName）。
    final identifier = node;
    if (identifier is! SimpleIdentifier) return;
    if (identifier.name != 'print') return;

    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(range.node(identifier), 'debugPrint');
    });
  }
}
