import 'package:core_contracts/core_contracts.dart';
import 'package:dio/dio.dart';
import 'package:network/src/contract_version_interceptor.dart';
import 'package:network/src/extended_error.dart';
import 'package:network/src/network_error_handler.dart';
import 'package:network/src/server_error.dart';

/// Маппинг ошибок сети в `AppFailure`:
/// - connectionError / таймауты → [NoConnectionFailure]
/// - 401 → [UnauthorizedFailure] всегда: на нём держится refresh
/// - 426 → [UpgradeRequiredFailure] всегда, до разбора тела (D70)
/// - объект `detail` с непустым `code` → [ServerFailure]<[ServerError]>
///   с исходным статусом при любом другом статусе, в том числе 403 и 5xx
///   (D42): это типизированная ошибка фичи — `403 email_not_verified`,
///   `503 mail_unavailable`, — а не «нет доступа» и не «сервер лёг»
/// - 403 без кода → [UnauthorizedFailure]
/// - 5xx без кода, тело не разобрать → [NetworkInfraFailure]
/// - прочее тело в формате FastAPI (строка, список 422, объект без кода)
///   → [ServerFailure]<[ServerError]>
/// - [ParseError], не декодируемое тело (`unknown` + `FormatException`) → [ParseFailure]
/// - отмена запроса → [RequestCancelledFailure]
/// - прочее → [UnhandledFailure]
///
/// Известное ограничение: битое JSON-тело при `application/json` content-type
/// падает в трансформере dio ДО проверки статуса — прилетает [ParseFailure]
/// без статус-кода, в том числе для 4xx/5xx (dio не прикрепляет response).
///
/// Refresh по 401 здесь не делается — точка расширения: интерцепторы `Dio`.
///
/// Каждый упавший запрос уходит в [Logger] предупреждением: это единственная
/// точка, через которую проходят все сетевые ошибки приложения.
class NetworkErrorHandlerImpl implements NetworkErrorHandler {
  const NetworkErrorHandlerImpl(this._logger);

  static const _noStatusCode = -1;

  final Logger _logger;

  @override
  Future<T> tryCall<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AppFailure catch (failure) {
      throw _logged(failure);
    } on ParseError catch (e) {
      throw _logged(ParseFailure(cause: e.cause, stackTrace: e.stackTrace));
    } on DioException catch (e, stackTrace) {
      throw _logged(_mapDioException(e, stackTrace), e.requestOptions);
    } catch (e, stackTrace) {
      throw _logged(UnhandledFailure(e, stackTrace));
    }
  }

  /// Тела запроса и ответа не дублируем — они целиком лежат в HTTP-инспекторе,
  /// а лента логов должна оставаться читаемой.
  ///
  /// Адрес — без query: в параметрах бывают персональные данные, а лента
  /// логов живёт дольше запроса и уезжает из дебаг-меню через share.
  AppFailure _logged(AppFailure failure, [RequestOptions? options]) {
    final status = failure is NetworkFailure ? ' ${failure.statusCode}' : '';
    final request = options == null
        ? ''
        : ' ${options.method} ${_withoutQuery(options.uri)}';

    _logger.warning('Запрос упал: ${failure.runtimeType}$status$request');

    return failure;
  }

  static String _withoutQuery(Uri uri) {
    final address = uri.toString();

    return uri.hasQuery ? address.split('?').first : address;
  }

  AppFailure _mapDioException(DioException exception, StackTrace stackTrace) {
    return switch (exception.type) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout => const NoConnectionFailure(),
      DioExceptionType.badResponse => _mapBadResponse(exception.response),
      DioExceptionType.cancel => const RequestCancelledFailure(),
      DioExceptionType.badCertificate => const NetworkInfraFailure(
        statusCode: _noStatusCode,
        message: 'Bad certificate',
      ),
      DioExceptionType.unknown when exception.error is FormatException =>
        ParseFailure(cause: exception.error, stackTrace: stackTrace),
      DioExceptionType.unknown => UnhandledFailure(exception, stackTrace),
    };
  }

  AppFailure _mapBadResponse(Response<dynamic>? response) {
    final statusCode = response?.statusCode ?? _noStatusCode;

    // Первым: код в теле 401 не спасает — по нему `AuthInterceptor`
    // и `TokensService` запускают refresh и завершают сессию.
    if (statusCode == 401) return UnauthorizedFailure(statusCode: statusCode);
    // Тоже до тела: `upgrade_required` в нём есть, но это не ошибка фичи,
    // а сквозной ответ — его разбирает блок обновления (D70).
    if (statusCode == ContractVersionInterceptor.upgradeRequiredStatus) {
      return const UpgradeRequiredFailure();
    }

    final model = ServerError.tryParse(response?.data);
    if (model != null && (model.code?.isNotEmpty ?? false)) {
      return ServerFailure<ServerError>(model: model, statusCode: statusCode);
    }

    if (statusCode == 403) return UnauthorizedFailure(statusCode: statusCode);
    if (statusCode >= 500 || model == null) {
      return NetworkInfraFailure(statusCode: statusCode);
    }

    return ServerFailure<ServerError>(model: model, statusCode: statusCode);
  }
}
