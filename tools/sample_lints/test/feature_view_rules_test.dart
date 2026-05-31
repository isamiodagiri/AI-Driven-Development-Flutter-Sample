import 'package:sample_lints/src/architecture/layer.dart';
import 'package:sample_lints/src/architecture/layer_import_rule.dart';
import 'package:sample_lints/src/rules/feature_view_import_rules.dart';
import 'package:test/test.dart';

void main() {
  const resolver = LayerResolver();
  LayerLocation loc(String uri) => resolver.resolve(Uri.parse(uri));
  bool forbidden(LayerImportRule rule, String self, String target) => rule
      .isForbidden(loc(self), Uri.parse(self), loc(target), Uri.parse(target));

  const core = 'package:core/src/x.dart';
  const domainEntity = 'package:domain/src/user/user.dart';
  const repoUser = 'package:repository/src/user/user_repository.dart';
  const usecaseCheckout = 'package:usecase/src/checkout/checkout_usecase.dart';
  const dsButton = 'package:design_system/src/button.dart';
  const flutter = 'package:flutter/material.dart';
  const homeView = 'package:feature/home/view/home_view.dart';
  const homeNotifier = 'package:feature/home/notifier/home_notifier.dart';
  const homeState = 'package:feature/home/state/home_state.dart';
  const settingsState = 'package:feature/settings/state/settings_state.dart';

  group('view_import_scope', () {
    final rule = ViewImportScope();
    test('View にのみ適用', () {
      expect(rule.appliesToSelf(loc(homeView)), isTrue);
      expect(rule.appliesToSelf(loc(homeNotifier)), isFalse);
      expect(rule.appliesToSelf(loc(homeState)), isFalse);
    });
    test('自機能のState/Notifier・design_system・core・外部はOK', () {
      expect(forbidden(rule, homeView, homeState), isFalse);
      expect(forbidden(rule, homeView, homeNotifier), isFalse);
      expect(forbidden(rule, homeView, dsButton), isFalse);
      expect(forbidden(rule, homeView, core), isFalse);
      expect(forbidden(rule, homeView, flutter), isFalse);
    });
    test('usecase/repository/domain・他featureはNG', () {
      expect(forbidden(rule, homeView, usecaseCheckout), isTrue);
      expect(forbidden(rule, homeView, repoUser), isTrue);
      expect(forbidden(rule, homeView, domainEntity), isTrue);
      expect(forbidden(rule, homeView, settingsState), isTrue);
    });
  });

  group('no_entity_reference_in_view_state', () {
    final rule = NoEntityReferenceInViewState();
    test('View / State に適用、Notifierには非適用', () {
      expect(rule.appliesToSelf(loc(homeView)), isTrue);
      expect(rule.appliesToSelf(loc(homeState)), isTrue);
      expect(rule.appliesToSelf(loc(homeNotifier)), isFalse);
    });
    test('domain参照は禁止、それ以外は許可', () {
      expect(forbidden(rule, homeState, domainEntity), isTrue);
      expect(forbidden(rule, homeView, domainEntity), isTrue);
      expect(forbidden(rule, homeState, core), isFalse);
      expect(forbidden(rule, homeState, dsButton), isFalse);
    });
  });
}
