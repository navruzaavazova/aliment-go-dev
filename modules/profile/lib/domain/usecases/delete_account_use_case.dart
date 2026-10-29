import 'package:core_contracts/core_contracts.dart';
import 'package:profile/domain/repository_interfaces/account_repository.dart';
import 'package:profile/domain/services/account_sign_out.dart';

/// Удаление аккаунта, шаг 2 (SPEC AG-0032 §5): пароль → `POST /me/delete`.
/// `204` — забыть аккаунт на устройстве; сессии сервер отозвал сам.
class DeleteAccountUseCase extends UseCase<void, String> {
  const DeleteAccountUseCase({
    required this._repository,
    required this._signOut,
  });

  final AccountRepository _repository;
  final AccountSignOut _signOut;

  @override
  Future<void> makeRequest(String password) async {
    await _repository.deleteAccount(password);
    await _signOut.forgetLocally();
  }
}
