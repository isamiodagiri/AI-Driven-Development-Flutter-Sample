import 'package:sample_lints/src/architecture/layer.dart';
import 'package:test/test.dart';

void main() {
  const resolver = LayerResolver();

  LayerLocation resolve(String uri) => resolver.resolve(Uri.parse(uri));

  group('LayerResolver', () {
    test('core', () {
      expect(resolve('package:core/src/result.dart').layer, Layer.core);
    });

    test('domain', () {
      expect(resolve('package:domain/src/user/user.dart').layer, Layer.domain);
    });

    test('repository: item は src 配下の第1階層', () {
      final loc = resolve('package:repository/src/user/user_repository.dart');
      expect(loc.layer, Layer.repository);
      expect(loc.item, 'user');
    });

    test('usecase: item 判定', () {
      final loc = resolve('package:usecase/src/checkout/checkout_usecase.dart');
      expect(loc.layer, Layer.usecase);
      expect(loc.item, 'checkout');
    });

    test('feature: item=機能名, role=サブディレクトリ', () {
      final loc = resolve('package:feature/home/view/home_view.dart');
      expect(loc.layer, Layer.feature);
      expect(loc.item, 'home');
      expect(loc.role, FeatureRole.view);
    });

    test('feature: notifier / state の役割', () {
      expect(
        resolve('package:feature/home/notifier/home_notifier.dart').role,
        FeatureRole.notifier,
      );
      expect(
        resolve('package:feature/home/state/home_state.dart').role,
        FeatureRole.state,
      );
    });

    test('feature: 役割ディレクトリ外は unknown', () {
      expect(
        resolve('package:feature/home/home.dart').role,
        FeatureRole.unknown,
      );
    });

    test('design_system', () {
      expect(
        resolve('package:design_system/src/button.dart').layer,
        Layer.designSystem,
      );
    });

    test('外部パッケージは external', () {
      expect(resolve('package:flutter/material.dart').layer, Layer.external);
    });

    test('dart: は unknown', () {
      expect(resolve('dart:async').layer, Layer.unknown);
    });

    test('設定でパッケージ名を変更できる', () {
      const custom = LayerResolver(ArchitectureConfig(domain: 'my_domain'));
      expect(
        custom.resolve(Uri.parse('package:my_domain/x.dart')).layer,
        Layer.domain,
      );
    });
  });
}
