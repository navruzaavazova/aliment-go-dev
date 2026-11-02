part of 'case_history_bloc.dart';

sealed class CaseHistoryEvent extends BaseEvent {
  const CaseHistoryEvent();
}

/// Первая страница: экран открыт или «Повторить».
final class CaseHistoryRequested extends CaseHistoryEvent {
  const CaseHistoryRequested();
}

/// Конец ленты на экране — следующая страница.
final class CaseHistoryMoreRequested extends CaseHistoryEvent {
  const CaseHistoryMoreRequested();
}

/// Ход раскрыт или свёрнут на месте.
final class CaseHistoryTurnToggled extends CaseHistoryEvent {
  const CaseHistoryTurnToggled(this.eventId);

  final String eventId;

  @override
  List<Object?> get props => [eventId];
}

/// Версия плана: текущая — S8, прежняя — S8 в архиве.
final class CaseHistoryPlanTapped extends CaseHistoryEvent {
  const CaseHistoryPlanTapped(this.eventId);

  final String eventId;

  @override
  List<Object?> get props => [eventId];
}

/// Подача или ответ пристава — «Мои подачи».
final class CaseHistorySubmissionsTapped extends CaseHistoryEvent {
  const CaseHistorySubmissionsTapped();
}

final class CaseHistoryBackTapped extends CaseHistoryEvent {
  const CaseHistoryBackTapped();
}

/// «К списку дел» на «Дело не найдено».
final class CaseHistoryToCasesTapped extends CaseHistoryEvent {
  const CaseHistoryToCasesTapped();
}
