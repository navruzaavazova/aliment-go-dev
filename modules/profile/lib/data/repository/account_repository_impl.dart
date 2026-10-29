import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';
import 'package:profile/data/data_source/account_remote_data_source.dart';
import 'package:profile/data/dto/delete_account_request.dart';
import 'package:profile/data/dto/logout_request.dart';
import 'package:profile/data/mapper/account_failure_mapper.dart';
import 'package:profile/data/mapper/account_mapper.dart';
import 'package:profile/domain/entities/account.dart';
import 'package:profile/domain/repository_interfaces/account_repository.dart';

/// Аккаунт: домен ↔ DTO и перевод кодов удаления в `AccountFailure`.
/// Остальное пробрасывается как пришло.
class AccountRepositoryImpl implements AccountRepository {
  const AccountRepositoryImpl({required this._remoteDataSource});

  final AccountRemoteDataSource _remoteDataSource;

  @override
  Future<Account> getAccount() async =>
      (await _remoteDataSource.getAccount()).toEntity();

  @override
  Future<void> deleteAccount(String password) async {
    try {
      await _remoteDataSource.deleteAccount(
        DeleteAccountRequest(password: password),
      );
    } on ServerFailure<ServerError> catch (failure) {
      throw failure.model.toAccountFailure() ?? failure;
    }
  }

  @override
  Future<void> logout(String refreshToken) =>
      _remoteDataSource.logout(LogoutRequest(refreshToken: refreshToken));
}
