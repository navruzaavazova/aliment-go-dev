import 'package:json_annotation/json_annotation.dart';

/// Почему ход упал (`Turn.failure.code`) — только при `failed`.
///
/// S6 показывает один текст на все причины: текстов по причинам нет
/// (⏳ Q34). Код разбирается, чтобы тексты добавились без переделки.
enum TurnFailureCode {
  /// Ответ модели не прошёл валидацию, в том числе после повтора (D9).
  @JsonValue('validation_failed')
  validationFailed,

  /// Модель не ответила или вернула ошибку.
  @JsonValue('model_unavailable')
  modelUnavailable,

  /// Ход не уложился в лимит бэкенда (D72, ⏳ Q69).
  @JsonValue('timeout')
  timeout,

  /// Всё остальное.
  @JsonValue('internal_error')
  internalError,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
