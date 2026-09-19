import 'package:core_contracts/core_contracts.dart';
import 'package:tokens/data/data_source/tokens_remote_data_source.dart';
import 'package:tokens/data/dto/refresh_token_request.dart';
import 'package:tokens/data/storage/token_pair_storage.dart';
import 'package:tokens/domain/entities/auth_token.dart';
import 'package:tokens/domain/services/session_lifecycle_service.dart';
import 'package:tokens/domain/services/tokens_service.dart';

/// Регистрируется lazySingleton — single-flight держится на состоянии
/// [_refreshTokensFuture].
class TokensServiceImpl implements TokensService {
  TokensServiceImpl({
    required this._storage,
    required this._remoteDataSource,
    required this._sessionLifecycle,
    required this._logger,
  });

  final TokenPairStorage _storage;
  final TokensRemoteDataSource _remoteDataSource;
  final SessionLifecycleService _sessionLifecycle;
  final Logger _logger;

  /// Потолок ожидания хранилища в [hasLiveSession]. Чтение укладывается
  /// в десятки миллисекунд; зависший платформенный канал не должен держать
  /// ни первый экран, ни навигацию.
  static const Duration _sessionReadTimeout = Duration(milliseconds: 1000);

  /// Текущий refresh: параллельные вызовы [refreshTokens] ждут его,
  /// а не запускают свой.
  Future<void>? _refreshTokensFuture;

  @override
  Future<AuthToken> getAuthToken() => _storage.read();

  @override
  Future<bool> hasLiveSession() async {
    try {
      final token = await _storage.read().timeout(_sessionReadTimeout);

      return token.isComplete;
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Проверка сессии: пару токенов прочитать не удалось',
      );

      return false;
    }
  }

  @override
  Future<void> saveAuthToken(AuthToken token) => _storage.write(token);

  @override
  Future<void> clear() => _storage.clear();

  @override
  Future<void> refreshTokens() async {
    final inFlight = _refreshTokensFuture;
    if (inFlight != null) return inFlight;

    try {
      return await (_refreshTokensFuture = _refreshTokens());
    } finally {
      _refreshTokensFuture = null;
    }
  }

  Future<void> _refreshTokens() async {
    final current = await _storage.read();
    if (!current.hasRefreshToken) {
      throw const UnauthorizedFailure(
        statusCode: 401,
        message: 'No refresh token',
      );
    }

    try {
      final response = await _remoteDataSource.refreshTokens(
        RefreshTokenRequest(refreshToken: current.refreshToken),
      );
      await _storage.write(
        AuthToken(
          accessToken: response.accessToken,
          refreshToken: response.refreshToken,
        ),
      );
      _logger.info('Пара токенов обновлена по refresh');
    } on UnauthorizedFailure {
      // Refresh мёртв: сессия завершена. Прочие ошибки (оффлайн, 5xx)
      // токены не трогают — refresh ещё может быть жив.
      await _storage.clear();
      await _sessionLifecycle.onSessionExpired();
      rethrow;
    }
  }
}
