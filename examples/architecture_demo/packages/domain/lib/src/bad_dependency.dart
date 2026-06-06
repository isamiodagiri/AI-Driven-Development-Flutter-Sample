// 違反: domain が上位層(repository)を import している。
import 'package:repository/src/user/user_repository.dart';

class BadDomainDependency {
  final UserRepository repo;
  const BadDomainDependency(this.repo);
}
