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
  const SyncSynced(this.caseId, {this.caseTitle});

  final String caseId;

  /// Имя дела от сервера — `null`, если его не сохранили: состояние отправки
  /// записано до AG-0011 или не записалось после ответа.
  final String? caseTitle;

  @override
  List<Object?> get props => [caseId, caseTitle];
}

/// Не ушло — нет сети или сервер не ответил. Анкету это не останавливает:
/// черновик остаётся с флагом «не синхронизировано», следующий шаг повторит.
final class SyncDeferred extends SyncOutcome {
  const SyncDeferred();
}

/// Дела больше нет (404 `case_not_found`) — его удалили с другого устройства.
/// Черновик стёрт, анкету надо закрыть. 404 без этого кода — не удаление дела,
/// а сбой адреса или роута: это [SyncDeferred].
final class SyncCaseGone extends SyncOutcome {
  const SyncCaseGone();
}
