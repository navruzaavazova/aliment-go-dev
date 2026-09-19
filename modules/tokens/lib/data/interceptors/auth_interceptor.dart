import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';
import 'package:tokens/domain/entities/auth_token.dart';
import 'package:tokens/domain/services/tokens_service.dart';

/// Подстановка `Authorization: Bearer` и реактивный refresh по 401
/// с одним повтором запроса.
///
/// Обычный [Interceptor], не Queued: параллельные 401 закрывают
/// single-flight в [TokensService.refreshTokens] и guard по токену
/// упавшего запроса (пара уже обновлена — повтор без refresh).
///
/// Ошибки secure storage (Keychain на залоченном устройстве, сбои
/// Keystore) не валят запросы: без токена уходим без заголовка,
/// в onError — отдаём исходную ошибку.
///
/// [_dio] — ленивый доступ к основному `Dio` для повтора: сам `Dio`
/// создаётся с этим интерцептором, резолвить его в конструкторе нельзя.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this._tokensService,
    required this._dio,
    required this._logger,
  });

  /// Флаг повтора в `RequestOptions.extra`: второго refresh на тот же
  /// запрос не будет (защита от цикла).
  static const _retriedKey = 'auth_interceptor.retried';
  static const _authHeader = 'Authorization';

  final TokensService _tokensService;
  final Dio Function() _dio;
  final Logger _logger;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final AuthToken token;
    try {
      token = await _tokensService.getAuthToken();
    } on Object catch (e, stackTrace) {
      // Storage недоступен: запрос уходит без заголовка — публичные
      // эндпоинты должны жить.
      _logger.warning(
        'Токен не прочитан, запрос уйдёт без заголовка: ${options.path}',
        error: e,
        stackTrace: stackTrace,
      );

      return handler.next(options);
    }

    if (token.hasAccessToken) {
      options.headers[_authHeader] = _bearer(token.accessToken);
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401 ||
        err.requestOptions.extra[_retriedKey] == true) {
      return handler.next(err);
    }

    final AuthToken current;
    try {
      current = await _tokensService.getAuthToken();
    } on Object catch (e, stackTrace) {
      _logger.warning(
        'Токен не прочитан на 401, refresh не запускаем',
        error: e,
        stackTrace: stackTrace,
      );

      return handler.next(err);
    }
    // Гость (токенов нет): 401 уходит наружу как есть.
    if (!current.hasRefreshToken) return handler.next(err);

    // Guard: access упавшего запроса совпадает с текущим — пара не менялась,
    // нужен refresh; «оба отсутствуют» — тоже совпадение (запрос без
    // заголовка при живом refresh-токене). Не совпадает — пару уже обновил
    // параллельный запрос, сразу повторяем.
    final failedAuth = err.requestOptions.headers[_authHeader];
    final currentAuth = current.hasAccessToken
        ? _bearer(current.accessToken)
        : null;
    if (failedAuth == currentAuth) {
      try {
        await _tokensService.refreshTokens();
      } on NoConnectionFailure catch (e) {
        // Сеть моргнула во время refresh: сессия ещё жива — наружу «нет
        // сети» (NetworkErrorHandler смаппит connectionError обратно
        // в NoConnectionFailure), а не ошибка авторизации.
        return handler.next(
          DioException(
            requestOptions: err.requestOptions,
            type: DioExceptionType.connectionError,
            error: e,
          ),
        );
      } on Object {
        // Мёртвый refresh: исходный 401 наружу, его разберёт
        // NetworkErrorHandler вызвавшего data source.
        return handler.next(err);
      }
    }

    final AuthToken fresh;
    try {
      fresh = await _tokensService.getAuthToken();
    } on Object catch (e, stackTrace) {
      _logger.warning(
        'Обновлённый токен не прочитан, повтора запроса не будет',
        error: e,
        stackTrace: stackTrace,
      );

      return handler.next(err);
    }
    if (!fresh.hasAccessToken) return handler.next(err);

    try {
      final options = err.requestOptions;
      options.extra[_retriedKey] = true;
      options.headers[_authHeader] = _bearer(fresh.accessToken);
      handler.resolve(await _dio().fetch<Object?>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  String _bearer(String accessToken) => 'Bearer $accessToken';
}
