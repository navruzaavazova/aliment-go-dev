part of 'my_submissions_bloc.dart';

sealed class MySubmissionsEvent extends BaseEvent {
  const MySubmissionsEvent();
}

/// Загрузить: экран открыт или «Повторить».
final class MySubmissionsRequested extends MySubmissionsEvent {
  const MySubmissionsRequested();
}

final class MySubmissionsTabSelected extends MySubmissionsEvent {
  const MySubmissionsTabSelected(this.tab);

  final SubmissionTab tab;

  @override
  List<Object?> get props => [tab];
}

/// Нажатие на карточку вне действий — правка подачи.
final class MySubmissionsCardTapped extends MySubmissionsEvent {
  const MySubmissionsCardTapped(this.submissionId);

  final String submissionId;

  @override
  List<Object?> get props => [submissionId];
}

/// «Открыть жалобу» или «Открыть» в строке-выходе.
final class MySubmissionsExitTapped extends MySubmissionsEvent {
  const MySubmissionsExitTapped(this.submissionId);

  final String submissionId;

  @override
  List<Object?> get props => [submissionId];
}

/// «Ответ пришёл — отметить».
final class MySubmissionsResponseArrivedTapped extends MySubmissionsEvent {
  const MySubmissionsResponseArrivedTapped(this.submissionId);

  final String submissionId;

  @override
  List<Object?> get props => [submissionId];
}

/// «Добавить дату вручения».
final class MySubmissionsAddDeliveryTapped extends MySubmissionsEvent {
  const MySubmissionsAddDeliveryTapped(this.submissionId);

  final String submissionId;

  @override
  List<Object?> get props => [submissionId];
}

/// «Отметить подачу» — липкая кнопка или пустое состояние.
final class MySubmissionsMarkTapped extends MySubmissionsEvent {
  const MySubmissionsMarkTapped();
}

/// Форма подачи закрылась; `null` — «назад» без изменений.
final class MySubmissionsFormFinished extends MySubmissionsEvent {
  const MySubmissionsFormFinished(this.outcome);

  final SubmissionsFormOutcome? outcome;

  @override
  List<Object?> get props => [outcome];
}

/// С S9 вернулись; [changed] — там что-то сохранили.
final class MySubmissionsExitClosed extends MySubmissionsEvent {
  const MySubmissionsExitClosed({required this.changed});

  final bool changed;

  @override
  List<Object?> get props => [changed];
}

/// «Назад» в шапке и системная «назад».
final class MySubmissionsBackTapped extends MySubmissionsEvent {
  const MySubmissionsBackTapped();
}

/// «К списку дел» на «Дело не найдено».
final class MySubmissionsToCasesTapped extends MySubmissionsEvent {
  const MySubmissionsToCasesTapped();
}
