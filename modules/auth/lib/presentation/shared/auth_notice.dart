import 'package:core_contracts/core_contracts.dart';

/// Что сказать тостом, когда запрос не удался не по сценарию экрана.
///
/// Формулировку подбирает экран: «сервер не ответил» у каждого действия
/// своё (SPEC §5 — «что случилось + что делать»), а «нет сети» — одно.
enum AuthNotice {
  /// Нет сети или таймаут. Введённое остаётся на экране.
  noConnection,

  /// Сервер не ответил: 5xx, нечитаемый ответ, неизвестный сбой.
  serverError;

  static AuthNotice of(AppFailure failure) =>
      failure is NoConnectionFailure ? noConnection : serverError;
}
