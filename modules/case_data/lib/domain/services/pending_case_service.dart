import 'package:case_data/domain/entities/case_ref.dart';
import 'package:equatable/equatable.dart';

/// Дело из анкеты на устройстве: создаётся на сервере только с сессией
/// (гостевой режим, D51).
///
/// Живёт в домене дела, а не в анкете: дело из анкеты нужно ситуации (S5)
/// и переносу после входа, а фича от фичи не зависит (D46). Реализация —
/// отправка черновика анкеты; экземпляр один на приложение, поэтому анкета,
/// вход и S5 делят одну отправку за раз.
abstract interface class PendingCaseService {
  /// Дело есть — отдаёт его; нет — создаёт из черновика анкеты. Без сессии
  /// запросов не шлёт. Исключений не бросает: сбой — [PendingCaseFailed].
  Future<PendingCaseResult> ensureCreated();

  /// Дело, если оно уже создано. Без сети.
  Future<CaseRef?> current();

  /// Дело появилось — например, фоновый перенос после входа. Одно дело —
  /// одно событие.
  Stream<CaseRef> get created;
}

/// Чем кончилось [PendingCaseService.ensureCreated].
sealed class PendingCaseResult extends Equatable {
  const PendingCaseResult();

  @override
  List<Object?> get props => [];
}

/// Дело есть на сервере.
final class PendingCaseCreated extends PendingCaseResult {
  const PendingCaseCreated(this.caseRef);

  final CaseRef caseRef;

  @override
  List<Object?> get props => [caseRef];
}

/// Черновика анкеты нет — создавать не из чего. Или дело удалено
/// с другого устройства, и черновик стёрт.
final class PendingCaseAbsent extends PendingCaseResult {
  const PendingCaseAbsent();
}

/// Создать не вышло — [reason] для текста ошибки.
final class PendingCaseFailed extends PendingCaseResult {
  const PendingCaseFailed(this.reason);

  final PendingCaseFailure reason;

  @override
  List<Object?> get props => [reason];
}

enum PendingCaseFailure {
  /// Нет сети или таймаут.
  noConnection,

  /// Сервер ответил ошибкой.
  server,

  /// Черновик не прочитался или не записался.
  storage,

  /// Сессии нет — запрос не уходил.
  noSession,
}
