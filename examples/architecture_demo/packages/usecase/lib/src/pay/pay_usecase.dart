// 違反: 他の UseCase(checkout) を import している。
import 'package:usecase/src/checkout/checkout_usecase.dart';

class PayUsecase {
  final CheckoutUsecase checkout;
  const PayUsecase(this.checkout);
}
