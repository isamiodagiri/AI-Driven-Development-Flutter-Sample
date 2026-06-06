/// アーキテクチャの層。
enum Layer {
  core,
  domain,
  repository,
  usecase,
  feature,
  designSystem,
  app,

  /// 自社外（外部パッケージ）。
  external,

  /// 判定不能（`dart:` や相対import解決失敗など）。
  unknown,
}

/// feature 層におけるファイルの役割（サブディレクトリ）。
enum FeatureRole { view, notifier, state, unknown }

/// 層→パッケージ名のマッピング。第一段階は規約で固定する（§4.5）。
class ArchitectureConfig {
  const ArchitectureConfig({
    this.core = 'core',
    this.domain = 'domain',
    this.repository = 'repository',
    this.usecase = 'usecase',
    this.feature = 'feature',
    this.designSystem = 'design_system',
    this.app = 'app',
  });

  final String core;
  final String domain;
  final String repository;
  final String usecase;
  final String feature;
  final String designSystem;
  final String app;
}

/// あるファイル（package URI）が属する層・項目・役割。
class LayerLocation {
  const LayerLocation({
    required this.layer,
    this.package,
    this.item,
    this.role,
  });

  /// 層。
  final Layer layer;

  /// パッケージ名（例 `repository`）。
  final String? package;

  /// 兄弟を区別する項目キー（§2.2）。
  /// repository/usecase は `lib/src/<item>/` の `<item>`、feature は `<feature>`。
  final String? item;

  /// feature のときの役割（view/notifier/state）。
  final FeatureRole? role;

  bool get isFeature => layer == Layer.feature;
}

/// package URI から [LayerLocation] を判定する。純粋なロジックのみ。
class LayerResolver {
  const LayerResolver([this.config = const ArchitectureConfig()]);

  final ArchitectureConfig config;

  LayerLocation resolve(Uri uri) {
    if (uri.scheme != 'package') {
      return const LayerLocation(layer: Layer.unknown);
    }
    final segments = uri.pathSegments;
    if (segments.isEmpty) {
      return const LayerLocation(layer: Layer.unknown);
    }
    final package = segments.first;
    final rest = segments.sublist(1);
    final layer = _layerForPackage(package);

    switch (layer) {
      case Layer.repository:
      case Layer.usecase:
        return LayerLocation(
          layer: layer,
          package: package,
          item: _itemUnderSrc(rest),
        );
      case Layer.feature:
        return LayerLocation(
          layer: layer,
          package: package,
          item: rest.isNotEmpty ? rest.first : null,
          role: rest.length >= 2 ? _roleFor(rest[1]) : FeatureRole.unknown,
        );
      case Layer.core:
      case Layer.domain:
      case Layer.designSystem:
      case Layer.app:
      case Layer.external:
      case Layer.unknown:
        return LayerLocation(layer: layer, package: package);
    }
  }

  Layer _layerForPackage(String package) {
    if (package == config.core) return Layer.core;
    if (package == config.domain) return Layer.domain;
    if (package == config.repository) return Layer.repository;
    if (package == config.usecase) return Layer.usecase;
    if (package == config.feature) return Layer.feature;
    if (package == config.designSystem) return Layer.designSystem;
    if (package == config.app) return Layer.app;
    return Layer.external;
  }

  /// `lib/src/<item>/...` を想定し `<item>` を返す。`src` 無しも許容する。
  String? _itemUnderSrc(List<String> rest) {
    if (rest.isEmpty) return null;
    if (rest.first == 'src') return rest.length >= 2 ? rest[1] : null;
    return rest.first;
  }

  FeatureRole _roleFor(String segment) {
    switch (segment) {
      case 'view':
        return FeatureRole.view;
      case 'notifier':
        return FeatureRole.notifier;
      case 'state':
        return FeatureRole.state;
      default:
        return FeatureRole.unknown;
    }
  }
}
