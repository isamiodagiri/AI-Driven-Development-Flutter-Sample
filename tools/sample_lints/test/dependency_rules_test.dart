import 'package:sample_lints/src/architecture/layer.dart';
import 'package:sample_lints/src/architecture/layer_import_rule.dart';
import 'package:sample_lints/src/rules/dependency_boundaries.dart';
import 'package:sample_lints/src/rules/sibling_isolation.dart';
import 'package:test/test.dart';

void main() {
  const resolver = LayerResolver();
  LayerLocation loc(String uri) => resolver.resolve(Uri.parse(uri));

  // self/target を URI から組み立ててルールへ問い合わせるヘルパ。
  bool forbidden(LayerImportRule rule, String self, String target) => rule
      .isForbidden(loc(self), Uri.parse(self), loc(target), Uri.parse(target));

  const core = 'package:core/src/x.dart';
  const domainEntity = 'package:domain/src/user/user.dart';
  const repoUser = 'package:repository/src/user/user_repository.dart';
  const repoOrder = 'package:repository/src/order/order_repository.dart';
  const usecaseCheckout = 'package:usecase/src/checkout/checkout_usecase.dart';
  const usecasePay = 'package:usecase/src/pay/pay_usecase.dart';
  const dsButton = 'package:design_system/src/button.dart';
  const flutter = 'package:flutter/material.dart';
  const homeView = 'package:feature/home/view/home_view.dart';
  const homeNotifier = 'package:feature/home/notifier/home_notifier.dart';
  const homeState = 'package:feature/home/state/home_state.dart';
  const settingsNotifier =
      'package:feature/settings/notifier/settings_notifier.dart';

  group('domain_depends_on_core_only', () {
    final rule = DomainDependsOnCoreOnly();
    test('domain にのみ適用', () {
      expect(rule.appliesToSelf(loc(domainEntity)), isTrue);
      expect(rule.appliesToSelf(loc(repoUser)), isFalse);
    });
    test('core/外部/同層はOK、上位層はNG', () {
      expect(forbidden(rule, domainEntity, core), isFalse);
      expect(forbidden(rule, domainEntity, flutter), isFalse);
      expect(forbidden(rule, domainEntity, domainEntity), isFalse);
      expect(forbidden(rule, domainEntity, repoUser), isTrue);
      expect(forbidden(rule, domainEntity, usecaseCheckout), isTrue);
      expect(forbidden(rule, domainEntity, homeView), isTrue);
    });
  });

  group('repository_dependency_boundary', () {
    final rule = RepositoryDependencyBoundary();
    test('domain/core はOK、usecase/feature はNG', () {
      expect(forbidden(rule, repoUser, domainEntity), isFalse);
      expect(forbidden(rule, repoUser, core), isFalse);
      expect(forbidden(rule, repoUser, usecaseCheckout), isTrue);
      expect(forbidden(rule, repoUser, homeView), isTrue);
      expect(forbidden(rule, repoUser, dsButton), isTrue);
    });
  });

  group('usecase_dependency_boundary', () {
    final rule = UsecaseDependencyBoundary();
    test('repository/domain/core はOK、feature/design_system はNG', () {
      expect(forbidden(rule, usecaseCheckout, repoUser), isFalse);
      expect(forbidden(rule, usecaseCheckout, domainEntity), isFalse);
      expect(forbidden(rule, usecaseCheckout, core), isFalse);
      expect(forbidden(rule, usecaseCheckout, homeView), isTrue);
      expect(forbidden(rule, usecaseCheckout, dsButton), isTrue);
    });
  });

  group('feature_dependency_boundary', () {
    final rule = FeatureDependencyBoundary();
    test('usecase/domain/design_system はOK', () {
      expect(forbidden(rule, homeNotifier, usecaseCheckout), isFalse);
      expect(forbidden(rule, homeView, domainEntity), isFalse);
      expect(forbidden(rule, homeView, dsButton), isFalse);
    });
    test('repository直接参照はNG', () {
      expect(forbidden(rule, homeNotifier, repoUser), isTrue);
    });
    test('同一featureはOK・他featureはNG', () {
      expect(forbidden(rule, homeView, homeState), isFalse);
      expect(forbidden(rule, homeView, settingsNotifier), isTrue);
    });
  });

  group('design_system_dependency_boundary', () {
    final rule = DesignSystemDependencyBoundary();
    test('core/外部はOK、業務層はNG', () {
      expect(forbidden(rule, dsButton, core), isFalse);
      expect(forbidden(rule, dsButton, flutter), isFalse);
      expect(forbidden(rule, dsButton, domainEntity), isTrue);
      expect(forbidden(rule, dsButton, homeView), isTrue);
    });
  });

  group('no_sibling_repository_import', () {
    final rule = NoSiblingRepositoryImport();
    test('別Repositoryは禁止、自分自身/domainは許可', () {
      expect(forbidden(rule, repoUser, repoOrder), isTrue);
      expect(forbidden(rule, repoUser, repoUser), isFalse);
      expect(forbidden(rule, repoUser, domainEntity), isFalse);
    });
  });

  group('no_sibling_usecase_import', () {
    final rule = NoSiblingUsecaseImport();
    test('別UseCaseは禁止、自分自身/repositoryは許可', () {
      expect(forbidden(rule, usecaseCheckout, usecasePay), isTrue);
      expect(forbidden(rule, usecaseCheckout, usecaseCheckout), isFalse);
      expect(forbidden(rule, usecaseCheckout, repoUser), isFalse);
    });
  });

  group('no_notifier_to_notifier_import', () {
    final rule = NoNotifierToNotifierImport();
    test('Notifier にのみ適用', () {
      expect(rule.appliesToSelf(loc(homeNotifier)), isTrue);
      expect(rule.appliesToSelf(loc(homeView)), isFalse);
    });
    test('他Notifierは禁止、自分自身/State/UseCaseは許可', () {
      expect(forbidden(rule, homeNotifier, settingsNotifier), isTrue);
      expect(forbidden(rule, homeNotifier, homeNotifier), isFalse);
      expect(forbidden(rule, homeNotifier, homeState), isFalse);
      expect(forbidden(rule, homeNotifier, usecaseCheckout), isFalse);
    });
  });
}
