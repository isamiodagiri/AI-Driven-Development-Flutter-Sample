import 'package:sample_lints/src/architecture/layer.dart';
import 'package:sample_lints/src/rules/naming_convention.dart';
import 'package:test/test.dart';

void main() {
  const resolver = LayerResolver();
  NamingExpectation? expect_(String uri) =>
      namingExpectationFor(resolver.resolve(Uri.parse(uri)));

  group('namingExpectationFor', () {
    test('repository は *_repository.dart / *Repository', () {
      final e = expect_('package:repository/src/user/user_repository.dart')!;
      expect(e.fileSuffix, '_repository.dart');
      expect(e.classSuffix, 'Repository');
    });

    test('usecase は *_usecase.dart / *Usecase', () {
      final e = expect_('package:usecase/src/checkout/checkout_usecase.dart')!;
      expect(e.fileSuffix, '_usecase.dart');
      expect(e.classSuffix, 'Usecase');
    });

    test('feature view/notifier/state はそれぞれの命名', () {
      expect(
        expect_('package:feature/home/view/home_view.dart')!.classSuffix,
        'View',
      );
      expect(
        expect_(
          'package:feature/home/notifier/home_notifier.dart',
        )!.classSuffix,
        'Notifier',
      );
      expect(
        expect_('package:feature/home/state/home_state.dart')!.classSuffix,
        'State',
      );
    });

    test('規約の無い層は null', () {
      expect(expect_('package:core/src/x.dart'), isNull);
      expect(expect_('package:domain/src/user/user.dart'), isNull);
      expect(expect_('package:design_system/src/button.dart'), isNull);
      // feature の役割ディレクトリ外も対象外。
      expect(expect_('package:feature/home/home_helper.dart'), isNull);
    });
  });
}
