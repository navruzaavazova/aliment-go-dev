import 'package:core_contracts/core_contracts.dart';
import 'package:profile/domain/entities/account.dart';
import 'package:profile/domain/repository_interfaces/account_repository.dart';

/// `GET /me`: подпись карточки S11 и числа шага 1 удаления (D71). Профиль
/// зовёт его при открытии и ещё раз по нажатию «Удалить аккаунт и данные»,
/// если первый раз не вышло: шаг 1 без чисел не показываем.
class LoadAccountUseCase extends UseCase<Account, EmptyUseCaseParams> {
  const LoadAccountUseCase({required this._repository});

  final AccountRepository _repository;

  @override
  Future<Account> makeRequest(EmptyUseCaseParams params) =>
      _repository.getAccount();
}
