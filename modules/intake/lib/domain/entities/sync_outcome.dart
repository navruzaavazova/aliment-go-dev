import 'package:equatable/equatable.dart';

/// Чем кончилась отправка черновика на сервер.
///
/// 401 сюда не доходит: его разбирают `AuthInterceptor` и
/// `SessionExpiredHandler` (AG-0003). 422 — наш баг, а не ошибка человека:
/// он не блокирует анкету и приходит как [SyncSynced] с записью в дебаг-ленту (D45).
sealed class SyncOutcome extends Equatable {
  const SyncOutcome();

  @override
  List<Object?> get props => [];
}

/// Факты на сервере. [caseId] — дело, в которое они ушли.
final class SyncSynced extends SyncOutcome {
  const SyncSynced(this.caseId);

  final String caseId;

  @override
  List<Object?> get props => [caseId];
}

/// Не ушло — нет сети или сервер не ответил. Анкету это не останавливает:
/// черновик остаётся с флагом «не синхронизировано», следующий шаг повторит.
final class SyncDeferred extends SyncOutcome {
  const SyncDeferred();
}

/// Дела больше нет (404) — его удалили с другого устройства. Черновик стёрт,
/// анкету надо закрыть.
final class SyncCaseGone extends SyncOutcome {
  const SyncCaseGone();
}
