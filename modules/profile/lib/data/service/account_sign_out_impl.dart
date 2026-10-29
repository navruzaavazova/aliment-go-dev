import 'dart:async';

import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:profile/domain/repository_interfaces/account_repository.dart';
import 'package:profile/domain/services/account_sign_out.dart';
import 'package:tokens/tokens.dart';

/// Одна служба забвения аккаунта для выхода и удаления (D71).
///
/// Список [LocalDataReset] — тот же, что у 401 через сутки и дебаг-сброса:
/// его собирает корень приложения, служба про фичи не знает. Почта, пароль
/// и токены в лог не идут — только тип ошибки.
class AccountSignOutImpl implements AccountSignOut {
  const AccountSignOutImpl({
    required this._tokensService,
    required this._localData,
    required this._accounts,
    required this._repository,
    required this._logger,
  });

  final TokensService _tokensService;
  final List<LocalDataReset> _localData;
  final SessionAccountService _accounts;
  final AccountRepository _repository;
  final Logger _logger;

  @override
  Future<String?> signOut() async {
    final email = await _accounts.currentEmail();
    final refreshToken = await _readRefreshToken();

    await forgetLocally();

    if (refreshToken != null) unawaited(_revoke(refreshToken));

    return email;
  }

  @override
  Future<void> forgetLocally() async {
    try {
      await _tokensService.clear();
    } on Object catch (error, stackTrace) {
      _logger.error(error.runtimeType, stackTrace, message: 'Токены не стёрты');
    }
    for (final data in _localData) {
      try {
        await data.clear();
      } on Object catch (error, stackTrace) {
        _logger.error(
          error.runtimeType,
          stackTrace,
          message: 'Локальные данные ${data.runtimeType} не стёрты',
        );
      }
    }
    await _accounts.forget();
  }

  Future<String?> _readRefreshToken() async {
    try {
      final token = await _tokensService.getAuthToken();

      return token.hasRefreshToken ? token.refreshToken : null;
    } on Object catch (error, stackTrace) {
      _logger.error(
        error.runtimeType,
        stackTrace,
        message: 'Refresh-токен не прочитан, выход без отзыва',
      );

      return null;
    }
  }

  /// Ответа не ждём; без сети запрос падает, и его не откладываем.
  Future<void> _revoke(String refreshToken) async {
    try {
      await _repository.logout(refreshToken);
    } on Object catch (error) {
      _logger.info('Отзыв токена не ушёл: ${error.runtimeType}');
    }
  }
}
