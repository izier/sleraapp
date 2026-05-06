// lib/features/auth/domain/usecases/sign_in.dart
import '../../../../core/base/usecase.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

class SignIn implements UseCase<AppUser?, SignInParams> {
  SignIn(this.repository);
  final AuthRepository repository;

  @override
  Future<AppUser?> call(SignInParams params) {
    return repository.signIn(params.email, params.password);
  }
}

class SignInParams {
  SignInParams({required this.email, required this.password});
  final String email;
  final String password;
}
