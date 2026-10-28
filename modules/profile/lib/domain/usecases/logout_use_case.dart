import 'package:core_contracts/core_contracts.dart';
import 'package:profile/domain/services/account_sign_out.dart';

/// Выход (SPEC AG-0032 §4): забыть аккаунт на устройстве, погасить токен
/// на сервере без ожидания. Возвращает почту для входа.
class LogoutUseCase extends UseCase<String?, EmptyUseCaseParams> {
  const LogoutUseCase({required this._signOut});

  final AccountSignOut _signOut;

  @override
  Future<String?> makeRequest(EmptyUseCaseParams params) => _signOut.signOut();
}
