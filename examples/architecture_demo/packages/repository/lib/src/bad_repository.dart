// 違反: repository が usecase を import している。
import 'package:usecase/src/checkout/checkout_usecase.dart';

class BadRepository {
  final CheckoutUsecase usecase;
  const BadRepository(this.usecase);
}
