import 'package:equatable/equatable.dart';

/// Базовый класс всех ошибок приложения.
///
/// Единственная иерархия ошибок: её знают `network` (создаёт), `UseCase`
/// (пропускает в `Result.failure`) и `BaseBloc` (реагирует). Новые ошибки
/// домена наследуются отсюда в модулях, а не здесь.
abstract class AppFailure extends Equatable implements Exception {
  const AppFailure({required this.message});

  /// Техническое описание — для логов, не для пользователя.
  final String message;

  @override
  List<Object?> get props => [message];

  @override
  bool get stringify => true;
}

/// Сетевая ошибка, у которой есть HTTP-статус ответа.
abstract class NetworkFailure extends AppFailure {
  const NetworkFailure({
    required this.statusCode,
    super.message = 'Network error',
  });

  final int statusCode;

  @override
  List<Object?> get props => [statusCode, message];
}

/// Инфраструктурная ошибка сети: 5xx без кода ошибки или тело ответа
/// не разобрать. 5xx с кодом (`503 mail_unavailable`) — [ServerFailure] (D42).
class NetworkInfraFailure extends NetworkFailure {
  const NetworkInfraFailure({
    required super.statusCode,
    super.message = 'Network infra error',
  });
}

/// Ошибка, которую вернул сервер в разобранном виде ([model]).
class ServerFailure<ErrorModelT> extends NetworkFailure {
  const ServerFailure({
    required this.model,
    required super.statusCode,
    super.message = 'Server error',
  });

  final ErrorModelT model;

  @override
  List<Object?> get props => [statusCode, message, model];
}

/// 401 — всегда, 403 — без кода ошибки в теле: нет доступа. 403 с кодом
/// (`email_not_verified`) — сценарий фичи, [ServerFailure] (D42).
/// Логику refresh-токена сюда не тащим.
class UnauthorizedFailure extends NetworkFailure {
  const UnauthorizedFailure({
    required super.statusCode,
    super.message = 'Unauthorized',
  });
}

/// 426 `upgrade_required`: версия контракта приложения ниже минимума
/// сервера (D70). Разбирает блок обновления поверх всего приложения —
/// экрану показывать нечего, его всё равно не видно.
class UpgradeRequiredFailure extends NetworkFailure {
  const UpgradeRequiredFailure({
    super.statusCode = 426,
    super.message = 'Upgrade required',
  });
}

/// Нет соединения: connection error или таймаут.
class NoConnectionFailure extends AppFailure {
  const NoConnectionFailure({super.message = 'No connection'});
}

/// Запрос отменён через `CancelToken` — ожидаемое поведение, не сбой.
class RequestCancelledFailure extends AppFailure {
  const RequestCancelledFailure({super.message = 'Request cancelled'});
}

/// Ответ пришёл, но не разобрался в модель.
class ParseFailure extends AppFailure {
  const ParseFailure({
    this.cause,
    this.stackTrace,
    super.message = 'Response parse failure',
  });

  final Object? cause;
  final StackTrace? stackTrace;

  @override
  List<Object?> get props => [message, cause];
}

/// Ошибка маппинга data-модели в domain-модель.
class MapFailure extends AppFailure {
  const MapFailure({super.message = 'Model map failure'});
}

/// Произвольная ошибка с текстом — для мест, где своего типа ещё нет.
class CustomFailure extends AppFailure {
  const CustomFailure({required super.message});
}

/// Исчерпан лимит повторов (`RetryAttemptsUseCaseMixin`).
class RetryMaxAttemptsFailure extends AppFailure {
  const RetryMaxAttemptsFailure({super.message = 'Retry max attempts reached'});
}

/// Неизвестная необработанная ошибка — всё, что не является [AppFailure].
class UnhandledFailure extends AppFailure {
  const UnhandledFailure(
    this.error,
    this.stackTrace, {
    super.message = 'Unhandled error',
  });

  final Object error;
  final StackTrace stackTrace;

  @override
  List<Object?> get props => [message, error];
}
