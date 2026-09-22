import 'package:equatable/equatable.dart';

/// Чем кончилась отправка черновика на сервер.
///
/// 401 сюда не доходит: его разбирают `AuthInterceptor` и
/// `SessionExpiredHandler` (AG-0003). 422 — наш баг, а не ошибка человека:
/// он не блокирует анкету и приходит как [SyncDeferred] с записью в дебаг-ленту (D45).
sealed class SyncOutcome extends Equatable {
  const SyncOutcome();

  @override
  List<Object?> get props => [];
}

/// Факты на сервере. [caseId] — дело, в которое они ушли.
final class SyncSynced extends SyncOutcome {
  const SyncSynced(this.caseId, {required this.caseTitle});

  final String caseId;

  /// Имя дела, как его собрал сервер (`Case.title`) — шапка ситуации (D50).
  final String caseTitle;

  @override
  List<Object?> get props => [caseId, caseTitle];
}

/// Не ушло. Анкету это не останавливает: черновик остаётся с флагом
/// «не синхронизировано», следующий шаг повторит.
///
/// [caseId] и [caseTitle] — дело, если оно уже создано раньше: ситуация
/// может запускать ход, снимок дошлют следующие отправки (D50, D51).
final class SyncDeferred extends SyncOutcome {
  const SyncDeferred({
    this.reason = SyncDeferReason.noConnection,
    this.caseId,
    this.caseTitle,
  });

  final SyncDeferReason reason;
  final String? caseId;
  final String? caseTitle;

  @override
  List<Object?> get props => [reason, caseId, caseTitle];
}

/// Почему отправка не ушла — для текста на S5: сеть и сервер человеку
/// объясняются по-разному.
enum SyncDeferReason {
  /// Нет сети или таймаут.
  noConnection,

  /// Сервер ответил ошибкой: 5xx, `422` (наш баг), `404` без кода, ответ
  /// не разобрался.
  server,

  /// Черновик не прочитался или не записалось, что `POST` уходит.
  storage,

  /// Черновика нет — отправлять нечего.
  noDraft,

  /// Сессии нет — гость: запрос не уходил, иначе `401` стёр бы черновики
  /// (D51). Уйдёт после входа.
  noSession,
}

/// Дела больше нет (404 `case_not_found`) — его удалили с другого устройства.
/// Черновик стёрт, анкету надо закрыть. 404 без этого кода — не удаление дела,
/// а сбой адреса или роута: это [SyncDeferred].
final class SyncCaseGone extends SyncOutcome {
  const SyncCaseGone();
}
