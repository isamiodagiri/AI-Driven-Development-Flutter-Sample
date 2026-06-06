// 違反: usecase が feature を import している。
import 'package:feature/home/state/home_state.dart';

class BadUsecase {
  final HomeState state;
  const BadUsecase(this.state);
}
