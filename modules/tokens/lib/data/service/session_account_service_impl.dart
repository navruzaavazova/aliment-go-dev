import 'dart:convert';

import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:tokens/data/storage/expired_session_record.dart';
import 'package:tokens/data/storage/tokens_storage_key.dart';
import 'package:tokens/domain/entities/expired_session.dart';
import 'package:tokens/domain/entities/previous_session.dart';
import 'package:tokens/domain/services/session_account_service.dart';

/// Почта аккаунта и запись об истёкшей сессии — в [SecureStorage] (ПДн).
///
/// Сравнение почты — после trim и нижнего регистра, как сравнивает сервер:
/// `user_id` в API нет. Стирает тот же список [LocalDataReset], что и
/// сброс из дебаг-меню, — собирает его корень приложения.
class SessionAccountServiceImpl implements SessionAccountService {
  const SessionAccountServiceImpl({
    required this._storage,
    required this._localData,
    required this._clock,
    required this._logger,
  });

  /// Сколько ждём того же человека (SPEC AG-0031 §5, AG-0029 §6).
  static const Duration resumeWindow = Duration(hours: 24);

  final SecureStorage _storage;
  final List<LocalDataReset> _localData;
  final AppClock _clock;
  final Logger _logger;

  @override
  Future<String?> markExpired() async {
    String? email;
    try {
      email = await _storage.getValue(TokensStorageKey.accountEmail);
      final record = ExpiredSessionRecord(
        email: email,
        expiredAt: _clock.now(),
      );
      await _storage.setValue(
        TokensStorageKey.expiredSession,
        jsonEncode(record.toJson()),
      );
    } on Object catch (error, stackTrace) {
      // Записи нет — вход сочтёт аккаунт другим и сотрёт данные: безопасно.
      _logger.error(error, stackTrace, message: 'Истёкшая сессия не записана');
    }

    return email;
  }

  @override
  Future<ExpiredSession?> pendingExpired() async {
    final ExpiredSession? expired;
    try {
      expired = await _readExpired();
    } on Object catch (error, stackTrace) {
      // Только тип: `FormatException` несёт кусок строки — почту.
      _logger.error(
        error.runtimeType,
        stackTrace,
        message: 'Истёкшая сессия не прочитана',
      );
      await _reset();

      return null;
    }
    if (expired == null || _isFresh(expired)) return expired;

    _logger.info('Истёкшая сессия старше суток: локальные данные стёрты');
    await _reset();

    return null;
  }

  @override
  Future<PreviousSession> settle(String email) async {
    final account = _normalize(email);
    final PreviousSession result;
    try {
      final expired = await _readExpired();
      result = switch (expired) {
        null => PreviousSession.none,
        ExpiredSession(email: final previous?)
            when _normalize(previous) == account && _isFresh(expired) =>
          PreviousSession.resumed,
        _ => PreviousSession.reset,
      };
    } on Object catch (error, stackTrace) {
      _logger.error(
        error.runtimeType,
        stackTrace,
        message: 'Сверка входа не удалась',
      );
      await _reset();
      await _remember(account);

      return PreviousSession.reset;
    }

    switch (result) {
      case PreviousSession.reset:
        _logger.info('Вход другим аккаунтом или через сутки: данные стёрты');
        await _reset();
      case PreviousSession.resumed:
        await _forgetExpired();
      case PreviousSession.none:
        break;
    }
    await _remember(account);

    return result;
  }

  @override
  Future<String?> currentEmail() async {
    try {
      return await _storage.getValue(TokensStorageKey.accountEmail);
    } on Object catch (error, stackTrace) {
      _logger.error(
        error.runtimeType,
        stackTrace,
        message: 'Почта аккаунта не прочитана',
      );

      return null;
    }
  }

  @override
  Future<void> forget() async {
    try {
      await _storage.deleteValue(TokensStorageKey.accountEmail);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Почта аккаунта не стёрта');
    }
    await _forgetExpired();
  }

  Future<ExpiredSession?> _readExpired() async {
    final raw = await _storage.getValue(TokensStorageKey.expiredSession);
    if (raw == null) return null;

    final json = jsonDecode(raw) as Map<String, dynamic>;

    return ExpiredSessionRecord.fromJson(json).toEntity();
  }

  bool _isFresh(ExpiredSession expired) =>
      _clock.now().difference(expired.expiredAt) < resumeWindow;

  /// Стереть локальные данные фич и запись: ждать больше некого. Сбой
  /// одной чистки остальные не отменяет.
  Future<void> _reset() async {
    for (final data in _localData) {
      try {
        await data.clear();
      } on Object catch (error, stackTrace) {
        _logger.error(
          error,
          stackTrace,
          message: 'Локальные данные ${data.runtimeType} не стёрты',
        );
      }
    }
    await _forgetExpired();
  }

  Future<void> _forgetExpired() async {
    try {
      await _storage.deleteValue(TokensStorageKey.expiredSession);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Истёкшая сессия не стёрта');
    }
  }

  Future<void> _remember(String email) async {
    try {
      await _storage.setValue(TokensStorageKey.accountEmail, email);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Почта аккаунта не записана');
    }
  }

  static String _normalize(String email) => email.trim().toLowerCase();
}
