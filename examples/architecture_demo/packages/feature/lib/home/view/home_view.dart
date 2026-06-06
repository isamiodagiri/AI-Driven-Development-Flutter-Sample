import 'package:repository/src/user/user_repository.dart';
import 'package:feature/settings/state/settings_state.dart';

class HomeView {
  final UserRepository repo = UserRepository();
  final SettingsState other = const SettingsState();
}
