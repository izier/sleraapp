import '../../../../core/base/usecase.dart';
import '../repositories/auth_repository.dart';

class SignOut implements UseCase<void, NoParams> {
  SignOut(this.repository);
  final AuthRepository repository;

  @override
  Future<void> call(NoParams params) {
    return repository.signOut();
  }
}
