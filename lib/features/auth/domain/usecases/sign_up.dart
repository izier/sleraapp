// lib/features/auth/domain/usecases/sign_up.dart
import '../../../../core/base/usecase.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

class SignUp implements UseCase<AppUser?, SignUpParams> {
  SignUp(this.repository);
  final AuthRepository repository;

  @override
  Future<AppUser?> call(SignUpParams params) {
    return repository.signUp(params.email, params.password);
  }
}

class SignUpParams {
  SignUpParams({required this.email, required this.password});
  final String email;
  final String password;
}
