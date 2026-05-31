import 'package:domain/src/user/user.dart';

// 違反: State が Entity を保持し（no_entity_reference_in_view_state）、ロジックも持つ（state_has_no_logic）。
class HomeState {
  const HomeState(this.user);
  final User user;

  String shout() {
    return user.id.toUpperCase();
  }
}
