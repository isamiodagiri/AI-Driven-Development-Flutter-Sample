import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import 'layer.dart';

/// `ImportDirective` の解決済みURIを返す。相対importも正規の package URI に解決される。
/// 解決できない場合はリテラル文字列から復元を試みる。
Uri? resolvedImportUri(ImportDirective node) {
  final imported = node.libraryImport?.importedLibrary;
  if (imported != null) return imported.uri;
  final raw = node.uri.stringValue;
  if (raw == null) return null;
  return Uri.tryParse(raw);
}

/// 解析対象（自ファイル）の [LayerLocation] を返す。判定不能なら null。
LayerLocation? selfLocation(
  RuleContext context, [
  LayerResolver resolver = const LayerResolver(),
]) {
  final uri = context.libraryElement?.uri;
  if (uri == null) return null;
  return resolver.resolve(uri);
}

/// import の方向・兄弟参照を判定するルールの共通基底。
///
/// サブクラスは [diagnosticCode] と [appliesToSelf] / [isForbidden] を実装する。
abstract class LayerImportRule extends AnalysisRule {
  LayerImportRule({
    required super.name,
    required super.description,
    this.resolver = const LayerResolver(),
  });

  final LayerResolver resolver;

  @override
  LintCode get diagnosticCode;

  /// このルールが、解析対象（自ファイル）に適用されるか。
  bool appliesToSelf(LayerLocation self);

  /// 自ファイル [self]（URI [selfUri]）から [target]（URI [targetUri]）への
  /// import が禁止なら true。
  bool isForbidden(
    LayerLocation self,
    Uri selfUri,
    LayerLocation target,
    Uri targetUri,
  );

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final selfUri = context.libraryElement?.uri;
    if (selfUri == null) return;
    final self = resolver.resolve(selfUri);
    if (!appliesToSelf(self)) return;
    registry.addImportDirective(this, _ImportVisitor(this, self, selfUri));
  }
}

class _ImportVisitor extends SimpleAstVisitor<void> {
  _ImportVisitor(this.rule, this.self, this.selfUri);

  final LayerImportRule rule;
  final LayerLocation self;
  final Uri selfUri;

  @override
  void visitImportDirective(ImportDirective node) {
    final targetUri = resolvedImportUri(node);
    if (targetUri == null) return;
    final target = rule.resolver.resolve(targetUri);
    if (rule.isForbidden(self, selfUri, target, targetUri)) {
      rule.reportAtNode(node.uri, arguments: [_describe(target, targetUri)]);
    }
  }

  /// 診断メッセージ（{0}）に埋め込む import 先の短い表現。
  String _describe(LayerLocation target, Uri uri) {
    final package = target.package;
    if (package == null) return uri.toString();
    return target.item == null
        ? 'package:$package'
        : 'package:$package/${target.item}';
  }
}
